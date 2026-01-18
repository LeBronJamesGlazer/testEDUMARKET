from sqlmodel import SQLModel
from database import db_manager
from models import * # Import all models to ensure they are registered

def reset_database():
    print("🧨 Resetting Database...")
    db_manager.connect()
    
    print("   Dropping all tables...")
    SQLModel.metadata.drop_all(db_manager.engine)
    
    print("   Creating all tables...")
    SQLModel.metadata.create_all(db_manager.engine)
    
    print("✅ Database Reset Complete.")

if __name__ == "__main__":
    reset_database()
