from ai.base import AIModel
from core.config import settings


class OpenAIModel(AIModel):
    def generate_exam(self, prompt: str) -> dict:
        # TODO: реализация позже
        return {
            "raw_response": "OpenAI response placeholder"
        }
