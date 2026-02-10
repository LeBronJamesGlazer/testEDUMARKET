from typing import List
from fastapi import APIRouter, Depends, status
from sqlmodel import Session

from dependencies.auth import get_session, get_current_user
from schemas import EnrollmentCreate, EnrollmentRead, EnrollmentWithCourse
from services import EnrollmentService
from models import User

router = APIRouter(tags=["Enrollments"])


@router.post(
    "/enrollments",
    response_model=EnrollmentRead,
    status_code=status.HTTP_201_CREATED,
)
def create_enrollment(
    data: EnrollmentCreate,
    current_user: User = Depends(get_current_user),
    session: Session = Depends(get_session),
):
    return EnrollmentService.create_enrollment(data, current_user, session)


@router.get("/me/enrollments", response_model=List[EnrollmentWithCourse])
def get_my_enrollments(
    current_user: User = Depends(get_current_user),
    session: Session = Depends(get_session),
):
    return EnrollmentService.get_user_enrollments(current_user, session)


@router.delete(
    "/enrollments/{enrollment_id}",
    status_code=status.HTTP_204_NO_CONTENT,
)
def delete_enrollment(
    enrollment_id: int,
    current_user: User = Depends(get_current_user),
    session: Session = Depends(get_session),
):
    EnrollmentService.delete_enrollment(enrollment_id, current_user, session)
    return None
