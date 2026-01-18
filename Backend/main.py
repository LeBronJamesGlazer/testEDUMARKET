from fastapi import FastAPI, Depends, HTTPException, status
from sqlmodel import Session, select
from contextlib import asynccontextmanager
from typing import Optional
from database import db_manager
from models import (
    User, UserRole, Subject, AssessmentResult, ExamSession, 
    Provider, Course, Enrollment, Subscription, Review, ProviderMetadata,
    UserRead, LoginResponse, UserUpdate # Import new schemas
)
import uvicorn
from datetime import datetime, timedelta
from pydantic import BaseModel

# --- Auth Models ---
class LoginRequest(BaseModel):
    email: str
    password: str

class LoginResponse(BaseModel):
    user: UserRead
    has_assessment: bool

class StudentCourseResponse(BaseModel):
    enrollment_id: int
    course: Course

@asynccontextmanager
async def lifespan(app: FastAPI):
    # Startup: Connect to DBs
    db_manager.connect()
    # Create tables automatically in Postgres
    from sqlmodel import SQLModel
    SQLModel.metadata.create_all(db_manager.engine)
    yield

app = FastAPI(lifespan=lifespan, title="EDUM Marketplace API")

# --- Helper ---
def get_session():
    with Session(db_manager.engine) as session:
        yield session

@app.get("/")
def read_root():
    return {"status": "online", "system": "EDUM Marketplace Backend"}

# ==========================
# 🐘 PostgreSQL Endpoints
# ==========================

@app.post("/setup-subjects/")
def setup_default_subjects(session: Session = Depends(get_session)):
    """Helper to populate the DB with standard subjects and categories."""
    defaults = [
        ("Math", "Science"), ("Physics", "Science"), ("Chemistry", "Science"), 
        ("Biology", "Science"), ("History", "Humanities"), ("Geography", "Humanities"), 
        ("English", "Languages"), ("Computer Science", "Technology"),
        ("Piano", "Arts"), ("Guitar", "Arts")
    ]
    count = 0
    for name, category in defaults:
        existing = session.exec(select(Subject).where(Subject.name == name)).first()
        if not existing:
            session.add(Subject(name=name, category=category))
            count += 1
    session.commit()
    return {"message": f"Added {count} new subjects."}

# --- Users & Subscriptions ---

@app.post("/login/", response_model=LoginResponse)
def login(request: LoginRequest, session: Session = Depends(get_session)):
    print(f"Login attempt for email: '{request.email}'") # Debug
    user = session.exec(select(User).where(User.email == request.email)).first()
    
    if not user:
        print(f"User not found: '{request.email}'")
        raise HTTPException(status_code=401, detail="Invalid email or password")
        
    if user.password_hash != request.password:
        print(f"Password mismatch for user: '{request.email}'")
        raise HTTPException(status_code=401, detail="Invalid email or password")
        
    # Check if user has completed assessment
    assessment = session.exec(select(AssessmentResult).where(AssessmentResult.user_id == user.id)).first()
    has_assessment = (assessment is not None)
    
    print("Login successful")
    # Convert DB User to UserRead manually if needed, or let Pydantic handle it
    # Pydantic v2 usually handles it if field names match.
    return LoginResponse(user=user, has_assessment=has_assessment)

@app.post("/users/", response_model=LoginResponse)
def create_user(user: User, session: Session = Depends(get_session)):
    # Check if user exists
    existing_user = session.exec(select(User).where(User.email == user.email)).first()
    if existing_user:
        raise HTTPException(status_code=400, detail="Email already registered")

    session.add(user)
    session.commit()
    session.refresh(user)
    
    # If student, create default subscription
    if user.role == UserRole.STUDENT:
        sub = Subscription(
            user_id=user.id,
            expires_at=datetime.utcnow() + timedelta(days=30), # 1 month free
            is_active=True
        )
        session.add(sub)
        session.commit()
        
    return LoginResponse(user=user, has_assessment=False)

@app.get("/users/{user_id}", response_model=User)
def get_user(user_id: int, session: Session = Depends(get_session)):
    user = session.get(User, user_id)
    if not user:
        raise HTTPException(status_code=404, detail="User not found")
    return user

@app.patch("/users/{user_id}", response_model=User)
def update_user(user_id: int, user_update: UserUpdate, session: Session = Depends(get_session)):
    db_user = session.get(User, user_id)
    if not db_user:
        raise HTTPException(status_code=404, detail="User not found")
        
    user_data = user_update.model_dump(exclude_unset=True)
    for key, value in user_data.items():
        setattr(db_user, key, value)
        
    session.add(db_user)
    session.commit()
    session.refresh(db_user)
    return db_user

# --- Providers (Tutors/Schools) ---

@app.post("/providers/", response_model=Provider)
def create_provider(provider: Provider, session: Session = Depends(get_session)):
    session.add(provider)
    session.commit()
    session.refresh(provider)
    return provider

@app.get("/providers/", response_model=list[dict])
def list_providers(type: Optional[UserRole] = None, session: Session = Depends(get_session)):
    """Lists providers with their associated user names."""
    statement = select(Provider, User).join(User, Provider.user_id == User.id)
    if type:
        statement = statement.where(Provider.type == type)
    
    results = session.exec(statement).all()
    
    # Flatten the response for the frontend
    output = []
    for provider, user in results:
        p_dict = provider.model_dump()
        p_dict["name"] = user.full_name
        output.append(p_dict)
    return output

@app.get("/providers/{provider_id}")
def get_provider(provider_id: int, session: Session = Depends(get_session)):
    statement = select(Provider, User).join(User, Provider.user_id == User.id).where(Provider.id == provider_id)
    result = session.exec(statement).first()
    if not result:
        raise HTTPException(status_code=404, detail="Provider not found")
    
    provider, user = result
    p_dict = provider.model_dump()
    p_dict["name"] = user.full_name
    return p_dict

# --- Courses ---

@app.post("/courses/", response_model=Course)
def create_course(course: Course, session: Session = Depends(get_session)):
    session.add(course)
    session.commit()
    session.refresh(course)
    return course

@app.get("/courses/", response_model=list[Course])
def list_courses(subject_id: int = None, session: Session = Depends(get_session)):
    """List all active courses, optionally filtered by subject."""
    statement = select(Course).where(Course.is_active == True)
    if subject_id:
        statement = statement.where(Course.subject_id == subject_id)
    results = session.exec(statement).all()
    return results

# --- Enrollment (The Core Feature) ---

@app.post("/enroll/")
def enroll_student(enrollment: Enrollment, session: Session = Depends(get_session)):
    """
    Enrolls a student in a course.
    1. Checks if student has active subscription.
    2. Checks if already enrolled.
    """
    # 1. Check Subscription
    sub = session.exec(select(Subscription).where(Subscription.user_id == enrollment.student_id)).first()
    if not sub or not sub.is_active or sub.expires_at < datetime.utcnow():
        raise HTTPException(status_code=403, detail="Active subscription required to enroll.")
    
    # 2. Check existing enrollment
    existing = session.exec(select(Enrollment).where(
        Enrollment.student_id == enrollment.student_id,
        Enrollment.course_id == enrollment.course_id
    )).first()
    
    if existing:
        if existing.status == "Dropped":
            existing.status = "Active"
            session.add(existing)
            session.commit()
            return {"status": "Re-enrolled", "enrollment_id": existing.id}
        return {"status": "Already enrolled", "enrollment_id": existing.id}
    
    session.add(enrollment)
    session.commit()
    session.refresh(enrollment)
    return {"status": "Enrolled successfully", "enrollment_id": enrollment.id}

@app.post("/drop-course/{enrollment_id}")
def drop_course(enrollment_id: int, session: Session = Depends(get_session)):
    """Allows students to easily drop a course (Core Idea: Easy change)."""
    enrollment = session.get(Enrollment, enrollment_id)
    if not enrollment:
        raise HTTPException(status_code=404, detail="Enrollment not found")
    
    enrollment.status = "Dropped"
    session.add(enrollment)
    session.commit()
    return {"status": "Course dropped"}

@app.get("/users/{user_id}/enrollments", response_model=list[StudentCourseResponse])
def get_student_enrollments(user_id: int, session: Session = Depends(get_session)):
    """Fetches active enrollments for a student."""
    statement = select(Enrollment, Course).join(Course).where(
        Enrollment.student_id == user_id,
        Enrollment.status == "Active"
    )
    results = session.exec(statement).all()
    
    output = []
    for enrollment, course in results:
        output.append(StudentCourseResponse(enrollment_id=enrollment.id, course=course))
    return output


# ==========================
# 🍃 MongoDB Endpoints
# ==========================

@app.post("/providers/metadata/")
def save_provider_metadata(meta: ProviderMetadata):
    if db_manager.mongo_db is None:
        raise HTTPException(status_code=503, detail="MongoDB not connected")
    
    db_manager.mongo_db.provider_metadata.update_one(
        {"provider_id": meta.provider_id}, 
        {"$set": meta.model_dump()}, 
        upsert=True
    )
    return {"status": "Metadata saved"}

@app.get("/providers/{provider_id}/metadata")
def get_provider_metadata(provider_id: int):
    if db_manager.mongo_db is None:
        raise HTTPException(status_code=503, detail="MongoDB not connected")
    
    meta = db_manager.mongo_db.provider_metadata.find_one({"provider_id": provider_id}, {"_id": 0})
    if not meta:
        # Return default structure if no metadata exists
        return {
            "provider_id": provider_id,
            "full_bio": "No detailed biography available.",
            "achievements": [],
            "photos_urls": [],
            "social_links": {},
            "teaching_style_tags": []
        }
    return meta

@app.post("/reviews/")
def submit_review(review: Review):
    if db_manager.mongo_db is None:
        raise HTTPException(status_code=503, detail="MongoDB not connected")
    
    db_manager.mongo_db.reviews.insert_one(review.model_dump())
    return {"status": "Review submitted"}

@app.get("/reviews/{course_id}")
def get_reviews(course_id: int):
    if db_manager.mongo_db is None:
        return []
    
    reviews = list(db_manager.mongo_db.reviews.find({"course_id": course_id}, {"_id": 0}))
    return reviews


if __name__ == "__main__":
    uvicorn.run("main:app", host="0.0.0.0", port=8000, reload=True)
