from pydantic import BaseModel
from typing import Optional


class SubjectCreate(BaseModel):
    name: str
    category: Optional[str] = None


class SubjectUpdate(BaseModel):
    name: Optional[str] = None
    category: Optional[str] = None


class SubjectRead(BaseModel):
    id: int
    name: str
    category: Optional[str] = None

    class Config:
        from_attributes = True
