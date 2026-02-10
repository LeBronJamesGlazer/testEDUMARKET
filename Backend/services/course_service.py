from typing import List, Optional
from sqlmodel import Session, select
from sqlalchemy.orm import selectinload
from fastapi import HTTPException, status

from models import Course, CourseSchedule, CourseLesson, Assessment, Review, Provider, User
from models.enums import ContentType, CourseMode
from schemas import (
    CourseRead,
    CourseScheduleRead,
    CourseScheduleCreate,
    CourseScheduleUpdate,
    CourseLessonRead,
    CourseLessonCreate,
    CourseLessonUpdate,
    AssessmentRead,
    ReviewWithUser,
    CourseCreate,
    CourseUpdate,
    CourseWithSubject
)
from core.datetime_utils import utc_now


class CourseService:
    @staticmethod
    def get_course(course_id: int, session: Session) -> CourseRead:
        query = select(Course).where(Course.id == course_id).options(
            selectinload(Course.provider),
            selectinload(Course.subject),
        )
        course = session.exec(query).first()
        
        if not course:
            raise HTTPException(
                status_code=status.HTTP_404_NOT_FOUND,
                detail="Course not found",
            )
        
        return CourseRead.model_validate(course)

    @staticmethod
    def get_courses_by_provider(
         provider_id: int, session: Session
    ) -> List[CourseWithSubject]:
        query = select(Course).where(
            Course.provider_id == provider_id,
            Course.is_active == True
        ).options(selectinload(Course.subject))
        courses = session.exec(query).all()
        return [CourseWithSubject.model_validate(c) for c in courses]
    
    @staticmethod
    def create_course(
        provider_id: int, data: CourseCreate, session: Session
    ) -> CourseWithSubject:
        provider = session.get(Provider, provider_id)
        if not provider:
            raise HTTPException(
                status_code=status.HTTP_404_NOT_FOUND,
                detail="Provider not found",
            )
            
        course = Course(
            provider_id=provider_id,
            subject_id=data.subject_id,
            title=data.title,
            description=data.description,
            mode=data.mode,
            is_active=data.is_active,
            created_at=utc_now(),
        )
        session.add(course)
        session.commit()
        session.refresh(course)
        
        if course.subject_id:
             # Eager load logic would require refetch or just manual construction if we had Subject object
             # For simpler logic, let's refetch to get relationships loaded
             course = session.exec(select(Course).where(Course.id == course.id).options(selectinload(Course.subject))).first()

        return CourseWithSubject.model_validate(course)

    @staticmethod
    def update_course(
        course_id: int, data: CourseUpdate, session: Session
    ) -> CourseWithSubject:
        course = session.get(Course, course_id)
        if not course:
            raise HTTPException(
                status_code=status.HTTP_404_NOT_FOUND,
                detail="Course not found",
            )
            
        update_data = data.model_dump(exclude_unset=True)
        for key, value in update_data.items():
            setattr(course, key, value)
            
        session.add(course)
        session.commit()
        session.refresh(course)
        # Refetch for subject relation
        course = session.exec(select(Course).where(Course.id == course.id).options(selectinload(Course.subject))).first()
        return CourseWithSubject.model_validate(course)

    @staticmethod
    def soft_delete_course(course_id: int, session: Session):
        course = session.get(Course, course_id)
        if not course:
             raise HTTPException(
                status_code=status.HTTP_404_NOT_FOUND,
                detail="Course not found",
            )
        
        course.is_active = False
        session.add(course)
        session.commit()
        return {"ok": True}

    @staticmethod
    def get_course_schedules(
        course_id: int, session: Session
    ) -> List[CourseScheduleRead]:
        course = session.get(Course, course_id)
        
        if not course:
             raise HTTPException(
                status_code=status.HTTP_404_NOT_FOUND,
                detail="Course not found",
            )
            
        query = select(CourseSchedule).where(CourseSchedule.course_id == course_id)
        schedules = session.exec(query).all()
        
        result = []
        for s in schedules:
            result.append(CourseScheduleRead(
                id=s.id,
                day_of_week=s.day_of_week,
                time_from=s.time_from.strftime("%H:%M") if s.time_from else "",
                time_to=s.time_to.strftime("%H:%M") if s.time_to else "",
            ))
        return result

    @staticmethod
    def create_schedule(
        course_id: int, data: CourseScheduleCreate, session: Session
    ) -> CourseScheduleRead:
        course = session.get(Course, course_id)
        if not course:
            raise HTTPException(
                status_code=status.HTTP_404_NOT_FOUND,
                detail="Course not found",
            )
        
        schedule = CourseSchedule(
            course_id=course_id,
            day_of_week=data.day_of_week,
            time_from=data.time_from,
            time_to=data.time_to,
        )
        session.add(schedule)
        session.commit()
        session.refresh(schedule)
        
        return CourseScheduleRead(
            id=schedule.id,
            day_of_week=schedule.day_of_week,
            time_from=schedule.time_from.strftime("%H:%M") if schedule.time_from else "",
            time_to=schedule.time_to.strftime("%H:%M") if schedule.time_to else "",
        )

    @staticmethod
    def update_schedule(
        schedule_id: int, data: CourseScheduleUpdate, session: Session
    ) -> CourseScheduleRead:
        schedule = session.get(CourseSchedule, schedule_id)
        if not schedule:
            raise HTTPException(
                status_code=status.HTTP_404_NOT_FOUND,
                detail="Schedule not found",
            )
        
        if data.day_of_week is not None:
            schedule.day_of_week = data.day_of_week
        if data.time_from is not None:
            schedule.time_from = data.time_from
        if data.time_to is not None:
            schedule.time_to = data.time_to
        
        session.add(schedule)
        session.commit()
        session.refresh(schedule)
        
        return CourseScheduleRead(
            id=schedule.id,
            day_of_week=schedule.day_of_week,
            time_from=schedule.time_from.strftime("%H:%M") if schedule.time_from else "",
            time_to=schedule.time_to.strftime("%H:%M") if schedule.time_to else "",
        )

    @staticmethod
    def delete_schedule(schedule_id: int, session: Session) -> dict:
        schedule = session.get(CourseSchedule, schedule_id)
        if not schedule:
            raise HTTPException(
                status_code=status.HTTP_404_NOT_FOUND,
                detail="Schedule not found",
            )
        
        session.delete(schedule)
        session.commit()
        return {"ok": True}

    @staticmethod
    def get_course_lessons(
        course_id: int, session: Session, user: Optional[User] = None
    ) -> List[CourseLessonRead]:
        # Strict logic for 1:1 assessment per lesson
        course = session.get(Course, course_id)
        if not course:
             raise HTTPException(
                status_code=status.HTTP_404_NOT_FOUND,
                detail="Course not found",
            )
        
        # Visibility Logic
        show_all = False
        if user:
            from models.enums import UserRole
            if user.role == UserRole.ADMIN:
                show_all = True
            elif user.role == UserRole.PROVIDER:
                 # Check if user owns this course
                 # We need to verify against course.provider_id
                 from services import ProviderService
                 provider = ProviderService.get_provider_by_user(user.id, session)
                 if provider and provider.id == course.provider_id:
                     show_all = True
        
        query = select(CourseLesson).where(
            CourseLesson.course_id == course_id,
        )
        
        if not show_all:
             query = query.where(CourseLesson.is_active == True)
             
        query = query.options(
            selectinload(CourseLesson.assessments)
        ).order_by(CourseLesson.position)
        
        lessons = session.exec(query).all()
        
        result = []
        for l in lessons:
            # Enforce 0 or 1 assessment Logic
            # If DB has multiple (violation of strict logic), we take first or warn?
            # We just take first.
            assessment = None
            if l.assessments and len(l.assessments) > 0:
                assessment = l.assessments[0]
            
            # Manually construct response to map singular 'assessment'
            l_dict = {
                "id": l.id,
                "title": l.title,
                "content_type": l.content_type,
                "content_url": l.content_url,
                "content_text": l.content_text,
                "position": l.position,
                "generated_by_ai": l.generated_by_ai,
                "is_active": l.is_active,
                "assessment": AssessmentRead.model_validate(assessment) if assessment else None
            }
            result.append(CourseLessonRead(**l_dict))
            
        return result

    @staticmethod
    def create_lesson(
        course_id: int, data: CourseLessonCreate, session: Session
    ) -> CourseLessonRead:
        course = session.get(Course, course_id)
        if not course:
            raise HTTPException(
                status_code=status.HTTP_404_NOT_FOUND,
                detail="Course not found",
            )
        
        # Validation rules
        # ARTICLE -> content_text REQUIRED
        if data.content_type == ContentType.ARTICLE and not data.content_text:
            raise HTTPException(
                status_code=status.HTTP_400_BAD_REQUEST,
                detail="ARTICLE lessons must have content_text",
            )
        
        # VIDEO / FILE -> content_url REQUIRED
        if data.content_type in [ContentType.VIDEO, ContentType.FILE] and not data.content_url:
            raise HTTPException(
                status_code=status.HTTP_400_BAD_REQUEST,
                detail=f"{data.content_type} lessons must have content_url",
            )
            
        # generated_by_ai is informational, allowed to be set by provider or system
            
        if data.position is None:
            max_pos_row = session.exec(
                select(func.max(CourseLesson.position))
                .where(CourseLesson.course_id == course_id)
            ).first()
            current_max = max_pos_row if isinstance(max_pos_row, int) else (max_pos_row[0] if max_pos_row else None)
            data.position = (current_max or 0) + 1
            
        lesson = CourseLesson(
            course_id=course_id,
            title=data.title,
            content_type=data.content_type,
            content_url=data.content_url,
            content_text=data.content_text,
            position=data.position,
            generated_by_ai=data.generated_by_ai,
            is_active=True,
            created_at=utc_now(),
        )
        session.add(lesson)
        session.commit()
        session.refresh(lesson)
        
        return CourseLessonRead(
            id=lesson.id,
            title=lesson.title,
            content_type=lesson.content_type,
            content_url=lesson.content_url,
            content_text=lesson.content_text,
            position=lesson.position,
            generated_by_ai=lesson.generated_by_ai,
            is_active=lesson.is_active,
            assessment=None
        )

    @staticmethod
    def update_lesson(
        lesson_id: int, data: CourseLessonUpdate, session: Session
    ) -> CourseLessonRead:
        lesson = session.get(CourseLesson, lesson_id)
        if not lesson:
            raise HTTPException(
                status_code=status.HTTP_404_NOT_FOUND,
                detail="Lesson not found",
            )
            
        lesson_data = data.model_dump(exclude_unset=True)
        
        # Merge data to check valid state
        # We need to check if ContentType is changing or ContentText/URL is changing
        # Current logic checks 'new' state validity.
        
        # We simulate application
        new_type = lesson_data.get("content_type", lesson.content_type)
        new_text = lesson_data.get("content_text", lesson.content_text)
        new_url = lesson_data.get("content_url", lesson.content_url)
        
        if new_type == ContentType.ARTICLE and not new_text:
             raise HTTPException(
                status_code=status.HTTP_400_BAD_REQUEST,
                detail="ARTICLE lessons must have content_text",
            )
            
        if new_type in [ContentType.VIDEO, ContentType.FILE] and not new_url:
             raise HTTPException(
                status_code=status.HTTP_400_BAD_REQUEST,
                detail=f"{new_type} lessons must have content_url",
            )
        
        for key, value in lesson_data.items():
            setattr(lesson, key, value)
            
        session.add(lesson)
        session.commit()
        session.refresh(lesson)
        
        # Reload assessments relation
        # In SQLModel adding eager load in refresh is tricky, easier to refetch or assume lazy load if attached
        # We need assessments to populate response
        # Force fetch
        lesson = session.exec(select(CourseLesson).where(CourseLesson.id == lesson_id).options(selectinload(CourseLesson.assessments))).first()
        
        assessment = lesson.assessments[0] if lesson.assessments else None
        
        return CourseLessonRead(
            id=lesson.id,
            title=lesson.title,
            content_type=lesson.content_type,
            content_url=lesson.content_url,
            content_text=lesson.content_text,
            position=lesson.position,
            generated_by_ai=lesson.generated_by_ai,
            is_active=lesson.is_active,
            assessment=AssessmentRead.model_validate(assessment) if assessment else None
        )
    
    @staticmethod
    def delete_lesson(lesson_id: int, session: Session):
        lesson = session.get(CourseLesson, lesson_id)
        if not lesson:
             raise HTTPException(
                status_code=status.HTTP_404_NOT_FOUND,
                detail="Lesson not found",
            )
        lesson.is_active = False
        session.add(lesson)
        session.commit()
        return {"ok": True}

    @staticmethod
    def get_course_assessments(
        course_id: int, session: Session
    ) -> List[AssessmentRead]:
        course = session.get(Course, course_id)
        
        if not course:
            raise HTTPException(
                status_code=status.HTTP_404_NOT_FOUND,
                detail="Course not found",
            )
        
        query = select(Assessment).where(
            Assessment.course_id == course_id,
            Assessment.lesson_id == None
        )
        assessments = session.exec(query).all()
        
        return [AssessmentRead.model_validate(a) for a in assessments]

    @staticmethod
    def get_course_reviews(
        course_id: int, session: Session
    ) -> List[ReviewWithUser]:
        course = session.get(Course, course_id)
        
        if not course:
            raise HTTPException(
                status_code=status.HTTP_404_NOT_FOUND,
                detail="Course not found",
            )
        
        query = select(Review).where(Review.course_id == course_id).options(selectinload(Review.user))
        reviews = session.exec(query).all()
        
        return [ReviewWithUser.model_validate(r) for r in reviews]
