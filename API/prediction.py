# pyright: reportInvalidTypeForm=false

import json
import os
from typing import List, Optional

import joblib
import numpy as np
from fastapi import FastAPI, HTTPException
from fastapi.middleware.cors import CORSMiddleware
from pydantic import BaseModel, Field
from sklearn.ensemble import RandomForestRegressor
from sklearn.metrics import mean_squared_error
from sklearn.model_selection import train_test_split
from sklearn.preprocessing import StandardScaler

API_DIR = os.path.dirname(os.path.abspath(__file__))
MODEL_PATH = os.path.join(API_DIR, "best_model.pkl")
SCALER_PATH = os.path.join(API_DIR, "scaler.pkl")
FEATURE_PATH = os.path.join(API_DIR, "feature_order.json")

# Feature order based on the notebook dataset (id dropped, Depression as target).
FEATURE_ORDER = [
    "Gender",
    "Age",
    "City",
    "Profession",
    "Academic Pressure",
    "Work Pressure",
    "CGPA",
    "Study Satisfaction",
    "Job Satisfaction",
    "Sleep Duration",
    "Dietary Habits",
    "Degree",
    "Have you ever had suicidal thoughts ?",
    "Work/Study Hours",
    "Financial Stress",
    "Family History of Mental Illness",
]


def _load_model():
    if not os.path.exists(MODEL_PATH):
        raise FileNotFoundError("Model file not found.")
    return joblib.load(MODEL_PATH)


def _load_scaler() -> Optional[StandardScaler]:
    if not os.path.exists(SCALER_PATH):
        return None
    return joblib.load(SCALER_PATH)


def _load_feature_order() -> List[str]:
    if os.path.exists(FEATURE_PATH):
        with open(FEATURE_PATH, "r", encoding="utf-8") as f:
            return json.load(f)
    return FEATURE_ORDER


class PredictionInput(BaseModel):
    gender: int = Field(..., ge=0, alias="Gender")
    age: int = Field(..., ge=10, le=100, alias="Age")
    city: int = Field(..., ge=0, alias="City")
    profession: int = Field(..., ge=0, alias="Profession")
    academic_pressure: float = Field(
        ..., ge=0, le=10, alias="Academic Pressure"
    )
    work_pressure: float = Field(..., ge=0, le=10, alias="Work Pressure")
    cgpa: float = Field(..., ge=0, le=10, alias="CGPA")
    study_satisfaction: float = Field(
        ..., ge=0, le=10, alias="Study Satisfaction"
    )
    job_satisfaction: float = Field(
        ..., ge=0, le=10, alias="Job Satisfaction"
    )
    sleep_duration: int = Field(..., ge=0, alias="Sleep Duration")
    dietary_habits: int = Field(..., ge=0, alias="Dietary Habits")
    degree: int = Field(..., ge=0, alias="Degree")
    suicidal_thoughts: int = Field(
        ..., ge=0, alias="Have you ever had suicidal thoughts ?"
    )
    work_study_hours: float = Field(
        ..., ge=0, le=24, alias="Work/Study Hours"
    )
    financial_stress: float = Field(
        ..., ge=0, le=10, alias="Financial Stress"
    )
    family_history: int = Field(
        ..., ge=0, alias="Family History of Mental Illness"
    )


class TrainingRow(PredictionInput):
    depression: float = Field(..., ge=0, le=1, alias="Depression")


class RetrainRequest(BaseModel):
    data: List[TrainingRow]


app = FastAPI(title="Depression Prediction API", version="1.0")

app.add_middleware(
    CORSMiddleware,
    allow_origins=["*"],
    allow_credentials=True,
    allow_methods=["*"],
    allow_headers=["*"],
)


@app.get("/health")
def health_check():
    return {"status": "ok"}


@app.post("/predict")
def predict(payload: PredictionInput):
    try:
        model = _load_model()
    except FileNotFoundError as exc:
        raise HTTPException(status_code=500, detail=str(exc)) from exc

    feature_order = _load_feature_order()
    input_map = payload.model_dump(by_alias=True)

    try:
        row = [input_map[name] for name in feature_order]
    except KeyError as exc:
        raise HTTPException(
            status_code=400,
            detail=f"Missing feature: {exc.args[0]}",
        ) from exc

    X = np.array([row], dtype=float)
    scaler = _load_scaler()
    scaler_used = "identity"

    if scaler is not None:
        X = scaler.transform(X)
        scaler_used = "standard"

    prediction = float(model.predict(X)[0])
    return {"prediction": prediction, "scaler": scaler_used}


@app.post("/retrain")
def retrain(payload: RetrainRequest):
    if len(payload.data) < 20:
        raise HTTPException(
            status_code=400,
            detail="Provide at least 20 rows to retrain.",
        )

    feature_order = _load_feature_order()
    rows = [row.model_dump(by_alias=True) for row in payload.data]

    X = np.array([[r[name] for name in feature_order] for r in rows], dtype=float)
    y = np.array([r["Depression"] for r in rows], dtype=float)

    X_train, X_test, y_train, y_test = train_test_split(
        X, y, test_size=0.2, random_state=42
    )

    scaler = StandardScaler()
    X_train_scaled = scaler.fit_transform(X_train)
    X_test_scaled = scaler.transform(X_test)

    model = RandomForestRegressor(random_state=42)
    model.fit(X_train_scaled, y_train)

    train_pred = model.predict(X_train_scaled)
    test_pred = model.predict(X_test_scaled)

    train_mse = mean_squared_error(y_train, train_pred)
    test_mse = mean_squared_error(y_test, test_pred)

    joblib.dump(model, MODEL_PATH)
    joblib.dump(scaler, SCALER_PATH)

    with open(FEATURE_PATH, "w", encoding="utf-8") as f:
        json.dump(feature_order, f)

    return {
        "rows": len(rows),
        "train_mse": train_mse,
        "test_mse": test_mse,
        "model_saved": True,
        "scaler_saved": True,
    }


if __name__ == "__main__":
    import uvicorn

    uvicorn.run("prediction:app", host="0.0.0.0", port=8000, reload=True)
