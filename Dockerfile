FROM python:3.12-slim

WORKDIR /app

# Copy entire project
COPY . .

# Install dependencies for ALL agents + frontend
RUN pip install --no-cache-dir \
    -r agents/patient-agent/requirements.txt \
    -r agents/medical-agent/requirements.txt \
    -r agents/decision-agent/requirements.txt \
    -r agents/resource-agent/requirements.txt \
    -r frontend/requirements.txt \
    google-genai

# Expose frontend (control tower)
EXPOSE 8080

# Start all services
CMD ["sh", "deploy/start.sh"]