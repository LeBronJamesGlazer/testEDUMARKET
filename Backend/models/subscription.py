from sqlmodel import SQLModel, Field, Relationship
from typing import Optional, TYPE_CHECKING
from datetime import datetime
from .enums import SubscriptionTier
from core.datetime_utils import utc_now

if TYPE_CHECKING:
    from .user import User


class Subscription(SQLModel, table=True):
    __tablename__ = "subscriptions"

    id: Optional[int] = Field(default=None, primary_key=True)
    
    user_id: int = Field(foreign_key="users.id")
    
    tier: SubscriptionTier = Field(default=SubscriptionTier.FREE)
    is_active: bool = Field(default=True)
    
    starts_at: Optional[datetime] = Field(default_factory=utc_now)
    expires_at: Optional[datetime] = None
    
    user: "User" = Relationship(back_populates="subscription")
