from pydantic import BaseModel, Field
from typing import Optional
from schemas.user import UserShort
from core.datetime_utils import ISODatetime


class ReviewCreate(BaseModel):
    rating: int = Field(..., ge=1, le=5)
    comment: Optional[str] = None


class ReviewUpdate(BaseModel):
    rating: Optional[int] = Field(default=None, ge=1, le=5)
    comment: Optional[str] = None


class ReviewRead(BaseModel):
    id: int
    user_id: int
    course_id: int
    rating: int
    comment: Optional[str] = None
    created_at: ISODatetime

    class Config:
        from_attributes = True


class ReviewWithUser(BaseModel):
    id: int
    user: UserShort
    rating: int
    comment: Optional[str] = None
    created_at: ISODatetime

    class Config:
        from_attributes = True
