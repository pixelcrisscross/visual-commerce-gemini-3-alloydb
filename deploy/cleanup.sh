#!/bin/bash
# Autonomous Hospital Ops - Cleanup Script
# Safely removes all provisioned resources to avoid unexpected billing
# Usage: sh cleanup.sh

set +e

SCRIPT_DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"
REPO_ROOT="$(cd "$SCRIPT_DIR/.." && pwd)"

# Check gcloud
if ! command -v gcloud &>/dev/null; then
    echo "❌ Error: gcloud CLI not found"
    exit 1
fi

echo "🧹 Autonomous Hospital Ops - Cleanup"
echo "===================================="
echo ""
echo "This will DELETE:"
echo "  - AlloyDB cluster (all patient + medical data)"
echo "  - Cloud Run services (hospital system)"
echo ""
read -p "Type 'yes' to confirm: " confirm

if [ "$confirm" != "yes" ]; then
    echo "Cancelled."
    exit 0
fi

# Load .env
if [ -f "$REPO_ROOT/.env" ]; then
    source "$REPO_ROOT/.env"

    [ -z "$ALLOYDB_REGION" ] && ALLOYDB_REGION="us-central1"

    if [ -z "$ALLOYDB_CLUSTER" ]; then
        echo "❌ ALLOYDB_CLUSTER missing"
        exit 1
    fi
else
    echo "❌ No .env found"
    exit 1
fi

# ============================================================================
# Stop services
# ============================================================================
echo ""
echo "🔌 Stopping running services..."

if pgrep -f "uvicorn" > /dev/null; then
    pkill -f uvicorn
    echo "   ✅ Agents stopped"
else
    echo "   ℹ️  No services running"
fi

# ============================================================================
# Delete AlloyDB
# ============================================================================
echo ""
echo "🗑️ Deleting AlloyDB cluster..."

if gcloud alloydb clusters describe "$ALLOYDB_CLUSTER" --region="$ALLOYDB_REGION" &>/dev/null; then
    gcloud alloydb clusters delete "$ALLOYDB_CLUSTER" \
        --region="$ALLOYDB_REGION" \
        --force --quiet
    echo "   ✅ AlloyDB deleted"
else
    echo "   ℹ️  Cluster not found"
fi

# ============================================================================
# Delete Cloud Run Service
# ============================================================================
echo ""
echo "🗑️ Removing Cloud Run services..."

SERVICE_NAME="autonomous-hospital-demo"

if gcloud run services describe "$SERVICE_NAME" --region="$ALLOYDB_REGION" &>/dev/null; then
    gcloud run services delete "$SERVICE_NAME" \
        --region="$ALLOYDB_REGION" \
        --quiet
    echo "   ✅ $SERVICE_NAME deleted"
else
    echo "   ℹ️  Service not found"
fi

# ============================================================================
# Optional local cleanup
# ============================================================================
echo ""
echo "━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━"
echo "🗂️ Local files you can remove:"
echo "   - logs/"
echo "   - .env"
echo "━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━"

read -p "Remove local files? (y/N): " -n 1 -r
echo ""

if [[ $REPLY =~ ^[Yy]$ ]]; then
    [ -d "$REPO_ROOT/logs" ] && rm -rf "$REPO_ROOT/logs" && echo "   ✅ logs removed"
    [ -f "$REPO_ROOT/.env" ] && rm -f "$REPO_ROOT/.env" && echo "   ✅ .env removed"
    echo "✅ Local cleanup done"
else
    echo "Skipped local cleanup"
fi

echo ""
echo "✅ Cleanup complete!"
echo ""
echo "💡 Optional:"
echo "gcloud projects delete $GOOGLE_CLOUD_PROJECT"