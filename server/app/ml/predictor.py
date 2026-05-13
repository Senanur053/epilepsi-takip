"""EEG tahmin servisi - eğitilmiş CNN modelini yükler ve tahmin yapar."""

import logging
import os

import numpy as np
import torch

from app.config import settings
from app.ml.cnn_model import SeizureDetectionCNN

logger = logging.getLogger(__name__)


class EEGPredictor:
    """Singleton EEG tahmin servisi."""

    _instance = None

    def __init__(self):
        self.model: SeizureDetectionCNN | None = None
        self.device = torch.device("cuda" if torch.cuda.is_available() else "cpu")
        self._load_model()

    @classmethod
    def get_instance(cls) -> "EEGPredictor":
        if cls._instance is None:
            cls._instance = cls()
        return cls._instance

    def _load_model(self) -> None:
        """Eğitilmiş modeli yükler."""
        model_path = settings.MODEL_PATH
        if not os.path.exists(model_path):
            logger.warning(
                f"Model dosyası bulunamadı: {model_path}. "
                "Varsayılan ağırlıklarla başlatılıyor."
            )
            self.model = SeizureDetectionCNN().to(self.device)
            return

        try:
            checkpoint = torch.load(model_path, map_location=self.device, weights_only=True)
            self.model = SeizureDetectionCNN(
                n_channels=checkpoint.get("n_channels", 23),
                n_samples=checkpoint.get("n_samples", 1024),
                n_classes=checkpoint.get("n_classes", 2),
            ).to(self.device)
            self.model.load_state_dict(checkpoint["model_state_dict"])
            self.model.eval()
            logger.info(
                f"Model yüklendi: {model_path} "
                f"(val_acc={checkpoint.get('best_val_acc', 'N/A')})"
            )
        except Exception as e:
            logger.error(f"Model yüklenemedi: {e}. Varsayılan ağırlıklarla başlatılıyor.")
            self.model = SeizureDetectionCNN().to(self.device)

    def predict(self, eeg_data: np.ndarray) -> dict:
        """EEG verisinden nöbet tahmini yapar.

        Args:
            eeg_data: (channels, samples) veya (1, channels, samples) şeklinde numpy dizisi

        Returns:
            {"prediction": "normal"|"seizure", "confidence": float, "risk_level": str}
        """
        if self.model is None:
            return {
                "prediction": "unknown",
                "confidence": 0.0,
                "risk_level": "unknown",
            }

        if eeg_data.ndim == 2:
            eeg_data = eeg_data[np.newaxis, :]

        eeg_data = (eeg_data - eeg_data.mean(axis=2, keepdims=True)) / (
            eeg_data.std(axis=2, keepdims=True) + 1e-8
        )

        tensor = torch.FloatTensor(eeg_data).to(self.device)

        self.model.eval()
        with torch.no_grad():
            probs = self.model.predict_proba(tensor)
            seizure_prob = probs[0, 1].item()
            prediction = "seizure" if seizure_prob > 0.5 else "normal"
            confidence = seizure_prob if prediction == "seizure" else 1 - seizure_prob

        risk_level = _get_risk_level(seizure_prob)

        return {
            "prediction": prediction,
            "confidence": round(confidence, 4),
            "risk_level": risk_level,
        }


def _get_risk_level(seizure_probability: float) -> str:
    if seizure_probability >= 0.8:
        return "critical"
    elif seizure_probability >= 0.6:
        return "high"
    elif seizure_probability >= 0.3:
        return "medium"
    return "low"
