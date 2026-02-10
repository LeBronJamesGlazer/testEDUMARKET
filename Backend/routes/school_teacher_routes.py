from fastapi import APIRouter, Depends
from sqlmodel import Session

from database import db_manager
from schemas import (
    SchoolTeacherCreate,
    SchoolTeacherRead,
    SchoolTeacherUpdate,
    SchoolTeacherListItem,
)
from controllers.school_teacher_controller import SchoolTeacherController


router = APIRouter(
    tags=["School Teachers"],
)


# ==========================
# 🔧 DB SESSION
# ==========================
def get_session():
    with Session(db_manager.engine) as session:
        yield session


# ==========================
# ➕ CREATE SCHOOL TEACHER
# ==========================
@router.post(
    "/providers/{provider_id}/teachers",
    response_model=SchoolTeacherRead,
)
def create_school_teacher(
    provider_id: int,
    data: SchoolTeacherCreate,
    session: Session = Depends(get_session),
):
    return SchoolTeacherController.create_teacher(
        provider_id,
        data,
        session,
    )


# ==========================
# 📋 LIST TEACHERS OF SCHOOL
# ==========================
@router.get(
    "/providers/{provider_id}/teachers",
    response_model=list[SchoolTeacherListItem],
)
def list_school_teachers(
    provider_id: int,
    session: Session = Depends(get_session),
):
    return SchoolTeacherController.list_teachers(provider_id, session)


# ==========================
# 🔍 GET TEACHER BY ID
# ==========================
@router.get(
    "/teachers/{teacher_id}",
    response_model=SchoolTeacherRead,
)
def get_school_teacher(
    teacher_id: int,
    session: Session = Depends(get_session),
):
    return SchoolTeacherController.get_teacher(teacher_id, session)


# ==========================
# ✏️ UPDATE TEACHER
# ==========================
@router.patch(
    "/teachers/{teacher_id}",
    response_model=SchoolTeacherRead,
)
def update_school_teacher(
    teacher_id: int,
    data: SchoolTeacherUpdate,
    session: Session = Depends(get_session),
):
    return SchoolTeacherController.update_teacher(
        teacher_id,
        data,
        session,
    )
