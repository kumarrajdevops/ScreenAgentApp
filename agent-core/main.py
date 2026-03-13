from fastapi import FastAPI, UploadFile, HTTPException
from PIL import Image
import io
import os
import uuid

from models.schemas import ScreenAnalysisResponse, ChatRequest, ChatResponse
from services.ocr_service import ocr_service
from services.session_service import session_service
from agents.screen_agent import screen_agent
from clients.gemini_client import gemini_client

app = FastAPI(title="Screen Agent API")

# In-memory session cache
sessions = {}

@app.post("/analyze", response_model=ScreenAnalysisResponse)
async def analyze_screen(file: UploadFile):
    try:
        image_bytes = await file.read()
        image = Image.open(io.BytesIO(image_bytes))

        # 1. OCR
        text = ocr_service.extract_text(image)

        # 2. Agent Analysis
        session_id = str(uuid.uuid4())
        chat, answer = screen_agent.start_analysis(image, text)
        
        # 3. Cache & Persist Session
        sessions[session_id] = chat
        history = [
            {"role": "user", "parts": [{"text": screen_agent.get_analysis_prompt(text)}]},
            {"role": "model", "parts": [{"text": answer}]}
        ]
        session_service.save_history(session_id, history)

        return ScreenAnalysisResponse(
            text=text,
            answer=answer,
            session_id=session_id
        )
    except Exception as e:
        print(f"Analyze Error: {e}")
        raise HTTPException(status_code=500, detail=str(e))

@app.post("/chat", response_model=ChatResponse)
async def chat_followup(request: ChatRequest):
    if request.session_id not in sessions:
        # Try to reconstruct from persistence
        history = session_service.load_history(request.session_id)
        if history:
            print(f"DEBUG: Reconstructing session {request.session_id}")
            chat = gemini_client.create_chat(history=history)
            sessions[request.session_id] = chat
        else:
            raise HTTPException(status_code=404, detail="Session not found")
    
    try:
        chat = sessions[request.session_id]
        response = chat.send_message(request.message)
        
        # Update persistence
        history = session_service.load_history(request.session_id) or []
        history.append({"role": "user", "parts": [{"text": request.message}]})
        history.append({"role": "model", "parts": [{"text": response.text}]})
        session_service.save_history(request.session_id, history)
        
        return ChatResponse(answer=response.text)
    except Exception as e:
        print(f"Chat Error: {e}")
        raise HTTPException(status_code=500, detail=str(e))

@app.post("/analyze-text", response_model=ScreenAnalysisResponse)
async def analyze_text(request: ScreenAnalysisResponse):
    try:
        session_id = str(uuid.uuid4())
        prompt = screen_agent.get_analysis_prompt(request.text)
        chat = gemini_client.create_chat()
        response = chat.send_message(prompt)
        
        sessions[session_id] = chat
        history = [
            {"role": "user", "parts": [{"text": prompt}]},
            {"role": "model", "parts": [{"text": response.text}]}
        ]
        session_service.save_history(session_id, history)

        return ScreenAnalysisResponse(
            text=request.text,
            answer=response.text,
            session_id=session_id
        )
    except Exception as e:
        print(f"Analyze Text Error: {e}")
        raise HTTPException(status_code=500, detail=str(e))

if __name__ == "__main__":
    import uvicorn
    uvicorn.run(app, host="0.0.0.0", port=8000)
