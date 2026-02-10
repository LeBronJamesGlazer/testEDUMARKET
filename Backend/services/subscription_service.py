from datetime import datetime
from dateutil.relativedelta import relativedelta
from sqlmodel import Session, select
from fastapi import HTTPException, status

from models import Subscription, User, SubscriptionTier
from schemas import SubscriptionRead, SubscriptionCreate
from core.datetime_utils import utc_now, ensure_utc


class SubscriptionService:
    @staticmethod
    def get_user_subscription(user: User, session: Session) -> SubscriptionRead:
        subscription = session.exec(
            select(Subscription).where(Subscription.user_id == user.id)
        ).first()
        
        if not subscription:
            raise HTTPException(
                status_code=status.HTTP_404_NOT_FOUND,
                detail="Subscription not found",
            )
        
        return SubscriptionRead.model_validate(subscription)

    @staticmethod
    def create_or_renew_subscription(
        data: SubscriptionCreate, user: User, session: Session
    ) -> SubscriptionRead:
        existing = session.exec(
            select(Subscription).where(Subscription.user_id == user.id)
        ).first()
        
        now = utc_now()
        
        if existing:
            expires_at = ensure_utc(existing.expires_at)
            
            if existing.is_active and expires_at and expires_at > now:
                base_date = expires_at
            else:
                base_date = now
            
            existing.tier = data.tier
            existing.is_active = True
            existing.starts_at = now
            existing.expires_at = base_date + relativedelta(months=data.duration_months)
            session.add(existing)
            session.commit()
            session.refresh(existing)
            return SubscriptionRead.model_validate(existing)
        
        subscription = Subscription(
            user_id=user.id,
            tier=data.tier,
            is_active=True,
            starts_at=now,
            expires_at=now + relativedelta(months=data.duration_months),
        )
        session.add(subscription)
        session.commit()
        session.refresh(subscription)
        
        return SubscriptionRead.model_validate(subscription)
