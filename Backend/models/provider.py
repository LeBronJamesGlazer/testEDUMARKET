from sqlmodel import SQLModel, Field, Relationship
from typing import Optional, List, TYPE_CHECKING
from datetime import datetime
from .enums import ProviderType
from core.datetime_utils import utc_now

if TYPE_CHECKING:
    from .user import User
    from .course import Course
    from .school_teacher import SchoolTeacher


class Provider(SQLModel, table=True):
    __tablename__ = "providers"

    id: Optional[int] = Field(default=None, primary_key=True)
    
    user_id: Optional[int] = Field(default=None, foreign_key="users.id")
    
    type: ProviderType
    
    name: str
    bio_short: Optional[str] = None
    
    city: Optional[str] = Field(default=None, index=True)
    latitude: Optional[float] = None
    longitude: Optional[float] = None
    
    rating: float = Field(default=0.0)
    reviews_count: int = Field(default=0)
    
    is_active: bool = Field(default=True)
    created_at: Optional[datetime] = Field(default_factory=utc_now)
    
    user: Optional["User"] = Relationship(back_populates="provider_profiles")
    courses: List["Course"] = Relationship(back_populates="provider")
    teachers: List["SchoolTeacher"] = Relationship(back_populates="provider")
