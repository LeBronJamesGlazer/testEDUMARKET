from fastapi import APIRouter, Depends, status
from sqlmodel import Session
from dependencies.auth import get_session, get_current_user
from models import User
from schemas.ai import AILessonGenerateRequest, AIQuizGenerateRequest
from schemas.course_lesson import CourseLessonRead
from schemas.assessment import AssessmentRead
from services.ai_generator_service import AIGeneratorService

router = APIRouter(prefix="/ai", tags=["AI Generator"])

@router.post(
    "/generate/lesson",
    response_model=CourseLessonRead,
    status_code=status.HTTP_201_CREATED
)
def generate_ai_lesson(
    data: AILessonGenerateRequest,
    current_user: User = Depends(get_current_user),
    session: Session = Depends(get_session)
):
    """
    Generate a full lesson (and optional quiz) using Gemini AI.
    """
    return AIGeneratorService.generate_full_lesson(data, current_user, session)


@router.post(
    "/generate/quiz",
    response_model=AssessmentRead,
    status_code=status.HTTP_201_CREATED
)
def generate_ai_quiz(
    data: AIQuizGenerateRequest,
    current_user: User = Depends(get_current_user),
    session: Session = Depends(get_session)
):
    """
    Generate a quiz for an existing lesson using Gemini AI.
    """
    return AIGeneratorService.generate_quiz_for_lesson(data, current_user, session)
