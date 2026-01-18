import requests
import json
from sqlmodel import Session, select
from database import db_manager
from models import User, UserRole, Subject, Provider, Course, CourseMode, ProviderMetadata, Subscription, AssessmentResult
from datetime import datetime, timedelta
import random

# 2GIS Configuration
API_KEY = "9ba7caf2-c98a-47f4-bddb-884e37d4fb34"
BASE_URL = "https://catalog.api.2gis.com/3.0/items"

# Astana Coordinates
ASTANA_POINT = "71.4304,51.1282" 

def fetch_and_seed_2gis():
    print("🌍 Fetching real data from 2GIS (Astana) in Russian...")
    db_manager.connect()
    
    # Queries to diversify results
    queries = [
        ("образовательный центр", "General Education"), 
        ("школа программирования", "Computer Science"),
        ("курсы английского", "English"),
        ("подготовка к ент", "Math")
    ]
    
    with Session(db_manager.engine) as session:
        # 0. Ensure Core Subjects Exist (Safety check)
        subjects_map = {}
        for name in ["Math", "Physics", "English", "Computer Science", "General Education"]:
            subj = session.exec(select(Subject).where(Subject.name == name)).first()
            if not subj:
                subj = Subject(name=name, category="General")
                session.add(subj)
                session.commit()
                session.refresh(subj)
            subjects_map[name] = subj

        # 1. Fetch from 2GIS
        for query, default_subj_name in queries:
            print(f"   🔎 Searching for: {query}...")
            params = {
                "q": query,
                "point": ASTANA_POINT,
                "radius": 15000, # 15km
                "key": API_KEY,
                "fields": "items.reviews,items.point,items.contact_groups,items.name_ex",
                "page_size": 5 # Fetch 5 of each type -> ~20 total
            }
            
            try:
                response = requests.get(BASE_URL, params=params)
                response.raise_for_status()
                data = response.json()
                items = data.get("result", {}).get("items", [])
                
                for item in items:
                    name = item.get("name", "Unknown Center")
                    address = item.get("address_name", "Astana")
                    
                    # Rating Logic
                    real_rating = item.get("reviews", {}).get("general_rating")
                    if real_rating:
                        rating = float(real_rating)
                    else:
                        rating = round(random.uniform(4.0, 5.0), 1)
                    
                    point = item.get("point", {})
                    lat = point.get("lat")
                    lon = point.get("lon")
                    
                    fake_email = f"info_{item.get('id')}@edum.kz"
                    
                    if session.exec(select(User).where(User.email == fake_email)).first():
                        continue

                    user = User(
                        email=fake_email,
                        full_name=name,
                        password_hash="pass123",
                        role=UserRole.SCHOOL
                    )
                    session.add(user)
                    session.commit()
                    session.refresh(user)
                    
                    provider = Provider(
                        user_id=user.id,
                        type=UserRole.SCHOOL,
                        bio_short=f"Educational center in Astana. {address}.",
                        location_city="Astana",
                        latitude=lat,
                        longitude=lon,
                        rating=rating
                    )
                    session.add(provider)
                    session.commit()
                    session.refresh(provider)
                    
                    print(f"      ✅ Added: {name} (⭐ {rating})")
                    
                    # Metadata
                    if db_manager.mongo_db is not None:
                        meta = ProviderMetadata(
                            provider_id=provider.id,
                            full_bio=f"Top rated center for {query}. \nAddress: {address}",
                            achievements=["Certified"],
                            photos_urls=[],
                            social_links={},
                            teaching_style_tags=["Offline", "Group Classes", "Intensive"]
                        )
                        db_manager.mongo_db.provider_metadata.insert_one(meta.model_dump())
                    
                    subj = subjects_map.get(default_subj_name)
                    if subj:
                        course = Course(
                            provider_id=provider.id,
                            subject_id=subj.id,
                            title=f"{default_subj_name} Mastery",
                            description=f"Learn {default_subj_name} at {name}",
                            mode=CourseMode.OFFLINE,
                            is_active=True
                        )
                        session.add(course)
                        session.commit()
                        
            except Exception as e:
                print(f"      ❌ API Error: {e}")

        # 2. Create Default Student
        student_email = "student@edum.com"
        if not session.exec(select(User).where(User.email == student_email)).first():
            student = User(
                email=student_email, 
                full_name="Jane Doe", 
                password_hash="0000", 
                role=UserRole.STUDENT
            )
            session.add(student)
            session.commit()
            session.refresh(student)
            
            sub = Subscription(
                user_id=student.id,
                expires_at=datetime.utcnow() + timedelta(days=365),
                is_active=True,
                tier="Premium"
            )
            session.add(sub)
            
            # Create Dummy Assessment Result so they skip the test on login
            assessment = AssessmentResult(
                user_id=student.id,
                score=3,
                total_questions=3,
                difficulty_level="Beginner",
                taken_at=datetime.utcnow()
            )
            session.add(assessment)
            
            session.commit()
            print(f"   👤 Created Student: {student_email} / 0000 (Test Passed)")
        else:
            print(f"   👤 Student {student_email} already exists.")

    print("🚀 Real Data Seeding Complete!")

if __name__ == "__main__":
    fetch_and_seed_2gis()