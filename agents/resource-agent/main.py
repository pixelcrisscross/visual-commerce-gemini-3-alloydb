from fastapi import FastAPI
from resource import allocate_resource

app = FastAPI()

@app.get("/health")
def health():
    return {"status": "ok"}

@app.post("/allocate")
def allocate(data: dict):
    return allocate_resource(data)