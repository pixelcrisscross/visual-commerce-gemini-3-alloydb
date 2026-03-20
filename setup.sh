#!/bin/bash
# Autonomous Hospital Ops - Setup Script
# Validates environment, enables APIs, and creates .env configuration.

set -e

SCRIPT_DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"

# Colors
RED='\033[0;31m'
GREEN='\033[0;32m'
YELLOW='\033[1;33m'
NC='\033[0m'

echo "🏥 Autonomous Hospital Ops - Setup"
echo "=================================="
echo ""

# ============================================================================
# Helper Functions
# ============================================================================

load_env_file() {
    if [ -f "$SCRIPT_DIR/.env" ]; then
        echo "📄 Loading existing .env file..."
        set -a
        source "$SCRIPT_DIR/.env"
        set +a
        echo "✅ Environment variables loaded"
        return 0
    fi
    return 1
}

preflight_fail() {
    echo "❌ $1"
    echo ""
    echo "$2"
    echo ""
    echo "Fix:"
    echo "$3"
    echo ""
    exit 1
}

load_env_file || true

# ============================================================================
# PRE-FLIGHT CHECKS
# ============================================================================

echo "🔍 Running pre-flight checks..."
echo ""

# gcloud
echo -n "Checking gcloud... "
if command -v gcloud &> /dev/null; then
    echo "✅"
else
    echo "❌"
    preflight_fail "gcloud not installed" \
    "Google Cloud SDK required" \
    "Install: https://cloud.google.com/sdk/docs/install"
fi

# auth
echo -n "Checking auth... "
ACTIVE_ACCOUNT=$(gcloud auth list --filter=status:ACTIVE --format="value(account)" 2>/dev/null)
if [ -n "$ACTIVE_ACCOUNT" ]; then
    echo "✅ ($ACTIVE_ACCOUNT)"
else
    echo "❌"
    preflight_fail "Not authenticated" \
    "Login required" \
    "Run: gcloud auth login"
fi

# project
echo -n "Checking project... "
PROJECT=$(gcloud config get-value project 2>/dev/null)
if [ -n "$PROJECT" ]; then
    echo "✅ ($PROJECT)"
    export GOOGLE_CLOUD_PROJECT=$PROJECT
else
    echo "❌"
    read -p "Enter GCP Project ID: " PROJECT_INPUT
    gcloud config set project "$PROJECT_INPUT"
    export GOOGLE_CLOUD_PROJECT=$PROJECT_INPUT
fi

# python
echo -n "Checking Python... "
if command -v python3 &> /dev/null; then
    echo "✅"
else
    echo "❌"
    preflight_fail "Python missing" \
    "Python 3 required" \
    "Install Python 3"
fi

# APIs
echo ""
echo "Checking required APIs..."
APIS=("aiplatform.googleapis.com" "alloydb.googleapis.com")

for api in "${APIS[@]}"; do
    echo -n "  - $api... "
    if gcloud services list --enabled --filter="name:$api" | grep -q "$api"; then
        echo "✅"
    else
        echo "❌"
        gcloud services enable "$api"
    fi
done

echo "✅ APIs ready"
echo ""

# ============================================================================
# Step 1: Gemini API Key
# ============================================================================

echo "🔑 Step 1/3: Gemini API Key"

if [ -z "$GEMINI_API_KEY" ]; then
    echo "Get key: https://aistudio.google.com/apikey"
    read -p "Enter API Key: " GEMINI_API_KEY
    export GEMINI_API_KEY
fi

echo "✅ Gemini configured"

# ============================================================================
# Step 2: AlloyDB Setup (Medical Agent)
# ============================================================================

echo ""
echo "🏗️ Step 2/3: AlloyDB Setup"

INSTANCES=$(gcloud alloydb instances list --format="value(name)" 2>/dev/null || true)

if [ -n "$INSTANCES" ]; then
    SELECTED_URI=$(echo "$INSTANCES" | head -n 1)

    ALLOYDB_REGION=$(echo "$SELECTED_URI" | sed -n 's|.*/locations/\([^/]*\)/.*|\1|p')
    ALLOYDB_CLUSTER=$(echo "$SELECTED_URI" | sed -n 's|.*/clusters/\([^/]*\)/.*|\1|p')
    ALLOYDB_INSTANCE=$(echo "$SELECTED_URI" | sed -n 's|.*/instances/\([^/]*\)$|\1|p')

    echo "✅ Found AlloyDB:"
    echo "   $ALLOYDB_REGION / $ALLOYDB_CLUSTER / $ALLOYDB_INSTANCE"
else
    echo "❌ No AlloyDB instance found"
    echo "Create one first or use shared instance"
    exit 1
fi

read -s -p "Enter DB password: " DB_PASS
echo ""

# ============================================================================
# Step 3: Generate .env
# ============================================================================

echo ""
echo "📄 Generating .env"

cat > "$SCRIPT_DIR/.env" <<EOF
GOOGLE_CLOUD_PROJECT=$PROJECT
GEMINI_API_KEY=$GEMINI_API_KEY

ALLOYDB_REGION=$ALLOYDB_REGION
ALLOYDB_CLUSTER=$ALLOYDB_CLUSTER
ALLOYDB_INSTANCE=$ALLOYDB_INSTANCE

DB_USER=postgres
DB_PASS=$DB_PASS
DB_NAME=postgres
EOF

echo "✅ .env created"

# ============================================================================
# Install Dependencies
# ============================================================================

echo ""
echo "📦 Installing dependencies..."

pip install -q google-generativeai fastapi uvicorn psycopg2-binary python-dotenv

echo "✅ Dependencies installed"

# ============================================================================
# DONE
# ============================================================================

echo ""
echo "━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━"
echo "✅ Setup Complete!"
echo ""
echo "Next:"
echo "  sh run.sh"
echo "━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━"