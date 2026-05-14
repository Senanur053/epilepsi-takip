"""Hasta profili ve sağlık kaydı endpoint'leri."""

from datetime import datetime, timedelta, timezone

from fastapi import APIRouter, Depends, HTTPException, status
from sqlalchemy import select, func
from sqlalchemy.ext.asyncio import AsyncSession
from sqlalchemy.orm import selectinload

from app.database import get_db
from app.models.user import User, UserRole
from app.models.patient import PatientProfile, HealthRecord, SeizureAlert
from app.schemas.patient import (
    PatientProfileCreate,
    PatientProfileUpdate,
    PatientProfileResponse,
    HealthRecordCreate,
    HealthRecordResponse,
    SeizureAlertCreate,
    SeizureAlertResponse,
    DashboardResponse,
)
from app.services.auth import get_current_user
from app.services.notification import send_seizure_alert_notification

router = APIRouter(prefix="/api/patients", tags=["Hasta Yönetimi"])


@router.get("/profile", response_model=PatientProfileResponse)
async def get_my_profile(
    current_user: User = Depends(get_current_user),
    db: AsyncSession = Depends(get_db),
):
    """Hastanın kendi profilini getirir."""
    if current_user.role != UserRole.PATIENT:
        raise HTTPException(status_code=403, detail="Bu işlem sadece hastalar için")

    result = await db.execute(
        select(PatientProfile).where(PatientProfile.user_id == current_user.id)
    )
    profile = result.scalar_one_or_none()
    if not profile:
        raise HTTPException(status_code=404, detail="Profil bulunamadı")
    return PatientProfileResponse.model_validate(profile)


@router.put("/profile", response_model=PatientProfileResponse)
async def update_profile(
    data: PatientProfileUpdate,
    current_user: User = Depends(get_current_user),
    db: AsyncSession = Depends(get_db),
):
    """Hasta profilini günceller."""
    result = await db.execute(
        select(PatientProfile).where(PatientProfile.user_id == current_user.id)
    )
    profile = result.scalar_one_or_none()
    if not profile:
        raise HTTPException(status_code=404, detail="Profil bulunamadı")

    for field, value in data.model_dump(exclude_unset=True).items():
        setattr(profile, field, value)

    db.add(profile)
    await db.commit()
    await db.refresh(profile)
    return PatientProfileResponse.model_validate(profile)


@router.post("/health-records", response_model=HealthRecordResponse, status_code=201)
async def create_health_record(
    data: HealthRecordCreate,
    current_user: User = Depends(get_current_user),
    db: AsyncSession = Depends(get_db),
):
    """Yeni sağlık kaydı oluşturur."""
    result = await db.execute(
        select(PatientProfile).where(PatientProfile.user_id == current_user.id)
    )
    profile = result.scalar_one_or_none()
    if not profile:
        raise HTTPException(status_code=404, detail="Hasta profili bulunamadı")

    record = HealthRecord(
        patient_id=profile.id,
        heart_rate=data.heart_rate,
        stress_level=data.stress_level,
        sleep_hours=data.sleep_hours,
        notes=data.notes,
    )
    db.add(record)
    await db.commit()
    await db.refresh(record)
    return HealthRecordResponse.model_validate(record)


@router.get("/health-records", response_model=list[HealthRecordResponse])
async def get_health_records(
    limit: int = 20,
    current_user: User = Depends(get_current_user),
    db: AsyncSession = Depends(get_db),
):
    """Sağlık kayıtlarını getirir."""
    result = await db.execute(
        select(PatientProfile).where(PatientProfile.user_id == current_user.id)
    )
    profile = result.scalar_one_or_none()
    if not profile:
        raise HTTPException(status_code=404, detail="Hasta profili bulunamadı")

    records = await db.execute(
        select(HealthRecord)
        .where(HealthRecord.patient_id == profile.id)
        .order_by(HealthRecord.timestamp.desc())
        .limit(limit)
    )
    return [HealthRecordResponse.model_validate(r) for r in records.scalars().all()]


@router.post("/alerts", response_model=SeizureAlertResponse, status_code=201)
async def create_seizure_alert(
    data: SeizureAlertCreate,
    current_user: User = Depends(get_current_user),
    db: AsyncSession = Depends(get_db),
):
    """Epilepsi uyarısı oluşturur ve ilgili kişilere bildirim gönderir."""
    result = await db.execute(
        select(PatientProfile).where(PatientProfile.user_id == current_user.id)
    )
    profile = result.scalar_one_or_none()
    if not profile:
        raise HTTPException(status_code=404, detail="Hasta profili bulunamadı")

    alert = SeizureAlert(
        patient_id=profile.id,
        alert_type=data.alert_type,
        severity=data.severity,
        message=data.message,
        latitude=data.latitude,
        longitude=data.longitude,
    )
    db.add(alert)
    await db.commit()
    await db.refresh(alert)

    alert_msg = data.message or f"{current_user.full_name} için epilepsi uyarısı!"
    await send_seizure_alert_notification(db, profile.id, alert_msg, data.severity)

    return SeizureAlertResponse.model_validate(alert)


@router.get("/alerts", response_model=list[SeizureAlertResponse])
async def get_alerts(
    limit: int = 20,
    current_user: User = Depends(get_current_user),
    db: AsyncSession = Depends(get_db),
):
    """Uyarıları getirir."""
    result = await db.execute(
        select(PatientProfile).where(PatientProfile.user_id == current_user.id)
    )
    profile = result.scalar_one_or_none()
    if not profile:
        raise HTTPException(status_code=404, detail="Hasta profili bulunamadı")

    alerts = await db.execute(
        select(SeizureAlert)
        .where(SeizureAlert.patient_id == profile.id)
        .order_by(SeizureAlert.timestamp.desc())
        .limit(limit)
    )
    return [SeizureAlertResponse.model_validate(a) for a in alerts.scalars().all()]


@router.put("/alerts/{alert_id}/acknowledge")
async def acknowledge_alert(
    alert_id: int,
    current_user: User = Depends(get_current_user),
    db: AsyncSession = Depends(get_db),
):
    """Uyarıyı onaylar (doktor veya hasta yakını)."""
    result = await db.execute(select(SeizureAlert).where(SeizureAlert.id == alert_id))
    alert = result.scalar_one_or_none()
    if not alert:
        raise HTTPException(status_code=404, detail="Uyarı bulunamadı")

    alert.is_acknowledged = True
    alert.acknowledged_by = current_user.id
    db.add(alert)
    await db.commit()
    return {"message": "Uyarı onaylandı"}


@router.get("/dashboard/{patient_user_id}", response_model=DashboardResponse)
async def get_patient_dashboard(
    patient_user_id: int,
    current_user: User = Depends(get_current_user),
    db: AsyncSession = Depends(get_db),
):
    """Hasta dashboard bilgilerini getirir (doktor ve hasta yakını erişebilir)."""
    result = await db.execute(
        select(PatientProfile).where(PatientProfile.user_id == patient_user_id)
    )
    profile = result.scalar_one_or_none()
    if not profile:
        raise HTTPException(status_code=404, detail="Hasta bulunamadı")

    if current_user.role == UserRole.PATIENT and current_user.id != patient_user_id:
        raise HTTPException(status_code=403, detail="Yetkisiz erişim")
    if current_user.role == UserRole.CAREGIVER and profile.caregiver_id != current_user.id:
        raise HTTPException(status_code=403, detail="Bu hastaya erişim yetkiniz yok")
    if current_user.role == UserRole.DOCTOR and profile.doctor_id != current_user.id:
        raise HTTPException(status_code=403, detail="Bu hastaya erişim yetkiniz yok")

    user_result = await db.execute(select(User).where(User.id == patient_user_id))
    patient_user = user_result.scalar_one()

    latest_health_result = await db.execute(
        select(HealthRecord)
        .where(HealthRecord.patient_id == profile.id)
        .order_by(HealthRecord.timestamp.desc())
        .limit(1)
    )
    latest_health = latest_health_result.scalar_one_or_none()

    seven_days_ago = datetime.now(timezone.utc) - timedelta(days=7)
    alerts_result = await db.execute(
        select(SeizureAlert)
        .where(SeizureAlert.patient_id == profile.id)
        .order_by(SeizureAlert.timestamp.desc())
        .limit(10)
    )
    recent_alerts = alerts_result.scalars().all()

    seizure_count_result = await db.execute(
        select(func.count(SeizureAlert.id))
        .where(
            SeizureAlert.patient_id == profile.id,
            SeizureAlert.timestamp >= seven_days_ago,
        )
    )
    seizure_count = seizure_count_result.scalar() or 0

    risk_level = "low"
    if latest_health and latest_health.seizure_risk_score:
        score = latest_health.seizure_risk_score
        if score >= 0.8:
            risk_level = "critical"
        elif score >= 0.6:
            risk_level = "high"
        elif score >= 0.3:
            risk_level = "medium"

    return DashboardResponse(
        patient_name=patient_user.full_name,
        latest_health=HealthRecordResponse.model_validate(latest_health) if latest_health else None,
        recent_alerts=[SeizureAlertResponse.model_validate(a) for a in recent_alerts],
        seizure_count_last_7_days=seizure_count,
        current_risk_level=risk_level,
    )
