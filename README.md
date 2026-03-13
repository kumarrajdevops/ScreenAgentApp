# Screen Agent - Multimodal macOS Assistant

A versatile macOS Screen Agent that helps you analyze, summarize, and understand anything on your screen using Gemini Multimodal AI.

## Features
- **Visual Region Selection**: Press `⌘ + ⇧ + <` to drag and select any part of the screen.
- **Full Screen Analysis**: Quickly summarize your entire desktop or active window.
- **Multimodal Understanding**: Powered by Gemini 1.5 Flash to interpret code errors, webpages, images, and UI elements.
- **Prominent Result UI**: Floating results window with easy "Close" button and `ESC` key support.

## Project Structure
```text
ScreenAgentApp/
├── mac-app/      # SwiftUI macOS application (Hotkeys, Capture, UI)
├── agent-core/   # Python FastAPI service (OCR, Gemini AI integration)
└── shared/       # Shared API schemas and models
```

## Setup & Usage

### 1. Prerequisites
- macOS avec Tesseract installed: `brew install tesseract`
- Python 3.9+
- Gemini API Key

### 2. Start the Backend
```bash
cd agent-core
# Add GEMINI_API_KEY to your .env file
pip install -r requirements.txt
uvicorn server:app --port 8000 --reload
```

### 3. Run the macOS App
```bash
cd mac-app
swift run
```

### 4. Trigger
- Hotkey: **⌘ + ⇧ + <**
- Select a region to analyze or press **ENTER** for full screen.
- Press **ESC** or click **Close** to dismiss results.
