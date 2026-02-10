from fastapi import APIRouter, Depends, status, HTTPException
from sqlmodel import Session

from dependencies.auth import get_session, get_current_user
from models import User
from models.enums import UserRole
from schemas.assessment_question import (
    AssessmentQuestionsResponse,
    AnswersSubmitRequest,
    AssessmentFinalResult,
    AssessmentFinalResult,
    QuestionCreate,
    QuestionCreateSimple,
    QuestionReadProvider
)
from schemas import (
    AssessmentRead,
    AssessmentUpdate,
)

from services.assessment_question_service import AssessmentQuestionService
from services.assessment_service import AssessmentService
from services.provider_service import ProviderService
from models import Course, Assessment

router = APIRouter(prefix="/assessments", tags=["Assessments"])


# ==========================
# ❓ QUESTIONS & ANSWERS (Student)
# ==========================

@router.get(
    "/{assessment_id}/questions",
    response_model=AssessmentQuestionsResponse,
)
def get_assessment_questions(
    assessment_id: int,
    session: Session = Depends(get_session),
    current_user: User = Depends(get_current_user),
):
    return AssessmentQuestionService.get_assessment_questions(assessment_id, session)


@router.post(
    "/{assessment_id}/answers",
    response_model=AssessmentFinalResult,
    status_code=201,
)
def submit_answers(
    assessment_id: int,
    data: AnswersSubmitRequest,
    session: Session = Depends(get_session),
    current_user: User = Depends(get_current_user),
):
    return AssessmentQuestionService.submit_answers(
        assessment_id, data, current_user, session
    )


@router.get(
    "/{assessment_id}/result",
    response_model=AssessmentFinalResult,
)
def get_assessment_result(
    assessment_id: int,
    session: Session = Depends(get_session),
    current_user: User = Depends(get_current_user),
):
    return AssessmentQuestionService.get_assessment_result(
        assessment_id, current_user, session
    )


# ==========================
# 🛠 MANAGEMENT (Provider)
# ==========================

@router.put("/{assessment_id}", response_model=AssessmentRead)
def update_assessment(
    assessment_id: int,
    data: AssessmentUpdate,
    current_user: User = Depends(get_current_user),
    session: Session = Depends(get_session),
):
    """
    Update assessment details.
    """
    # Verify ownership
    assessment = session.get(Assessment, assessment_id)
    if not assessment:
        raise HTTPException(status_code=404, detail="Assessment not found")
        
    course = session.get(Course, assessment.course_id)
    provider_profile = ProviderService.get_provider_by_user(current_user.id, session)
    
    if not provider_profile or course.provider_id != provider_profile.id:
        if current_user.role != UserRole.ADMIN:
             raise HTTPException(
                status_code=status.HTTP_403_FORBIDDEN,
                detail="You do not have permission to update this assessment",
            )
            
    return AssessmentService.update_assessment(assessment_id, data, session)


@router.delete("/{assessment_id}")
def delete_assessment(
    assessment_id: int,
    current_user: User = Depends(get_current_user),
    session: Session = Depends(get_session),
):
    """
    Delete assessment.
    """
    assessment = session.get(Assessment, assessment_id)
    if not assessment:
        raise HTTPException(status_code=404, detail="Assessment not found")
        
    course = session.get(Course, assessment.course_id)
    provider_profile = ProviderService.get_provider_by_user(current_user.id, session)
    
    if not provider_profile or course.provider_id != provider_profile.id:
        if current_user.role != UserRole.ADMIN:
             raise HTTPException(
                status_code=status.HTTP_403_FORBIDDEN,
                detail="You do not have permission to delete this assessment",
            )
            
    return AssessmentService.delete_assessment(assessment_id, session)


@router.post(
    "/{assessment_id}/questions",
    response_model=QuestionReadProvider,
    status_code=status.HTTP_201_CREATED,
)
def add_question(
    assessment_id: int,
    data: QuestionCreateSimple,
    current_user: User = Depends(get_current_user),
    session: Session = Depends(get_session),
):
    """
    Add a question to an assessment.
    """
    # Verify ownership
    assessment = session.get(Assessment, assessment_id)
    if not assessment:
         raise HTTPException(status_code=404, detail="Assessment not found")
         
    course = session.get(Course, assessment.course_id)
    provider_profile = ProviderService.get_provider_by_user(current_user.id, session)
    
    if not provider_profile or course.provider_id != provider_profile.id:
        if current_user.role != UserRole.ADMIN:
             raise HTTPException(
                status_code=status.HTTP_403_FORBIDDEN,
                detail="You do not have permission to add questions to this assessment",
            )
            
    return AssessmentQuestionService.add_question(assessment_id, data, session)
