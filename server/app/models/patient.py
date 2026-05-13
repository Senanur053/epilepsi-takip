from datetime import datetime

from sqlalchemy import String, Integer, Float, ForeignKey, DateTime, Text, func, Boolean
from sqlalchemy.orm import Mapped, mapped_column, relationship

from app.database import Base


class PatientProfile(Base):
    __tablename__ = "patient_profiles"

    id: Mapped[int] = mapped_column(primary_key=True, autoincrement=True)
    user_id: Mapped[int] = mapped_column(ForeignKey("users.id"), unique=True)
    age: Mapped[int | None] = mapped_column(Integer, nullable=True)
    gender: Mapped[str | None] = mapped_column(String(10), nullable=True)
    diagnosis: Mapped[str | None] = mapped_column(String(500), nullable=True)
    medications: Mapped[str | None] = mapped_column(Text, nullable=True)
    doctor_id: Mapped[int | None] = mapped_column(ForeignKey("users.id"), nullable=True)
    caregiver_id: Mapped[int | None] = mapped_column(ForeignKey("users.id"), nullable=True)

    user: Mapped["User"] = relationship(
        back_populates="patient_profile", foreign_keys=[user_id]
    )
    doctor: Mapped["User | None"] = relationship(foreign_keys=[doctor_id])
    caregiver: Mapped["User | None"] = relationship(foreign_keys=[caregiver_id])
    health_records: Mapped[list["HealthRecord"]] = relationship(back_populates="patient")
    seizure_alerts: Mapped[list["SeizureAlert"]] = relationship(back_populates="patient")


class HealthRecord(Base):
    __tablename__ = "health_records"

    id: Mapped[int] = mapped_column(primary_key=True, autoincrement=True)
    patient_id: Mapped[int] = mapped_column(ForeignKey("patient_profiles.id"))
    timestamp: Mapped[datetime] = mapped_column(
        DateTime(timezone=True), server_default=func.now()
    )
    heart_rate: Mapped[float | None] = mapped_column(Float, nullable=True)
    stress_level: Mapped[float | None] = mapped_column(Float, nullable=True)
    sleep_hours: Mapped[float | None] = mapped_column(Float, nullable=True)
    seizure_risk_score: Mapped[float | None] = mapped_column(Float, nullable=True)
    notes: Mapped[str | None] = mapped_column(Text, nullable=True)
    eeg_prediction: Mapped[str | None] = mapped_column(String(50), nullable=True)
    eeg_confidence: Mapped[float | None] = mapped_column(Float, nullable=True)

    patient: Mapped["PatientProfile"] = relationship(back_populates="health_records")


class SeizureAlert(Base):
    __tablename__ = "seizure_alerts"

    id: Mapped[int] = mapped_column(primary_key=True, autoincrement=True)
    patient_id: Mapped[int] = mapped_column(ForeignKey("patient_profiles.id"))
    timestamp: Mapped[datetime] = mapped_column(
        DateTime(timezone=True), server_default=func.now()
    )
    alert_type: Mapped[str] = mapped_column(String(50))  # "model_prediction", "manual", "sensor"
    severity: Mapped[str] = mapped_column(String(20))  # "low", "medium", "high", "critical"
    message: Mapped[str | None] = mapped_column(Text, nullable=True)
    latitude: Mapped[float | None] = mapped_column(Float, nullable=True)
    longitude: Mapped[float | None] = mapped_column(Float, nullable=True)
    is_acknowledged: Mapped[bool] = mapped_column(Boolean, default=False)
    acknowledged_by: Mapped[int | None] = mapped_column(ForeignKey("users.id"), nullable=True)

    patient: Mapped["PatientProfile"] = relationship(back_populates="seizure_alerts")
