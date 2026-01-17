from sqlmodel import Session, select
from database import db_manager
from models import User, UserRole, Subject, Provider, Course, CourseMode, Subscription
from datetime import datetime, timedelta
import random

def seed_database():
    print("🌱 Seeding Database...")
    db_manager.connect()
    
    with Session(db_manager.engine) as session:
        # 1. Create Subjects
        subjects = [
            ("Math", "Science"), ("Physics", "Science"), ("Chemistry", "Science"), 
            ("Biology", "Science"), ("History", "Humanities"), ("English", "Languages"), 
            ("Piano", "Arts"), ("Programming", "Technology")
        ]
        
        db_subjects = {}
        for name, cat in subjects:
            existing = session.exec(select(Subject).where(Subject.name == name)).first()
            if not existing:
                sub = Subject(name=name, category=cat)
                session.add(sub)
                session.commit()
                session.refresh(sub)
                db_subjects[name] = sub
                print(f"   Created Subject: {name}")
            else:
                db_subjects[name] = existing

        # 2. Create Tutors/Schools
        providers_data = [
            {
                "email": "math_wiz@edum.com", "name": "Alan Turing", "role": UserRole.TUTOR,
                "bio": "Expert in Algebra and Calculus with 10 years experience.",
                "city": "New York", "rating": 4.9,
                "courses": [("Advanced Calculus", "Math", "online"), ("Linear Algebra", "Math", "offline")]
            },
            {
                "email": "music_school@edum.com", "name": "Harmony Music School", "role": UserRole.SCHOOL,
                "bio": "Premier music education center.",
                "city": "San Francisco", "rating": 4.7,
                "courses": [("Piano Basics", "Piano", "offline"), ("Guitar for Beginners", "Piano", "offline")] # Using Piano category for music
            },
            {
                "email": "code_master@edum.com", "name": "Grace Hopper", "role": UserRole.TUTOR,
                "bio": "Learn Python and Swift from scratch.",
                "city": "Remote", "rating": 5.0,
                "courses": [("Python Zero to Hero", "Programming", "online")]
            }
        ]

        for p_data in providers_data:
            # Check if user exists
            user = session.exec(select(User).where(User.email == p_data["email"])).first()
            if not user:
                user = User(
                    email=p_data["email"], 
                    full_name=p_data["name"], 
                    password_hash="pass123", # Dummy hash
                    role=p_data["role"]
                )
                session.add(user)
                session.commit()
                session.refresh(user)
                
                # Create Provider Profile
                provider = Provider(
                    user_id=user.id,
                    type=p_data["role"],
                    bio_short=p_data["bio"],
                    location_city=p_data["city"],
                    rating=p_data["rating"]
                )
                session.add(provider)
                session.commit()
                session.refresh(provider)
                print(f"   Created Provider: {p_data['name']}")
                
                # Create Courses
                for title, subj_name, mode_str in p_data["courses"]:
                    if subj_name in db_subjects:
                        course = Course(
                            provider_id=provider.id,
                            subject_id=db_subjects[subj_name].id,
                            title=title,
                            description=f"Learn {title} with {p_data['name']}",
                            mode=CourseMode.ONLINE if mode_str == "online" else CourseMode.OFFLINE
                        )
                        session.add(course)
                        print(f"      -> Added Course: {title}")
                session.commit()

        # 3. Create a Dummy Student
        student_email = "student@edum.com"
        student = session.exec(select(User).where(User.email == student_email)).first()
        if not student:
            student = User(
                email=student_email, full_name="Jane Doe", password_hash="0000", role=UserRole.STUDENT
            )
            session.add(student)
            session.commit()
            session.refresh(student)
            
            # Add Subscription
            sub = Subscription(
                user_id=student.id,
                expires_at=datetime.utcnow() + timedelta(days=365),
                is_active=True,
                tier="Premium"
            )
            session.add(sub)
            session.commit()
            print(f"   Created Student: {student_email} (Pass: 0000)")

    print("✅ Database Seeded Successfully!")

if __name__ == "__main__":
    seed_database()
