from datetime import datetime, timedelta, timezone
from sqlmodel import Session, select
from fastapi import HTTPException, status

from models import User, Subscription, UserRole
from schemas import LoginRequest, UserCreate, UserRead
from schemas.auth import Token
from core.security import verify_password, create_access_token, hash_password


class AuthController:
    @staticmethod
    def login(data: LoginRequest, session: Session) -> Token:
        """
        Authenticate user and return JWT token.
        
        Returns Token model (not dict) to ensure response body is always present.
        This fixes iOS URLSession receiving empty body with HTTP 200.
        """
        user = session.exec(
            select(User).where(User.email == data.email)
        ).first()

        if not user or not verify_password(data.password, user.password_hash):
            raise HTTPException(
                status_code=status.HTTP_401_UNAUTHORIZED,
                detail="Invalid email or password",
            )

        access_token = create_access_token(
            data={
                "sub": str(user.id),
                "role": user.role.value,
            }
        )

        # Return typed Token model, NOT dict
        # This guarantees non-empty response body for all clients
        return Token(
            access_token=access_token,
            token_type="bearer",
        )

    @staticmethod
    def register(data: UserCreate, session: Session) -> UserRead:
        exists = session.exec(
            select(User).where(User.email == data.email)
        ).first()

        if exists:
            raise HTTPException(
                status_code=status.HTTP_409_CONFLICT,
                detail="Email already registered",
            )

        user = User(
            email=data.email,
            password_hash=hash_password(data.password),  # ✅ Properly hashed
            full_name=data.full_name,
            role=data.role,
        )

        session.add(user)
        session.commit()
        session.refresh(user)

        if user.role == UserRole.STUDENT:
            subscription = Subscription(
                user_id=user.id,
                expires_at=datetime.now(timezone.utc) + timedelta(days=30),
                is_active=True,
            )
            session.add(subscription)
            session.commit()

        return UserRead.model_validate(user)
