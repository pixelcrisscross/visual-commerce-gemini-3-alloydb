from fastapi import FastAPI
from vision import analyze_image

app = FastAPI()

@app.get("/health")
def health():
    return {"status": "ok"}

@app.post("/analyze")
def analyze(data: dict):
    image_base64 = data.get("image_base64", "")
    return analyze_image(image_base64)