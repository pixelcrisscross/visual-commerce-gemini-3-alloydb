-- ============================================================
-- Autonomous Hospital Ops - Database Schema & Seed Data
-- Run these statements in AlloyDB Studio (one block at a time)
-- ============================================================

-- ============================================================
-- STEP 1: Enable Required Extensions
-- ============================================================

CREATE EXTENSION IF NOT EXISTS google_ml_integration CASCADE;
CREATE EXTENSION IF NOT EXISTS vector;
CREATE EXTENSION IF NOT EXISTS alloydb_scann CASCADE;

-- ============================================================
-- STEP 2: Create Medical Cases Table
-- ============================================================

DROP TABLE IF EXISTS medical_cases;

CREATE TABLE medical_cases (
    id SERIAL PRIMARY KEY,
    symptom TEXT NOT NULL,
    diagnosis TEXT NOT NULL,
    severity TEXT,
    recommended_action TEXT,
    case_embedding vector(768)
);

-- ============================================================
-- STEP 3: Insert Sample Medical Data
-- ============================================================

INSERT INTO medical_cases (symptom, diagnosis, severity, recommended_action) VALUES
('low oxygen levels, breathing difficulty', 'Respiratory Failure', 'CRITICAL', 'Immediate ventilator support'),
('high heart rate above 120 bpm', 'Tachycardia', 'HIGH', 'Continuous cardiac monitoring'),
('low blood pressure, dizziness', 'Hypotension', 'HIGH', 'Administer IV fluids immediately'),
('severe chest pain, sweating', 'Heart Attack', 'CRITICAL', 'Emergency cardiology intervention'),
('high fever, body aches', 'Viral Infection', 'MEDIUM', 'Administer antipyretics and rest'),
('unconscious patient, no response', 'Severe Trauma or Coma', 'CRITICAL', 'Immediate ICU admission'),
('shortness of breath, wheezing', 'Asthma Attack', 'HIGH', 'Provide bronchodilator and oxygen'),
('persistent cough, fever', 'Pneumonia', 'HIGH', 'Start antibiotics and oxygen therapy'),
('low oxygen during sleep', 'Sleep Apnea', 'MEDIUM', 'CPAP therapy recommended'),
('irregular heartbeat', 'Arrhythmia', 'HIGH', 'ECG monitoring and medication'),
('confusion, slurred speech', 'Stroke', 'CRITICAL', 'Immediate neurological intervention'),
('high blood sugar, fatigue', 'Diabetes Hyperglycemia', 'MEDIUM', 'Administer insulin'),
('low blood sugar, sweating', 'Hypoglycemia', 'HIGH', 'Give glucose immediately'),
('swelling in legs, fatigue', 'Heart Failure', 'HIGH', 'Diuretics and monitoring'),
('burn injury, skin damage', 'Thermal Burn', 'HIGH', 'Cool area and dress wound');

-- ============================================================
-- STEP 4: Grant Embedding Permission
-- ============================================================

GRANT EXECUTE ON FUNCTION embedding TO postgres;

-- ============================================================
-- STEP 5: Generate Vector Embeddings
-- ============================================================

UPDATE medical_cases
SET case_embedding = ai.embedding(
    'text-embedding-005',
    symptom || '. ' || diagnosis || '. ' || recommended_action
)::vector
WHERE case_embedding IS NULL;

-- ============================================================
-- STEP 6: Create ScaNN Index
-- ============================================================

SET scann.allow_blocked_operations = true;

CREATE INDEX IF NOT EXISTS idx_medical_scann
ON medical_cases USING scann (case_embedding cosine)
WITH (num_leaves=5, quantizer='sq8');

-- ============================================================
-- VERIFY
-- ============================================================

SELECT symptom, diagnosis, severity,
       (case_embedding IS NOT NULL) as has_embedding
FROM medical_cases
ORDER BY id;