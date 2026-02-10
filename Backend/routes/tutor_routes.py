from fastapi import APIRouter, Depends, HTTPException, status
from sqlmodel import Session
from typing import Optional

from dependencies.auth import get_session, get_current_user
from dependencies.roles import require_role
from models import User, UserRole, Tutor
from schemas import (
    TutorCreate,
    TutorRead,
    TutorUpdate,
    TutorListItem,
)
from controllers.tutor_controller import TutorController


router = APIRouter(
    prefix="/tutors",
    tags=["Tutors"],
)


# ==========================
# ➕ CREATE TUTOR
# ==========================
@router.post("/", response_model=TutorRead)
def create_tutor(
    data: TutorCreate,
    session: Session = Depends(get_session),
    current_user: User = Depends(require_role(UserRole.TUTOR, UserRole.ADMIN)),
):
    """
    Create a new tutor profile.
    Requires TUTOR or ADMIN role.
    """
    return TutorController.create_tutor(data, session)


# ==========================
# 📋 LIST TUTORS - PUBLIC
# ==========================
@router.get("/", response_model=list[TutorListItem])
def list_tutors(
    city: Optional[str] = None,
    session: Session = Depends(get_session),
):
    """List all active tutors. Public endpoint for discovery."""
    return TutorController.list_tutors(session=session, city=city)


# ==========================
# 🔍 GET TUTOR BY ID - PUBLIC
# ==========================
@router.get("/{tutor_id}", response_model=TutorRead)
def get_tutor(
    tutor_id: int,
    session: Session = Depends(get_session),
):
    """Get tutor details. Public endpoint."""
    return TutorController.get_tutor(tutor_id, session)


# ==========================
# ✏️ UPDATE TUTOR
# ==========================
@router.patch("/{tutor_id}", response_model=TutorRead)
def update_tutor(
    tutor_id: int,
    data: TutorUpdate,
    session: Session = Depends(get_session),
    current_user: User = Depends(require_role(UserRole.TUTOR, UserRole.ADMIN)),
):
    """
    Update tutor profile.
    Requires ownership or ADMIN role.
    """
    tutor = session.get(Tutor, tutor_id)
    if not tutor:
        raise HTTPException(status_code=404, detail="Tutor not found")
    
    # Verify ownership (unless ADMIN)
    if current_user.role != UserRole.ADMIN and tutor.user_id != current_user.id:
        raise HTTPException(
            status_code=status.HTTP_403_FORBIDDEN,
            detail="You can only update your own tutor profile",
        )
    return TutorController.update_tutor(tutor_id, data, session)
