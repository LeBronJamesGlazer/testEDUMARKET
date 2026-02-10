from abc import ABC, abstractmethod
from typing import List, Dict


class AIModel(ABC):
    @abstractmethod
    def generate_exam(
        self,
        courses: List[str],
        difficulty: str,
        age: int | None,
        grade: str | None,
    ) -> List[Dict]:
        pass
