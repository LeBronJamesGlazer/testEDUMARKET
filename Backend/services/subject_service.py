from typing import List
from sqlmodel import Session, select

from models import Subject
from schemas import SubjectRead


class SubjectService:
    @staticmethod
    def list_subjects(session: Session) -> List[SubjectRead]:
        subjects = session.exec(select(Subject)).all()
        return [SubjectRead.model_validate(s) for s in subjects]
