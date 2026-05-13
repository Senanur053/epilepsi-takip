"""CHB-MIT EEG veri seti üzerinde CNN modeli eğitim scripti.

CHB-MIT veri seti: https://physionet.org/content/chbmit/1.0.0/
- 23 kanal EEG verisi
- 256 Hz örnekleme hızı
- 22 hasta, toplam ~960 saat kayıt
- Nöbet ve normal bölüm etiketleri

Kullanım:
    python -m app.ml.train --data_dir ./app/ml/data --epochs 50
"""

import argparse
import logging
import os
from pathlib import Path

import numpy as np
import torch
import torch.nn as nn
from torch.utils.data import DataLoader, TensorDataset, random_split
from sklearn.metrics import classification_report, confusion_matrix

from app.ml.cnn_model import SeizureDetectionCNN
from app.ml.preprocess import load_chbmit_data

logging.basicConfig(level=logging.INFO, format="%(asctime)s - %(levelname)s - %(message)s")
logger = logging.getLogger(__name__)


def create_dataloader(
    X: np.ndarray, y: np.ndarray, batch_size: int = 32, val_split: float = 0.2
) -> tuple[DataLoader, DataLoader]:
    """Numpy dizilerinden train/val DataLoader oluşturur."""
    X_tensor = torch.FloatTensor(X)
    y_tensor = torch.LongTensor(y)
    dataset = TensorDataset(X_tensor, y_tensor)

    val_size = int(len(dataset) * val_split)
    train_size = len(dataset) - val_size
    train_dataset, val_dataset = random_split(dataset, [train_size, val_size])

    train_loader = DataLoader(train_dataset, batch_size=batch_size, shuffle=True)
    val_loader = DataLoader(val_dataset, batch_size=batch_size, shuffle=False)

    return train_loader, val_loader


def train_model(
    data_dir: str,
    epochs: int = 50,
    batch_size: int = 32,
    learning_rate: float = 1e-3,
    output_path: str = "app/ml/trained_model.pth",
    use_synthetic: bool = False,
) -> dict:
    """CNN modelini eğitir ve kaydeder."""
    device = torch.device("cuda" if torch.cuda.is_available() else "cpu")
    logger.info(f"Cihaz: {device}")

    if use_synthetic or not os.path.exists(data_dir):
        logger.info("Sentetik veri oluşturuluyor (demo amaçlı)...")
        X, y = _generate_synthetic_eeg(n_samples=2000, n_channels=23, n_timepoints=1024)
    else:
        logger.info(f"CHB-MIT veri seti yükleniyor: {data_dir}")
        X, y = load_chbmit_data(data_dir)

    logger.info(f"Veri boyutu: X={X.shape}, y={y.shape}")
    logger.info(f"Sınıf dağılımı: normal={np.sum(y == 0)}, seizure={np.sum(y == 1)}")

    train_loader, val_loader = create_dataloader(X, y, batch_size)

    model = SeizureDetectionCNN(n_channels=23, n_samples=1024).to(device)
    criterion = nn.CrossEntropyLoss(weight=torch.FloatTensor([1.0, 3.0]).to(device))
    optimizer = torch.optim.Adam(model.parameters(), lr=learning_rate, weight_decay=1e-4)
    scheduler = torch.optim.lr_scheduler.ReduceLROnPlateau(
        optimizer, mode="min", patience=5, factor=0.5
    )

    best_val_loss = float("inf")
    best_val_acc = 0.0
    history = {"train_loss": [], "val_loss": [], "val_acc": []}

    for epoch in range(epochs):
        model.train()
        train_loss = 0.0
        for batch_X, batch_y in train_loader:
            batch_X, batch_y = batch_X.to(device), batch_y.to(device)
            optimizer.zero_grad()
            outputs = model(batch_X)
            loss = criterion(outputs, batch_y)
            loss.backward()
            optimizer.step()
            train_loss += loss.item()

        train_loss /= len(train_loader)

        model.eval()
        val_loss = 0.0
        correct = 0
        total = 0
        all_preds = []
        all_labels = []

        with torch.no_grad():
            for batch_X, batch_y in val_loader:
                batch_X, batch_y = batch_X.to(device), batch_y.to(device)
                outputs = model(batch_X)
                loss = criterion(outputs, batch_y)
                val_loss += loss.item()
                _, predicted = torch.max(outputs, 1)
                total += batch_y.size(0)
                correct += (predicted == batch_y).sum().item()
                all_preds.extend(predicted.cpu().numpy())
                all_labels.extend(batch_y.cpu().numpy())

        val_loss /= len(val_loader)
        val_acc = correct / total
        scheduler.step(val_loss)

        history["train_loss"].append(train_loss)
        history["val_loss"].append(val_loss)
        history["val_acc"].append(val_acc)

        if (epoch + 1) % 5 == 0 or epoch == 0:
            logger.info(
                f"Epoch [{epoch + 1}/{epochs}] "
                f"Train Loss: {train_loss:.4f} | "
                f"Val Loss: {val_loss:.4f} | "
                f"Val Acc: {val_acc:.4f}"
            )

        if val_loss < best_val_loss:
            best_val_loss = val_loss
            best_val_acc = val_acc
            os.makedirs(os.path.dirname(output_path) or ".", exist_ok=True)
            torch.save(
                {
                    "model_state_dict": model.state_dict(),
                    "n_channels": 23,
                    "n_samples": 1024,
                    "n_classes": 2,
                    "best_val_acc": best_val_acc,
                    "epoch": epoch,
                },
                output_path,
            )

    logger.info(f"\nEn iyi model kaydedildi: {output_path}")
    logger.info(f"En iyi val accuracy: {best_val_acc:.4f}")
    logger.info("\nSınıflandırma Raporu:")
    logger.info(
        classification_report(all_labels, all_preds, target_names=["Normal", "Seizure"])
    )

    return {
        "best_val_acc": best_val_acc,
        "best_val_loss": best_val_loss,
        "history": history,
    }


def _generate_synthetic_eeg(
    n_samples: int = 2000, n_channels: int = 23, n_timepoints: int = 1024
) -> tuple[np.ndarray, np.ndarray]:
    """Demo amaçlı sentetik EEG verisi üretir.

    Normal EEG: düşük frekanslı alfa/beta dalgaları
    Seizure EEG: yüksek amplitüdlü, anormal spike pattern
    """
    np.random.seed(42)

    n_normal = int(n_samples * 0.7)
    n_seizure = n_samples - n_normal

    t = np.linspace(0, 4, n_timepoints)

    normal_data = []
    for _ in range(n_normal):
        signals = np.zeros((n_channels, n_timepoints))
        for ch in range(n_channels):
            alpha = np.sin(2 * np.pi * (8 + np.random.randn()) * t) * (20 + 5 * np.random.randn())
            beta = np.sin(2 * np.pi * (18 + np.random.randn()) * t) * (10 + 3 * np.random.randn())
            noise = np.random.randn(n_timepoints) * 5
            signals[ch] = alpha + beta + noise
        normal_data.append(signals)

    seizure_data = []
    for _ in range(n_seizure):
        signals = np.zeros((n_channels, n_timepoints))
        for ch in range(n_channels):
            base = np.sin(2 * np.pi * (3 + np.random.randn()) * t) * (50 + 10 * np.random.randn())
            spikes_idx = np.random.choice(n_timepoints, size=20, replace=False)
            spikes = np.zeros(n_timepoints)
            spikes[spikes_idx] = np.random.randn(20) * 100
            high_freq = np.sin(2 * np.pi * (25 + 5 * np.random.randn()) * t) * 30
            noise = np.random.randn(n_timepoints) * 8
            signals[ch] = base + spikes + high_freq + noise
        seizure_data.append(signals)

    X = np.array(normal_data + seizure_data, dtype=np.float32)
    y = np.array([0] * n_normal + [1] * n_seizure, dtype=np.int64)

    shuffle_idx = np.random.permutation(len(X))
    return X[shuffle_idx], y[shuffle_idx]


if __name__ == "__main__":
    parser = argparse.ArgumentParser(description="EEG CNN Model Eğitimi")
    parser.add_argument("--data_dir", type=str, default="app/ml/data")
    parser.add_argument("--epochs", type=int, default=50)
    parser.add_argument("--batch_size", type=int, default=32)
    parser.add_argument("--lr", type=float, default=1e-3)
    parser.add_argument("--output", type=str, default="app/ml/trained_model.pth")
    parser.add_argument("--synthetic", action="store_true", help="Sentetik veri kullan")
    args = parser.parse_args()

    train_model(
        data_dir=args.data_dir,
        epochs=args.epochs,
        batch_size=args.batch_size,
        learning_rate=args.lr,
        output_path=args.output,
        use_synthetic=args.synthetic,
    )
