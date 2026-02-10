from sqlmodel import SQLModel, Field, Relationship
from typing import Optional, List, TYPE_CHECKING

if TYPE_CHECKING:
    from .assessment import Assessment
    from .assessment_answer_option import AssessmentAnswerOption
    from .assessment_user_answer import AssessmentUserAnswer


class AssessmentQuestion(SQLModel, table=True):
    __tablename__ = "assessment_questions"

    id: Optional[int] = Field(default=None, primary_key=True)
    
    assessment_id: int = Field(foreign_key="assessments.id")
    
    question_text: str
    explanation: Optional[str] = None
    
    order_index: int
    generated_by_ai: bool = Field(default=False)
    
    assessment: "Assessment" = Relationship(back_populates="questions")
    answer_options: List["AssessmentAnswerOption"] = Relationship(back_populates="question")
    user_answers: List["AssessmentUserAnswer"] = Relationship(back_populates="question")
