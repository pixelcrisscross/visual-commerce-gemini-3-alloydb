# Medical Agent

Autonomous diagnosis agent using **AlloyDB AI + ScaNN vector search** for semantic medical matching.

## The Problem

Keyword-based diagnosis fails due to:
- Variation in symptoms
- Language differences
- Lack of context

## The Solution

1. Convert symptoms → embedding
2. Search similar cases via ScaNN
3. Return diagnosis + treatment

## Endpoint

http://localhost:8082/search

## Example Request

{
  "query": "low oxygen and breathing problem"
}

## Example Response

{
  "diagnosis": "Respiratory Failure",
  "action": "Immediate ventilator support",
  "confidence": "97%"
}