from sqlmodel import SQLModel, Field, Relationship
from typing import Optional, TYPE_CHECKING
from datetime import datetime
from core.datetime_utils import utc_now

if TYPE_CHECKING:
    from .provider import Provider


class SchoolTeacher(SQLModel, table=True):
    __tablename__ = "school_teachers"

    id: Optional[int] = Field(default=None, primary_key=True)
    
    provider_id: int = Field(foreign_key="providers.id")
    
    full_name: str
    bio: Optional[str] = None
    position: Optional[str] = None
    experience_years: Optional[int] = None
    
    is_active: bool = Field(default=True)
    created_at: Optional[datetime] = Field(default_factory=utc_now)
    
    provider: "Provider" = Relationship(back_populates="teachers")
