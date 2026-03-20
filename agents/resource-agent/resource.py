# Simulated hospital resources (can be replaced with DB later)

ICU_BEDS = ["ICU-1", "ICU-2", "ICU-3"]
DOCTORS = ["Dr. Sharma", "Dr. Mehta", "Dr. Rao"]

def allocate_resource(decision):
    risk = decision.get("risk_level", "LOW")

    if risk == "CRITICAL":
        bed = ICU_BEDS.pop(0) if ICU_BEDS else "NONE"
        doctor = DOCTORS[0] if DOCTORS else "NONE"

        return {
            "status": "ALLOCATED",
            "priority": "IMMEDIATE",
            "doctor": doctor,
            "bed": bed
        }

    elif risk == "HIGH":
        bed = ICU_BEDS.pop(0) if ICU_BEDS else "WAITING"
        doctor = DOCTORS[1] if len(DOCTORS) > 1 else "ANY"

        return {
            "status": "ALLOCATED",
            "priority": "HIGH",
            "doctor": doctor,
            "bed": bed
        }

    elif risk == "MEDIUM":
        return {
            "status": "MONITOR",
            "doctor": "General Physician",
            "bed": "WARD"
        }

    return {
        "status": "STABLE",
        "message": "No immediate resources required"
    }