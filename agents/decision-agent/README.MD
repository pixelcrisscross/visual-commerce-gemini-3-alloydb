# Decision Agent

Autonomous decision-making agent that combines patient vitals with medical intelligence.

## The Problem

Hospitals rely on:
- Manual interpretation of vitals
- Delayed response to critical conditions
- No unified intelligence layer

## The Solution

1. Receive patient vitals
2. Detect abnormal conditions
3. Query Medical Agent (semantic search)
4. Generate risk level + action

## Endpoint

http://localhost:8083/decide

## Example Request

{
  "heart_rate": 130,
  "oxygen": 82
}

## Example Response

{
  "risk_level": "HIGH",
  "diagnosis": "Respiratory Failure",
  "action": "Immediate ICU support"
}