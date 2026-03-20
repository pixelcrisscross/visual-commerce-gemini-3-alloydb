# Resource Agent

Autonomous hospital resource allocation agent for ICU beds, doctors, and emergency handling.

## The Problem

Hospitals struggle with:
- ICU bed shortages
- Delayed doctor assignment
- Manual coordination

## The Solution

1. Receive decision output
2. Allocate ICU / doctor
3. Return execution response

## Endpoint

http://localhost:8084/allocate

## Example Request

{
  "risk_level": "HIGH"
}

## Example Response

{
  "status": "ALLOCATED",
  "doctor": "Dr. Sharma",
  "bed": "ICU-3"
}