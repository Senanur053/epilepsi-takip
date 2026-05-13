from datetime import datetime

from pydantic import BaseModel


class PatientProfileCreate(BaseModel):
    age: int | None = None
    gender: str | None = None
    diagnosis: str | None = None
    medications: str | None = None


class PatientProfileUpdate(BaseModel):
    age: int | None = None
    gender: str | None = None
    diagnosis: str | None = None
    medications: str | None = None
    doctor_id: int | None = None
    caregiver_id: int | None = None


class PatientProfileResponse(BaseModel):
    id: int
    user_id: int
    age: int | None
    gender: str | None
    diagnosis: str | None
    medications: str | None
    doctor_id: int | None
    caregiver_id: int | None

    model_config = {"from_attributes": True}


class HealthRecordCreate(BaseModel):
    heart_rate: float | None = None
    stress_level: float | None = None
    sleep_hours: float | None = None
    notes: str | None = None


class HealthRecordResponse(BaseModel):
    id: int
    patient_id: int
    timestamp: datetime
    heart_rate: float | None
    stress_level: float | None
    sleep_hours: float | None
    seizure_risk_score: float | None
    notes: str | None
    eeg_prediction: str | None
    eeg_confidence: float | None

    model_config = {"from_attributes": True}


class SeizureAlertCreate(BaseModel):
    alert_type: str = "manual"
    severity: str = "medium"
    message: str | None = None
    latitude: float | None = None
    longitude: float | None = None


class SeizureAlertResponse(BaseModel):
    id: int
    patient_id: int
    timestamp: datetime
    alert_type: str
    severity: str
    message: str | None
    latitude: float | None
    longitude: float | None
    is_acknowledged: bool
    acknowledged_by: int | None

    model_config = {"from_attributes": True}


class EEGPredictionRequest(BaseModel):
    """EEG verisi gönderme isteği"""
    channel_data: list[list[float]]  # [channels x samples]


class EEGPredictionResponse(BaseModel):
    prediction: str  # "seizure" veya "normal"
    confidence: float
    risk_level: str  # "low", "medium", "high", "critical"


class DashboardResponse(BaseModel):
    patient_name: str
    latest_health: HealthRecordResponse | None
    recent_alerts: list[SeizureAlertResponse]
    seizure_count_last_7_days: int
    current_risk_level: str
