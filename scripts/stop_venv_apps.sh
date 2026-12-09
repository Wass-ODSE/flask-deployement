#!/bin/bash
# stop_venv_apps.sh - stopt beide Flask-apps die in de venv draaien
BASE_DIR="${BASE_DIR:-$HOME/flaskapps}"
for app in flask_app flask_app_login; do
    pidfile="$BASE_DIR/run/$app.pid"
    if [ -f "$pidfile" ] && kill "$(cat "$pidfile")" 2>/dev/null; then
        echo "$app gestopt (PID $(cat "$pidfile"))"
    else
        echo "$app draaide niet"
    fi
    rm -f "$pidfile"
done
