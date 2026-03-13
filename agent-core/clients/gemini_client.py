import os
from google import genai
from dotenv import load_dotenv

load_dotenv()

class GeminiClient:
    def __init__(self):
        self.client = genai.Client(api_key=os.getenv("GEMINI_API_KEY"))
        self.model_name = "gemini-2.5-flash" # Use verified quota model

    def create_chat(self, history=None):
        return self.client.chats.create(model=self.model_name, history=history)

gemini_client = GeminiClient()
