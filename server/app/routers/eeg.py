"""EEG veri analizi ve tahmin endpoint'leri."""

import numpy as np
from fastapi import APIRouter, Depends, HTTPException
from sqlalchemy import select
from sqlalchemy.ext.asyncio import AsyncSession

from app.database import get_db
from app.models.user import User, UserRole
from app.models.patient import PatientProfile, HealthRecord, SeizureAlert
from app.schemas.patient import EEGPredictionRequest, EEGPredictionResponse
from app.services.auth import get_current_user
from app.services.notification import send_seizure_alert_notification
from app.ml.predictor import EEGPredictor

router = APIRouter(prefix="/api/eeg", tags=["EEG Analiz"])


@router.post("/predict", response_model=EEGPredictionResponse)
async def predict_seizure(
    data: EEGPredictionRequest,
    current_user: User = Depends(get_current_user),
    db: AsyncSession = Depends(get_db),
):
    """EEG verisinden nöbet tahmini yapar.

    Girdi: 23 kanal x N örnek (en az 1024 örnek = 4 saniye @ 256Hz)
    Çıktı: tahmin sonucu, güven skoru ve risk seviyesi
    """
    try:
        eeg_array = np.array(data.channel_data, dtype=np.float32)
    except (ValueError, TypeError) as e:
        raise HTTPException(status_code=400, detail=f"Geçersiz EEG verisi: {e}")

    if eeg_array.ndim != 2:
        raise HTTPException(
            status_code=400,
            detail="EEG verisi 2 boyutlu olmalı (channels x samples)",
        )

    if eeg_array.shape[0] != 23:
        raise HTTPException(
            status_code=400,
            detail=f"23 kanal bekleniyor, {eeg_array.shape[0]} kanal alındı",
        )

    if eeg_array.shape[1] < 1024:
        raise HTTPException(
            status_code=400,
            detail=f"En az 1024 örnek bekleniyor, {eeg_array.shape[1]} alındı",
        )

    eeg_array = eeg_array[:, :1024]

    predictor = EEGPredictor.get_instance()
    result = predictor.predict(eeg_array)

    if result["prediction"] == "seizure" and result["confidence"] > 0.6:
        profile_result = await db.execute(
            select(PatientProfile).where(PatientProfile.user_id == current_user.id)
        )
        profile = profile_result.scalar_one_or_none()

        if profile:
            alert = SeizureAlert(
                patient_id=profile.id,
                alert_type="model_prediction",
                severity=result["risk_level"],
                message=f"CNN modeli nöbet tespit etti (güven: {result['confidence']:.1%})",
            )
            db.add(alert)

            health_record = HealthRecord(
                patient_id=profile.id,
                seizure_risk_score=result["confidence"],
                eeg_prediction=result["prediction"],
                eeg_confidence=result["confidence"],
            )
            db.add(health_record)
            await db.commit()

            await send_seizure_alert_notification(
                db,
                profile.id,
                f"⚠️ CNN modeli nöbet tespit etti! Güven: {result['confidence']:.1%}",
                result["risk_level"],
            )

    return EEGPredictionResponse(**result)


@router.get("/model-info")
async def get_model_info():
    """Model bilgilerini döndürür."""
    predictor = EEGPredictor.get_instance()
    model = predictor.model
    total_params = sum(p.numel() for p in model.parameters()) if model else 0

    return {
        "model_type": "SeizureDetectionCNN",
        "dataset": "CHB-MIT Scalp EEG",
        "input_channels": 23,
        "input_samples": 1024,
        "sample_rate_hz": 256,
        "window_seconds": 4,
        "total_parameters": total_params,
        "device": str(predictor.device),
    }
