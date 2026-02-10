from datetime import datetime, timezone
from typing import Optional, Annotated
from pydantic import PlainSerializer


def utc_now() -> datetime:
    """Return current UTC time with no fractional seconds."""
    return datetime.now(timezone.utc).replace(microsecond=0)


def ensure_utc(dt: Optional[datetime]) -> Optional[datetime]:
    """Ensure datetime is timezone-aware UTC."""
    if dt is None:
        return None
    if dt.tzinfo is None:
        return dt.replace(tzinfo=timezone.utc)
    return dt


def serialize_datetime(dt: datetime) -> str:
    """Serialize datetime to ISO 8601 UTC string with Z suffix."""
    if dt.tzinfo is None:
        dt = dt.replace(tzinfo=timezone.utc)
    return dt.replace(microsecond=0).isoformat().replace("+00:00", "Z")


# Custom type for strict ISO 8601 serialization
ISODatetime = Annotated[
    datetime,
    PlainSerializer(serialize_datetime, return_type=str, when_used='json')
]
