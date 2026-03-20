# Patient Agent

Autonomous patient monitoring agent using **Gemini 3 Flash Vision** for real-time ICU analysis.

## The Problem

Manual monitoring:
- Delayed reaction to critical vitals
- Human error
- No structured extraction from monitors

## The Solution

1. Analyze ICU monitor images
2. Extract vitals using AI
3. Return structured JSON
4. Send to Decision Agent

## Endpoint

http://localhost:8081/analyze

## Example Request

{
  "image_base64": "..."
}

## Example Response

{
  "heart_rate": 120,
  "oxygen": 82,
  "blood_pressure": "90/60"
}