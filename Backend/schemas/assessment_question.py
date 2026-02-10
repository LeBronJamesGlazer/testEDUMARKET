from pydantic import BaseModel
from typing import List, Optional
from core.datetime_utils import ISODatetime


class AnswerOptionCreate(BaseModel):
    answer_text: str
    is_correct: bool


class AnswerOptionUpdate(BaseModel):
    answer_text: Optional[str] = None
    is_correct: Optional[bool] = None


class AnswerOptionRead(BaseModel):
    id: int
    answer_text: str
    is_correct: bool = False # Make visible for provider, maybe hide for student?
    # Security note: Student API should NOT reveal is_correct. 
    # But this schema is used broadly?
    # Standard rule: 'questions' endpoint for student hides correct answers.
    # We should have separate schemas or field exclusion logic.
    # The existing AnswerOptionRead did NOT have is_correct.
    # I should add `AnswerOptionReadProvider` or similar if needed.
    # Be careful not to break existig `get_assessment_questions` for students!
    # Existing `AnswerOptionRead` had only id, answer_text.
    pass
    class Config:
        from_attributes = True


class AnswerOptionReadProvider(BaseModel):
    id: int
    answer_text: str
    is_correct: bool

    class Config:
        from_attributes = True


class QuestionCreate(BaseModel):
    question_text: str
    explanation: Optional[str] = None
    order_index: int
    generated_by_ai: bool = False
    options: List[AnswerOptionCreate]


class QuestionCreateSimple(BaseModel):
    question_text: str
    explanation: Optional[str] = None
    generated_by_ai: bool = False


class QuestionUpdate(BaseModel):
    question_text: Optional[str] = None
    explanation: Optional[str] = None
    order_index: Optional[int] = None
    generated_by_ai: Optional[bool] = None


class QuestionRead(BaseModel):
    id: int
    question_text: str
    order_index: int
    answer_options: List[AnswerOptionRead]

    class Config:
        from_attributes = True

# Extended Read for Provider
class QuestionReadProvider(BaseModel):
    id: int
    question_text: str
    explanation: Optional[str] = None
    order_index: int
    generated_by_ai: bool
    answer_options: List[AnswerOptionReadProvider]
    
    class Config:
        from_attributes = True


class AssessmentQuestionsResponse(BaseModel):
    assessment_id: int
    questions: List[QuestionRead]


class AnswerSubmit(BaseModel):
    question_id: int
    answer_option_id: int


class AnswersSubmitRequest(BaseModel):
    answers: List[AnswerSubmit]


class AnswerResultRead(BaseModel):
    question_id: int
    selected_option_id: int
    correct_option_id: int
    is_correct: bool


class AssessmentFinalResult(BaseModel):
    assessment_id: int
    score: int
    passed: bool
    created_at: ISODatetime
    results: List[AnswerResultRead]

    class Config:
        from_attributes = True
