from fastapi import FastAPI
from medical import search_medical_cases

app = FastAPI()

@app.get("/health")
def health():
    return {"status": "ok"}

@app.post("/search")
def search(data: dict):
    query = data.get("query", "")
    return search_medical_cases(query)