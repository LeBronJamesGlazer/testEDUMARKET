from fastapi import HTTPException
from sqlmodel import Session, select
from typing import Optional

from models import Provider, User, UserRole
from schemas import (
    ProviderCreate,
    ProviderRead,
    ProviderUpdate,
    ProviderListItem,
)


class ProviderController:

    @staticmethod
    def create_provider(
        data: ProviderCreate,
        session: Session,
    ) -> ProviderRead:
        user = session.get(User, data.user_id)

        if not user or user.role != UserRole.SCHOOL:
            raise HTTPException(
                status_code=400,
                detail="User must exist and have role SCHOOL",
            )

        exists = session.exec(
            select(Provider).where(Provider.user_id == data.user_id)
        ).first()

        if exists:
            raise HTTPException(
                status_code=400,
                detail="Provider profile already exists",
            )

        provider = Provider(**data.model_dump())
        session.add(provider)
        session.commit()
        session.refresh(provider)

        return ProviderRead.model_validate(provider)

    @staticmethod
    def list_providers(
        session: Session,
        city: Optional[str] = None,
    ) -> list[ProviderListItem]:
        statement = select(Provider)

        if city:
            statement = statement.where(Provider.location_city == city)

        providers = session.exec(statement).all()
        return [ProviderListItem.model_validate(p) for p in providers]

    @staticmethod
    def get_provider(
        provider_id: int,
        session: Session,
    ) -> ProviderRead:
        provider = session.get(Provider, provider_id)
        if not provider:
            raise HTTPException(status_code=404, detail="Provider not found")

        return ProviderRead.model_validate(provider)

    @staticmethod
    def update_provider(
        provider_id: int,
        data: ProviderUpdate,
        session: Session,
    ) -> ProviderRead:
        provider = session.get(Provider, provider_id)
        if not provider:
            raise HTTPException(status_code=404, detail="Provider not found")

        update_data = data.model_dump(exclude_unset=True)
        for field, value in update_data.items():
            setattr(provider, field, value)

        session.add(provider)
        session.commit()
        session.refresh(provider)

        return ProviderRead.model_validate(provider)
