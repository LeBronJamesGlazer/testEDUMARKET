from typing import Optional, List
from fastapi import APIRouter, Depends, Query, status, HTTPException
from sqlmodel import Session

from dependencies.auth import get_session, get_current_user
from schemas import (
    ProviderRead, ProviderListItem, CourseWithSubject, ProviderCreate, ProviderUpdate,
    CourseCreate
)
from services import ProviderService, CourseService
from models import User
from models.enums import UserRole

router = APIRouter(prefix="/providers", tags=["Providers"])


# ==========================
# 📋 LIST PROVIDERS (Public)
# ==========================
@router.get("", response_model=List[ProviderListItem])
def list_providers(
    type: Optional[str] = Query(None),
    city: Optional[str] = Query(None),
    subject_id: Optional[int] = Query(None),
    session: Session = Depends(get_session),
):
    return ProviderService.list_providers(session, type, city, subject_id)


# ==========================
# 🔍 GET PROVIDER BY ID
# ==========================
@router.get("/{provider_id}", response_model=ProviderRead)
def get_provider(provider_id: int, session: Session = Depends(get_session)):
    return ProviderService.get_provider(provider_id, session)


# ==========================
# ✏️ UPDATE PROVIDER
# ==========================
@router.put(
    "/{provider_id}",
    response_model=ProviderRead,
)
def update_provider(
    provider_id: int,
    data: ProviderUpdate,
    current_user: User = Depends(get_current_user),
    session: Session = Depends(get_session),
):
    """
    Update a provider profile.
    Only the owner (or potentially admin) can update.
    """
    # Verify ownership
    provider = ProviderService.get_provider_by_user(current_user.id, session)
    if not provider or provider.id != provider_id:
        if current_user.role != UserRole.ADMIN and (not provider or provider.id != provider_id):
             raise HTTPException(
                status_code=status.HTTP_403_FORBIDDEN,
                detail="You do not have permission to update this provider",
            )
            
    return ProviderService.update_provider(provider_id, data, session)


# ==========================
# ➕ CREATE COURSE (Provider)
# ==========================
@router.post(
    "/{provider_id}/courses",
    response_model=CourseWithSubject,
    status_code=status.HTTP_201_CREATED,
)
def create_course(
    provider_id: int,
    data: CourseCreate,
    current_user: User = Depends(get_current_user),
    session: Session = Depends(get_session),
):
    """
    Create a new course for the provider.
    """
    # Verify ownership
    provider = ProviderService.get_provider_by_user(current_user.id, session)
    if not provider or provider.id != provider_id:
         if current_user.role != UserRole.ADMIN: # Allow admin override
            raise HTTPException(
                status_code=status.HTTP_403_FORBIDDEN,
                detail="You do not have permission to create courses for this provider",
            )
    
    # Enforce provider_id match
    data.provider_id = provider_id
            
    return CourseService.create_course(provider_id, data, session)


# ==========================
# 📚 GET PROVIDER COURSES
# ==========================
@router.get("/{provider_id}/courses", response_model=List[CourseWithSubject])
def get_provider_courses(provider_id: int, session: Session = Depends(get_session)):
    return ProviderService.get_provider_courses(provider_id, session)
