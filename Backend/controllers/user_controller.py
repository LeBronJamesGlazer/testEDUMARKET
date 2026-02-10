from fastapi import HTTPException
from sqlmodel import Session, select

from models import User, Enrollment, Course
from schemas import (
    UserRead,
    UserUpdate,
    StudentCourse,
    CourseListItem,
)


class UserController:

    @staticmethod
    def get_user(user_id: int, session: Session) -> UserRead:
        user = session.get(User, user_id)
        if not user:
            raise HTTPException(status_code=404, detail="User not found")

        return UserRead.model_validate(user)

    @staticmethod
    def update_user(
        user_id: int,
        data: UserUpdate,
        session: Session,
    ) -> UserRead:
        user = session.get(User, user_id)
        if not user:
            raise HTTPException(status_code=404, detail="User not found")

        update_data = data.model_dump(exclude_unset=True)
        for field, value in update_data.items():
            setattr(user, field, value)

        session.add(user)
        session.commit()
        session.refresh(user)

        return UserRead.model_validate(user)

    @staticmethod
    def get_user_enrollments(
        user_id: int,
        session: Session,
    ) -> list[StudentCourse]:
        statement = (
            select(Enrollment, Course)
            .join(Course, Course.id == Enrollment.course_id)
            .where(
                Enrollment.student_id == user_id,
                Enrollment.status == "ACTIVE",
            )
        )

        results = session.exec(statement).all()

        response: list[StudentCourse] = []

        for enrollment, course in results:
            response.append(
                StudentCourse(
                    enrollment_id=enrollment.id,
                    status=enrollment.status,
                    enrolled_at=enrollment.enrolled_at,
                    course=CourseListItem.model_validate(course),
                )
            )

        return response

    @staticmethod
    def change_password(
        user_id: int,
        old_password: str,
        new_password: str,
        session: Session,
    ) -> dict:
        from core.security import verify_password, hash_password
        
        user = session.get(User, user_id)
        if not user:
            raise HTTPException(status_code=404, detail="User not found")
        
        # Verify old password
        if not verify_password(old_password, user.password_hash):
            raise HTTPException(
                status_code=400,
                detail="Current password is incorrect"
            )
        
        # Update password
        user.password_hash = hash_password(new_password)
        session.add(user)
        session.commit()
        
        return {"ok": True, "message": "Password changed successfully"}
