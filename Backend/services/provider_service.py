from typing import Optional, List
from sqlmodel import Session, select
from sqlalchemy.orm import selectinload
from sqlalchemy import func
from fastapi import HTTPException, status

from models import Provider, Course, Review, ProviderType, User, UserRole
from schemas import ProviderRead, ProviderListItem, CourseWithSubject, ProviderCreate, ProviderUpdate
from core.datetime_utils import utc_now


class ProviderService:
    @staticmethod
    def _get_provider_stats(provider_id: int, session: Session) -> tuple:
        result = session.exec(
            select(
                func.coalesce(func.avg(Review.rating), 0.0).label("avg_rating"),
                func.count(Review.id).label("reviews_count"),
            )
            .select_from(Review)
            .join(Course, Review.course_id == Course.id)
            .where(Course.provider_id == provider_id)
        ).first()
        
        if result:
            return (round(float(result[0]), 2), int(result[1]))
        return (0.0, 0)

    @staticmethod
    def list_providers(
        session: Session,
        type: Optional[str] = None,
        city: Optional[str] = None,
        subject_id: Optional[int] = None,
    ) -> List[ProviderListItem]:
        query = select(Provider).where(Provider.is_active == True)
        
        if type:
            try:
                provider_type = ProviderType(type)
                query = query.where(Provider.type == provider_type)
            except ValueError:
                raise HTTPException(
                    status_code=status.HTTP_400_BAD_REQUEST,
                    detail="Invalid type. Must be SCHOOL or TUTOR",
                )
        
        if city:
            query = query.where(Provider.city == city)
        
        providers = session.exec(query).all()
        
        result = []
        for p in providers:
            rating, reviews_count = ProviderService._get_provider_stats(p.id, session)
            result.append(ProviderListItem(
                id=p.id,
                name=p.name,
                type=p.type,
                city=p.city,
                rating=rating,
                reviews_count=reviews_count,
            ))
        
        return result

    @staticmethod
    def get_provider(provider_id: int, session: Session) -> ProviderRead:
        provider = session.get(Provider, provider_id)
        
        if not provider:
            raise HTTPException(
                status_code=status.HTTP_404_NOT_FOUND,
                detail="Provider not found",
            )
        
        rating, reviews_count = ProviderService._get_provider_stats(provider_id, session)
        
        return ProviderRead(
            id=provider.id,
            name=provider.name,
            type=provider.type,
            city=provider.city,
            latitude=provider.latitude,
            longitude=provider.longitude,
            bio_short=provider.bio_short,
            rating=rating,
            reviews_count=reviews_count,
        )

    @staticmethod
    def get_provider_courses(
        provider_id: int, session: Session
    ) -> List[CourseWithSubject]:
        provider = session.get(Provider, provider_id)
        
        if not provider:
            raise HTTPException(
                status_code=status.HTTP_404_NOT_FOUND,
                detail="Provider not found",
            )
        
        query = select(Course).where(
            Course.provider_id == provider_id,
            Course.is_active == True,
        ).options(selectinload(Course.subject))
        courses = session.exec(query).all()
        
        return [CourseWithSubject.model_validate(c) for c in courses]

    # ==========================
    # ➕ MANAGEMENT METHODS
    # ==========================

    @staticmethod
    def get_provider_by_user(user_id: int, session: Session) -> Optional[ProviderRead]:
        provider = session.exec(
            select(Provider).where(Provider.user_id == user_id)
        ).first()
        
        if not provider:
            return None
        
        rating, reviews_count = ProviderService._get_provider_stats(provider.id, session)
        return ProviderRead(
            id=provider.id,
            name=provider.name,
            type=provider.type,
            city=provider.city,
            latitude=provider.latitude,
            longitude=provider.longitude,
            bio_short=provider.bio_short,
            rating=rating,
            reviews_count=reviews_count,
        )

    @staticmethod
    def create_provider(
        user: User, data: ProviderCreate, session: Session
    ) -> ProviderRead:
        # Check if user already has a provider profile
        existing = session.exec(
            select(Provider).where(Provider.user_id == user.id)
        ).first()
        
        if existing:
            raise HTTPException(
                status_code=status.HTTP_409_CONFLICT,
                detail="User is already a provider",
            )
        
        provider = Provider(
            user_id=user.id,
            type=data.type,
            name=data.name,
            bio_short=data.bio_short,
            city=data.city,
            latitude=data.latitude,
            longitude=data.longitude,
            created_at=utc_now(),
        )
        session.add(provider)
        
        # Update user role if not already
        if user.role not in [UserRole.STUDENT, UserRole.ADMIN]:
             # Only Students (promoting) or Admins can create provider profiles
             raise HTTPException(
                status_code=status.HTTP_403_FORBIDDEN,
                detail="Only students or admins can create a provider profile",
            )

        # Promote user role to PROVIDER if they are a STUDENT
        if user.role == UserRole.STUDENT:
             user.role = UserRole.PROVIDER
             session.add(user)
             
        session.commit()
        session.refresh(provider)
        
        return ProviderRead(
            id=provider.id,
            name=provider.name,
            type=provider.type,
            city=provider.city,
            latitude=provider.latitude,
            longitude=provider.longitude,
            bio_short=provider.bio_short,
            rating=0.0,
            reviews_count=0,
        )

    @staticmethod
    def update_provider(
        provider_id: int, data: ProviderUpdate, session: Session
    ) -> ProviderRead:
        provider = session.get(Provider, provider_id)
        if not provider:
            raise HTTPException(
                status_code=status.HTTP_404_NOT_FOUND,
                detail="Provider not found",
            )
            
        provider_data = data.model_dump(exclude_unset=True)
        for key, value in provider_data.items():
            setattr(provider, key, value)
            
        session.add(provider)
        session.commit()
        session.refresh(provider)
        
        rating, reviews_count = ProviderService._get_provider_stats(provider_id, session)
        
        return ProviderRead(
            id=provider.id,
            name=provider.name,
            type=provider.type,
            city=provider.city,
            latitude=provider.latitude,
            longitude=provider.longitude,
            bio_short=provider.bio_short,
            rating=rating,
            reviews_count=reviews_count,
        )
