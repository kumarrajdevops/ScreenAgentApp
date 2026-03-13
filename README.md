# Screen Agent - Multimodal macOS Assistant

A versatile macOS Screen Agent that helps you analyze, summarize, and understand anything on your screen using Gemini Multimodal AI.

## Features
- **Visual Region Selection**: Press `⌘ + ⇧ + <` to drag and select any part of the screen.
- **Full Screen Analysis**: Press **ENTER** while in selection mode to analyze the entire desktop.
- **Conversational Follow-up**: Ask follow-up questions to the agent in the new chat interface.
- **Multimodal Understanding**: Powered by **Gemini 2.5 Flash** to interpret code errors, webpages, and complex UI layouts.
- **Persistent Sessions**: Conversations survive server reloads, allowing for stable long-term help.
- **Floating Chat Window**: Premium glassmorphism UI with keyboard focus for seamless interaction.

## Project Structure
```text
ScreenAgentApp/
├── mac-app/      # SwiftUI macOS application (Hotkeys, Capture, Chat UI)
└── agent-core/   # Python Backend (Service-oriented architecture)
    ├── main.py        # Entry point
    ├── api/           # Endpoints
    ├── services/      # OCR & Session services
    ├── agents/        # Prompting & Reasoning
    ├── clients/       # Gemini API client
    └── models/        # Data schemas
```

## Setup & Usage

### 1. Prerequisites
- macOS with Tesseract installed: `brew install tesseract`
- Python 3.9+
- Gemini API Key

### 2. Start the Backend
```bash
cd agent-core
# Add GEMINI_API_KEY to your .env file
pip install -r requirements.txt
uvicorn main:app --port 8000 --reload
```

### 3. Run the macOS App
```bash
cd mac-app
swift run
```

### 4. Trigger
- Hotkey: **⌘ + ⇧ + <**
- Select a region to analyze or press **ENTER** for full screen.
- Type follow-up questions in the result window.
- Press **ESC** or click **Close** to dismiss.
