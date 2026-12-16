"""
Checks the Flask API. Run from the backend folder:   python3 test_app.py

The first check sends the worked example exported from Colab
(ml/brewclock_model.json) and expects the same answer: 6.9546 hours.
If it fails, model.pkl and scaler.pkl are not from the same Colab run.
"""

from app import app

client = app.test_client()

EXAMPLE = {
    "Age": 37,
    "Gender": 0,
    "Coffee_Intake": 2.3,
    "Caffeine_mg": 220,
    "Sleep_Quality": 2,
    "BMI": 27.2,
    "Stress_Level": 0,
    "Physical_Activity_Hours": 11,
    "Smoking": 0,
}
EXPECTED_HOURS = 6.9546215603811845


def check(name, ok, detail=""):
    print(("PASS  " if ok else "FAIL  ") + name + (f"  ({detail})" if detail else ""))
    return ok


results = []

r = client.post("/predict", json=EXAMPLE)
hours = r.get_json().get("sleep_hours")
results.append(check(
    "same answer as Colab",
    r.status_code == 200 and abs(hours - EXPECTED_HOURS) < 1e-6,
    f"got {hours}, expected {EXPECTED_HOURS}",
))

r = client.get("/health")
results.append(check("health check", r.status_code == 200 and r.get_json()["status"] == "ok"))

r = client.post("/predict", json={"Age": 37})
results.append(check("missing inputs are rejected", r.status_code == 400))

r = client.post("/predict", json={**EXAMPLE, "Age": "abc"})
results.append(check("text instead of number is rejected", r.status_code == 400))

r = client.post("/predict", data="not json")
results.append(check("non-JSON body is rejected", r.status_code == 400))

print(f"\n{sum(results)} of {len(results)} checks passed")
raise SystemExit(0 if all(results) else 1)
