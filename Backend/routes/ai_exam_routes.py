from fastapi import APIRouter, Depends
from models import User, UserRole
from schemas.exam import (
    ExamGenerateRequest,
    ExamGenerateResponse,
)
from controllers.ai_exam_controller import AIExamController
from dependencies.auth import get_current_user


router = APIRouter(
    prefix="/ai/exam",
    tags=["AI Exam"],
)


# ==========================
# 🧠 GENERATE EXAM (AI)
# ==========================
@router.post(
    "/generate",
    response_model=ExamGenerateResponse,
)
def generate_exam(
    data: ExamGenerateRequest,
    user: User = Depends(get_current_user),
):
    # 🔐 ROLE CHECK
    if user.role != UserRole.STUDENT:
        from fastapi import HTTPException
        raise HTTPException(
            status_code=403,
            detail="Only students can generate exams",
        )

    return AIExamController.generate_exam(data)
