from typing import List
from fastapi import APIRouter, Depends, status, HTTPException
from sqlmodel import Session

from dependencies.auth import get_session, get_current_user, get_current_user_optional
from schemas import (
    CourseRead,
    CourseScheduleRead,
    CourseScheduleCreate,
    CourseScheduleUpdate,
    CourseLessonRead,
    CourseLessonCreate,
    CourseLessonUpdate,
    CourseLessonUpdate,
    AssessmentRead,
    AssessmentCreate,
    ReviewWithUser,
    ReviewCreate,
    ReviewRead,
    AssessmentResultCreate,
    AssessmentResultRead,
    CourseUpdate,
    CourseWithSubject
)
from services import CourseService, ReviewService, AssessmentService, ProviderService
from models import User
from models.enums import UserRole

router = APIRouter(prefix="/courses", tags=["Courses"])


@router.get("/{course_id}", response_model=CourseRead)
def get_course(course_id: int, session: Session = Depends(get_session)):
    return CourseService.get_course(course_id, session)


@router.put("/{course_id}", response_model=CourseWithSubject)
def update_course(
    course_id: int,
    data: CourseUpdate,
    current_user: User = Depends(get_current_user),
    session: Session = Depends(get_session),
):
    """
    Update course details.
    Only provider owner can update.
    """
    course = CourseService.get_course(course_id, session)
    provider = ProviderService.get_provider_by_user(current_user.id, session)
    
    if not provider or course.provider.id != provider.id:
        if current_user.role != UserRole.ADMIN:
             raise HTTPException(
                status_code=status.HTTP_403_FORBIDDEN,
                detail="You do not have permission to update this course",
            )
            
    return CourseService.update_course(course_id, data, session)


@router.delete("/{course_id}")
def delete_course(
    course_id: int,
    current_user: User = Depends(get_current_user),
    session: Session = Depends(get_session),
):
    """
    Soft delete a course.
    Only provider owner can delete.
    """
    course = CourseService.get_course(course_id, session)
    provider = ProviderService.get_provider_by_user(current_user.id, session)
    
    if not provider or course.provider.id != provider.id:
        if current_user.role != UserRole.ADMIN:
             raise HTTPException(
                status_code=status.HTTP_403_FORBIDDEN,
                detail="You do not have permission to delete this course",
            )
            
    return CourseService.soft_delete_course(course_id, session)


@router.get("/{course_id}/schedules", response_model=List[CourseScheduleRead])
def get_course_schedules(course_id: int, session: Session = Depends(get_session)):
    return CourseService.get_course_schedules(course_id, session)


@router.post(
    "/{course_id}/schedules",
    response_model=CourseScheduleRead,
    status_code=status.HTTP_201_CREATED,
)
def create_schedule(
    course_id: int,
    data: CourseScheduleCreate,
    current_user: User = Depends(get_current_user),
    session: Session = Depends(get_session),
):
    """
    Create a new schedule entry for the course.
    Only course owner or admin.
    """
    course = CourseService.get_course(course_id, session)
    provider = ProviderService.get_provider_by_user(current_user.id, session)
    
    if not provider or course.provider.id != provider.id:
        if current_user.role != UserRole.ADMIN:
            raise HTTPException(
                status_code=status.HTTP_403_FORBIDDEN,
                detail="You do not have permission to manage this course schedule",
            )
            
    return CourseService.create_schedule(course_id, data, session)


@router.put(
    "/{course_id}/schedules/{schedule_id}",
    response_model=CourseScheduleRead,
)
def update_schedule(
    course_id: int,
    schedule_id: int,
    data: CourseScheduleUpdate,
    current_user: User = Depends(get_current_user),
    session: Session = Depends(get_session),
):
    """
    Update a schedule entry.
    Only course owner or admin.
    """
    course = CourseService.get_course(course_id, session)
    provider = ProviderService.get_provider_by_user(current_user.id, session)
    
    if not provider or course.provider.id != provider.id:
        if current_user.role != UserRole.ADMIN:
            raise HTTPException(
                status_code=status.HTTP_403_FORBIDDEN,
                detail="You do not have permission to manage this course schedule",
            )
            
    return CourseService.update_schedule(schedule_id, data, session)


@router.delete("/{course_id}/schedules/{schedule_id}")
def delete_schedule(
    course_id: int,
    schedule_id: int,
    current_user: User = Depends(get_current_user),
    session: Session = Depends(get_session),
):
    """
    Delete a schedule entry.
    Only course owner or admin.
    """
    course = CourseService.get_course(course_id, session)
    provider = ProviderService.get_provider_by_user(current_user.id, session)
    
    if not provider or course.provider.id != provider.id:
        if current_user.role != UserRole.ADMIN:
            raise HTTPException(
                status_code=status.HTTP_403_FORBIDDEN,
                detail="You do not have permission to manage this course schedule",
            )
            
    return CourseService.delete_schedule(schedule_id, session)


@router.get("/{course_id}/lessons", response_model=List[CourseLessonRead])
def get_course_lessons(
    course_id: int,
    session: Session = Depends(get_session),
    current_user: User | None = Depends(get_current_user_optional)
):
    return CourseService.get_course_lessons(course_id, session, current_user)


@router.post(
    "/{course_id}/lessons",
    response_model=CourseLessonRead,
    status_code=status.HTTP_201_CREATED,
)
def create_lesson(
    course_id: int,
    data: CourseLessonCreate,
    current_user: User = Depends(get_current_user),
    session: Session = Depends(get_session),
):
    """
    Create a new lesson for the course.
    """
    course = CourseService.get_course(course_id, session)
    provider = ProviderService.get_provider_by_user(current_user.id, session)
    
    if not provider or course.provider.id != provider.id:
        if current_user.role != UserRole.ADMIN:
             raise HTTPException(
                status_code=status.HTTP_403_FORBIDDEN,
                detail="You do not have permission to add lessons to this course",
            )
            
    return CourseService.create_lesson(course_id, data, session)


@router.put(
    "/{course_id}/lessons/{lesson_id}",
    response_model=CourseLessonRead,
)
def update_lesson(
    course_id: int,
    lesson_id: int,
    data: CourseLessonUpdate,
    current_user: User = Depends(get_current_user),
    session: Session = Depends(get_session),
):
    """
    Update a lesson (incl. activating AI drafts).
    Only course owner or admin.
    """
    course = CourseService.get_course(course_id, session)
    
    # Ownership Check
    provider = ProviderService.get_provider_by_user(current_user.id, session)
    
    from models.enums import UserRole
    if not provider or course.provider.id != provider.id:
        if current_user.role != UserRole.ADMIN:
             raise HTTPException(
                status_code=status.HTTP_403_FORBIDDEN,
                detail="You do not have permission to update lessons in this course",
            )
            
    # Verify lesson belongs to course
    # CourseService.update_lesson expects lesson_id, but we should verify course link for safety
    # The service fetches lesson by ID. We can let service handle it, OR verify here.
    # Service update_lesson logic: fetches lesson by ID.
    # If we want to strictly ensure URL course_id matches lesson.course_id:
    
    from models import CourseLesson
    lesson = session.get(CourseLesson, lesson_id)
    if not lesson or lesson.course_id != course_id:
         raise HTTPException(status_code=404, detail="Lesson not found in this course")
         
    return CourseService.update_lesson(lesson_id, data, session)


@router.get("/{course_id}/assessments", response_model=List[AssessmentRead])
def get_course_assessments(course_id: int, session: Session = Depends(get_session)):
    return CourseService.get_course_assessments(course_id, session)


@router.post(
    "/{course_id}/assessments",
    response_model=AssessmentRead,
    status_code=status.HTTP_201_CREATED,
)
def create_assessment(
    course_id: int,
    data: AssessmentCreate,
    current_user: User = Depends(get_current_user),
    session: Session = Depends(get_session),
):
    """
    Create a new assessment/quiz/exam for the course.
    """
    course = CourseService.get_course(course_id, session)
    provider = ProviderService.get_provider_by_user(current_user.id, session)
    
    if not provider or course.provider.id != provider.id:
        if current_user.role != "admin":
             raise HTTPException(
                status_code=status.HTTP_403_FORBIDDEN,
                detail="You do not have permission to add assessments to this course",
            )
            
    return AssessmentService.create_assessment(course_id, data, session)


@router.get("/{course_id}/reviews", response_model=List[ReviewWithUser])
def get_course_reviews(course_id: int, session: Session = Depends(get_session)):
    return CourseService.get_course_reviews(course_id, session)


@router.post(
    "/{course_id}/reviews",
    response_model=ReviewRead,
    status_code=status.HTTP_201_CREATED,
)
def create_review(
    course_id: int,
    data: ReviewCreate,
    current_user: User = Depends(get_current_user),
    session: Session = Depends(get_session),
):
    return ReviewService.create_review(course_id, data, current_user, session)


@router.post(
    "/{course_id}/assessments/{assessment_id}/submit",
    response_model=AssessmentResultRead,
)
def submit_assessment(
    course_id: int,
    assessment_id: int,
    data: AssessmentResultCreate,
    current_user: User = Depends(get_current_user),
    session: Session = Depends(get_session),
):
    return AssessmentService.submit_result(
        course_id, assessment_id, data, current_user, session
    )
