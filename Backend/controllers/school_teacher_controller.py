from fastapi import HTTPException
from sqlmodel import Session, select

from models import Provider, SchoolTeacher
from schemas import (
    SchoolTeacherCreate,
    SchoolTeacherRead,
    SchoolTeacherUpdate,
    SchoolTeacherListItem,
)


class SchoolTeacherController:

    @staticmethod
    def create_teacher(
        provider_id: int,
        data: SchoolTeacherCreate,
        session: Session,
    ) -> SchoolTeacherRead:
        provider = session.get(Provider, provider_id)
        if not provider:
            raise HTTPException(status_code=404, detail="Provider not found")

        teacher = SchoolTeacher(
            provider_id=provider_id,
            **data.model_dump(),
        )

        session.add(teacher)
        session.commit()
        session.refresh(teacher)

        return SchoolTeacherRead.model_validate(teacher)

    @staticmethod
    def list_teachers(
        provider_id: int,
        session: Session,
    ) -> list[SchoolTeacherListItem]:
        provider = session.get(Provider, provider_id)
        if not provider:
            raise HTTPException(status_code=404, detail="Provider not found")

        teachers = session.exec(
            select(SchoolTeacher).where(
                SchoolTeacher.provider_id == provider_id,
                SchoolTeacher.is_active == True,
            )
        ).all()

        return [SchoolTeacherListItem.model_validate(t) for t in teachers]

    @staticmethod
    def get_teacher(
        teacher_id: int,
        session: Session,
    ) -> SchoolTeacherRead:
        teacher = session.get(SchoolTeacher, teacher_id)
        if not teacher or not teacher.is_active:
            raise HTTPException(status_code=404, detail="Teacher not found")

        return SchoolTeacherRead.model_validate(teacher)

    @staticmethod
    def update_teacher(
        teacher_id: int,
        data: SchoolTeacherUpdate,
        session: Session,
    ) -> SchoolTeacherRead:
        teacher = session.get(SchoolTeacher, teacher_id)
        if not teacher:
            raise HTTPException(status_code=404, detail="Teacher not found")

        update_data = data.model_dump(exclude_unset=True)
        for field, value in update_data.items():
            setattr(teacher, field, value)

        session.add(teacher)
        session.commit()
        session.refresh(teacher)

        return SchoolTeacherRead.model_validate(teacher)
