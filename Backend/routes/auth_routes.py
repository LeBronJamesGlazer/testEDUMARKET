from fastapi import APIRouter, Depends, status
from sqlmodel import Session

from dependencies.auth import get_current_user, get_session
from schemas import LoginRequest, UserCreate, UserRead, Token
from services import AuthService
from models import User

router = APIRouter(prefix="/auth", tags=["Auth"])


@router.post("/register", response_model=UserRead, status_code=status.HTTP_201_CREATED)
def register(data: UserCreate, session: Session = Depends(get_session)):
    return AuthService.register(data, session)


@router.post("/login", response_model=Token)
def login(data: LoginRequest, session: Session = Depends(get_session)):
    return AuthService.login(data, session)


@router.get("/me", response_model=UserRead)
def get_me(current_user: User = Depends(get_current_user)):
    return AuthService.get_me(current_user)
