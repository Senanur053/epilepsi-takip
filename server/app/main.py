"""Epilepsi Takip Sistemi - FastAPI Backend."""

import logging
from contextlib import asynccontextmanager

from fastapi import FastAPI
from fastapi.middleware.cors import CORSMiddleware

from app.config import settings
from app.database import init_db
from app.routers import auth, patients, eeg

logging.basicConfig(level=logging.INFO)
logger = logging.getLogger(__name__)


@asynccontextmanager
async def lifespan(app: FastAPI):
    logger.info("Veritabanı tabloları oluşturuluyor...")
    await init_db()
    logger.info(f"{settings.APP_NAME} başlatıldı!")
    yield
    logger.info("Uygulama kapatılıyor...")


app = FastAPI(
    title=settings.APP_NAME,
    description=(
        "CHB-MIT EEG veri seti üzerinde eğitilmiş CNN modeli ile "
        "epilepsi nöbet tespiti ve hasta takip sistemi API'si"
    ),
    version="0.1.0",
    lifespan=lifespan,
)

app.add_middleware(
    CORSMiddleware,
    allow_origins=["*"],
    allow_credentials=True,
    allow_methods=["*"],
    allow_headers=["*"],
)

app.include_router(auth.router)
app.include_router(patients.router)
app.include_router(eeg.router)


@app.get("/")
async def root():
    return {
        "app": settings.APP_NAME,
        "version": "0.1.0",
        "docs": "/docs",
    }


@app.get("/health")
async def health_check():
    return {"status": "healthy"}
