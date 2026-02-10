from pydantic import BaseModel, Field
from typing import Optional
from datetime import time


class CourseScheduleCreate(BaseModel):
    course_id: int
    day_of_week: Optional[int] = Field(default=None, ge=1, le=7)
    time_from: time
    time_to: time


class CourseScheduleUpdate(BaseModel):
    day_of_week: Optional[int] = Field(default=None, ge=1, le=7)
    time_from: Optional[time] = None
    time_to: Optional[time] = None


class CourseScheduleRead(BaseModel):
    id: int
    day_of_week: int
    time_from: str
    time_to: str

    class Config:
        from_attributes = True
