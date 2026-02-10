from pydantic import BaseModel
from typing import Optional
from models.enums import AssessmentType
from core.datetime_utils import ISODatetime


class AssessmentCreate(BaseModel):
    course_id: int
    lesson_id: Optional[int] = None
    title: str
    type: AssessmentType
    max_score: int


class AssessmentUpdate(BaseModel):
    title: Optional[str] = None
    type: Optional[AssessmentType] = None
    max_score: Optional[int] = None
    lesson_id: Optional[int] = None


class AssessmentRead(BaseModel):
    id: int
    course_id: int
    lesson_id: Optional[int] = None
    title: str
    type: AssessmentType
    max_score: int

    class Config:
        from_attributes = True


class AssessmentShort(BaseModel):
    id: int
    type: AssessmentType
    title: str

    class Config:
        from_attributes = True


class AssessmentResultCreate(BaseModel):
    score: int


class AssessmentResultUpdate(BaseModel):
    score: Optional[int] = None
    passed: Optional[bool] = None


class AssessmentResultRead(BaseModel):
    id: int
    assessment_id: int
    user_id: int
    score: int
    passed: bool
    created_at: ISODatetime

    class Config:
        from_attributes = True