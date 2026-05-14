"""Push notification servisi (Firebase Cloud Messaging)."""

import logging

from sqlalchemy import select
from sqlalchemy.ext.asyncio import AsyncSession

from app.models.user import User
from app.models.patient import PatientProfile

logger = logging.getLogger(__name__)


async def send_seizure_alert_notification(
    db: AsyncSession,
    patient_id: int,
    alert_message: str,
    severity: str,
) -> list[str]:
    """Hasta yakını ve doktora epilepsi uyarı bildirimi gönderir."""
    result = await db.execute(
        select(PatientProfile).where(PatientProfile.id == patient_id)
    )
    profile = result.scalar_one_or_none()
    if not profile:
        return []

    notified_users: list[str] = []
    notify_user_ids = []

    if profile.caregiver_id:
        notify_user_ids.append(profile.caregiver_id)
    if profile.doctor_id:
        notify_user_ids.append(profile.doctor_id)

    for uid in notify_user_ids:
        user_result = await db.execute(select(User).where(User.id == uid))
        user = user_result.scalar_one_or_none()
        if user and user.fcm_token:
            try:
                _send_fcm_notification(
                    token=user.fcm_token,
                    title=f"⚠️ Epilepsi Uyarısı - {severity.upper()}",
                    body=alert_message,
                    data={
                        "type": "seizure_alert",
                        "patient_id": str(patient_id),
                        "severity": severity,
                    },
                )
                notified_users.append(user.full_name)
            except Exception as e:
                logger.error(f"FCM bildirim hatası ({user.email}): {e}")

    return notified_users


def _send_fcm_notification(
    token: str, title: str, body: str, data: dict | None = None
) -> None:
    """Firebase Cloud Messaging ile bildirim gönderir.

    Production'da firebase_admin SDK kullanılır.
    Şimdilik loglama yapıyoruz.
    """
    logger.info(f"FCM Bildirim -> token={token[:20]}... | {title}: {body}")
