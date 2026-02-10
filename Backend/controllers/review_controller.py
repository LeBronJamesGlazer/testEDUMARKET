from fastapi import HTTPException
from datetime import datetime

from database import db_manager
from schemas import ReviewCreate, ReviewRead


class ReviewController:
    collection_name = "reviews"

    @staticmethod
    def create_review(
        data: ReviewCreate,
    ) -> ReviewRead:
        if db_manager.mongo_db is None:
            raise HTTPException(
                status_code=503,
                detail="MongoDB not connected",
            )

        payload = {
            **data.model_dump(),
            "timestamp": datetime.utcnow(),
        }

        db_manager.mongo_db[ReviewController.collection_name].insert_one(payload)

        return ReviewRead(**payload)

    @staticmethod
    def get_course_reviews(
        course_id: int,
    ) -> list[ReviewRead]:
        if db_manager.mongo_db is None:
            raise HTTPException(
                status_code=503,
                detail="MongoDB not connected",
            )

        cursor = db_manager.mongo_db[
            ReviewController.collection_name
        ].find(
            {"course_id": course_id},
            {"_id": 0},
        )

        return [ReviewRead(**doc) for doc in cursor]
