from sqlmodel import SQLModel, Field, Relationship
from typing import Optional, TYPE_CHECKING
from datetime import time

if TYPE_CHECKING:
    from .course import Course


class CourseSchedule(SQLModel, table=True):
    """
    Course schedule model.
    
    Defines when a course session takes place.
    day_of_week: 1 (Monday) to 7 (Sunday)
    """
    __tablename__ = "course_schedules"

    id: Optional[int] = Field(default=None, primary_key=True)
    
    # Foreign key
    course_id: int = Field(foreign_key="courses.id")
    
    # Schedule
    day_of_week: Optional[int] = Field(default=None, ge=1, le=7)
    time_from: time
    time_to: time
    
    # Relationships
    course: "Course" = Relationship(back_populates="schedules")
