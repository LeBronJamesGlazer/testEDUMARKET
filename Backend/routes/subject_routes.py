from typing import List
from fastapi import APIRouter, Depends
from sqlmodel import Session

from dependencies.auth import get_session
from schemas import SubjectRead
from services import SubjectService

router = APIRouter(prefix="/subjects", tags=["Subjects"])


@router.get("", response_model=List[SubjectRead])
def list_subjects(session: Session = Depends(get_session)):
    return SubjectService.list_subjects(session)
