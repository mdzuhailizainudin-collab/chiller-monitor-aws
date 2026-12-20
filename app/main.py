import random
from datetime import datetime, timezone

from fastapi import FastAPI
from fastapi.responses import HTMLResponse

app = FastAPI(title="Chiller Monitor")


@app.get("/health")
def health():
    return {"status": "ok"}


@app.get("/api/data")
def data():
    supply = round(random.uniform(6.0, 8.0), 1)
    return {
        "supply_temp_c": supply,
        "return_temp_c": round(supply + random.uniform(4.0, 6.0), 1),
        "pressure_kpa": round(random.uniform(380, 460)),
        "vibration_mm_s": round(random.uniform(1.0, 3.5), 2),
        "status": "RUNNING",
        "time": datetime.now(timezone.utc).isoformat(timespec="seconds"),
    }


PAGE = """<!doctype html>
<html><head><meta charset="utf-8"><title>Chiller Monitor</title>
<style>
body{font-family:sans-serif;max-width:700px;margin:2rem auto;padding:0 1rem}
.card{display:inline-block;border:1px solid #ccc;border-radius:8px;
padding:1rem;margin:.5rem;min-width:140px}
.card b{display:block;font-size:1.6rem}
</style></head>
<body>
<h1>Chiller Monitor</h1>
<p>Simulated data only. Refreshes every 3 seconds.</p>
<div id="cards">Loading...</div>
<script>
const labels = {
  supply_temp_c: "Supply temp (°C)",
  return_temp_c: "Return temp (°C)",
  pressure_kpa: "Pressure (kPa)",
  vibration_mm_s: "Vibration (mm/s)",
  status: "Status"
};
async function load() {
  const d = await (await fetch("/api/data")).json();
  document.getElementById("cards").innerHTML = Object.keys(labels)
    .map(k => `<div class="card">${labels[k]}<b>${d[k]}</b></div>`).join("");
}
load();
setInterval(load, 3000);
</script>
</body></html>"""


@app.get("/", response_class=HTMLResponse)
def home():
    return PAGE


import logging

logging.basicConfig(level=logging.INFO)
logger = logging.getLogger("chiller")


@app.get("/fault")
def fault():
    logger.error("CHILLER_FAULT code=E102 high vibration 9.8 mm/s on compressor 1 (simulated)")
    return {"status": "FAULT", "code": "E102", "detail": "High vibration (simulated)"}
