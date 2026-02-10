from pydantic import BaseModel
from typing import Optional
from models.enums import ContentType
from schemas.assessment import AssessmentRead


class CourseLessonCreate(BaseModel):
    title: str
    content_type: ContentType
    content_url: Optional[str] = None
    content_text: Optional[str] = None
    position: Optional[int] = None
    generated_by_ai: bool = False


class CourseLessonUpdate(BaseModel):
    title: Optional[str] = None
    content_type: Optional[ContentType] = None
    content_url: Optional[str] = None
    content_text: Optional[str] = None
    position: Optional[int] = None
    is_active: Optional[bool] = None


class CourseLessonRead(BaseModel):
    id: int
    title: str
    content_type: ContentType
    content_url: Optional[str] = None
    content_text: Optional[str] = None
    position: Optional[int] = None
    generated_by_ai: bool
    is_active: bool
    assessment: Optional[AssessmentRead] = None

    class Config:
        from_attributes = True
