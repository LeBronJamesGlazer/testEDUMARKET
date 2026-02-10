import time
import json
import google.generativeai as genai
from typing import List, Dict

from core.config import settings
from ai.base import AIModel


class GeminiModel(AIModel):
    def __init__(self):
        genai.configure(api_key=settings.GEMINI_API_KEY)
        self.model = genai.GenerativeModel("gemini-2.5-flash")

    # ==========================
    # 🚀 PUBLIC API
    # ==========================
    def generate_exam(
        self,
        courses: List[str],
        difficulty: str,
        age: int | None,
        grade: str | None,
    ) -> List[Dict]:

        max_retries = 3
        attempt = 0

        while attempt <= max_retries:
            try:
                return self._perform_request(
                    courses=courses,
                    difficulty=difficulty,
                    age=age,
                    grade=grade,
                )
            except RateLimitError:
                attempt += 1
                if attempt > max_retries:
                    break
                time.sleep(2 ** attempt)
            except Exception as e:
                print("❌ Gemini error:", e)
                break

        return self._fallback(courses)

    # ==========================
    # 🧠 CORE REQUEST
    # ==========================
    def _perform_request(
        self,
        courses: List[str],
        difficulty: str,
        age: int | None,
        grade: str | None,
    ) -> List[Dict]:

        prompt = f"""
Generate 3 multiple choice questions.
Subject: {", ".join(courses)}
Difficulty: {difficulty}

Return ONLY valid JSON array.
No markdown. No explanations.

Format:
[{{"question":"","options":["A","B","C","D"],"correctAnswerIndex":0}}]
"""

        response = self.model.generate_content(prompt)

        if not response or not response.text:
            raise ValueError("No response from Gemini")

        print("🧠 GEMINI RAW RESPONSE:\n", response.text)

        json_data = self._extract_json_array(response.text)
        return json.loads(json_data)

    # ==========================
    # 🧼 ROBUST PARSING
    # ==========================
    def _extract_json_array(self, text: str) -> str:
        start = text.find("[")
        end = text.rfind("]")

        if start == -1 or end == -1 or start >= end:
            raise ValueError("Invalid JSON from Gemini")

        return text[start : end + 1]

    # ==========================
    # 🛟 FALLBACK
    # ==========================
    def _fallback(self, courses: List[str]) -> List[Dict]:
        subject = courses[0] if courses else "this subject"
        return [
            {
                "question": f"Which concept is fundamental in {subject}?",
                "options": ["Theory", "Guessing", "Luck", "Ignoring data"],
                "correctAnswerIndex": 0,
            },
            {
                "question": "Why is this subject important?",
                "options": [
                    "Entertainment",
                    "Problem solving",
                    "No reason",
                    "Memorization",
                ],
                "correctAnswerIndex": 1,
            },
            {
                "question": "Which skill is most related?",
                "options": [
                    "Critical thinking",
                    "Sleeping",
                    "Forgetting",
                    "Repeating",
                ],
                "correctAnswerIndex": 0,
            },
        ]


class RateLimitError(Exception):
    pass
