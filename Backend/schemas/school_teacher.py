from pydantic import BaseModel
from typing import Optional


class SchoolTeacherCreate(BaseModel):
    provider_id: int
    full_name: str
    bio: Optional[str] = None
    position: Optional[str] = None
    experience_years: Optional[int] = None
    is_active: bool = True


class SchoolTeacherUpdate(BaseModel):
    full_name: Optional[str] = None
    bio: Optional[str] = None
    position: Optional[str] = None
    experience_years: Optional[int] = None
    is_active: Optional[bool] = None


class SchoolTeacherRead(BaseModel):
    id: int
    provider_id: int
    full_name: str
    bio: Optional[str] = None
    position: Optional[str] = None
    experience_years: Optional[int] = None
    is_active: bool

    class Config:
        from_attributes = True


class SchoolTeacherListItem(BaseModel):
    id: int
    full_name: str
    position: Optional[str] = None

    class Config:
        from_attributes = True
