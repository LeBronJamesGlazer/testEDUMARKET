from datetime import datetime
from fastapi import HTTPException

from database import db_manager
from ai.gemini import GeminiModel
from schemas.exam import (
    ExamGenerateRequest,
    ExamGenerateResponse,
    ExamQuestionSnapshot,
)


class AIExamController:
    collection_name = "exam_sessions"

    def __init__(self):
        self.ai_model = GeminiModel()

    # ==========================
    # 🚀 GENERATE EXAM
    # ==========================
    def generate_exam(
        self,
        user_id: int,
        data: ExamGenerateRequest,
    ) -> ExamGenerateResponse:

        if db_manager.mongo_db is None:
            raise HTTPException(
                status_code=503,
                detail="MongoDB not connected",
            )

        # 1️⃣ Генерация вопросов через AI
        questions_raw = self.ai_model.generate_exam(
            courses=data.courses,
            difficulty=data.difficulty,
            age=data.age,
            grade=data.grade,
        )

        questions = [
            ExamQuestionSnapshot(**q)
            for q in questions_raw
        ]

        # 2️⃣ Сохранение сессии
        payload = {
            "user_id": user_id,
            "gemini_prompt_used": f"{data.courses} | {data.difficulty}",
            "questions": [q.model_dump() for q in questions],
            "raw_ai_response": questions_raw,
            "timestamp": datetime.utcnow(),
        }

        db_manager.mongo_db[self.collection_name].insert_one(payload)

        # 3️⃣ Ответ клиенту
        return ExamGenerateResponse(
            questions=questions
        )
