from fastapi import APIRouter

from schemas import ReviewCreate, ReviewRead
from controllers.review_controller import ReviewController


router = APIRouter(
    tags=["Reviews"],
)


# ==========================
# ➕ CREATE REVIEW
# ==========================
@router.post(
    "/reviews",
    response_model=ReviewRead,
)
def create_review(
    data: ReviewCreate,
):
    return ReviewController.create_review(data)


# ==========================
# 📋 LIST REVIEWS OF COURSE
# ==========================
@router.get(
    "/courses/{course_id}/reviews",
    response_model=list[ReviewRead],
)
def get_course_reviews(
    course_id: int,
):
    return ReviewController.get_course_reviews(course_id)
