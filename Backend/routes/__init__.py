from .auth_routes import router as auth_router
from .provider_routes import router as provider_router
from .subject_routes import router as subject_router
from .course_routes import router as course_router
from .enrollment_routes import router as enrollment_router
from .subscription_routes import router as subscription_router
from .assessment_routes import router as assessment_router
from .question_routes import router as question_router
from .lesson_routes import router as lesson_router
from .me_routes import router as me_router
from .ai_routes import router as ai_router
from .user_routes import router as user_router

__all__ = [
    "auth_router",
    "provider_router",
    "subject_router",
    "course_router",
    "enrollment_router",
    "subscription_router",
    "assessment_router",
    "question_router",
    "lesson_router",
    "me_router",
    "ai_router",
    "user_router",
]
