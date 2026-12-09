"""flask_app - eenvoudige Flask-applicatie (poort 5050)."""
import ipaddress
import json
import os
import socket
import time
import urllib.request
from datetime import datetime

from flask import Flask, jsonify, render_template, request

APP_VERSION = os.environ.get("APP_VERSION", "3.0")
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


_CACHE = {}
CACHE_SECONDS = 600


def _get_json(url):
    req = urllib.request.Request(url, headers={"User-Agent": "flask_app"})
    with urllib.request.urlopen(req, timeout=5) as resp:
        return json.loads(resp.read().decode("utf-8"))


def _is_public(ip):
    try:
        return ipaddress.ip_address(ip).is_global
    except ValueError:
        return False


def _lookup_ip(ip):
    """Locatie van een IP-adres via ipwho.is, met ip-api.com als reserve.
    Zonder ip wordt het publieke IP van de server zelf opgezocht."""
    try:
        d = _get_json("https://ipwho.is/" + ip)
        if d.get("success"):
            return {"ip": d["ip"], "city": d.get("city"), "region": d.get("region"),
                    "country": d.get("country"), "lat": d["latitude"], "lon": d["longitude"]}
    except Exception:
        pass
    d = _get_json("http://ip-api.com/json/" + ip)
    if d.get("status") != "success":
        raise ValueError("locatie niet gevonden")
    return {"ip": d["query"], "city": d.get("city"), "region": d.get("regionName"),
            "country": d.get("country"), "lat": d["lat"], "lon": d["lon"]}


def location_info(client_ip):
    """Locatie + huidige temperatuur. Een privé client-IP (zoals in CML) heeft geen
    locatie; dan tonen we de locatie van het publieke IP van de server."""
    ip = client_ip if _is_public(client_ip) else ""
    cached = _CACHE.get(ip)
    if cached and time.time() - cached[0] < CACHE_SECONDS:
        return cached[1]
    try:
        loc = _lookup_ip(ip)
        loc["bron"] = "jouw IP" if ip else "publiek IP van de server (jouw IP is privé)"
        w = _get_json("https://api.open-meteo.com/v1/forecast?latitude={lat}&longitude={lon}"
                      "&current=temperature_2m,wind_speed_10m&timezone=auto".format(**loc))
        loc["temperature"] = w["current"]["temperature_2m"]
        loc["wind"] = w["current"]["wind_speed_10m"]
        loc["measured"] = w["current"]["time"].replace("T", " ")
        d = 0.05
        loc["map_url"] = ("https://www.openstreetmap.org/export/embed.html?bbox={0},{1},{2},{3}"
                          "&layer=mapnik&marker={4},{5}").format(
            loc["lon"] - d, loc["lat"] - d, loc["lon"] + d, loc["lat"] + d, loc["lat"], loc["lon"])
        loc["error"] = None
    except Exception as e:
        loc = {"error": "Locatie of weer niet beschikbaar: {}".format(e)}
    _CACHE[ip] = (time.time(), loc)
    return loc


@app.route("/")
def index():
    info = server_info()
    return render_template("index.html", info=info, loc=location_info(info["client_ip"]))


@app.route("/api/location")
def api_location():
    return jsonify(location_info(request.remote_addr))


@app.route("/health")
def health():
    return jsonify(status="ok", app="flask_app", version=APP_VERSION)


@app.route("/api/info")
def api_info():
    return jsonify(server_info())


if __name__ == "__main__":
    app.run(host="0.0.0.0", port=PORT)
