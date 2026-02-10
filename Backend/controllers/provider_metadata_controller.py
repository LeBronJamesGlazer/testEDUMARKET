from fastapi import HTTPException
from typing import Optional

from database import db_manager
from schemas import (
    ProviderMetadataCreate,
    ProviderMetadataRead,
)


class ProviderMetadataController:
    collection_name = "provider_metadata"

    @staticmethod
    def upsert_metadata(
        provider_id: int,
        data: ProviderMetadataCreate,
    ) -> ProviderMetadataRead:
        if db_manager.mongo_db is None:
            raise HTTPException(
                status_code=503,
                detail="MongoDB not connected",
            )

        payload = data.model_dump()
        payload["provider_id"] = provider_id

        db_manager.mongo_db[ProviderMetadataController.collection_name].update_one(
            {"provider_id": provider_id},
            {"$set": payload},
            upsert=True,
        )

        return ProviderMetadataRead(**payload)

    @staticmethod
    def get_metadata(
        provider_id: int,
    ) -> ProviderMetadataRead:
        if db_manager.mongo_db is None:
            raise HTTPException(
                status_code=503,
                detail="MongoDB not connected",
            )

        doc = db_manager.mongo_db[
            ProviderMetadataController.collection_name
        ].find_one(
            {"provider_id": provider_id},
            {"_id": 0},
        )

        if not doc:
            raise HTTPException(
                status_code=404,
                detail="Provider metadata not found",
            )

        return ProviderMetadataRead(**doc)
