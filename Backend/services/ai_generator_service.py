from sqlmodel import Session, select
from fastapi import HTTPException, status
from sqlalchemy.exc import IntegrityError
from typing import List, Optional
from pydantic import BaseModel

from models import User, Course, CourseLesson, Assessment, AssessmentQuestion, AssessmentAnswerOption
from models.enums import ContentType
from schemas.ai import AILessonGenerateRequest, AIQuizGenerateRequest, AIQuizConfig
from schemas.course_lesson import CourseLessonRead
from schemas.assessment import AssessmentRead
from services.ai_service import AIService
from services.course_service import CourseService
from services.assessment_service import AssessmentService
from services.assessment_question_service import AssessmentQuestionService
from services.provider_service import ProviderService
from core.datetime_utils import utc_now

# Internal Schemas for AI parsing
class GeneratedLessonContent(BaseModel):
    title: str
    content_text: str
    content_url: Optional[str] = None

class GeneratedOption(BaseModel):
    answer_text: str
    is_correct: bool

class GeneratedQuestion(BaseModel):
    question_text: str
    explanation: Optional[str] = None
    options: List[GeneratedOption]

class GeneratedQuiz(BaseModel):
    questions: List[GeneratedQuestion]


class AIGeneratorService:

    @staticmethod
    def _verify_course_ownership(course_id: int, user: User, session: Session):
        course = session.get(Course, course_id)
        if not course:
             raise HTTPException(status_code=404, detail="Course not found")
        
        if user.role != "admin":
             provider = ProviderService.get_provider_by_user(user.id, session)
             if not provider or course.provider_id != provider.id:
                 raise HTTPException(status_code=403, detail="Not authorized to modify this course")
        return course

    @staticmethod
    def generate_full_lesson(
        data: AILessonGenerateRequest, user: User, session: Session
    ) -> CourseLessonRead:
        # 1. Verify Ownership
        course = AIGeneratorService._verify_course_ownership(data.course_id, user, session)
        
        # 2. Generate Lesson Content
        prompt = (
            f"Create a high-quality educational {data.type.value} lesson about '{data.topic}' for the course '{course.title}'.\n"
            "If VIDEO: Provide a relevant YouTube URL in 'content_url' and a summary in 'content_text'.\n"
            "If ARTICLE: Provide detailed educational content in 'content_text' and leave 'content_url' null/empty.\n"
            "Ensure the title is catchy but professional."
        )
        
        lesson_content = AIService.generate_content(prompt, GeneratedLessonContent)
        
        # 3. DB Transaction
        try:
             # Create Lesson
             # We use Schema -> Model mapping manually or via Service if possible.
             # CourseService limits creation, but we want custom flags (generated_by_ai=True, is_active=False)
             # CourseService.create_lesson takes CourseLessonCreate which doesn't have course_id.
             
             # Let's interact with Service logic but we might need to be careful with is_active default.
             # Actually, simpler to use Model directly HERE to ensure transactional integrity with quiz,
             # OR use Service and update.
             
             # Replicating creation logic for safety and custom fields:
             max_pos = 0 # Simplified, normally we query. Service handles this nicely.
             # Call Service? 
             # Service `create_lesson` sets `is_active=True`. We need `False`.
             # So we will create normally then update, OR create manually.
             # Manual is safer for "Atomic transaction" requirement so we don't commit early?
             # But Service.create_lesson commits.
             # PLAN: We will create the objects attached to session, flush, but NOT commit until end?
             # But Service methods commit. 
             # MODIFICATION: We will manually instantiate models to keep everything in ONE transaction block managed here.
             
             # Determine position
             from sqlalchemy import func, select
             # Fix: session.exec returns a Row for aggregate queries. We need the scalar value.
             max_pos_row = session.exec(
                select(func.max(CourseLesson.position))
                .where(CourseLesson.course_id == course.id)
             ).first()
             
             # If no lessons, max_pos_row might be None or (None,)
             # If it's a Row, accessing [0] gives the value (int or None)
             current_max = max_pos_row if isinstance(max_pos_row, int) else (max_pos_row[0] if max_pos_row else None)
             next_pos = (current_max or 0) + 1
             
             lesson = CourseLesson(
                 course_id=course.id,
                 title=lesson_content.title,
                 content_type=data.type,
                 content_text=lesson_content.content_text,
                 content_url=lesson_content.content_url,
                 position=next_pos,
                 generated_by_ai=True,
                 is_active=False, # Default inactive
                 created_at=utc_now()
             )
             session.add(lesson)
             session.flush() # Get ID
             
             # 4. Generate Quiz if requested
             if data.include_quiz and data.quiz_config:
                 quiz_prompt = (
                     f"Create a {data.quiz_config.questions_count}-question {data.quiz_config.type.value} based STRICTLY on this content:\n"
                     f"{lesson_content.content_text}\n"
                     "Each question must have 3-4 options with exactly one correct answer."
                 )
                 
                 quiz_data = AIService.generate_content(quiz_prompt, GeneratedQuiz)
                 
                 # Create Assessment
                 assessment = Assessment(
                     course_id=course.id,
                     lesson_id=lesson.id, # Link 1:1
                     title=f"Quiz: {lesson_content.title}",
                     type=data.quiz_config.type,
                     max_score=100,
                     created_at=utc_now()
                 )
                 session.add(assessment)
                 session.flush()
                 
                 # Add Questions
                 for idx, q_data in enumerate(quiz_data.questions):
                     q = AssessmentQuestion(
                         assessment_id=assessment.id,
                         question_text=q_data.question_text,
                         explanation=q_data.explanation,
                         order_index=idx + 1,
                         generated_by_ai=True
                     )
                     session.add(q)
                     session.flush()
                     
                     for opt in q_data.options:
                         o = AssessmentAnswerOption(
                             question_id=q.id,
                             answer_text=opt.answer_text,
                             is_correct=opt.is_correct
                         )
                         session.add(o)
             
             session.commit()
             session.refresh(lesson)
             return CourseLessonRead.model_validate(lesson)
             
        except Exception as e:
            session.rollback()
            raise HTTPException(status_code=500, detail=f"Failed to save AI lesson: {str(e)}")

    @staticmethod
    def generate_quiz_for_lesson(
        data: AIQuizGenerateRequest, user: User, session: Session
    ) -> AssessmentRead:
        # 1. Verify Ownership & Existence (Using lesson this time)
        lesson = session.get(CourseLesson, data.lesson_id)
        if not lesson:
             raise HTTPException(status_code=404, detail="Lesson not found")
        
        # Verify course ownership
        AIGeneratorService._verify_course_ownership(lesson.course_id, user, session)
        
        # 2. Check 1:1 Constraint
        existing = session.exec(select(Assessment).where(Assessment.lesson_id == lesson.id)).first()
        if existing:
             raise HTTPException(status_code=409, detail="Lesson already has an assessment")

        # 3. Context
        context_text = lesson.content_text or lesson.title
        if data.topic_context:
            context_text += f"\nAdditional Context: {data.topic_context}"
            
        # 4. Generate
        quiz_prompt = (
             f"Create a {data.quiz_config.questions_count}-question {data.quiz_config.type.value} based on this content:\n"
             f"{context_text}\n"
             "Each question must have 3-4 options with exactly one correct answer."
        )
        
        quiz_data = AIService.generate_content(quiz_prompt, GeneratedQuiz)
        
        # 5. Save
        try:
             assessment = Assessment(
                 course_id=lesson.course_id,
                 lesson_id=lesson.id,
                 title=f"Quiz: {lesson.title}",
                 type=data.quiz_config.type,
                 max_score=100,
                 created_at=utc_now()
             )
             session.add(assessment)
             session.flush()
             
             for idx, q_data in enumerate(quiz_data.questions):
                 q = AssessmentQuestion(
                     assessment_id=assessment.id,
                     question_text=q_data.question_text,
                     explanation=q_data.explanation,
                     order_index=idx + 1,
                     generated_by_ai=True
                 )
                 session.add(q)
                 session.flush()
                 
                 for opt in q_data.options:
                     o = AssessmentAnswerOption(
                         question_id=q.id,
                         answer_text=opt.answer_text,
                         is_correct=opt.is_correct
                     )
                     session.add(o)
            
             session.commit()
             session.refresh(assessment)
             return AssessmentRead.model_validate(assessment)

        except Exception as e:
            session.rollback()
            raise HTTPException(status_code=500, detail=f"Failed to save AI quiz: {str(e)}")
