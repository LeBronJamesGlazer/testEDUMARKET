from sqlmodel import SQLModel, Field, Relationship
from typing import Optional, List, TYPE_CHECKING
from datetime import datetime, date
from .enums import UserRole
from core.datetime_utils import utc_now

if TYPE_CHECKING:
    from .provider import Provider
    from .enrollment import Enrollment
    from .subscription import Subscription
    from .review import Review
    from .assessment_result import AssessmentResult


class User(SQLModel, table=True):
    __tablename__ = "users"

    id: Optional[int] = Field(default=None, primary_key=True)
    
    email: str = Field(unique=True, index=True)
    password_hash: str
    full_name: str
    
    role: UserRole = Field(default=UserRole.STUDENT)
    
    birth_date: Optional[date] = None
    grade: Optional[str] = None
    
    created_at: Optional[datetime] = Field(default_factory=utc_now)
    
    provider_profiles: List["Provider"] = Relationship(back_populates="user")
    enrollments: List["Enrollment"] = Relationship(back_populates="user")
    subscription: Optional["Subscription"] = Relationship(back_populates="user")
    reviews: List["Review"] = Relationship(back_populates="user")
    assessment_results: List["AssessmentResult"] = Relationship(back_populates="user")
