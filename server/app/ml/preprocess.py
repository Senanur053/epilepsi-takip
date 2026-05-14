"""CHB-MIT EEG veri seti ön işleme modülü.

CHB-MIT veri seti .edf formatında EEG kayıtları içerir.
Bu modül verileri yükler, filtreler ve CNN modeli için uygun
format olan (channels, samples) şeklinde pencereler oluşturur.
"""

import logging
import os
import re
from pathlib import Path

import numpy as np

logger = logging.getLogger(__name__)

SEIZURE_RECORD_PATTERN = re.compile(
    r"File Name:\s*(\S+).*?"
    r"Number of Seizures in File:\s*(\d+)(.*?)(?=File Name:|$)",
    re.DOTALL,
)
SEIZURE_TIME_PATTERN = re.compile(
    r"Seizure\s*\d*\s*Start Time:\s*(\d+)\s*seconds.*?"
    r"Seizure\s*\d*\s*End Time:\s*(\d+)\s*seconds",
    re.DOTALL,
)


def load_chbmit_data(
    data_dir: str,
    window_seconds: int = 4,
    sample_rate: int = 256,
    target_channels: int = 23,
    max_patients: int = 5,
) -> tuple[np.ndarray, np.ndarray]:
    """CHB-MIT veri setini yükler ve pencereler oluşturur.

    Args:
        data_dir: CHB-MIT veri seti kök dizini
        window_seconds: pencere uzunluğu (saniye)
        sample_rate: örnekleme hızı (Hz)
        target_channels: hedef kanal sayısı
        max_patients: en fazla kaç hasta işlenecek

    Returns:
        X: (n_windows, channels, samples) şeklinde numpy dizisi
        y: (n_windows,) etiketler (0=normal, 1=seizure)
    """
    try:
        import mne
        mne.set_log_level("WARNING")
    except ImportError:
        logger.warning("MNE kütüphanesi bulunamadı. Sentetik veri kullanılacak.")
        return _fallback_synthetic(target_channels, window_seconds * sample_rate)

    data_path = Path(data_dir)
    if not data_path.exists():
        logger.warning(f"Veri dizini bulunamadı: {data_dir}. Sentetik veri kullanılacak.")
        return _fallback_synthetic(target_channels, window_seconds * sample_rate)

    all_windows = []
    all_labels = []
    window_samples = window_seconds * sample_rate

    patient_dirs = sorted([d for d in data_path.iterdir() if d.is_dir() and d.name.startswith("chb")])
    patient_dirs = patient_dirs[:max_patients]

    for patient_dir in patient_dirs:
        logger.info(f"Hasta işleniyor: {patient_dir.name}")
        summary_file = patient_dir / f"{patient_dir.name}-summary.txt"

        seizure_periods = _parse_summary(summary_file) if summary_file.exists() else {}

        edf_files = sorted(patient_dir.glob("*.edf"))
        for edf_file in edf_files:
            try:
                raw = mne.io.read_raw_edf(str(edf_file), preload=True, verbose=False)

                if len(raw.ch_names) < target_channels:
                    continue
                raw.pick(raw.ch_names[:target_channels])

                raw.filter(0.5, 50.0, verbose=False)
                raw.notch_filter(60.0, verbose=False)

                data = raw.get_data()
                n_samples_total = data.shape[1]

                seizure_times = seizure_periods.get(edf_file.name, [])
                seizure_mask = np.zeros(n_samples_total, dtype=bool)
                for start_sec, end_sec in seizure_times:
                    start_idx = int(start_sec * sample_rate)
                    end_idx = min(int(end_sec * sample_rate), n_samples_total)
                    seizure_mask[start_idx:end_idx] = True

                for start in range(0, n_samples_total - window_samples, window_samples // 2):
                    end = start + window_samples
                    window = data[:, start:end]

                    if window.shape != (target_channels, window_samples):
                        continue

                    window = (window - window.mean(axis=1, keepdims=True)) / (
                        window.std(axis=1, keepdims=True) + 1e-8
                    )

                    is_seizure = seizure_mask[start:end].mean() > 0.5
                    all_windows.append(window)
                    all_labels.append(1 if is_seizure else 0)

            except Exception as e:
                logger.warning(f"Dosya işlenemedi ({edf_file.name}): {e}")
                continue

    if not all_windows:
        logger.warning("Hiç veri yüklenemedi. Sentetik veri kullanılacak.")
        return _fallback_synthetic(target_channels, window_samples)

    X = np.array(all_windows, dtype=np.float32)
    y = np.array(all_labels, dtype=np.int64)

    logger.info(f"Toplam pencere: {len(X)}, Normal: {np.sum(y == 0)}, Seizure: {np.sum(y == 1)}")
    return X, y


def _parse_summary(summary_path: Path) -> dict[str, list[tuple[int, int]]]:
    """CHB-MIT summary dosyasını parse eder."""
    seizure_periods: dict[str, list[tuple[int, int]]] = {}

    try:
        content = summary_path.read_text()
        for match in SEIZURE_RECORD_PATTERN.finditer(content):
            filename = match.group(1)
            n_seizures = int(match.group(2))
            block = match.group(3)

            if n_seizures > 0:
                times = SEIZURE_TIME_PATTERN.findall(block)
                seizure_periods[filename] = [
                    (int(start), int(end)) for start, end in times
                ]
    except Exception as e:
        logger.warning(f"Summary dosyası okunamadı: {e}")

    return seizure_periods


def _fallback_synthetic(
    n_channels: int, n_timepoints: int
) -> tuple[np.ndarray, np.ndarray]:
    """Veri bulunamazsa küçük sentetik veri seti üretir."""
    from app.ml.train import _generate_synthetic_eeg
    return _generate_synthetic_eeg(n_samples=500, n_channels=n_channels, n_timepoints=n_timepoints)
