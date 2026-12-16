"""
BrewClock sleep prediction API.

Loads the model trained in Colab ("Combine (kaggle + aug train data) then split")
and answers predictions over HTTP.

    GET  /health   -> is the server up, which inputs does it expect
    POST /predict  -> send the 9 inputs as JSON, get predicted sleep hours back

Run locally:   python3 app.py          (http://localhost:5001)
Run online:    gunicorn app:app        (e.g. on Render)
"""

from pathlib import Path

import joblib
import pandas as pd
from flask import Flask, jsonify, request

MODEL_DIR = Path(__file__).parent / "model"

# The three files downloaded from the last cell of the Colab notebook.
model = joblib.load(MODEL_DIR / "model.pkl")        # LinearRegression
scaler = joblib.load(MODEL_DIR / "scaler.pkl")      # StandardScaler used in training
FEATURES = list(joblib.load(MODEL_DIR / "features.pkl"))  # input names, in order

app = Flask(__name__)


@app.get("/health")
def health():
    return jsonify({"status": "ok", "features": FEATURES})


@app.post("/predict")
def predict():
    data = request.get_json(silent=True)
    if not isinstance(data, dict):
        return jsonify({"error": "Send a JSON object with the model inputs."}), 400

    # 1. Every input must be there
    missing = [name for name in FEATURES if name not in data]
    if missing:
        return jsonify({"error": "Missing inputs.", "missing": missing}), 400

    # 2. Every input must be a number
    try:
        row = {name: float(data[name]) for name in FEATURES}
    except (TypeError, ValueError):
        return jsonify({"error": "All inputs must be numbers."}), 400

    # 3. Same steps as in Colab: scale, then predict
    x = pd.DataFrame([row], columns=FEATURES)
    x_scaled = scaler.transform(x)
    hours = float(model.predict(x_scaled)[0])

    return jsonify({"sleep_hours": max(hours, 0.0)})


if __name__ == "__main__":
    # host="0.0.0.0" lets the Android emulator / your phone reach it.
    # Port 5001 because macOS AirPlay already uses 5000.
    app.run(host="0.0.0.0", port=5001, debug=True)
