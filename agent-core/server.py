from fastapi import FastAPI, UploadFile, HTTPException
from PIL import Image
import pytesseract
import io
import os
from google import genai
from dotenv import load_dotenv

try:
    from shared.schemas import ScreenAnalysisResponse
except ImportError:
    import sys
    sys.path.append(os.path.dirname(os.path.dirname(os.path.abspath(__file__))))
    from shared.schemas import ScreenAnalysisResponse

# Load environment variables
load_dotenv()

app = FastAPI()

# Initialize Gemini client
# The client gets the API key from the environment variable `GEMINI_API_KEY`.
client = genai.Client(api_key=os.getenv("GEMINI_API_KEY"))

ERROR_KEYWORDS = ["error", "exception", "traceback", "failed", "panic"]

def extract_error_lines(text):
    lines = text.split("\n")
    return "\n".join(
        line for line in lines
        if any(k in line.lower() for k in ERROR_KEYWORDS)
    )

def get_analysis_prompt(text):
    return f"""
You are a helpful AI Screen Agent. The user has selected a region of their screen for analysis.
Analyze the provided image and the extracted text context below to help the user.

Goals:
1. If it's a code error/terminal log: Explain the meaning, cause, and specific fix.
2. If it's a webpage: Summarize the key points or describe the specific element selected.
3. If it's a system dialog or image: Describe what it is and what the user should know.

Be concise and professional.

Extracted Text Context:
{text}
"""

@app.post("/analyze", response_model=ScreenAnalysisResponse)
async def analyze_screen(file: UploadFile):
    try:
        image_bytes = await file.read()
        image = Image.open(io.BytesIO(image_bytes))

        # Perform OCR as supplementary context
        text = pytesseract.image_to_string(image)
        if not text.strip():
            text = "[No text detected]"

        prompt = get_analysis_prompt(text)

        # Gemini Multimodal Call
        response = client.models.generate_content(
            model="gemini-3-flash-preview", 
            contents=[
                prompt,
                image
            ]
        )

        return ScreenAnalysisResponse(
            text=text,
            answer=response.text
        )
    except Exception as e:
        raise HTTPException(status_code=500, detail=str(e))

@app.post("/analyze-text", response_model=ScreenAnalysisResponse)
async def analyze_text(request: ScreenAnalysisResponse):
    try:
        prompt = get_analysis_prompt(request.text)

        response = client.models.generate_content(
            model="gemini-3-flash-preview", 
            contents=prompt
        )

        return ScreenAnalysisResponse(
            text=request.text,
            answer=response.text
        )
    except Exception as e:
        raise HTTPException(status_code=500, detail=str(e))

if __name__ == "__main__":
    import uvicorn
    uvicorn.run(app, host="0.0.0.0", port=8000)
