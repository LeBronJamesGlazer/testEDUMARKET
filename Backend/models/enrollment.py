from sqlmodel import SQLModel, Field, Relationship
from typing import Optional, TYPE_CHECKING
from datetime import datetime
from .enums import EnrollmentStatus
from core.datetime_utils import utc_now

if TYPE_CHECKING:
    from .user import User
    from .course import Course


class Enrollment(SQLModel, table=True):
    __tablename__ = "enrollments"

    id: Optional[int] = Field(default=None, primary_key=True)
    
    user_id: int = Field(foreign_key="users.id")
    course_id: int = Field(foreign_key="courses.id")
    
    status: EnrollmentStatus = Field(default=EnrollmentStatus.ACTIVE)
    
    enrolled_at: Optional[datetime] = Field(default_factory=utc_now)
    
    user: "User" = Relationship(back_populates="enrollments")
    course: "Course" = Relationship(back_populates="enrollments")
