from pydantic import BaseModel
from typing import Optional
from models.enums import SubscriptionTier
from core.datetime_utils import ISODatetime


class SubscriptionCreate(BaseModel):
    tier: SubscriptionTier
    duration_months: int


class SubscriptionUpdate(BaseModel):
    tier: Optional[SubscriptionTier] = None
    is_active: Optional[bool] = None
    expires_at: Optional[ISODatetime] = None


class SubscriptionRead(BaseModel):
    id: int
    user_id: int
    tier: SubscriptionTier
    is_active: bool
    starts_at: ISODatetime
    expires_at: Optional[ISODatetime] = None

    class Config:
        from_attributes = True
