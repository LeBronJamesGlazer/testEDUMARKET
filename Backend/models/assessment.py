from sqlmodel import SQLModel, Field, Relationship
from typing import Optional, List, TYPE_CHECKING
from datetime import datetime
from .enums import AssessmentType
from core.datetime_utils import utc_now

if TYPE_CHECKING:
    from .course import Course
    from .assessment_result import AssessmentResult
    from .assessment_question import AssessmentQuestion
    from .course_lesson import CourseLesson


class Assessment(SQLModel, table=True):
    __tablename__ = "assessments"

    id: Optional[int] = Field(default=None, primary_key=True)
    
    course_id: int = Field(foreign_key="courses.id")
    lesson_id: Optional[int] = Field(default=None, foreign_key="course_lessons.id")
    
    title: str
    type: AssessmentType
    max_score: int
    
    created_at: Optional[datetime] = Field(default_factory=utc_now)
    
    course: "Course" = Relationship(back_populates="assessments")
    lesson: Optional["CourseLesson"] = Relationship(back_populates="assessments")
    results: List["AssessmentResult"] = Relationship(back_populates="assessment")
    questions: List["AssessmentQuestion"] = Relationship(back_populates="assessment")
