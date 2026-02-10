from fastapi import APIRouter, Depends, HTTPException, status
from sqlmodel import Session

from dependencies.auth import get_session, get_current_user
from models import User, UserRole
from schemas import (
    UserRead,
    UserUpdate,
    StudentCourse,
    PasswordChangeRequest,
)
from controllers.user_controller import UserController


router = APIRouter(
    prefix="/users",
    tags=["Users"],
)


# ==========================
# 👤 GET USER BY ID
# ==========================
@router.get("/{user_id}", response_model=UserRead)
def get_user(
    user_id: int,
    session: Session = Depends(get_session),
    current_user: User = Depends(get_current_user),
):
    """
    Get user profile by ID.
    Users can only view their own profile unless they are ADMIN.
    """
    if current_user.id != user_id and current_user.role != UserRole.ADMIN:
        raise HTTPException(
            status_code=status.HTTP_403_FORBIDDEN,
            detail="Not authorized to view this profile",
        )
    return UserController.get_user(user_id, session)


# ==========================
# ✏️ UPDATE USER
# ==========================
@router.patch("/{user_id}", response_model=UserRead)
def update_user(
    user_id: int,
    data: UserUpdate,
    session: Session = Depends(get_session),
    current_user: User = Depends(get_current_user),
):
    """
    Update user profile.
    Users can only update their own profile unless they are ADMIN.
    """
    if current_user.id != user_id and current_user.role != UserRole.ADMIN:
        raise HTTPException(
            status_code=status.HTTP_403_FORBIDDEN,
            detail="Not authorized to update this profile",
        )
    return UserController.update_user(user_id, data, session)


# ==========================
# 🎓 USER ENROLLMENTS
# ==========================
@router.get("/{user_id}/enrollments", response_model=list[StudentCourse])
def get_user_enrollments(
    user_id: int,
    session: Session = Depends(get_session),
    current_user: User = Depends(get_current_user),
):
    """
    Get user's course enrollments.
    Users can only view their own enrollments unless they are ADMIN.
    """
    if current_user.id != user_id and current_user.role != UserRole.ADMIN:
        raise HTTPException(
            status_code=status.HTTP_403_FORBIDDEN,
            detail="Not authorized to view these enrollments",
        )
    return UserController.get_user_enrollments(user_id, session)


# ==========================
# 🔐 CHANGE PASSWORD
# ==========================
@router.post("/{user_id}/change-password")
def change_password(
    user_id: int,
    data: PasswordChangeRequest,
    session: Session = Depends(get_session),
    current_user: User = Depends(get_current_user),
):
    """
    Change user password.
    Users can ONLY change their own password.
    Admins CANNOT change other users' passwords via this endpoint.
    """
    # Strict: user can only change their OWN password
    if current_user.id != user_id:
        raise HTTPException(
            status_code=status.HTTP_403_FORBIDDEN,
            detail="You can only change your own password",
        )
    return UserController.change_password(user_id, data.old_password, data.new_password, session)
