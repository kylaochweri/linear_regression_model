# Depression Predictor App
DEMO VIDEO:(https://drive.google.com/file/d/1ZHN99In-66It4GCcMLgBO1L5kaq0HVL7/view?usp=sharing)
This repository is a full-stack depression prediction project with three main components:

- `FlutterApp/`: the Flutter mobile application for data entry and displaying predictions.
- `API/`: the Python FastAPI backend that loads and serves a trained machine learning model.
- `linear_regression/`: a Jupyter notebook for model exploration, training experiments, and analysis.

## Project overview

The project is designed to let users submit mental health and lifestyle inputs, send them to a predictive model, and receive a depression risk score.

### Flutter frontend

The Flutter app provides a user interface for entering feature values such as age, academic pressure, job satisfaction, sleep duration, and more. The app is intended to call the backend API for prediction and can be extended to include form validation, visualization, and local storage.

### Backend API

The backend uses FastAPI in `API/prediction.py` and exposes the following endpoints:

- `GET /health`
  - Returns a simple status object for service availability checks.
- `POST /predict`
  - Accepts a JSON payload with feature values matching the model input schema.
  - Loads `API/best_model.pkl` and optionally `API/scaler.pkl`.
  - Applies scaling if a scaler exists and returns a depression prediction value.
- `POST /retrain`
  - Accepts a JSON payload containing at least 20 labeled rows.
  - Retrains a `RandomForestRegressor` model using the provided data and saves new `best_model.pkl` and `scaler.pkl` files.

### Model and dataset

The model expects the following features in the listed order:

- Gender
- Age
- City
- Profession
- Academic Pressure
- Work Pressure
- CGPA
- Study Satisfaction
- Job Satisfaction
- Sleep Duration
- Dietary Habits
- Degree
- Have you ever had suicidal thoughts ?
- Work/Study Hours
- Financial Stress
- Family History of Mental Illness

The prediction target is `Depression`, which is returned as a numeric score.

## Folder structure

- `FlutterApp/`
  - Flutter project files and source code
  - `lib/main.dart` is the app entrypoint
- `API/`
  - `prediction.py` contains the API implementation and model handling logic
  - `requirements.txt` lists Python dependencies
  - expected model artifacts: `best_model.pkl`, `scaler.pkl`, `feature_order.json`
- `linear_regression/`
  - Jupyter notebook for data exploration and model training experiments

## Setup and usage

### Backend setup

1. Create and activate a Python virtual environment.
2. Install dependencies:
   ```bash
   pip install -r API/requirements.txt
   ```
3. Run the backend from the `API` directory:
   ```bash
   python prediction.py
   ```

If the model artifact `API/best_model.pkl` is missing, the `/predict` endpoint will return an error. Use the `/retrain` endpoint with training data to create or update the model.

### Flutter app setup

1. Open `FlutterApp/` in your Flutter IDE or terminal.
2. Install Flutter packages:
   ```bash
   flutter pub get
   ```
3. Run the app:
   ```bash
   flutter run
   ```

The Flutter app can be configured to call the backend API on `localhost` or a deployed server.

## Development notes

- The API uses `joblib` to serialize the model and scaler.
- The retraining logic uses `StandardScaler` and `RandomForestRegressor` from scikit-learn.
- The feature order is preserved using `feature_order.json` if present, otherwise a hard-coded default list.
- The Flutter app and API are separate components and can be developed independently.

## Extend the project

Possible improvements:

- Add end-to-end integration between the Flutter UI and the API.
- Add input validation and error messages in the app.
- Add model explainability or confidence output.
- Persist user data securely if the app stores history.
- Add tests for API endpoints and Flutter screens.

