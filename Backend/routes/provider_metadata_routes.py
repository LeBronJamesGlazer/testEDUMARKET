from fastapi import APIRouter

from schemas import (
    ProviderMetadataCreate,
    ProviderMetadataRead,
)
from controllers.provider_metadata_controller import ProviderMetadataController


router = APIRouter(
    tags=["Provider Metadata"],
)


# ==========================
# ➕ CREATE / UPDATE METADATA
# ==========================
@router.post(
    "/providers/{provider_id}/metadata",
    response_model=ProviderMetadataRead,
)
def upsert_provider_metadata(
    provider_id: int,
    data: ProviderMetadataCreate,
):
    return ProviderMetadataController.upsert_metadata(
        provider_id,
        data,
    )


# ==========================
# 🔍 GET METADATA
# ==========================
@router.get(
    "/providers/{provider_id}/metadata",
    response_model=ProviderMetadataRead,
)
def get_provider_metadata(
    provider_id: int,
):
    return ProviderMetadataController.get_metadata(provider_id)
