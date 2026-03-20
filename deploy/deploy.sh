#!/bin/bash
# ============================================================================
# deploy.sh — One-command Cloud Run deployment
# Autonomous Hospital Ops System
# ============================================================================

set -e

SCRIPT_DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"
REPO_ROOT="$(cd "$SCRIPT_DIR/.." && pwd)"

echo ""
echo "╔════════════════════════════════════════════════════════╗"
echo "║  🚀 Deploy Autonomous Hospital Ops to Cloud Run       ║"
echo "║  Gemini Vision + AlloyDB AI + Multi-Agent System      ║"
echo "║  GDGoC- VTU BUILD WITH AI                             ║"
echo "╚════════════════════════════════════════════════════════╝"
echo ""

# ── Load .env ────────────────────────────────────────────────
if [ -f "$REPO_ROOT/.env" ]; then
    echo "📄 Loading configuration from .env..."
    set -a
    source "$REPO_ROOT/.env"
    set +a
    echo "✅ Configuration loaded"
else
    echo "❌ No .env file found. Run 'sh setup.sh' first."
    exit 1
fi

# ── Validate required variables ──────────────────────────────
MISSING=0

if [ -z "$GEMINI_API_KEY" ]; then
    echo "❌ GEMINI_API_KEY not set"
    MISSING=1
fi

if [ -z "$GOOGLE_CLOUD_PROJECT" ]; then
    echo "❌ GOOGLE_CLOUD_PROJECT not set"
    MISSING=1
fi

if [ -z "$ALLOYDB_REGION" ] || [ -z "$ALLOYDB_CLUSTER" ] || [ -z "$ALLOYDB_INSTANCE" ]; then
    echo "❌ AlloyDB config missing"
    MISSING=1
fi

if [ -z "$DB_PASS" ]; then
    echo "❌ DB_PASS not set"
    MISSING=1
fi

if [ "$MISSING" -eq 1 ]; then
    echo ""
    echo "Run 'sh setup.sh' first."
    exit 1
fi

echo ""

# ── Prompt for deployer name ─────────────────────────────────
echo "Optional: Your name will appear in the dashboard."
read -p "Enter your name: " DEPLOYER_NAME
echo ""

# ── Deployment config ───────────────────────────────────────
PROJECT_ID="$GOOGLE_CLOUD_PROJECT"
REGION="${ALLOYDB_REGION:-us-central1}"
SERVICE_NAME="autonomous-hospital-demo"

echo "📋 Deployment Summary:"
echo "   Project:  $PROJECT_ID"
echo "   Region:   $REGION"
echo "   Service:  $SERVICE_NAME"
echo "   Builder:  ${DEPLOYER_NAME:-Anonymous}"
echo ""

read -p "Deploy now? (Y/n): " CONFIRM
if [[ "$CONFIRM" =~ ^[Nn]$ ]]; then
    echo "Deployment cancelled."
    exit 0
fi

echo ""
echo "☁️ Deploying to Cloud Run..."
echo ""

# ── Enable APIs ─────────────────────────────────────────────
echo "🔧 Enabling APIs..."
gcloud services enable run.googleapis.com \
                       cloudbuild.googleapis.com \
                       artifactregistry.googleapis.com \
    --project "$PROJECT_ID" --quiet

# ── IAM roles ──────────────────────────────────────────────
echo "🔑 Setting IAM roles..."

PROJECT_NUMBER=$(gcloud projects describe "$PROJECT_ID" --format="value(projectNumber)")
SA_EMAIL="${PROJECT_NUMBER}-compute@developer.gserviceaccount.com"

gcloud projects add-iam-policy-binding "$PROJECT_ID" \
    --member="serviceAccount:$SA_EMAIL" \
    --role="roles/run.builder" \
    --quiet 2>/dev/null || true

# AlloyDB IAM
ALLOYDB_TARGET_PROJECT="${ALLOYDB_PROJECT:-$PROJECT_ID}"

if [ "$ALLOYDB_TARGET_PROJECT" = "$PROJECT_ID" ]; then
    gcloud projects add-iam-policy-binding "$PROJECT_ID" \
        --member="serviceAccount:$SA_EMAIL" \
        --role="roles/alloydb.client" \
        --quiet 2>/dev/null || true
fi

echo "✅ IAM configured"
echo ""

# ── Encode SA key (if exists) ───────────────────────────────
SA_KEY_B64=""
if [ -n "$ALLOYDB_SA_KEY_PATH" ] && [ -f "$ALLOYDB_SA_KEY_PATH" ]; then
    echo "📦 Encoding SA key..."
    SA_KEY_B64=$(base64 < "$ALLOYDB_SA_KEY_PATH" | tr -d '\n')
fi

# ── Deploy ─────────────────────────────────────────────────
gcloud run deploy "$SERVICE_NAME" \
    --source "$REPO_ROOT" \
    --project "$PROJECT_ID" \
    --region "$REGION" \
    --platform managed \
    --allow-unauthenticated \
    --memory 1Gi \
    --timeout 300 \
    --set-env-vars \
DEPLOYER_NAME="$DEPLOYER_NAME",\
GEMINI_API_KEY="$GEMINI_API_KEY",\
GOOGLE_CLOUD_PROJECT="$PROJECT_ID",\
ALLOYDB_PROJECT="${ALLOYDB_PROJECT:-}",\
ALLOYDB_SA_KEY_B64="${SA_KEY_B64}",\
ALLOYDB_REGION="$ALLOYDB_REGION",\
ALLOYDB_CLUSTER="$ALLOYDB_CLUSTER",\
ALLOYDB_INSTANCE="$ALLOYDB_INSTANCE",\
DB_USER="${DB_USER:-postgres}",\
DB_PASS="$DB_PASS",\
DB_NAME="${DB_NAME:-postgres}",\
ALLOYDB_IP_TYPE=PUBLIC

# ── Get URL ────────────────────────────────────────────────
SERVICE_URL=$(gcloud run services describe "$SERVICE_NAME" \
    --project "$PROJECT_ID" \
    --region "$REGION" \
    --format="value(status.url)")

echo ""
echo "╔════════════════════════════════════════════════════════╗"
echo "║  ✅ Deployment Complete!                              ║"
echo "╠════════════════════════════════════════════════════════╣"
echo "║                                                        ║"
echo "   🌐 $SERVICE_URL"
echo "║                                                        ║"
echo "║  Autonomous Hospital System is LIVE 🚀                 ║"
echo "╚════════════════════════════════════════════════════════╝"
echo ""