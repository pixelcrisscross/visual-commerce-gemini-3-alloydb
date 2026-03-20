import requests

MEDICAL_AGENT_URL = "http://localhost:8082/search"

def evaluate_risk(vitals):
    hr = vitals.get("heart_rate", 0)
    oxygen = vitals.get("oxygen", 100)

    if oxygen < 85:
        return "CRITICAL"
    elif oxygen < 92 or hr > 120:
        return "HIGH"
    elif hr > 100:
        return "MEDIUM"
    return "LOW"

def build_query(vitals):
    return f"""
    Patient with heart rate {vitals.get('heart_rate')}
    and oxygen level {vitals.get('oxygen')}
    """

def get_medical_insight(query):
    response = requests.post(MEDICAL_AGENT_URL, json={"query": query})
    return response.json()

def make_decision(vitals):
    risk = evaluate_risk(vitals)
    query = build_query(vitals)

    medical_data = get_medical_insight(query)

    return {
        "risk_level": risk,
        "diagnosis": medical_data.get("diagnosis"),
        "action": medical_data.get("action")
    }