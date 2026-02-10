from fastapi import FastAPI, Request
from fastapi.responses import JSONResponse
from contextlib import asynccontextmanager
from sqlmodel import SQLModel
import uvicorn
import logging

from database import db_manager

from routes import (
    auth_router,
    provider_router,
    subject_router,
    course_router,
    enrollment_router,
    subscription_router,
    assessment_router,
    question_router,
    lesson_router,
    me_router,
    ai_router,
    user_router,
)

logging.basicConfig(
    level=logging.INFO,
    format="%(asctime)s | %(levelname)s | %(message)s",
)
logger = logging.getLogger(__name__)


@asynccontextmanager
async def lifespan(app: FastAPI):
    db_manager.connect()
    SQLModel.metadata.create_all(db_manager.engine)
    yield


app = FastAPI(
    title="EduMarket API",
    version="1.0.0",
    lifespan=lifespan,
)


@app.get("/")
def health():
    return {"status": "ok"}


@app.exception_handler(Exception)
async def global_exception_handler(request: Request, exc: Exception):
    logger.error(f"Unhandled exception: {exc}", exc_info=True)
    return JSONResponse(
        status_code=500,
        content={"detail": "Internal server error"},
    )


API_PREFIX = "/api/v1"

app.include_router(auth_router, prefix=API_PREFIX)
app.include_router(provider_router, prefix=API_PREFIX)
app.include_router(subject_router, prefix=API_PREFIX)
app.include_router(course_router, prefix=API_PREFIX)
app.include_router(enrollment_router, prefix=API_PREFIX)
app.include_router(subscription_router, prefix=API_PREFIX)
app.include_router(assessment_router, prefix=API_PREFIX)
app.include_router(question_router, prefix=API_PREFIX)
app.include_router(lesson_router, prefix=API_PREFIX)
app.include_router(me_router, prefix=API_PREFIX)
app.include_router(ai_router, prefix=API_PREFIX)
app.include_router(user_router, prefix=API_PREFIX)


if __name__ == "__main__":
    uvicorn.run("main:app", host="0.0.0.0", port=8000, reload=True)
