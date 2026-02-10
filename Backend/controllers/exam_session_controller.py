from fastapi import HTTPException
from datetime import datetime

from database import db_manager
from schemas import ExamSessionCreate, ExamSessionRead
from models import User


class ExamSessionController:
    COLLECTION = "exam_sessions"

    @staticmethod
    def create_exam_session(
        data: ExamSessionCreate,
        user: User,
    ) -> ExamSessionRead:
        if db_manager.mongo_db is None:
            raise HTTPException(
                status_code=503,
                detail="MongoDB not connected",
            )

        payload = {
            **data.model_dump(),
            "user_id": user.id,              # 🔐 из JWT
            "timestamp": datetime.utcnow(),
        }

        db_manager.mongo_db[ExamSessionController.COLLECTION].insert_one(payload)

        return ExamSessionRead(**payload)

    @staticmethod
    def get_my_exam_sessions(
        user: User,
    ) -> list[ExamSessionRead]:
        if db_manager.mongo_db is None:
            raise HTTPException(
                status_code=503,
                detail="MongoDB not connected",
            )

        cursor = (
            db_manager.mongo_db[ExamSessionController.COLLECTION]
            .find(
                {"user_id": user.id},
                {"_id": 0},
            )
            .sort("timestamp", -1)
        )

        return [ExamSessionRead(**doc) for doc in cursor]
