from pydantic import BaseModel
from typing import Optional
from models.enums import EnrollmentStatus
from schemas.course import CourseListItem
from core.datetime_utils import ISODatetime


class EnrollmentCreate(BaseModel):
    course_id: int


class EnrollmentUpdate(BaseModel):
    status: Optional[EnrollmentStatus] = None


class EnrollmentRead(BaseModel):
    id: int
    user_id: int
    course_id: int
    status: EnrollmentStatus
    enrolled_at: Optional[ISODatetime]

    class Config:
        from_attributes = True


class EnrollmentWithCourse(BaseModel):
    id: int
    course: CourseListItem
    status: EnrollmentStatus
    enrolled_at: Optional[ISODatetime]

    class Config:
        from_attributes = True
