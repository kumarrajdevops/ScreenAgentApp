from pydantic import BaseModel
from typing import Optional, List

class ScreenAnalysisResponse(BaseModel):
    text: str
    answer: str
    session_id: Optional[str] = None

class ChatRequest(BaseModel):
    session_id: str
    message: str

class ChatResponse(BaseModel):
    answer: str
