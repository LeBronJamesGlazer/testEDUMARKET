from pydantic import BaseModel
from typing import Optional
from models.enums import ProviderType


class ProviderCreate(BaseModel):
    type: ProviderType
    name: str
    bio_short: Optional[str] = None
    city: Optional[str] = None
    latitude: Optional[float] = None
    longitude: Optional[float] = None


class ProviderUpdate(BaseModel):
    name: Optional[str] = None
    bio_short: Optional[str] = None
    city: Optional[str] = None
    latitude: Optional[float] = None
    longitude: Optional[float] = None
    is_active: Optional[bool] = None


class ProviderListItem(BaseModel):
    id: int
    name: str
    type: ProviderType
    city: Optional[str] = None
    rating: float
    reviews_count: int

    class Config:
        from_attributes = True


class ProviderRead(BaseModel):
    id: int
    name: str
    type: ProviderType
    city: Optional[str] = None
    latitude: Optional[float] = None
    longitude: Optional[float] = None
    bio_short: Optional[str] = None
    rating: float
    reviews_count: int

    class Config:
        from_attributes = True


class ProviderShort(BaseModel):
    id: int
    name: str
    type: ProviderType

    class Config:
        from_attributes = True
