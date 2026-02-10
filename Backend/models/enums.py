from enum import Enum


# ==========================
# 👤 USER ROLES
# ==========================
class UserRole(str, Enum):
    """User roles in the system."""
    STUDENT = "STUDENT"
    PROVIDER = "PROVIDER"
    ADMIN = "ADMIN"


# ==========================
# 🏫 PROVIDER TYPES
# ==========================
class ProviderType(str, Enum):
    """Types of education providers."""
    SCHOOL = "SCHOOL"
    TUTOR = "TUTOR"


# ==========================
# 📚 COURSE MODES
# ==========================
class CourseMode(str, Enum):
    """Course delivery modes."""
    ONLINE = "ONLINE"
    OFFLINE = "OFFLINE"


# ==========================
# 🎓 ENROLLMENT STATUS
# ==========================
class EnrollmentStatus(str, Enum):
    """Status of a student enrollment."""
    ACTIVE = "ACTIVE"
    CANCELLED = "CANCELLED"
    COMPLETED = "COMPLETED"


# ==========================
# 💳 SUBSCRIPTION TIERS
# ==========================
class SubscriptionTier(str, Enum):
    """Subscription tier levels."""
    FREE = "FREE"
    PREMIUM = "PREMIUM"


# ==========================
# 📖 LESSON CONTENT TYPES
# ==========================
class ContentType(str, Enum):
    """Types of lesson content."""
    VIDEO = "VIDEO"
    ARTICLE = "ARTICLE"
    FILE = "FILE"


# ==========================
# 📝 ASSESSMENT TYPES
# ==========================
class AssessmentType(str, Enum):
    """Types of assessments."""
    QUIZ = "QUIZ"
    TEST = "TEST"
    EXAM = "EXAM"
