from fastapi import FastAPI
from decision import make_decision

app = FastAPI()

@app.get("/health")
def health():
    return {"status": "ok"}

@app.post("/decide")
def decide(data: dict):
    return make_decision(data)