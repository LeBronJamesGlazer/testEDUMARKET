# from pydantic_settings import BaseSettings
#
#
# class Settings(BaseSettings):
#     AI_PROVIDER: str = "gemini"
#
#     GEMINI_API_KEY: str | None = None
#     OPENAI_API_KEY: str | None = None
#     GROQ_API_KEY: str | None = None
#     DEEPSEEK_API_KEY: str | None = None
#
#     class Config:
#         env_file = ".env"
#
#
# settings = Settings()
from pydantic_settings import BaseSettings, SettingsConfigDict


class Settings(BaseSettings):
    # === AI ===
    AI_PROVIDER: str = "gemini"

    GEMINI_API_KEY: str | None = None
    OPENAI_API_KEY: str | None = None
    GROQ_API_KEY: str | None = None
    DEEPSEEK_API_KEY: str | None = None

    # === JWT ===
    JWT_SECRET_KEY: str  # Required for authentication

    # === DATABASE ===
    POSTGRES_USER: str
    POSTGRES_PASSWORD: str
    POSTGRES_SERVER: str
    POSTGRES_PORT: int
    POSTGRES_DB: str

    MONGO_URL: str
    MONGO_DB_NAME: str

    model_config = SettingsConfigDict(
        env_file=".env",
        extra="forbid",  # строго (лучше)
    )


settings = Settings()
