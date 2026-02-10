from typing import List, Dict, Optional
from sqlmodel import Session, select
from sqlalchemy.orm import selectinload
from sqlalchemy import func
from fastapi import HTTPException, status
from sqlalchemy.exc import IntegrityError

from models import (
    Assessment,
    AssessmentQuestion,
    AssessmentAnswerOption,
    AssessmentUserAnswer,
    AssessmentResult,
    Enrollment,
    User,
)
from models.enums import EnrollmentStatus
from schemas.assessment_question import (
    AssessmentQuestionsResponse,
    QuestionRead,
    AnswerOptionRead,
    AnswersSubmitRequest,
    AssessmentFinalResult,
    AnswerResultRead,
    QuestionCreate,
    QuestionCreateSimple,
    QuestionUpdate,
    AnswerOptionCreate,
    AnswerOptionUpdate,
    QuestionReadProvider
)
from core.datetime_utils import utc_now


class AssessmentQuestionService:
    # ... existing methods ...
    @staticmethod
    def get_assessment_questions(
        assessment_id: int, session: Session
    ) -> AssessmentQuestionsResponse:
        assessment = session.get(Assessment, assessment_id)
        if not assessment:
            raise HTTPException(
                status_code=status.HTTP_404_NOT_FOUND,
                detail="Assessment not found",
            )
        
        query = (
            select(AssessmentQuestion)
            .where(AssessmentQuestion.assessment_id == assessment_id)
            .options(selectinload(AssessmentQuestion.answer_options))
            .order_by(AssessmentQuestion.order_index)
        )
        questions = session.exec(query).all()
        
        questions_read = []
        for q in questions:
            options_read = [
                AnswerOptionRead(id=opt.id, answer_text=opt.answer_text)
                for opt in q.answer_options
            ]
            questions_read.append(QuestionRead(
                id=q.id,
                question_text=q.question_text,
                order_index=q.order_index,
                answer_options=options_read,
            ))
        
        return AssessmentQuestionsResponse(
            assessment_id=assessment_id,
            questions=questions_read,
        )

    @staticmethod
    def _get_correct_option_id(question_id: int, session: Session) -> int:
        correct_option = session.exec(
            select(AssessmentAnswerOption.id).where(
                AssessmentAnswerOption.question_id == question_id,
                AssessmentAnswerOption.is_correct == True,
            )
        ).first()
        return correct_option or 0

    @staticmethod
    def submit_answers(
        assessment_id: int,
        data: AnswersSubmitRequest,
        user: User,
        session: Session,
    ) -> AssessmentFinalResult:
        assessment = session.get(Assessment, assessment_id)
        if not assessment:
            raise HTTPException(
                status_code=status.HTTP_404_NOT_FOUND,
                detail="Assessment not found",
            )
        
        # VALIDATION: Check that questions are valid (have options and correct answer)
        # Fetch all questions for this assessment
        questions = session.exec(
            select(AssessmentQuestion)
            .where(AssessmentQuestion.assessment_id == assessment_id)
            .options(selectinload(AssessmentQuestion.answer_options))
        ).all()
        
        for q in questions:
            if not q.answer_options or len(q.answer_options) == 0:
                 raise HTTPException(
                    status_code=status.HTTP_422_UNPROCESSABLE_ENTITY,
                    detail=f"Question {q.id} has no options. Assessment cannot be taken.",
                )
            
            has_correct = any(opt.is_correct for opt in q.answer_options)
            if not has_correct:
                 raise HTTPException(
                    status_code=status.HTTP_422_UNPROCESSABLE_ENTITY,
                    detail=f"Question {q.id} has no correct option. Assessment cannot be taken.",
                )

        existing_result = session.exec(
            select(AssessmentResult).where(
                AssessmentResult.assessment_id == assessment_id,
                AssessmentResult.user_id == user.id,
            )
        ).first()
        
        if existing_result:
            raise HTTPException(
                status_code=status.HTTP_409_CONFLICT,
                detail="Assessment already completed",
            )
        
        answer_results = []
        
        for answer in data.answers:
            question = session.get(AssessmentQuestion, answer.question_id)
            if not question or question.assessment_id != assessment_id:
                raise HTTPException(
                    status_code=status.HTTP_400_BAD_REQUEST,
                    detail=f"Question {answer.question_id} not found in assessment",
                )
            
            option = session.get(AssessmentAnswerOption, answer.answer_option_id)
            if not option or option.question_id != answer.question_id:
                raise HTTPException(
                    status_code=status.HTTP_400_BAD_REQUEST,
                    detail=f"Answer option {answer.answer_option_id} not valid for question {answer.question_id}",
                )
            
            existing_answer = session.exec(
                select(AssessmentUserAnswer).where(
                    AssessmentUserAnswer.user_id == user.id,
                    AssessmentUserAnswer.question_id == answer.question_id,
                )
            ).first()
            
            if existing_answer:
                raise HTTPException(
                    status_code=status.HTTP_409_CONFLICT,
                    detail=f"Already answered question {answer.question_id}",
                )
            
            is_correct = option.is_correct
            
            correct_option_id = option.id if is_correct else 0
            if not is_correct:
                correct_option_id = AssessmentQuestionService._get_correct_option_id(answer.question_id, session)

            user_answer = AssessmentUserAnswer(
                assessment_id=assessment_id,
                question_id=answer.question_id,
                answer_option_id=answer.answer_option_id,
                user_id=user.id,
                is_correct=is_correct,
            )
            session.add(user_answer)
            
            answer_results.append(AnswerResultRead(
                question_id=answer.question_id,
                selected_option_id=answer.answer_option_id,
                correct_option_id=correct_option_id,
                is_correct=is_correct,
            ))
        
        session.flush()
        
        correct_count = session.exec(
            select(func.count(AssessmentUserAnswer.id)).where(
                AssessmentUserAnswer.assessment_id == assessment_id,
                AssessmentUserAnswer.user_id == user.id,
                AssessmentUserAnswer.is_correct == True,
            )
        ).one()
        
        total_questions = len(questions) # Use pre-fetched count
        
        score = int(correct_count)
        passing_threshold = max(1, int(total_questions * 0.6))
        passed = score >= passing_threshold
        
        now = utc_now().replace(microsecond=0)
        assessment_result = AssessmentResult(
            assessment_id=assessment_id,
            user_id=user.id,
            score=score,
            passed=passed,
            created_at=now,
        )
        session.add(assessment_result)
        session.commit()
        
        return AssessmentFinalResult(
            assessment_id=assessment_id,
            score=score,
            passed=passed,
            created_at=now,
            results=answer_results,
        )

    @staticmethod
    def get_assessment_result(
        assessment_id: int, user: User, session: Session
    ) -> AssessmentFinalResult:
        assessment = session.get(Assessment, assessment_id)
        if not assessment:
            raise HTTPException(
                status_code=status.HTTP_404_NOT_FOUND,
                detail="Assessment not found",
            )
        
        # Check enrollment or if user is provider/admin? 
        # Requirement: "Students have read-only access... Enrollment checks remain unchanged"
        # Since this is "get result", usually student. 
        # But provider might want to see results? (This method is coupled to `user_id` so it fetches YOUR result).
        
        enrollment = session.exec(
            select(Enrollment).where(
                Enrollment.user_id == user.id,
                Enrollment.course_id == assessment.course_id,
                Enrollment.status == EnrollmentStatus.ACTIVE,
            )
        ).first()
        
        if not enrollment:
             # Might be admin/provider testing?
             # For now keep existing check as per "Preserve all existing... flows"
            raise HTTPException(
                status_code=status.HTTP_403_FORBIDDEN,
                detail="Not enrolled in the course",
            )
        
        result = session.exec(
            select(AssessmentResult).where(
                AssessmentResult.assessment_id == assessment_id,
                AssessmentResult.user_id == user.id,
            )
        ).first()
        
        if not result:
            raise HTTPException(
                status_code=status.HTTP_404_NOT_FOUND,
                detail="Assessment not taken",
            )
        
        user_answers = session.exec(
            select(AssessmentUserAnswer).where(
                AssessmentUserAnswer.assessment_id == assessment_id,
                AssessmentUserAnswer.user_id == user.id,
            )
        ).all()
        
        # Batch fetch correct options
        question_ids = [ans.question_id for ans in user_answers]
        correct_options = session.exec(
            select(AssessmentAnswerOption.question_id, AssessmentAnswerOption.id)
            .where(
                AssessmentAnswerOption.question_id.in_(question_ids),
                AssessmentAnswerOption.is_correct == True
            )
        ).all()
        correct_map = {qid: oid for qid, oid in correct_options}
        
        results_read = []
        for ans in user_answers:
            correct_option_id = correct_map.get(ans.question_id, 0)
            results_read.append(AnswerResultRead(
                question_id=ans.question_id,
                selected_option_id=ans.answer_option_id,
                correct_option_id=correct_option_id,
                is_correct=ans.is_correct,
            ))
        
        return AssessmentFinalResult(
            assessment_id=assessment_id,
            score=result.score,
            passed=result.passed,
            created_at=result.created_at,
            results=results_read,
        )

    # ==========================
    # ➕ QUESTIONS MGMT (Provider)
    # ==========================

    @staticmethod
    def add_question(
        assessment_id: int, data: QuestionCreateSimple, session: Session
    ) -> QuestionReadProvider:
        assessment = session.get(Assessment, assessment_id)
        if not assessment:
             raise HTTPException(status_code=404, detail="Assessment not found")
             
        # Create question (without options)
        # Auto-assign order_index
        # Get max existing order_index
        # Get max existing order_index
        max_order_row = session.exec(
            select(func.max(AssessmentQuestion.order_index))
            .where(AssessmentQuestion.assessment_id == assessment_id)
        ).first()
        
        current_max = max_order_row if isinstance(max_order_row, int) else (max_order_row[0] if max_order_row else None)
        next_order = (current_max or 0) + 1

        # Create question (without options)
        question = AssessmentQuestion(
            assessment_id=assessment_id,
            question_text=data.question_text,
            explanation=data.explanation,
            order_index=next_order,
            generated_by_ai=data.generated_by_ai,
        )
        session.add(question)
        
        try:
            session.commit()
            session.refresh(question)
        except IntegrityError:
            session.rollback()
            raise HTTPException(
                status_code=status.HTTP_409_CONFLICT,
                detail="Question order conflict. Please retry.",
            )
        
        # Return empty options list
        return QuestionReadProvider(
            id=question.id,
            question_text=question.question_text,
            explanation=question.explanation,
            order_index=question.order_index,
            generated_by_ai=question.generated_by_ai,
            answer_options=[] 
        )

    @staticmethod
    def get_question(
        question_id: int, session: Session
    ) -> QuestionReadProvider:
        question = session.get(AssessmentQuestion, question_id)
        if not question:
            raise HTTPException(status_code=404, detail="Question not found")

        query = select(AssessmentAnswerOption).where(
            AssessmentAnswerOption.question_id == question.id
        ).order_by(AssessmentAnswerOption.id)
        options = session.exec(query).all()

        from schemas.assessment_question import AnswerOptionReadProvider
        options_read = [
            AnswerOptionReadProvider(id=o.id, answer_text=o.answer_text, is_correct=o.is_correct)
            for o in options
        ]

        return QuestionReadProvider(
            id=question.id,
            question_text=question.question_text,
            explanation=question.explanation,
            order_index=question.order_index,
            generated_by_ai=question.generated_by_ai,
            answer_options=options_read
        )

    @staticmethod
    def update_question(
        question_id: int, data: QuestionUpdate, session: Session
    ) -> QuestionReadProvider:
        question = session.get(AssessmentQuestion, question_id)
        if not question:
             raise HTTPException(status_code=404, detail="Question not found")
        
        update_data = data.model_dump(exclude_unset=True)
        for key, value in update_data.items():
            setattr(question, key, value)
            
        session.add(question)
        session.commit()
        session.refresh(question)
        
        # Fetch options
        query = select(AssessmentAnswerOption).where(AssessmentAnswerOption.question_id == question.id)
        options = session.exec(query).all()
        
        from schemas.assessment_question import AnswerOptionReadProvider
        options_read = [
             AnswerOptionReadProvider(id=o.id, answer_text=o.answer_text, is_correct=o.is_correct)
             for o in options
        ]
        
        return QuestionReadProvider(
            id=question.id,
            question_text=question.question_text,
            explanation=question.explanation,
            order_index=question.order_index,
            generated_by_ai=question.generated_by_ai,
            answer_options=options_read
        )

    @staticmethod
    def delete_question(question_id: int, session: Session):
        question = session.get(AssessmentQuestion, question_id)
        if not question:
             raise HTTPException(status_code=404, detail="Question not found")
        # Cascade manually to be safe
        options = session.exec(select(AssessmentAnswerOption).where(AssessmentAnswerOption.question_id == question_id)).all()
        for o in options:
            session.delete(o)
            
        session.delete(question)
        session.commit()
        return {"ok": True}

    @staticmethod
    def add_option(
        question_id: int, data: AnswerOptionCreate, session: Session
    ) -> AnswerOptionRead: # Return provider read? 
        question = session.get(AssessmentQuestion, question_id)
        if not question:
            raise HTTPException(status_code=404, detail="Question not found")
            
        option = AssessmentAnswerOption(
            question_id=question_id,
            answer_text=data.answer_text,
            is_correct=data.is_correct
        )
        session.add(option)
        session.commit()
        session.refresh(option)
        
        return AnswerOptionRead(id=option.id, answer_text=option.answer_text, is_correct=option.is_correct)

    @staticmethod
    def update_option(
        option_id: int, data: AnswerOptionUpdate, session: Session
    ) -> AnswerOptionRead:
        option = session.get(AssessmentAnswerOption, option_id)
        if not option:
            raise HTTPException(status_code=404, detail="Option not found")
            
        update_data = data.model_dump(exclude_unset=True)
        for key, value in update_data.items():
            setattr(option, key, value)
            
        session.add(option)
        session.commit()
        session.refresh(option)
        return AnswerOptionRead(id=option.id, answer_text=option.answer_text, is_correct=option.is_correct)

    @staticmethod
    def delete_option(option_id: int, session: Session):
        option = session.get(AssessmentAnswerOption, option_id)
        if not option:
             raise HTTPException(status_code=404, detail="Option not found")
        session.delete(option)
        session.commit()
        return {"ok": True}
