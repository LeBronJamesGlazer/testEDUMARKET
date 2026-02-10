from sqlmodel import SQLModel, Field, Relationship
from typing import Optional, List, TYPE_CHECKING

if TYPE_CHECKING:
    from .course import Course


class Subject(SQLModel, table=True):
    """
    Academic subject model.
    
    Used to categorize courses by topic.
    """
    __tablename__ = "subjects"

    id: Optional[int] = Field(default=None, primary_key=True)
    
    name: str
    category: Optional[str] = None
    
    # Relationships
    courses: List["Course"] = Relationship(back_populates="subject")
