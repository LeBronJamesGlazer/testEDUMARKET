from datetime import datetime, timedelta
from sqlmodel import Session, select
from fastapi import HTTPException, status

from models import User, Subscription, SubscriptionTier
from schemas import UserCreate, UserRead, LoginRequest, Token
from core.security import hash_password, verify_password, create_access_token
from core.datetime_utils import utc_now


class AuthService:
    @staticmethod
    def register(data: UserCreate, session: Session) -> UserRead:
        exists = session.exec(
            select(User).where(User.email == data.email)
        ).first()
        
        if exists:
            raise HTTPException(
                status_code=status.HTTP_400_BAD_REQUEST,
                detail="Email already registered",
            )
        
        user = User(
            email=data.email,
            password_hash=hash_password(data.password),
            full_name=data.full_name,
            birth_date=data.birth_date,
            grade=data.grade,
        )
        
        session.add(user)
        session.commit()
        session.refresh(user)
        
        now = utc_now()
        subscription = Subscription(
            user_id=user.id,
            tier=SubscriptionTier.FREE,
            is_active=True,
            starts_at=now,
            expires_at=now + timedelta(days=30),
        )
        session.add(subscription)
        session.commit()
        
        return UserRead.model_validate(user)

    @staticmethod
    def login(data: LoginRequest, session: Session) -> Token:
        user = session.exec(
            select(User).where(User.email == data.email)
        ).first()
        
        if not user or not verify_password(data.password, user.password_hash):
            raise HTTPException(
                status_code=status.HTTP_401_UNAUTHORIZED,
                detail="Invalid email or password",
            )
        
        access_token = create_access_token(
            data={"sub": str(user.id), "role": user.role.value}
        )
        
        return Token(access_token=access_token, token_type="bearer")

    @staticmethod
    def get_me(user: User) -> UserRead:
        return UserRead.model_validate(user)
