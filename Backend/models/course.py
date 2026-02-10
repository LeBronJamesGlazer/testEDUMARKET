from sqlmodel import SQLModel, Field, Relationship
from typing import Optional, List, TYPE_CHECKING
from datetime import datetime
from .enums import CourseMode
from core.datetime_utils import utc_now

if TYPE_CHECKING:
    from .provider import Provider
    from .subject import Subject
    from .enrollment import Enrollment
    from .review import Review
    from .course_schedule import CourseSchedule
    from .course_lesson import CourseLesson
    from .assessment import Assessment


class Course(SQLModel, table=True):
    __tablename__ = "courses"

    id: Optional[int] = Field(default=None, primary_key=True)
    
    provider_id: int = Field(foreign_key="providers.id")
    subject_id: Optional[int] = Field(default=None, foreign_key="subjects.id")
    
    title: str
    description: Optional[str] = None
    
    mode: CourseMode
    
    is_active: bool = Field(default=True)
    created_at: Optional[datetime] = Field(default_factory=utc_now)
    
    provider: "Provider" = Relationship(back_populates="courses")
    subject: Optional["Subject"] = Relationship(back_populates="courses")
    enrollments: List["Enrollment"] = Relationship(back_populates="course")
    reviews: List["Review"] = Relationship(back_populates="course")
    schedules: List["CourseSchedule"] = Relationship(back_populates="course")
    lessons: List["CourseLesson"] = Relationship(back_populates="course")
    assessments: List["Assessment"] = Relationship(back_populates="course")
