from datetime import datetime
from sqlmodel import Session, select
from fastapi import HTTPException, status
from typing import List, Optional

from models import Assessment, AssessmentResult, Course, User, CourseLesson
from schemas import (
    AssessmentResultRead,
    AssessmentResultCreate,
    AssessmentCreate,
    AssessmentRead,
    AssessmentUpdate
)
from services.enrollment_service import EnrollmentService
from core.datetime_utils import utc_now


class AssessmentService:
    @staticmethod
    def create_assessment(
        course_id: int,
        data: AssessmentCreate,
        session: Session,
    ) -> AssessmentRead:
        course = session.get(Course, course_id)
        if not course:
            raise HTTPException(
                status_code=status.HTTP_404_NOT_FOUND,
                detail="Course not found",
            )
        
        if data.lesson_id:
            lesson = session.get(CourseLesson, data.lesson_id)
            if not lesson:
                raise HTTPException(
                    status_code=status.HTTP_404_NOT_FOUND,
                    detail="Lesson not found",
                )
            if lesson.course_id != course_id:
                raise HTTPException(
                    status_code=status.HTTP_400_BAD_REQUEST,
                    detail="Lesson does not belong to this course",
                )
            
            # Check if assessment already exists for this lesson
            existing = session.exec(
                select(Assessment).where(Assessment.lesson_id == data.lesson_id)
            ).first()
            if existing:
                raise HTTPException(
                    status_code=status.HTTP_409_CONFLICT,
                    detail="Lesson already has an assessment",
                )
        
        assessment = Assessment(
            course_id=course_id,
            lesson_id=data.lesson_id,
            title=data.title,
            type=data.type,
            max_score=data.max_score,
            created_at=utc_now(),
        )
        session.add(assessment)
        session.commit()
        session.refresh(assessment)
        return AssessmentRead.model_validate(assessment)

    @staticmethod
    def update_assessment(
        assessment_id: int,
        data: AssessmentUpdate,
        session: Session,
    ) -> AssessmentRead:
        assessment = session.get(Assessment, assessment_id)
        if not assessment:
             raise HTTPException(
                status_code=status.HTTP_404_NOT_FOUND,
                detail="Assessment not found",
            )
        
        update_data = data.model_dump(exclude_unset=True)
        
        # If updating lesson_id, perform validation
        if "lesson_id" in update_data and update_data["lesson_id"] is not None:
             lesson_id = update_data["lesson_id"]
             lesson = session.get(CourseLesson, lesson_id)
             if not lesson:
                raise HTTPException(
                    status_code=status.HTTP_404_NOT_FOUND,
                    detail="Lesson not found",
                )
             if lesson.course_id != assessment.course_id:
                raise HTTPException(
                    status_code=status.HTTP_400_BAD_REQUEST,
                    detail="Lesson does not belong to this course",
                )
             # Check for uniqueness
             existing = session.exec(
                select(Assessment).where(
                    Assessment.lesson_id == lesson_id,
                    Assessment.id != assessment_id
                )
            ).first()
             if existing:
                raise HTTPException(
                    status_code=status.HTTP_409_CONFLICT,
                    detail="Lesson already has an assessment",
                )
                
        for key, value in update_data.items():
            setattr(assessment, key, value)
            
        session.add(assessment)
        session.commit()
        session.refresh(assessment)
        return AssessmentRead.model_validate(assessment)

    @staticmethod
    def delete_assessment(assessment_id: int, session: Session):
        assessment = session.get(Assessment, assessment_id)
        if not assessment:
             raise HTTPException(
                status_code=status.HTTP_404_NOT_FOUND,
                detail="Assessment not found",
            )
        # Verify if it can be deleted (e.g. has results?)
        # Requirement doesn't specify constraint, but good practice.
        # But for now simple delete as per request "Delete assessment".
        session.delete(assessment)
        session.commit()
        return {"ok": True}

    @staticmethod
    def get_assessment(
        assessment_id: int, session: Session
    ) -> AssessmentRead:
        assessment = session.get(Assessment, assessment_id)
        if not assessment:
             raise HTTPException(
                status_code=status.HTTP_404_NOT_FOUND,
                detail="Assessment not found",
            )
        return AssessmentRead.model_validate(assessment)
    
    @staticmethod
    def get_course_assessments(
        course_id: int, session: Session
    ) -> List[AssessmentRead]:
         # Return ALL assessments (exams + quizzes)? 
         # Or just exams? Previous logic was just exams (lesson_id=None).
         # User requirement: "get_course_assessments(course_id)".
         # Implementation guide says: "assessments belonging to their courses".
         # Likely means ALL assessments for management dashboard.
         # Previous endpoint /courses/{id}/assessments was for Student (Final Exams).
         # We might need a filter or separates.
         # Let's return ALL here and let caller filter if needed, 
         # OR keep consistent with previous behavior?
         # "Assessments without lesson_id are treated as final course exams"
         # If this is for Provider Dashboard, they need to see ALL.
         # But if reusing `get_course_assessments` from `CourseService` which filtered...
         # Let's implement getting ALL here for management.
         query = select(Assessment).where(Assessment.course_id == course_id)
         assessments = session.exec(query).all()
         return [AssessmentRead.model_validate(a) for a in assessments]

    @staticmethod
    def submit_result(
        course_id: int,
        assessment_id: int,
        data: AssessmentResultCreate,
        user: User,
        session: Session,
    ) -> AssessmentResultRead:
        course = session.get(Course, course_id)
        if not course:
            raise HTTPException(
                status_code=status.HTTP_404_NOT_FOUND,
                detail="Course not found",
            )
        
        assessment = session.get(Assessment, assessment_id)
        if not assessment or assessment.course_id != course_id:
            raise HTTPException(
                status_code=status.HTTP_404_NOT_FOUND,
                detail="Assessment not found",
            )
        
        if not EnrollmentService.is_enrolled(user.id, course_id, session):
            raise HTTPException(
                status_code=status.HTTP_403_FORBIDDEN,
                detail="Not enrolled in course",
            )
        
        existing = session.exec(
            select(AssessmentResult).where(
                AssessmentResult.assessment_id == assessment_id,
                AssessmentResult.user_id == user.id,
            )
        ).first()
        
        if existing:
            raise HTTPException(
                status_code=status.HTTP_409_CONFLICT,
                detail="Result already submitted",
            )
        
        passed = data.score >= (assessment.max_score * 0.6)
        
        result = AssessmentResult(
            assessment_id=assessment_id,
            user_id=user.id,
            score=data.score,
            passed=passed,
            created_at=utc_now(),
        )
        session.add(result)
        session.commit()
        session.refresh(result)
        
        return AssessmentResultRead.model_validate(result)
