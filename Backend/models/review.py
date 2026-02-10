from sqlmodel import SQLModel, Field, Relationship
from typing import Optional, TYPE_CHECKING
from datetime import datetime
from core.datetime_utils import utc_now

if TYPE_CHECKING:
    from .user import User
    from .course import Course


class Review(SQLModel, table=True):
    __tablename__ = "reviews"

    id: Optional[int] = Field(default=None, primary_key=True)
    
    user_id: int = Field(foreign_key="users.id")
    course_id: int = Field(foreign_key="courses.id")
    
    rating: int = Field(ge=1, le=5)
    comment: Optional[str] = None
    
    created_at: Optional[datetime] = Field(default_factory=utc_now)
    
    user: "User" = Relationship(back_populates="reviews")
    course: "Course" = Relationship(back_populates="reviews")
