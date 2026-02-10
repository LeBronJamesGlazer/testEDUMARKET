from sqlmodel import SQLModel, Field, Relationship
from typing import Optional, TYPE_CHECKING
from datetime import datetime
from core.datetime_utils import utc_now

if TYPE_CHECKING:
    from .user import User
    from .assessment import Assessment


class AssessmentResult(SQLModel, table=True):
    __tablename__ = "assessment_results"

    id: Optional[int] = Field(default=None, primary_key=True)
    
    assessment_id: int = Field(foreign_key="assessments.id")
    user_id: int = Field(foreign_key="users.id")
    
    score: int
    passed: bool
    
    created_at: Optional[datetime] = Field(default_factory=utc_now)
    
    assessment: "Assessment" = Relationship(back_populates="results")
    user: "User" = Relationship(back_populates="assessment_results")
