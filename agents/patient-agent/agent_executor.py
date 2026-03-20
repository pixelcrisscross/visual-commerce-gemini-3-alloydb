import requests

PATIENT_AGENT_URL = "http://localhost:8081/analyze"

def execute(image_base64: str):
    response = requests.post(PATIENT_AGENT_URL, json={
        "image_base64": image_base64
    })
    return response.json()