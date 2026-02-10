from fastapi import APIRouter, Depends

from schemas import ExamSessionCreate, ExamSessionRead
from controllers.exam_session_controller import ExamSessionController
from dependencies.auth import get_current_user
from models import User


router = APIRouter(
    prefix="/exam-sessions",
    tags=["Exam Sessions"],
)


# ==========================
# ➕ CREATE EXAM SESSION
# ==========================
@router.post(
    "",
    response_model=ExamSessionRead,
)
def create_exam_session(
    data: ExamSessionCreate,
    user: User = Depends(get_current_user),
):
    return ExamSessionController.create_exam_session(data, user)


# ==========================
# 📋 MY EXAM HISTORY
# ==========================
@router.get(
    "/me",
    response_model=list[ExamSessionRead],
)
def get_my_exam_sessions(
    user: User = Depends(get_current_user),
):
    return ExamSessionController.get_my_exam_sessions(user)
