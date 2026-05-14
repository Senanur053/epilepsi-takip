"""CHB-MIT EEG veri seti üzerinde eğitilmiş CNN modeli.

Model mimarisi:
- 1D CNN katmanları (EEG sinyalleri zaman serisi olduğu için)
- Batch normalization
- Dropout regularization
- Binary classification: normal vs seizure
"""

import torch
import torch.nn as nn


class EEGConvBlock(nn.Module):
    """Tekrarlanan konvolüsyon bloğu."""

    def __init__(self, in_channels: int, out_channels: int, kernel_size: int = 5):
        super().__init__()
        self.conv = nn.Conv1d(in_channels, out_channels, kernel_size, padding=kernel_size // 2)
        self.bn = nn.BatchNorm1d(out_channels)
        self.relu = nn.ReLU(inplace=True)
        self.pool = nn.MaxPool1d(2)

    def forward(self, x: torch.Tensor) -> torch.Tensor:
        return self.pool(self.relu(self.bn(self.conv(x))))


class SeizureDetectionCNN(nn.Module):
    """EEG tabanlı nöbet tespit CNN modeli.

    Girdi: (batch, channels=23, samples=1024) - 4 saniyelik 256Hz EEG penceresi
    Çıktı: (batch, 2) - [normal, seizure] olasılıkları
    """

    def __init__(self, n_channels: int = 23, n_samples: int = 1024, n_classes: int = 2):
        super().__init__()

        self.features = nn.Sequential(
            EEGConvBlock(n_channels, 64, kernel_size=7),
            EEGConvBlock(64, 128, kernel_size=5),
            EEGConvBlock(128, 256, kernel_size=5),
            EEGConvBlock(256, 128, kernel_size=3),
        )

        self.classifier = nn.Sequential(
            nn.AdaptiveAvgPool1d(1),
            nn.Flatten(),
            nn.Linear(128, 64),
            nn.ReLU(inplace=True),
            nn.Dropout(0.5),
            nn.Linear(64, n_classes),
        )

    def forward(self, x: torch.Tensor) -> torch.Tensor:
        x = self.features(x)
        return self.classifier(x)

    def predict_proba(self, x: torch.Tensor) -> torch.Tensor:
        """Softmax olasılıkları döndürür."""
        self.eval()
        with torch.no_grad():
            logits = self.forward(x)
            return torch.softmax(logits, dim=1)
