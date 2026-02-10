from typing import List
from fastapi import APIRouter, Depends, status, HTTPException
from sqlmodel import Session

from dependencies.auth import get_session, get_current_user
from schemas import ProviderRead, ProviderCreate, CourseWithSubject
from services import ProviderService, CourseService, EnrollmentService
from models import User, UserRole

router = APIRouter(prefix="/me", tags=["Me"])


# ==========================
# ➕ CREATE PROVIDER (Me)
# ==========================
@router.post(
    "/provider",
    response_model=ProviderRead,
    status_code=status.HTTP_201_CREATED,
)
def create_provider_profile(
    data: ProviderCreate,
    current_user: User = Depends(get_current_user),
    session: Session = Depends(get_session),
):
    """
    Register the current user as a Provider (School/Tutor).
    """
    return ProviderService.create_provider(current_user, data, session)


# ==========================
# 📋 GET MY PROVIDER PROFILE
# ==========================
@router.get(
    "/provider",
    response_model=ProviderRead,
)
def get_my_provider_profile(
    current_user: User = Depends(get_current_user),
    session: Session = Depends(get_session),
):
    """
    Get the provider profile associated with the current user.
    """
    provider = ProviderService.get_provider_by_user(current_user.id, session)
    if not provider:
        raise HTTPException(
            status_code=status.HTTP_404_NOT_FOUND,
            detail="User is not a provider",
        )
    return provider


# ==========================
# 📚 GET MY COURSES
# ==========================
@router.get(
    "/courses",
    response_model=List[CourseWithSubject],
)
def get_my_courses(
    current_user: User = Depends(get_current_user),
    session: Session = Depends(get_session),
):
    """
    Get involved courses.
    - If PROVIDER/ADMIN: Returns courses owned by me.
    - If STUDENT: Returns courses I am enrolled in.
    """
    # 1. Check if user is a provider
    # Note: A user can be both student and provider logic-wise in some systems, 
    # but here UserRole suggests mutually exclusive or primary role.
    # However the table `providers` is linked 1:1 to user.
    # Let's check provider existence first.
    
    # Requirement: "If role = PROVIDER -> return owned... If role = STUDENT -> return enrolled"
    # User model has 'role'.

    if current_user.role in [UserRole.PROVIDER, UserRole.ADMIN]:
        provider = ProviderService.get_provider_by_user(current_user.id, session)
        if provider:
             return ProviderService.get_provider_courses(provider.id, session)
        
        # If admin, maybe list all? No, "owned courses".
        if current_user.role == UserRole.ADMIN:
             return [] # Admin specific logic if needed, but safe default
        
        # If role is PROVIDER but no profile created yet (shouldn't happen if logic strictly enforces profile creation converts role)
        # But handle gracefully
        return []

    # Default to STUDENT behavior (or if explicit Student role)
    # Check enrollments
    return EnrollmentService.get_student_courses(current_user.id, session)
