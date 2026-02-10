
from fastapi import APIRouter, Depends, status, HTTPException
from sqlmodel import Session

from dependencies.auth import get_session, get_current_user
from schemas import (
    CourseLessonRead,
    CourseLessonUpdate,
)
from services import CourseService, ProviderService
from models import User
from models.enums import UserRole

router = APIRouter(prefix="/lessons", tags=["Lessons"])


@router.put("/{lesson_id}", response_model=CourseLessonRead)
def update_lesson(
    lesson_id: int,
    data: CourseLessonUpdate,
    current_user: User = Depends(get_current_user),
    session: Session = Depends(get_session),
):
    """
    Update a lesson.
    Only provider owner can update.
    """
    # Verify ownership
    # Need to fetch lesson -> course -> provider
    # CourseService.update_lesson doesn't check checks ownership, let's check here.
    
    # We can fetch lesson to check ownership first
    # This might be N+1 if service also fetches, but security first.
    # CourseService has get_lesson? No, only update_lesson fetches it.
    # We can rely on service if we trust it, or fetch here.
    # Let's fetch here or replicate logic. 
    # Better: Fetch lesson, check owner, then call update.
    
    # We don't have get_lesson in service exposed as public method for ID only yet
    # (only via get_course_lessons).
    # But update_lesson fetches it.
    
    # Let's add a helper or do it manually.
    from models import Course, CourseLesson
    lesson = session.get(CourseLesson, lesson_id)
    if not lesson:
         raise HTTPException(status_code=404, detail="Lesson not found")
         
    course = session.get(Course, lesson.course_id)
    provider = session.get(User, current_user.id) # Wait, user is linked to provider
    
    # Need to check if current_user owns the provider that owns the course
    provider_profile = ProviderService.get_provider_by_user(current_user.id, session)
    
    if not provider_profile or course.provider_id != provider_profile.id:
        if current_user.role != UserRole.ADMIN:
             raise HTTPException(
                status_code=status.HTTP_403_FORBIDDEN,
                detail="You do not have permission to update this lesson",
            )
            
    return CourseService.update_lesson(lesson_id, data, session)


@router.delete("/{lesson_id}")
def delete_lesson(
    lesson_id: int,
    current_user: User = Depends(get_current_user),
    session: Session = Depends(get_session),
):
    """
    Deactivate a lesson.
    Only provider owner can delete.
    """
    from models import Course, CourseLesson
    lesson = session.get(CourseLesson, lesson_id)
    if not lesson:
         raise HTTPException(status_code=404, detail="Lesson not found")
         
    course = session.get(Course, lesson.course_id)
    provider_profile = ProviderService.get_provider_by_user(current_user.id, session)
    
    if not provider_profile or course.provider_id != provider_profile.id:
        if current_user.role != UserRole.ADMIN:
             raise HTTPException(
                status_code=status.HTTP_403_FORBIDDEN,
                detail="You do not have permission to delete this lesson",
            )
            
    return CourseService.delete_lesson(lesson_id, session)
