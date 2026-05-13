# Epilepsi Takip Sistemi

CHB-MIT EEG veri seti üzerinde eğitilmiş CNN (Convolutional Neural Network) modeli ile epilepsi nöbet tespiti ve hasta takip sistemi.

## Proje Yapısı

```
epilepsi-takip/
├── server/                    # FastAPI Backend
│   ├── app/
│   │   ├── main.py           # Ana uygulama
│   │   ├── config.py         # Konfigürasyon
│   │   ├── database.py       # Veritabanı bağlantısı
│   │   ├── models/           # SQLAlchemy modelleri
│   │   │   ├── user.py       # Kullanıcı modeli (Hasta/Yakın/Doktor)
│   │   │   └── patient.py    # Hasta profili, sağlık kayıtları, uyarılar
│   │   ├── schemas/          # Pydantic şemaları
│   │   ├── routers/          # API endpoint'leri
│   │   │   ├── auth.py       # Kayıt/Giriş
│   │   │   ├── patients.py   # Hasta yönetimi
│   │   │   └── eeg.py        # EEG analiz
│   │   ├── services/         # İş mantığı
│   │   │   ├── auth.py       # JWT kimlik doğrulama
│   │   │   └── notification.py # Push bildirim servisi
│   │   └── ml/               # Makine öğrenmesi
│   │       ├── cnn_model.py  # CNN model mimarisi
│   │       ├── train.py      # Model eğitim scripti
│   │       ├── preprocess.py # EEG veri ön işleme
│   │       └── predictor.py  # Tahmin servisi
│   └── pyproject.toml
├── mobile_app/                # Flutter Mobil Uygulama
│   ├── lib/
│   │   ├── main.dart         # Ana uygulama
│   │   ├── models/           # Veri modelleri
│   │   ├── services/         # API servisi
│   │   ├── providers/        # State management
│   │   └── screens/          # Ekranlar
│   │       ├── login_screen.dart
│   │       ├── register_screen.dart
│   │       ├── patient_home_screen.dart
│   │       ├── caregiver_home_screen.dart
│   │       └── doctor_home_screen.dart
│   └── pubspec.yaml
└── README.md
```

## Özellikler

### Backend (Server)
- **CNN Model**: CHB-MIT EEG veri seti üzerinde eğitilmiş 1D CNN modeli
  - 23 kanal EEG girişi, 256 Hz örnekleme, 4 saniyelik pencereler
  - Binary classification: Normal vs Nöbet
  - ~323K parametre
- **Kullanıcı Yönetimi**: 3 farklı rol (Hasta, Hasta Yakını, Doktor)
- **JWT Kimlik Doğrulama**: Güvenli token tabanlı auth
- **Sağlık Kayıtları**: Nabız, stres, uyku takibi
- **Nöbet Uyarıları**: Manuel ve model tabanlı uyarı sistemi
- **Push Bildirimler**: Firebase Cloud Messaging entegrasyonu
- **Dashboard API**: Anlık hasta durumu takibi

### Mobil Uygulama (Flutter)
- **Hasta Ekranı**: Sağlık durumu, acil uyarı gönderme, sağlık kaydı ekleme
- **Hasta Yakını Ekranı**: Hastanın anlık durumunu takip etme
- **Doktor Ekranı**: Birden fazla hasta takibi, detaylı sağlık bilgileri
- **Material Design 3**: Modern ve kullanıcı dostu arayüz

## Kurulum

### Server

```bash
cd server
pip install -e .
# bcrypt uyumluluğu için
pip install bcrypt==4.0.1

# Sunucuyu başlat
python -m uvicorn app.main:app --host 0.0.0.0 --port 8000 --reload
```

API dokümantasyonu: http://localhost:8000/docs

### CNN Modeli Eğitimi

```bash
cd server

# Sentetik veri ile demo eğitimi
python -m app.ml.train --synthetic --epochs 20

# CHB-MIT veri seti ile eğitim
# Önce veri setini indirin: https://physionet.org/content/chbmit/1.0.0/
python -m app.ml.train --data_dir ./app/ml/data --epochs 50
```

### Mobil Uygulama

```bash
cd mobile_app
flutter pub get
flutter run
```

> **Not**: `lib/services/api_service.dart` dosyasında `baseUrl`'i sunucu adresinize göre güncelleyin.

## API Endpoint'leri

| Metod | Endpoint | Açıklama |
|-------|----------|----------|
| POST | `/api/auth/register` | Kullanıcı kaydı |
| POST | `/api/auth/login` | Giriş |
| GET | `/api/auth/me` | Mevcut kullanıcı bilgisi |
| GET | `/api/patients/profile` | Hasta profili |
| PUT | `/api/patients/profile` | Profil güncelle |
| POST | `/api/patients/health-records` | Sağlık kaydı ekle |
| GET | `/api/patients/health-records` | Sağlık kayıtları |
| POST | `/api/patients/alerts` | Uyarı oluştur |
| GET | `/api/patients/alerts` | Uyarıları listele |
| PUT | `/api/patients/alerts/{id}/acknowledge` | Uyarıyı onayla |
| GET | `/api/patients/dashboard/{user_id}` | Hasta dashboard |
| POST | `/api/eeg/predict` | EEG nöbet tahmini |
| GET | `/api/eeg/model-info` | Model bilgileri |

## Teknolojiler

- **Backend**: Python, FastAPI, PyTorch, SQLAlchemy, SQLite
- **ML**: 1D CNN, CHB-MIT EEG Dataset
- **Mobile**: Flutter, Dart, Provider
- **Auth**: JWT, bcrypt
- **Bildirim**: Firebase Cloud Messaging
