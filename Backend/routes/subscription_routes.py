from fastapi import APIRouter, Depends, status
from sqlmodel import Session

from dependencies.auth import get_session, get_current_user
from schemas import SubscriptionCreate, SubscriptionRead
from services import SubscriptionService
from models import User

router = APIRouter(tags=["Subscriptions"])


@router.get("/me/subscription", response_model=SubscriptionRead)
def get_my_subscription(
    current_user: User = Depends(get_current_user),
    session: Session = Depends(get_session),
):
    return SubscriptionService.get_user_subscription(current_user, session)


@router.post(
    "/subscriptions",
    response_model=SubscriptionRead,
    status_code=status.HTTP_201_CREATED,
)
def create_subscription(
    data: SubscriptionCreate,
    current_user: User = Depends(get_current_user),
    session: Session = Depends(get_session),
):
    return SubscriptionService.create_or_renew_subscription(data, current_user, session)
