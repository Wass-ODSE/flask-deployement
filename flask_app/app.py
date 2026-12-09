"""flask_app - eenvoudige Flask-applicatie (poort 5050)."""
import os
import socket
from datetime import datetime

from flask import Flask, jsonify, render_template, request

APP_VERSION = os.environ.get("APP_VERSION", "2.0")
PORT = int(os.environ.get("PORT", 5050))

app = Flask(__name__)


def server_info():
    hostname = socket.gethostname()
    try:
        ip = socket.gethostbyname(hostname)
    except OSError:
        ip = "onbekend"
    return {
        "app": "flask_app",
        "version": APP_VERSION,
        "hostname": hostname,
        "server_ip": ip,
        "client_ip": request.remote_addr,
        "time": datetime.now().strftime("%Y-%m-%d %H:%M:%S"),
    }


@app.route("/")
def index():
    return render_template("index.html", info=server_info())


@app.route("/health")
def health():
    return jsonify(status="ok", app="flask_app", version=APP_VERSION)


@app.route("/api/info")
def api_info():
    return jsonify(server_info())


if __name__ == "__main__":
    app.run(host="0.0.0.0", port=PORT)
