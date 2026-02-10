from fastapi import HTTPException, status
from sqlmodel import Session, select
from datetime import datetime, timezone

from models import Enrollment, Subscription, Course
from schemas import EnrollmentCreate
from schemas.enrollment import EnrollmentResponse


class EnrollmentController:

    @staticmethod
    def enroll_student(
        data: EnrollmentCreate,
        session: Session,
    ) -> EnrollmentResponse:
        """Enroll a student in a course."""
        # 1️⃣ Check subscription
        subscription = session.exec(
            select(Subscription).where(
                Subscription.user_id == data.student_id,
                Subscription.is_active == True,
                Subscription.expires_at > datetime.now(timezone.utc),
            )
        ).first()

        if not subscription:
            raise HTTPException(
                status_code=status.HTTP_403_FORBIDDEN,
                detail="Active subscription required",
            )

        # 2️⃣ Check course exists and is active
        course = session.get(Course, data.course_id)
        if not course or not course.is_active:
            raise HTTPException(
                status_code=status.HTTP_404_NOT_FOUND,
                detail="Course not found",
            )

        # 3️⃣ Check for existing enrollment
        existing = session.exec(
            select(Enrollment).where(
                Enrollment.student_id == data.student_id,
                Enrollment.course_id == data.course_id,
            )
        ).first()

        if existing:
            if existing.status == "DROPPED":
                existing.status = "ACTIVE"
                session.add(existing)
                session.commit()

                return EnrollmentResponse(
                    status="re-enrolled",
                    enrollment_id=existing.id,
                )

            return EnrollmentResponse(
                status="already enrolled",
                enrollment_id=existing.id,
            )

        # 4️⃣ Create new enrollment
        enrollment = Enrollment(
            student_id=data.student_id,
            course_id=data.course_id,
            status="ACTIVE",
        )

        session.add(enrollment)
        session.commit()
        session.refresh(enrollment)

        return EnrollmentResponse(
            status="enrolled",
            enrollment_id=enrollment.id,
        )

    @staticmethod
    def drop_course(
        enrollment_id: int,
        session: Session,
    ) -> EnrollmentResponse:
        """Drop a course enrollment."""
        enrollment = session.get(Enrollment, enrollment_id)
        if not enrollment:
            raise HTTPException(
                status_code=status.HTTP_404_NOT_FOUND,
                detail="Enrollment not found",
            )

        enrollment.status = "DROPPED"
        session.add(enrollment)
        session.commit()

        return EnrollmentResponse(
            status="course dropped",
            enrollment_id=enrollment_id,
        )
