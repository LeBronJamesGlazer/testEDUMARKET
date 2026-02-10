from pydantic import BaseModel, Field
from typing import Optional, List
from models.enums import ContentType, AssessmentType

class AIQuizConfig(BaseModel):
    questions_count: int = Field(default=5, ge=1, le=20)
    type: AssessmentType = Field(default=AssessmentType.QUIZ)

class AILessonGenerateRequest(BaseModel):
    course_id: int
    type: ContentType = Field(description="Content type: ARTICLE or VIDEO")
    topic: str = Field(min_length=5, max_length=200, description="The specific topic to generate content for")
    include_quiz: bool = Field(default=False)
    quiz_config: Optional[AIQuizConfig] = None

class AIQuizGenerateRequest(BaseModel):
    lesson_id: int
    quiz_config: AIQuizConfig
    topic_context: Optional[str] = Field(None, description="Optional extra context if lesson content is sparse")
