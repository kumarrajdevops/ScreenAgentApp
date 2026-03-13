import json
import os
from typing import Optional

SESSION_FILE = "sessions.json"

class SessionService:
    @staticmethod
    def save_history(session_id: str, history: list):
        try:
            data = {}
            if os.path.exists(SESSION_FILE):
                with open(SESSION_FILE, 'r') as f:
                    data = json.load(f)
            
            data[session_id] = history
            with open(SESSION_FILE, 'w') as f:
                json.dump(data, f)
        except Exception as e:
            print(f"Session Save Error: {e}")

    @staticmethod
    def load_history(session_id: str) -> Optional[list]:
        try:
            if os.path.exists(SESSION_FILE):
                with open(SESSION_FILE, 'r') as f:
                    data = json.load(f)
                    return data.get(session_id)
        except Exception as e:
            print(f"Session Load Error: {e}")
        return None

session_service = SessionService()
