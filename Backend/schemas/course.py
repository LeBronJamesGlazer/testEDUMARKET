from pydantic import BaseModel
from typing import Optional
from models.enums import CourseMode
from schemas.subject import SubjectRead
from schemas.provider import ProviderShort


class CourseCreate(BaseModel):
    provider_id: int
    subject_id: Optional[int] = None
    title: str
    description: Optional[str] = None
    mode: CourseMode
    is_active: bool = True


class CourseUpdate(BaseModel):
    title: Optional[str] = None
    description: Optional[str] = None
    mode: Optional[CourseMode] = None
    subject_id: Optional[int] = None
    is_active: Optional[bool] = None


class CourseListItem(BaseModel):
    id: int
    title: str
    mode: CourseMode
    is_active: bool

    class Config:
        from_attributes = True


class CourseWithSubject(BaseModel):
    id: int
    title: str
    subject: Optional[SubjectRead] = None
    mode: CourseMode
    is_active: bool

    class Config:
        from_attributes = True


class CourseRead(BaseModel):
    id: int
    title: str
    description: Optional[str] = None
    subject: Optional[SubjectRead] = None
    provider: ProviderShort
    mode: CourseMode
    is_active: bool

    class Config:
        from_attributes = True
