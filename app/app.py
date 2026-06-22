"""
AquaSphere Telemetry Service
-----------------------------
Simulates a water-infrastructure sensor node (reservoir, treatment plant,
or smart meter) reporting telemetry: water quality, flow rate, reservoir
level, and pressure. Exposes:

  GET  /                -> service info
  GET  /health           -> liveness/readiness probe target for Kubernetes
  GET  /telemetry         -> latest simulated sensor reading (JSON)
  GET  /metrics            -> Prometheus-format metrics for scraping
"""

import os
import random
import socket
import time
from flask import Flask, jsonify, Response

app = Flask(__name__)

START_TIME = time.time()
NODE_ID = os.environ.get("NODE_ID", socket.gethostname())
REGION = os.environ.get("REGION", "unknown-region")

# In-memory "last reading" so /metrics and /telemetry stay consistent
state = {
    "ph": 7.2,
    "turbidity_ntu": 1.0,
    "flow_rate_lps": 120.0,
    "reservoir_level_pct": 78.0,
    "pressure_bar": 4.5,
}


def simulate_reading():
    """Randomly walk each sensor value to look like live telemetry."""
    state["ph"] = round(min(9.5, max(5.5, state["ph"] + random.uniform(-0.05, 0.05))), 2)
    state["turbidity_ntu"] = round(max(0, state["turbidity_ntu"] + random.uniform(-0.1, 0.1)), 2)
    state["flow_rate_lps"] = round(max(0, state["flow_rate_lps"] + random.uniform(-3, 3)), 2)
    state["reservoir_level_pct"] = round(min(100, max(0, state["reservoir_level_pct"] + random.uniform(-0.5, 0.5))), 2)
    state["pressure_bar"] = round(max(0, state["pressure_bar"] + random.uniform(-0.1, 0.1)), 2)
    return state


@app.route("/")
def index():
    return jsonify({
        "service": "AquaSphere Telemetry Node",
        "node_id": NODE_ID,
        "region": REGION,
        "uptime_seconds": round(time.time() - START_TIME, 1),
    })


@app.route("/health")
def health():
    # Kubernetes liveness/readiness probes hit this endpoint
    return jsonify({"status": "healthy"}), 200


@app.route("/telemetry")
def telemetry():
    reading = simulate_reading()
    return jsonify({
        "node_id": NODE_ID,
        "region": REGION,
        "timestamp": time.time(),
        **reading,
    })


@app.route("/metrics")
def metrics():
    reading = simulate_reading()
    lines = [
        "# HELP aquasphere_ph_level Water pH level",
        "# TYPE aquasphere_ph_level gauge",
        f'aquasphere_ph_level{{node="{NODE_ID}",region="{REGION}"}} {reading["ph"]}',

        "# HELP aquasphere_turbidity_ntu Water turbidity in NTU",
        "# TYPE aquasphere_turbidity_ntu gauge",
        f'aquasphere_turbidity_ntu{{node="{NODE_ID}",region="{REGION}"}} {reading["turbidity_ntu"]}',

        "# HELP aquasphere_flow_rate_lps Flow rate in liters per second",
        "# TYPE aquasphere_flow_rate_lps gauge",
        f'aquasphere_flow_rate_lps{{node="{NODE_ID}",region="{REGION}"}} {reading["flow_rate_lps"]}',

        "# HELP aquasphere_reservoir_level_pct Reservoir fill percentage",
        "# TYPE aquasphere_reservoir_level_pct gauge",
        f'aquasphere_reservoir_level_pct{{node="{NODE_ID}",region="{REGION}"}} {reading["reservoir_level_pct"]}',

        "# HELP aquasphere_pressure_bar Pipeline pressure in bar",
        "# TYPE aquasphere_pressure_bar gauge",
        f'aquasphere_pressure_bar{{node="{NODE_ID}",region="{REGION}"}} {reading["pressure_bar"]}',

        "# HELP aquasphere_uptime_seconds Service uptime in seconds",
        "# TYPE aquasphere_uptime_seconds counter",
        f'aquasphere_uptime_seconds{{node="{NODE_ID}",region="{REGION}"}} {round(time.time() - START_TIME, 1)}',
    ]
    return Response("\n".join(lines) + "\n", mimetype="text/plain")


if __name__ == "__main__":
    port = int(os.environ.get("PORT", 5000))
    app.run(host="0.0.0.0", port=port)
