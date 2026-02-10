from datetime import datetime
from sqlmodel import Session, select
from fastapi import HTTPException, status

from models import Review, Course, User
from schemas import ReviewRead, ReviewCreate
from services.enrollment_service import EnrollmentService
from core.datetime_utils import utc_now


class ReviewService:
    @staticmethod
    def create_review(
        course_id: int, data: ReviewCreate, user: User, session: Session
    ) -> ReviewRead:
        course = session.get(Course, course_id)
        if not course:
            raise HTTPException(
                status_code=status.HTTP_404_NOT_FOUND,
                detail="Course not found",
            )
        
        if not EnrollmentService.is_enrolled(user.id, course_id, session):
            raise HTTPException(
                status_code=status.HTTP_403_FORBIDDEN,
                detail="Not enrolled in course",
            )
        
        existing = session.exec(
            select(Review).where(
                Review.user_id == user.id,
                Review.course_id == course_id,
            )
        ).first()
        
        if existing:
            raise HTTPException(
                status_code=status.HTTP_409_CONFLICT,
                detail="Review already submitted",
            )
        
        review = Review(
            user_id=user.id,
            course_id=course_id,
            rating=data.rating,
            comment=data.comment,
            created_at=utc_now(),
        )
        session.add(review)
        session.commit()
        session.refresh(review)
        
        return ReviewRead.model_validate(review)
