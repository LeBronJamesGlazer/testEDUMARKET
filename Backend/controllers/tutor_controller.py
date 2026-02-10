from fastapi import HTTPException
from sqlmodel import Session, select
from typing import Optional

from models import Tutor
from schemas import (
    TutorCreate,
    TutorRead,
    TutorUpdate,
    TutorListItem,
)


class TutorController:

    @staticmethod
    def create_tutor(
        data: TutorCreate,
        session: Session,
    ) -> TutorRead:
        tutor = Tutor(**data.model_dump())
        session.add(tutor)
        session.commit()
        session.refresh(tutor)

        return TutorRead.model_validate(tutor)

    @staticmethod
    def list_tutors(
        session: Session,
        city: Optional[str] = None,
    ) -> list[TutorListItem]:
        statement = select(Tutor).where(Tutor.is_active == True)

        if city:
            statement = statement.where(Tutor.city == city)

        tutors = session.exec(statement).all()
        return [TutorListItem.model_validate(t) for t in tutors]

    @staticmethod
    def get_tutor(
        tutor_id: int,
        session: Session,
    ) -> TutorRead:
        tutor = session.get(Tutor, tutor_id)
        if not tutor or not tutor.is_active:
            raise HTTPException(status_code=404, detail="Tutor not found")

        return TutorRead.model_validate(tutor)

    @staticmethod
    def update_tutor(
        tutor_id: int,
        data: TutorUpdate,
        session: Session,
    ) -> TutorRead:
        tutor = session.get(Tutor, tutor_id)
        if not tutor:
            raise HTTPException(status_code=404, detail="Tutor not found")

        update_data = data.model_dump(exclude_unset=True)
        for field, value in update_data.items():
            setattr(tutor, field, value)

        session.add(tutor)
        session.commit()
        session.refresh(tutor)

        return TutorRead.model_validate(tutor)
