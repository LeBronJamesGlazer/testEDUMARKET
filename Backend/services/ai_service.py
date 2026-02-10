import google.generativeai as genai
from typing import Type, TypeVar, Optional
from pydantic import BaseModel, ValidationError
from core.config import settings
from fastapi import HTTPException, status
import json

T = TypeVar("T", bound=BaseModel)

class AIService:
    _configured = False

    @staticmethod
    def _ensure_configured():
        if AIService._configured:
            return
            
        if not settings.GEMINI_API_KEY:
             raise HTTPException(
                status_code=status.HTTP_500_INTERNAL_SERVER_ERROR,
                detail="GEMINI_API_KEY is not configured on the server."
            )
            
        genai.configure(api_key=settings.GEMINI_API_KEY)
        AIService._configured = True

    @staticmethod
    def _clean_json_response(text: str) -> str:
        """Helper to clean markdown code blocks from response"""
        text = text.strip()
        if text.startswith("```json"):
            text = text[7:]
        if text.startswith("```"):
            text = text[3:]
        if text.endswith("```"):
            text = text[:-3]
        return text.strip()

    @staticmethod
    def generate_content(prompt: str, schema: Type[T]) -> T:
        AIService._ensure_configured()
        
        # We use a standard model
        model = genai.GenerativeModel('gemini-3-flash-preview')
        
        # Append schema instruction
        # Gemini often behaves better with explicit JSON instructions + schema example
        # But we can also use response_schema if we were using 1.5 Pro.
        # For compatibility with 'gemini-pro' (1.0), we text prompt it.
        
        full_prompt = (
            f"{prompt}\n\n"
            "SYSTEM INSTRUCTION: \n"
            "You must respond with valid JSON only. No markdown, no commentary.\n"
            f"The JSON must match this schema structure: \n{schema.model_json_schema()}\n"
        )
        
        try:
            response = model.generate_content(full_prompt)
            if not response.parts:
                 raise ValueError("Empty response from AI")
                 
            raw_text = response.text
            cleaned_json = AIService._clean_json_response(raw_text)
            
            data = json.loads(cleaned_json)
            return schema.model_validate(data)
            
        except Exception as e:
            # Catch JSON decode error or validation error
            print(f"AI Generation Error: {e}")
            raise HTTPException(
                status_code=status.HTTP_502_BAD_GATEWAY,
                detail=f"AI generation failed to produce valid structure: {str(e)}"
            )
