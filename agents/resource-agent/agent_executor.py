import requests

RESOURCE_AGENT_URL = "http://localhost:8084/allocate"

def execute(decision: dict):
    response = requests.post(RESOURCE_AGENT_URL, json=decision)
    return response.json()