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

## Gereksinimler

- **Python 3.10+** (Backend için)
- **Flutter SDK 3.x** (Mobil uygulama için)
- **Git** (Projeyi klonlamak için)

## Kurulum ve Çalıştırma

### 1. Projeyi Klonlayın

```bash
git clone https://github.com/Senanur053/epilepsi-takip.git
cd epilepsi-takip
```

### 2. Backend (Server) Kurulumu

```bash
# Server dizinine gidin
cd server

# Python sanal ortam oluşturun (önerilen)
python -m venv venv

# Sanal ortamı aktifleştirin
# Linux/Mac:
source venv/bin/activate
# Windows:
# venv\Scripts\activate

# Bağımlılıkları yükleyin
pip install -e .

# bcrypt uyumluluğu için (önemli!)
pip install bcrypt==4.0.1
```

### 3. CNN Modelini Eğitin

```bash
# Sentetik veri ile hızlı demo eğitimi (~1 dakika)
python -m app.ml.train --synthetic --epochs 20

# VEYA CHB-MIT veri seti ile gerçek eğitim
# Önce veri setini indirin: https://physionet.org/content/chbmit/1.0.0/
# python -m app.ml.train --data_dir ./app/ml/data --epochs 50
```

Model dosyası `app/ml/trained_model.pth` olarak kaydedilecektir. Model olmadan da sunucu çalışır, ancak EEG tahmin endpoint'i rastgele ağırlıklar kullanır.

### 4. Sunucuyu Başlatın

```bash
# server/ dizininde olduğunuzdan emin olun
python -m uvicorn app.main:app --host 0.0.0.0 --port 8000 --reload
```

Sunucu başladığında:
- **API Dokümantasyonu (Swagger UI)**: http://localhost:8000/docs
- **Sağlık Kontrolü**: http://localhost:8000/health

### 5. Flutter Mobil Uygulama Kurulumu

Yeni bir terminal açın:

```bash
# Proje ana dizinine gidin
cd mobile_app

# Flutter bağımlılıklarını yükleyin
flutter pub get

# Uygulamayı çalıştırın
# Android emülatör:
flutter run

# Web tarayıcıda test:
flutter run -d chrome

# iOS simülatör (sadece macOS):
flutter run -d ios
```

### 6. Sunucu Adresini Ayarlayın

Mobil uygulamanın sunucuya bağlanabilmesi için `mobile_app/lib/services/api_service.dart` dosyasındaki `baseUrl`'i güncelleyin:

```dart
// Emülatörden localhost'a bağlanma:
// Android Emülatör → 'http://10.0.2.2:8000'
// iOS Simülatör   → 'http://localhost:8000'
// Fiziksel cihaz  → 'http://BILGISAYAR_IP_ADRESINIZ:8000'
static const String baseUrl = 'http://10.0.2.2:8000';
```

Bilgisayarınızın IP adresini bulmak için:
```bash
# Linux/Mac:
hostname -I
# Windows:
ipconfig
```

### CNN Modeli Eğitimi (Detaylı)

```bash
cd server

# Sentetik veri ile demo eğitimi
python -m app.ml.train --synthetic --epochs 20

# CHB-MIT veri seti ile eğitim
# Önce veri setini indirin: https://physionet.org/content/chbmit/1.0.0/
python -m app.ml.train --data_dir ./app/ml/data --epochs 50
```

### Hızlı Test (Swagger UI)

1. Sunucuyu başlatın (Adım 4)
2. Tarayıcıda http://localhost:8000/docs adresine gidin
3. **Register** endpoint'ini açıp "Try it out" ile yeni kullanıcı oluşturun
4. **Authorize** butonuna tıklayıp e-posta ve şifre ile giriş yapın
5. Artık tüm korumalı endpoint'leri test edebilirsiniz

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
