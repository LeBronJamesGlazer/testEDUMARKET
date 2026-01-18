from typing import Optional, List
from sqlmodel import Field, SQLModel, Relationship
from datetime import datetime
from enum import Enum
from pydantic import BaseModel

# ==========================================
# 🐘 PostgreSQL Models (Core Marketplace Logic)
# ==========================================

class UserRole(str, Enum):
    STUDENT = "student"
    TUTOR = "tutor"
    SCHOOL = "school"

class CourseMode(str, Enum):
    ONLINE = "online"
    OFFLINE = "offline"

# --- Main User Account ---
class User(SQLModel, table=True):
    id: Optional[int] = Field(default=None, primary_key=True)
    email: str = Field(unique=True, index=True)
    password_hash: str
    full_name: str
    age: Optional[int] = None
    grade: Optional[str] = None
    role: UserRole = Field(default=UserRole.STUDENT)
    created_at: datetime = Field(default_factory=datetime.utcnow)
    
    # Relationships
    subscription: Optional["Subscription"] = Relationship(back_populates="user")
    provider_profile: Optional["Provider"] = Relationship(back_populates="user")
    enrollments: List["Enrollment"] = Relationship(back_populates="student")
    assessment_results: List["AssessmentResult"] = Relationship(back_populates="user")

# --- API Schemas (Read/Write) ---
class UserRead(SQLModel):
    id: int
    email: str
    full_name: str
    age: Optional[int]
    grade: Optional[str]
    role: UserRole
    created_at: datetime

class UserUpdate(SQLModel):
    full_name: Optional[str] = None
    age: Optional[int] = None
    grade: Optional[str] = None

class LoginResponse(BaseModel):
    user: UserRead
    has_assessment: bool

# --- Subscription (The "One Subscription" Model) ---
class Subscription(SQLModel, table=True):
    id: Optional[int] = Field(default=None, primary_key=True)
    user_id: int = Field(foreign_key="user.id", unique=True) # One sub per user
    is_active: bool = True
    tier: str = "Standard" # Standard, Premium
    expires_at: datetime
    
    user: User = Relationship(back_populates="subscription")

# --- Provider Profile (Tutor or School) ---
class Provider(SQLModel, table=True):
    id: Optional[int] = Field(default=None, primary_key=True)
    user_id: int = Field(foreign_key="user.id")
    type: UserRole # Tutor or School
    bio_short: str
    location_city: Optional[str] = None # For offline filtering
    latitude: Optional[float] = None
    longitude: Optional[float] = None
    rating: float = 0.0
    
    user: User = Relationship(back_populates="provider_profile")
    courses: List["Course"] = Relationship(back_populates="provider")

# --- Subjects & Courses ---
class Subject(SQLModel, table=True):
    id: Optional[int] = Field(default=None, primary_key=True)
    name: str = Field(unique=True) # Math, Physics
    category: str # Science, Arts, etc.
    
    courses: List["Course"] = Relationship(back_populates="subject")

class Course(SQLModel, table=True):
    """
    A specific offering by a Provider.
    e.g., "Advanced Calculus" by "John Doe Tutors"
    """
    id: Optional[int] = Field(default=None, primary_key=True)
    provider_id: int = Field(foreign_key="provider.id")
    subject_id: int = Field(foreign_key="subject.id")
    title: str
    description: str
    mode: CourseMode = Field(default=CourseMode.ONLINE)
    is_active: bool = True
    
    provider: Provider = Relationship(back_populates="courses")
    subject: Subject = Relationship(back_populates="courses")
    enrollments: List["Enrollment"] = Relationship(back_populates="course")

# --- Enrollment (Connecting Students to Courses) ---
class Enrollment(SQLModel, table=True):
    id: Optional[int] = Field(default=None, primary_key=True)
    student_id: int = Field(foreign_key="user.id")
    course_id: int = Field(foreign_key="course.id")
    status: str = "Active" # Active, Completed, Dropped
    enrolled_at: datetime = Field(default_factory=datetime.utcnow)
    
    student: User = Relationship(back_populates="enrollments")
    course: Course = Relationship(back_populates="enrollments")

# --- Assessment (Existing) ---
class AssessmentResult(SQLModel, table=True):
    id: Optional[int] = Field(default=None, primary_key=True)
    user_id: int = Field(foreign_key="user.id")
    score: int
    total_questions: int
    difficulty_level: str
    taken_at: datetime = Field(default_factory=datetime.utcnow)
    
    user: Optional[User] = Relationship(back_populates="assessment_results")


# ==========================================
# 🍃 MongoDB Models (Rich Content & Feedback)
# ==========================================

class ProviderMetadata(BaseModel):
    """Rich details for a Tutor/School profile."""
    provider_id: int # Links to Postgres Provider.id
    full_bio: str
    achievements: List[str]
    photos_urls: List[str]
    social_links: dict
    teaching_style_tags: List[str]

class Review(BaseModel):
    course_id: int
    student_id: int
    rating: int # 1-5
    comment: str
    timestamp: datetime = Field(default_factory=datetime.utcnow)

class ExamQuestionSnapshot(BaseModel):
    question_text: str
    options: List[str]
    correct_index: int
    selected_index: int
    is_correct: bool

class ExamSession(BaseModel):
    user_id: int
    gemini_prompt_used: str
    questions: List[ExamQuestionSnapshot]
    raw_ai_response: str
    timestamp: datetime = Field(default_factory=datetime.utcnow)
