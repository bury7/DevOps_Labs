import os
import platform
import socket
import time

from flask import Flask, jsonify

app = Flask(__name__)
STARTED = time.time()


@app.get("/")
def index():
    return jsonify(service="devops-lab-3", endpoints=["/health", "/info"])


@app.get("/health")
def health():
    return jsonify(status="ok")


@app.get("/info")
def info():
    return jsonify(
        hostname=socket.gethostname(),
        python=platform.python_version(),
        system=platform.system(),
        pid=os.getpid(),
        uptime_seconds=round(time.time() - STARTED, 1),
    )


if __name__ == "__main__":
    app.run(host="0.0.0.0", port=5000)
