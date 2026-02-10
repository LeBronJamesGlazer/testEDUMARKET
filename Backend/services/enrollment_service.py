from datetime import datetime
from typing import List
from sqlmodel import Session, select
from sqlalchemy.orm import selectinload
from fastapi import HTTPException, status

from models import Enrollment, Course, Subscription, User, EnrollmentStatus
from schemas import EnrollmentRead, EnrollmentCreate, EnrollmentWithCourse, CourseWithSubject
from core.datetime_utils import utc_now, ensure_utc


class EnrollmentService:
    @staticmethod
    def create_enrollment(
        data: EnrollmentCreate, user: User, session: Session
    ) -> EnrollmentRead:
        course = session.get(Course, data.course_id)
        if not course:
            raise HTTPException(
                status_code=status.HTTP_404_NOT_FOUND,
                detail="Course not found",
            )
        
        subscription = session.exec(
            select(Subscription).where(
                Subscription.user_id == user.id,
                Subscription.is_active == True,
            )
        ).first()
        
        if not subscription:
            raise HTTPException(
                status_code=status.HTTP_403_FORBIDDEN,
                detail="No active subscription",
            )
        
        now = utc_now()
        expires_at = ensure_utc(subscription.expires_at)
        
        if expires_at and expires_at < now:
            raise HTTPException(
                status_code=status.HTTP_403_FORBIDDEN,
                detail="Subscription expired",
            )
        
        existing = session.exec(
            select(Enrollment).where(
                Enrollment.user_id == user.id,
                Enrollment.course_id == data.course_id,
            )
        ).first()
        
        if existing:
            if existing.status == EnrollmentStatus.ACTIVE:
                raise HTTPException(
                    status_code=status.HTTP_409_CONFLICT,
                    detail="Already enrolled",
                )
            existing.status = EnrollmentStatus.ACTIVE
            existing.enrolled_at = now
            session.add(existing)
            session.commit()
            session.refresh(existing)
            return EnrollmentRead.model_validate(existing)
        
        enrollment = Enrollment(
            user_id=user.id,
            course_id=data.course_id,
            status=EnrollmentStatus.ACTIVE,
            enrolled_at=now,
        )
        session.add(enrollment)
        session.commit()
        session.refresh(enrollment)
        
        return EnrollmentRead.model_validate(enrollment)

    @staticmethod
    def get_user_enrollments(
        user: User, session: Session
    ) -> List[EnrollmentWithCourse]:
        query = select(Enrollment).where(Enrollment.user_id == user.id).options(selectinload(Enrollment.course))
        enrollments = session.exec(query).all()
        return [EnrollmentWithCourse.model_validate(e) for e in enrollments]

    @staticmethod
    def get_student_courses(
        user_id: int, session: Session
    ) -> List[CourseWithSubject]:
        """
        Get courses a student is enrolled in.
        Returns List[CourseWithSubject] matching the /me/courses response structure.
        """
        base_query = (
            select(Enrollment)
            .where(
                Enrollment.user_id == user_id,
                Enrollment.status == EnrollmentStatus.ACTIVE
            )
            .options(
                selectinload(Enrollment.course).selectinload(Course.subject)
            )
        )
        enrollments = session.exec(base_query).all()
        
        # Extract courses from enrollments
        courses = []
        for e in enrollments:
            if e.course:
                courses.append(CourseWithSubject.model_validate(e.course))
        
        return courses

    @staticmethod
    def delete_enrollment(
        enrollment_id: int, user: User, session: Session
    ) -> None:
        enrollment = session.get(Enrollment, enrollment_id)
        
        if not enrollment:
            raise HTTPException(
                status_code=status.HTTP_404_NOT_FOUND,
                detail="Enrollment not found",
            )
        
        if enrollment.user_id != user.id:
            raise HTTPException(
                status_code=status.HTTP_403_FORBIDDEN,
                detail="Enrollment belongs to another user",
            )
        
        enrollment.status = EnrollmentStatus.CANCELLED
        session.add(enrollment)
        session.commit()

    @staticmethod
    def is_enrolled(user_id: int, course_id: int, session: Session) -> bool:
        enrollment = session.exec(
            select(Enrollment).where(
                Enrollment.user_id == user_id,
                Enrollment.course_id == course_id,
                Enrollment.status == EnrollmentStatus.ACTIVE,
            )
        ).first()
        return enrollment is not None
