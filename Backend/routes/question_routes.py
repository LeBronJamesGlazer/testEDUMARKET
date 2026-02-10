from fastapi import APIRouter, Depends, status, HTTPException
from sqlmodel import Session

from dependencies.auth import get_session, get_current_user
from models import User, Course, Assessment, AssessmentQuestion, AssessmentAnswerOption
from models.enums import UserRole
from schemas.assessment_question import (
    QuestionUpdate,
    AnswerOptionCreate,
    AnswerOptionUpdate,
    QuestionReadProvider,
    AnswerOptionRead,
)
from services import AssessmentQuestionService, ProviderService

router = APIRouter(tags=["Question Management"])

# ==========================
# ❓ QUESTIONS (Provider)
# ==========================

@router.get("/questions/{question_id}", response_model=QuestionReadProvider)
def get_question(
    question_id: int,
    current_user: User = Depends(get_current_user),
    session: Session = Depends(get_session),
):
    """
    Get a question with all its answer options (including is_correct).
    Only course owner or admin.
    """
    question = session.get(AssessmentQuestion, question_id)
    if not question:
        raise HTTPException(status_code=404, detail="Question not found")

    assessment = session.get(Assessment, question.assessment_id)
    course = session.get(Course, assessment.course_id)
    provider_profile = ProviderService.get_provider_by_user(current_user.id, session)

    if not provider_profile or course.provider_id != provider_profile.id:
        if current_user.role != UserRole.ADMIN:
            raise HTTPException(
                status_code=status.HTTP_403_FORBIDDEN,
                detail="You do not have permission to view this question",
            )

    return AssessmentQuestionService.get_question(question_id, session)

@router.put("/questions/{question_id}", response_model=QuestionReadProvider)
def update_question(
    question_id: int,
    data: QuestionUpdate,
    current_user: User = Depends(get_current_user),
    session: Session = Depends(get_session),
):
    # Verify ownership
    question = session.get(AssessmentQuestion, question_id)
    if not question:
         raise HTTPException(status_code=404, detail="Question not found")
         
    assessment = session.get(Assessment, question.assessment_id)
    course = session.get(Course, assessment.course_id)
    provider_profile = ProviderService.get_provider_by_user(current_user.id, session)
    
    if not provider_profile or course.provider_id != provider_profile.id:
        if current_user.role != UserRole.ADMIN:
             raise HTTPException(
                status_code=status.HTTP_403_FORBIDDEN,
                detail="You do not have permission to update this question",
            )

    return AssessmentQuestionService.update_question(question_id, data, session)


@router.delete("/questions/{question_id}")
def delete_question(
    question_id: int,
    current_user: User = Depends(get_current_user),
    session: Session = Depends(get_session),
):
    # Verify ownership
    question = session.get(AssessmentQuestion, question_id)
    if not question:
         raise HTTPException(status_code=404, detail="Question not found")
         
    assessment = session.get(Assessment, question.assessment_id)
    course = session.get(Course, assessment.course_id)
    provider_profile = ProviderService.get_provider_by_user(current_user.id, session)
    
    if not provider_profile or course.provider_id != provider_profile.id:
        if current_user.role != UserRole.ADMIN:
             raise HTTPException(
                status_code=status.HTTP_403_FORBIDDEN,
                detail="You do not have permission to delete this question",
            )
            
    return AssessmentQuestionService.delete_question(question_id, session)


@router.post("/questions/{question_id}/options", response_model=AnswerOptionRead)
def add_option(
    question_id: int,
    data: AnswerOptionCreate,
    current_user: User = Depends(get_current_user),
    session: Session = Depends(get_session),
):
    # Verify ownership
    question = session.get(AssessmentQuestion, question_id)
    if not question:
         raise HTTPException(status_code=404, detail="Question not found")
         
    assessment = session.get(Assessment, question.assessment_id)
    course = session.get(Course, assessment.course_id)
    provider_profile = ProviderService.get_provider_by_user(current_user.id, session)
    
    if not provider_profile or course.provider_id != provider_profile.id:
        if current_user.role != UserRole.ADMIN:
             raise HTTPException(
                status_code=status.HTTP_403_FORBIDDEN,
                detail="You do not have permission to modify options for this question",
            )
            
    return AssessmentQuestionService.add_option(question_id, data, session)


# ==========================
# 🔘 OPTIONS (Provider)
# ==========================

@router.put("/options/{option_id}", response_model=AnswerOptionRead)
def update_option(
    option_id: int,
    data: AnswerOptionUpdate,
    current_user: User = Depends(get_current_user),
    session: Session = Depends(get_session),
):
    # Verify ownership
    option = session.get(AssessmentAnswerOption, option_id)
    if not option:
         raise HTTPException(status_code=404, detail="Option not found")
    
    question = session.get(AssessmentQuestion, option.question_id)
    assessment = session.get(Assessment, question.assessment_id)
    course = session.get(Course, assessment.course_id)
    provider_profile = ProviderService.get_provider_by_user(current_user.id, session)
    
    if not provider_profile or course.provider_id != provider_profile.id:
        if current_user.role != UserRole.ADMIN:
             raise HTTPException(
                status_code=status.HTTP_403_FORBIDDEN,
                detail="You do not have permission to update this option",
            )
            
    return AssessmentQuestionService.update_option(option_id, data, session)


@router.delete("/options/{option_id}")
def delete_option(
    option_id: int,
    current_user: User = Depends(get_current_user),
    session: Session = Depends(get_session),
):
    # Verify ownership
    option = session.get(AssessmentAnswerOption, option_id)
    if not option:
         raise HTTPException(status_code=404, detail="Option not found")
    
    question = session.get(AssessmentQuestion, option.question_id)
    assessment = session.get(Assessment, question.assessment_id)
    course = session.get(Course, assessment.course_id)
    provider_profile = ProviderService.get_provider_by_user(current_user.id, session)
    
    if not provider_profile or course.provider_id != provider_profile.id:
        if current_user.role != UserRole.ADMIN:
             raise HTTPException(
                status_code=status.HTTP_403_FORBIDDEN,
                detail="You do not have permission to delete this option",
            )
            
    return AssessmentQuestionService.delete_option(option_id, session)
