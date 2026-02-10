from sqlmodel import SQLModel, Field, Relationship
from typing import Optional, TYPE_CHECKING

if TYPE_CHECKING:
    from .assessment import Assessment
    from .assessment_question import AssessmentQuestion
    from .assessment_answer_option import AssessmentAnswerOption
    from .user import User


class AssessmentUserAnswer(SQLModel, table=True):
    __tablename__ = "assessment_user_answers"

    id: Optional[int] = Field(default=None, primary_key=True)
    
    assessment_id: int = Field(foreign_key="assessments.id")
    question_id: int = Field(foreign_key="assessment_questions.id")
    answer_option_id: int = Field(foreign_key="assessment_answer_options.id")
    user_id: int = Field(foreign_key="users.id")
    
    is_correct: bool
    
    assessment: "Assessment" = Relationship()
    question: "AssessmentQuestion" = Relationship(back_populates="user_answers")
    user: "User" = Relationship()
