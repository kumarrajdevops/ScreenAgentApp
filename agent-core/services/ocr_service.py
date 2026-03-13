import pytesseract
from PIL import Image

class OCRService:
    @staticmethod
    def extract_text(image: Image.Image) -> str:
        try:
            text = pytesseract.image_to_string(image)
            return text.strip() if text.strip() else "[No text detected]"
        except Exception as e:
            print(f"OCR Error: {e}")
            return "[OCR Error]"

ocr_service = OCRService()
