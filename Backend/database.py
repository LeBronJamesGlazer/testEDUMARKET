from typing import Optional
from sqlmodel import SQLModel, create_engine, Session
from pymongo import MongoClient
from pymongo.database import Database
import os
from dotenv import load_dotenv

# Load environment variables from .env file
load_dotenv()

# --- Configuration ---
# Use environment variables for security in production.
# For local development, defaults are provided.

# PostgreSQL Config
POSTGRES_USER = os.getenv("POSTGRES_USER", "postgres")
POSTGRES_PASSWORD = os.getenv("POSTGRES_PASSWORD", "password")
POSTGRES_SERVER = os.getenv("POSTGRES_SERVER", "localhost")
POSTGRES_PORT = os.getenv("POSTGRES_PORT", "5432")
POSTGRES_DB = os.getenv("POSTGRES_DB", "edum_main")

DATABASE_URL = f"postgresql://{POSTGRES_USER}:{POSTGRES_PASSWORD}@{POSTGRES_SERVER}:{POSTGRES_PORT}/{POSTGRES_DB}"

# MongoDB Config
MONGO_URL = os.getenv("MONGO_URL", "mongodb://localhost:27017")
MONGO_DB_NAME = os.getenv("MONGO_DB_NAME", "edum_optional")


class DatabaseManager:
    def __init__(self):
        self.engine = None
        self.mongo_client: Optional[MongoClient] = None
        self.mongo_db: Optional[Database] = None

    def connect(self):
        """Establishes connections to both databases."""
        print("🔌 Connecting to Databases...")
        
        # 1. Connect to PostgreSQL (Main Data)
        try:
            self.engine = create_engine(DATABASE_URL, echo=True)
            # Create tables if they don't exist
            SQLModel.metadata.create_all(self.engine)
            print("✅ PostgreSQL Connected!")
        except Exception as e:
            print(f"❌ PostgreSQL Connection Failed: {e}")

        # 2. Connect to MongoDB (Optional Data)
        try:
            self.mongo_client = MongoClient(MONGO_URL, serverSelectionTimeoutMS=5000)
            # Trigger a simple command to verify connection
            self.mongo_client.server_info()
            self.mongo_db = self.mongo_client[MONGO_DB_NAME]
            print("✅ MongoDB Connected!")
        except Exception as e:
            print(f"⚠️ MongoDB Connection Failed (Optional): {e}")

    def get_postgres_session(self):
        """Dependency for FastAPI to get a SQL session."""
        with Session(self.engine) as session:
            yield session

    def get_mongo_db(self):
        """Returns the MongoDB database object."""
        return self.mongo_db


# Global instance
db_manager = DatabaseManager()
