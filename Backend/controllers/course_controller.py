from fastapi import HTTPException
from sqlmodel import Session, select
from typing import Optional

from models import Course, Provider, Subject, User
from schemas import (
    CourseCreate,
    CourseRead,
    CourseUpdate,
    CourseListItem,
)


class CourseController:

    @staticmethod
    def create_course(
        data: CourseCreate,
        session: Session,
    ) -> CourseRead:
        provider = session.get(Provider, data.provider_id)
        if not provider:
            raise HTTPException(status_code=404, detail="Provider not found")

        subject = session.get(Subject, data.subject_id)
        if not subject:
            raise HTTPException(status_code=404, detail="Subject not found")

        course = Course(**data.model_dump())
        session.add(course)
        session.commit()
        session.refresh(course)

        return CourseRead(
            id=course.id,
            title=course.title,
            description=course.description,
            mode=course.mode,
            is_active=course.is_active,
            provider_id=course.provider_id,
            subject=subject,
        )

    @staticmethod
    def list_courses(
        session: Session,
        subject_id: Optional[int] = None,
        provider_id: Optional[int] = None,
    ) -> list[CourseListItem]:
        statement = select(Course).where(Course.is_active == True)

        if subject_id:
            statement = statement.where(Course.subject_id == subject_id)

        if provider_id:
            statement = statement.where(Course.provider_id == provider_id)

        courses = session.exec(statement).all()
        return [CourseListItem.model_validate(c) for c in courses]

    @staticmethod
    def get_course(
        course_id: int,
        session: Session,
    ) -> CourseRead:
        course = session.get(Course, course_id)
        if not course or not course.is_active:
            raise HTTPException(status_code=404, detail="Course not found")

        subject = session.get(Subject, course.subject_id)

        return CourseRead(
            id=course.id,
            title=course.title,
            description=course.description,
            mode=course.mode,
            is_active=course.is_active,
            provider_id=course.provider_id,
            subject=subject,
        )

    @staticmethod
    def update_course(
        course_id: int,
        data: CourseUpdate,
        session: Session,
    ) -> CourseRead:
        course = session.get(Course, course_id)
        if not course:
            raise HTTPException(status_code=404, detail="Course not found")

        update_data = data.model_dump(exclude_unset=True)
        for field, value in update_data.items():
            setattr(course, field, value)

        session.add(course)
        session.commit()
        session.refresh(course)

        subject = session.get(Subject, course.subject_id)

        return CourseRead(
            id=course.id,
            title=course.title,
            description=course.description,
            mode=course.mode,
            is_active=course.is_active,
            provider_id=course.provider_id,
            subject=subject,
        )

    @staticmethod
    def list_provider_courses(
        provider_id: int,
        session: Session,
    ) -> list[CourseListItem]:
        provider = session.get(Provider, provider_id)
        if not provider:
            raise HTTPException(status_code=404, detail="Provider not found")

        courses = session.exec(
            select(Course).where(
                Course.provider_id == provider_id,
                Course.is_active == True,
            )
        ).all()

        return [CourseListItem.model_validate(c) for c in courses]
