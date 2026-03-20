#!/bin/bash
# ============================================================================
# start.sh — Process manager for Cloud Run
# Runs all hospital agents in a single container
# ============================================================================

echo "🚀 Starting Autonomous Hospital Ops (Cloud Run mode)"
echo "==================================================="

# ============================================================================
# Start Patient Agent (Vision)
# ============================================================================
echo "👁️  Starting Patient Agent on port 8081..."
cd /app/agents/patient-agent
uvicorn main:app --host 0.0.0.0 --port 8081 &
PATIENT_PID=$!

# ============================================================================
# Start Medical Agent (AlloyDB ScaNN)
# ============================================================================
echo "🧠 Starting Medical Agent on port 8082..."
cd /app/agents/medical-agent
uvicorn main:app --host 0.0.0.0 --port 8082 &
MEDICAL_PID=$!

# ============================================================================
# Start Decision Agent (Brain)
# ============================================================================
echo "⚖️  Starting Decision Agent on port 8083..."
cd /app/agents/decision-agent
uvicorn main:app --host 0.0.0.0 --port 8083 &
DECISION_PID=$!

# ============================================================================
# Start Resource Agent (Execution)
# ============================================================================
echo "🏥 Starting Resource Agent on port 8084..."
cd /app/agents/resource-agent
uvicorn main:app --host 0.0.0.0 --port 8084 &
RESOURCE_PID=$!

# ============================================================================
# Wait for all agents to initialize
# ============================================================================
sleep 5

echo "✅ All agents started:"
echo "   Patient:   $PATIENT_PID"
echo "   Medical:   $MEDICAL_PID"
echo "   Decision:  $DECISION_PID"
echo "   Resource:  $RESOURCE_PID"

# ============================================================================
# Start Control Tower (Foreground for Cloud Run)
# ============================================================================
echo "🎨 Starting Control Tower on port ${PORT:-8080}..."

cd /app
exec uvicorn frontend.app:app --host 0.0.0.0 --port ${PORT:-8080}