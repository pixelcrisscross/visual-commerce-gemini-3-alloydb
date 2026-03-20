#!/bin/bash
# Autonomous Hospital Ops - Master Run Script
# Starts all services: Patient Agent, Medical Agent, Decision Agent, Resource Agent, Control Tower

set -e

SCRIPT_DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"

echo "🏥 Starting Autonomous Hospital Services"
echo "========================================"
echo ""

# ============================================================================
# Load Environment Configuration
# ============================================================================

if [ -f "$SCRIPT_DIR/.env" ]; then
    echo "📄 Loading environment from .env..."
    set -a
    source "$SCRIPT_DIR/.env"
    set +a
    echo "✅ Configuration loaded"
    echo ""
fi

# ============================================================================
# Validate Prerequisites
# ============================================================================

# Gemini API Key (Patient Agent)
if [ -z "$GEMINI_API_KEY" ]; then
    echo "❌ GEMINI_API_KEY not set"
    echo "   Get your key: https://aistudio.google.com/apikey"
    exit 1
fi
echo "✅ Gemini API key configured"

# Optional DB (Medical Agent)
if [ -z "$DB_PASS" ]; then
    echo "⚠️  DB_PASS not set. Medical Agent may not connect to DB."
    read -p "Continue anyway? (y/N): " -n 1 -r
    echo ""
    if [[ ! $REPLY =~ ^[Yy]$ ]]; then
        exit 1
    fi
fi

echo "✅ Environment configured"
echo ""

mkdir -p logs

# ============================================================================
# Cleanup Handler
# ============================================================================

cleanup() {
    echo ""
    echo "🛑 Shutting down all services..."

    for PID in $PATIENT_PID $MEDICAL_PID $DECISION_PID $RESOURCE_PID $FRONTEND_PID
    do
        if [ ! -z "$PID" ] && kill -0 $PID 2>/dev/null; then
            kill $PID 2>/dev/null || true
        fi
    done

    echo "✅ All services stopped"
    exit 0
}

trap cleanup SIGINT SIGTERM

# ============================================================================
# 1. Start Patient (Vision) Agent
# ============================================================================

echo "👁️ Step 1/5: Starting Patient Agent..."

cd "$SCRIPT_DIR/agents/patient-agent"
pip install -q -r requirements.txt

python3 -m uvicorn main:app --host 0.0.0.0 --port 8081 > "$SCRIPT_DIR/logs/patient-agent.log" 2>&1 &
PATIENT_PID=$!

sleep 2
echo "✅ Patient Agent running (PID: $PATIENT_PID)"
cd "$SCRIPT_DIR"
echo ""

# ============================================================================
# 2. Start Medical Agent
# ============================================================================

echo "🧠 Step 2/5: Starting Medical Agent..."

cd "$SCRIPT_DIR/agents/medical-agent"
pip install -q -r requirements.txt

python3 -m uvicorn main:app --host 0.0.0.0 --port 8082 > "$SCRIPT_DIR/logs/medical-agent.log" 2>&1 &
MEDICAL_PID=$!

sleep 2
echo "✅ Medical Agent running (PID: $MEDICAL_PID)"
cd "$SCRIPT_DIR"
echo ""

# ============================================================================
# 3. Start Decision Agent
# ============================================================================

echo "⚖️ Step 3/5: Starting Decision Agent..."

cd "$SCRIPT_DIR/agents/decision-agent"
pip install -q -r requirements.txt

python3 -m uvicorn main:app --host 0.0.0.0 --port 8083 > "$SCRIPT_DIR/logs/decision-agent.log" 2>&1 &
DECISION_PID=$!

sleep 2
echo "✅ Decision Agent running (PID: $DECISION_PID)"
cd "$SCRIPT_DIR"
echo ""

# ============================================================================
# 4. Start Resource Agent
# ============================================================================

echo "🏥 Step 4/5: Starting Resource Agent..."

cd "$SCRIPT_DIR/agents/resource-agent"
pip install -q -r requirements.txt

python3 -m uvicorn main:app --host 0.0.0.0 --port 8084 > "$SCRIPT_DIR/logs/resource-agent.log" 2>&1 &
RESOURCE_PID=$!

sleep 2
echo "✅ Resource Agent running (PID: $RESOURCE_PID)"
cd "$SCRIPT_DIR"
echo ""

# ============================================================================
# 5. Start Control Tower
# ============================================================================

echo "🎨 Step 5/5: Starting Control Tower..."

cd "$SCRIPT_DIR/frontend"
pip install -q -r requirements.txt

python3 -m uvicorn app:app --host 0.0.0.0 --port 8080 > "$SCRIPT_DIR/logs/frontend.log" 2>&1 &
FRONTEND_PID=$!

sleep 2
echo "✅ Control Tower running (PID: $FRONTEND_PID)"
cd "$SCRIPT_DIR"
echo ""

# ============================================================================
# All Services Running
# ============================================================================

echo "╔════════════════════════════════════════════════╗"
echo "║   ✅ Hospital AI System Running                ║"
echo "╠════════════════════════════════════════════════╣"
echo "║  🌐 Control Tower: http://localhost:8080       ║"
echo "║  👁️  Patient Agent:  http://localhost:8081      ║"
echo "║  🧠 Medical Agent:  http://localhost:8082       ║"
echo "║  ⚖️  Decision Agent: http://localhost:8083      ║"
echo "║  🏥 Resource Agent: http://localhost:8084       ║"
echo "╚════════════════════════════════════════════════╝"

echo ""
echo "📄 Logs:"
echo "   logs/patient-agent.log"
echo "   logs/medical-agent.log"
echo "   logs/decision-agent.log"
echo "   logs/resource-agent.log"
echo "   logs/frontend.log"
echo ""

echo "Press Ctrl+C to stop all services"
echo ""

wait