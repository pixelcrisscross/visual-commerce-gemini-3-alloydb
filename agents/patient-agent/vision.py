import os
import base64
from google import genai

def analyze_image(image_base64: str):
    client = genai.Client(api_key=os.getenv("GEMINI_API_KEY"))

    image_bytes = base64.b64decode(image_base64)

    prompt = """
    Analyze this ICU monitor image and extract:
    - heart rate
    - oxygen level (SpO2)
    - blood pressure

    Return ONLY JSON like:
    {
      "heart_rate": number,
      "oxygen": number,
      "blood_pressure": "value"
    }
    """

    response = client.models.generate_content(
        model="gemini-1.5-flash",
        contents=[
            {"mime_type": "image/png", "data": image_bytes},
            prompt
        ]
    )

    return response.text