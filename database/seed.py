"""
Backup seeding script: Execute seed_data.sql for Autonomous Hospital Ops.

Primary path: Run SQL directly in AlloyDB Studio.
This script is for programmatic seeding.

Requires:
- ALLOYDB_INSTANCE_URI or (REGION + CLUSTER + INSTANCE)
- DB_PASS in environment
"""

import base64
import json
import os
import sys
import time
from pathlib import Path

from dotenv import load_dotenv, find_dotenv
import pg8000
from google.cloud.alloydbconnector import Connector

# Load environment variables
load_dotenv(find_dotenv(usecwd=True))

SCRIPT_DIR = Path(__file__).parent
SEED_SQL = SCRIPT_DIR / "seed_data.sql"

# ============================================================================
# Initialize AlloyDB Connector
# ============================================================================

def _init_connector():
    creds = None
    sa_key_b64 = os.environ.get("ALLOYDB_SA_KEY_B64", "")
    sa_key_path = os.environ.get("ALLOYDB_SA_KEY_PATH", "")

    if sa_key_b64:
        from google.oauth2 import service_account
        creds = service_account.Credentials.from_service_account_info(
            json.loads(base64.b64decode(sa_key_b64))
        )
    elif sa_key_path:
        if not os.path.isabs(sa_key_path):
            env_file = find_dotenv(usecwd=True)
            if env_file:
                sa_key_path = os.path.join(os.path.dirname(env_file), sa_key_path)

        if os.path.exists(sa_key_path):
            from google.oauth2 import service_account
            creds = service_account.Credentials.from_service_account_file(sa_key_path)

    return Connector(credentials=creds)

connector = _init_connector()

# ============================================================================
# DB CONNECTION
# ============================================================================

def get_connection():
    inst_uri = os.environ.get("ALLOYDB_INSTANCE_URI", "")

    if not inst_uri:
        project = os.environ.get("ALLOYDB_PROJECT", os.environ.get("GOOGLE_CLOUD_PROJECT", ""))
        region = os.environ.get("ALLOYDB_REGION", "")
        cluster = os.environ.get("ALLOYDB_CLUSTER", "")
        instance = os.environ.get("ALLOYDB_INSTANCE", "")

        if project and region and cluster and instance:
            inst_uri = f"projects/{project}/locations/{region}/clusters/{cluster}/instances/{instance}"
        else:
            print("❌ AlloyDB not configured properly.")
            sys.exit(1)

    return connector.connect(
        inst_uri,
        "pg8000",
        user=os.environ.get("DB_USER", "postgres"),
        password=os.environ.get("DB_PASS", ""),
        db=os.environ.get("DB_NAME", "postgres"),
        ip_type="PUBLIC",
    )

# ============================================================================
# MAIN
# ============================================================================

def main():
    if not os.environ.get("DB_PASS"):
        print("❌ DB_PASS not set")
        sys.exit(1)

    max_retries = 3
    retry_delay = 5

    conn = None

    for attempt in range(1, max_retries + 1):
        try:
            print(f"Connecting to AlloyDB (attempt {attempt})...")
            conn = get_connection()
            print("✅ Connected")
            break
        except Exception as e:
            if attempt < max_retries:
                print(f"Retrying in {retry_delay}s...")
                time.sleep(retry_delay)
            else:
                print("❌ Connection failed")
                print(e)
                sys.exit(1)

    try:
        cursor = conn.cursor()

        # Execute SQL file
        with open(SEED_SQL) as f:
            sql_content = f.read()

        statements = [s.strip() for s in sql_content.split(';') if s.strip()]

        for i, stmt in enumerate(statements):
            lines = [l for l in stmt.split('\n') if l.strip() and not l.strip().startswith('--')]
            if not lines:
                continue

            try:
                cursor.execute(stmt)
                conn.commit()
                print(f"✅ Statement {i+1}/{len(statements)} executed")
            except Exception as e:
                print(f"⚠️ Statement {i+1} failed: {e}")
                conn.rollback()

        # ============================================================================
        # VERIFY (UPDATED FOR HOSPITAL)
        # ============================================================================

        cursor.execute("SELECT COUNT(*) FROM medical_cases")
        count = cursor.fetchone()[0]

        print(f"\n✅ Seed complete. {count} medical cases inserted.")

        cursor.execute("SELECT COUNT(*) FROM medical_cases WHERE case_embedding IS NOT NULL")
        emb_count = cursor.fetchone()[0]

        print(f"   {emb_count} cases have embeddings.")

    except Exception as e:
        print(f"❌ Seed failed: {e}")
        sys.exit(1)

    finally:
        if conn:
            conn.close()
        connector.close()

# ============================================================================
# RUN
# ============================================================================

if __name__ == "__main__":
    main()