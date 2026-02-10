from sqlmodel import SQLModel, Field, Relationship
from typing import Optional, TYPE_CHECKING

if TYPE_CHECKING:
    from .assessment_question import AssessmentQuestion


class AssessmentAnswerOption(SQLModel, table=True):
    __tablename__ = "assessment_answer_options"

    id: Optional[int] = Field(default=None, primary_key=True)
    
    question_id: int = Field(foreign_key="assessment_questions.id")
    
    answer_text: str
    is_correct: bool
    
    question: "AssessmentQuestion" = Relationship(back_populates="answer_options")
