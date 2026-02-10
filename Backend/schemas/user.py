from pydantic import BaseModel, EmailStr, Field, field_validator
from typing import Optional
from datetime import date
from models.enums import UserRole, EnrollmentStatus
from schemas.course import CourseListItem
from core.datetime_utils import ISODatetime


PASSWORD_MIN_LENGTH = 8
PASSWORD_MAX_LENGTH = 64
BCRYPT_MAX_BYTES = 72


class UserCreate(BaseModel):
    email: EmailStr
    password: str = Field(..., min_length=PASSWORD_MIN_LENGTH, max_length=PASSWORD_MAX_LENGTH)
    full_name: str
    birth_date: Optional[date] = None
    grade: Optional[str] = None

    @field_validator("password")
    @classmethod
    def validate_password_strength(cls, v: str) -> str:
        if not any(c.isupper() for c in v):
            raise ValueError("Password must contain at least one uppercase letter")
        if not any(c.isdigit() for c in v):
            raise ValueError("Password must contain at least one digit")
        byte_length = len(v.encode("utf-8"))
        if byte_length > BCRYPT_MAX_BYTES:
            raise ValueError(f"Password exceeds {BCRYPT_MAX_BYTES}-byte limit")
        return v


class UserUpdate(BaseModel):
    full_name: Optional[str] = None
    birth_date: Optional[date] = None
    grade: Optional[str] = None


class UserRead(BaseModel):
    id: int
    email: str
    full_name: str
    role: UserRole
    birth_date: Optional[date] = None
    grade: Optional[str] = None

    class Config:
        from_attributes = True


class UserShort(BaseModel):
    id: int
    full_name: str

    class Config:
        from_attributes = True


class PasswordChangeRequest(BaseModel):
    old_password: str
    new_password: str = Field(..., min_length=PASSWORD_MIN_LENGTH, max_length=PASSWORD_MAX_LENGTH)

    @field_validator("new_password")
    @classmethod
    def validate_password_strength(cls, v: str) -> str:
        if not any(c.isupper() for c in v):
            raise ValueError("Password must contain at least one uppercase letter")
        if not any(c.isdigit() for c in v):
            raise ValueError("Password must contain at least one digit")
        byte_length = len(v.encode("utf-8"))
        if byte_length > BCRYPT_MAX_BYTES:
            raise ValueError(f"Password exceeds {BCRYPT_MAX_BYTES}-byte limit")
        return v


class StudentCourse(BaseModel):
    enrollment_id: int
    status: EnrollmentStatus
    enrolled_at: Optional[ISODatetime]
    course: CourseListItem

    class Config:
        from_attributes = True
