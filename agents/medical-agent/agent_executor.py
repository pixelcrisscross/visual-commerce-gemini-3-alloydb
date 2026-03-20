import requests

MEDICAL_AGENT_URL = "http://localhost:8082/search"

def execute(query: str):
    response = requests.post(MEDICAL_AGENT_URL, json={"query": query})
    return response.json()