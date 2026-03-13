from pydantic import BaseModel

class ScreenAnalysisResponse(BaseModel):
    text: str
    answer: str
