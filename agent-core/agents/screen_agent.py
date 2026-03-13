from clients.gemini_client import gemini_client

class ScreenAgent:
    @staticmethod
    def get_analysis_prompt(text: str) -> str:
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

    def start_analysis(self, image, ocr_text: str):
        prompt = self.get_analysis_prompt(ocr_text)
        chat = gemini_client.create_chat()
        response = chat.send_message(message=[prompt, image])
        return chat, response.text

screen_agent = ScreenAgent()
