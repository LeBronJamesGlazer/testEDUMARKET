from sqlmodel import SQLModel, Field, Relationship
from typing import Optional, List, TYPE_CHECKING
from datetime import datetime
from .enums import ContentType
from core.datetime_utils import utc_now

if TYPE_CHECKING:
    from .course import Course
    from .assessment import Assessment


class CourseLesson(SQLModel, table=True):
    __tablename__ = "course_lessons"

    id: Optional[int] = Field(default=None, primary_key=True)
    
    course_id: int = Field(foreign_key="courses.id")
    
    title: str
    content_url: Optional[str] = None
    content_text: Optional[str] = None
    content_type: ContentType
    
    position: Optional[int] = None
    
    generated_by_ai: bool = Field(default=False)
    is_active: bool = Field(default=True)
    created_at: Optional[datetime] = Field(default_factory=utc_now)
    
    course: "Course" = Relationship(back_populates="lessons")
    assessments: List["Assessment"] = Relationship(back_populates="lesson")
