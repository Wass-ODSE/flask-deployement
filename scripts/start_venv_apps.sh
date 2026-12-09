#!/bin/bash
# start_venv_apps.sh - stopt eventuele oude processen en start beide Flask-apps in de venv
set -e

BASE_DIR="${BASE_DIR:-$HOME/flaskapps}"
REPO_DIR="${1:-$BASE_DIR/src}"
VENV_PY="$BASE_DIR/venv/bin/python"
declare -A PORTS=( [flask_app]=5050 [flask_app_login]=5051 )

for app in flask_app flask_app_login; do
    pidfile="$BASE_DIR/run/$app.pid"
    logfile="$BASE_DIR/logs/$app.log"

    # Oude versie stoppen
    if [ -f "$pidfile" ] && kill -0 "$(cat "$pidfile")" 2>/dev/null; then
        echo "Stoppen van oude $app (PID $(cat "$pidfile"))"
        kill "$(cat "$pidfile")"; sleep 1
    fi
    rm -f "$pidfile"

    echo "Starten van $app op poort ${PORTS[$app]}..."
    cd "$REPO_DIR/$app"
    PORT=${PORTS[$app]} nohup "$VENV_PY" app.py > "$logfile" 2>&1 &
    echo $! > "$pidfile"
    echo "  PID: $(cat "$pidfile")  log: $logfile"
done

sleep 2
for app in flask_app flask_app_login; do
    if curl -fs "http://localhost:${PORTS[$app]}/health" >/dev/null; then
        echo "OK   $app antwoordt op poort ${PORTS[$app]}"
    else
        echo "FOUT $app antwoordt niet - zie $BASE_DIR/logs/$app.log"; exit 1
    fi
done
