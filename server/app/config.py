from pydantic_settings import BaseSettings


class Settings(BaseSettings):
    APP_NAME: str = "Epilepsi Takip Sistemi"
    SECRET_KEY: str = "change-me-in-production-use-a-real-secret-key"
    ALGORITHM: str = "HS256"
    ACCESS_TOKEN_EXPIRE_MINUTES: int = 1440  # 24 saat
    DATABASE_URL: str = "sqlite+aiosqlite:///./epilepsi_takip.db"
    MODEL_PATH: str = "app/ml/trained_model.pth"
    EEG_CHANNELS: int = 23
    EEG_SAMPLE_RATE: int = 256
    EEG_WINDOW_SECONDS: int = 4

    class Config:
        env_file = ".env"


settings = Settings()
