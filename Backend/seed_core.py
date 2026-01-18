from sqlmodel import Session, select
from database import db_manager
from models import Subject

def seed_core():
    print("🌱 Seeding Core Data (Subjects)...")
    db_manager.connect()
    
    with Session(db_manager.engine) as session:
        subjects = [
            ("Math", "Science"), ("Physics", "Science"), ("Chemistry", "Science"), 
            ("Biology", "Science"), ("History", "Humanities"), ("Geography", "Humanities"), 
            ("English", "Languages"), ("Computer Science", "Technology"),
            ("Piano", "Arts"), ("Guitar", "Arts"), ("Robotics", "Technology")
        ]
        
        count = 0
        for name, cat in subjects:
            existing = session.exec(select(Subject).where(Subject.name == name)).first()
            if not existing:
                sub = Subject(name=name, category=cat)
                session.add(sub)
                count += 1
        
        session.commit()
        print(f"✅ Added {count} core subjects.")

if __name__ == "__main__":
    seed_core()
