import requests

DECISION_AGENT_URL = "http://localhost:8083/decide"

def execute(vitals: dict):
    response = requests.post(DECISION_AGENT_URL, json=vitals)
    return response.json()