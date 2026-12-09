#!/bin/bash
# prep_venv.sh - bereidt de Linux-server voor op het draaien van de Flask-apps in een Python venv
# Gebruik: ./prep_venv.sh [pad-naar-repo]
set -e

BASE_DIR="${BASE_DIR:-$HOME/flaskapps}"
REPO_DIR="${1:-$BASE_DIR/src}"
VENV_DIR="$BASE_DIR/venv"
APPS="flask_app flask_app_login"
SUDO=""; [ "$(id -u)" -ne 0 ] && SUDO="sudo"

echo "== [1/4] Systeempakketten controleren =="
MISSING=""
command -v git >/dev/null || MISSING="$MISSING git"
command -v python3 >/dev/null || MISSING="$MISSING python3"
# 'python3 -m venv --help' werkt ook zonder het pakket python3-venv; ensurepip ontbreekt dan wel
# en het aanmaken van de venv mislukt. Daarom testen we op ensurepip.
python3 -c "import ensurepip" >/dev/null 2>&1 || MISSING="$MISSING python3-venv python3-pip"
if [ -n "$MISSING" ]; then
    echo "Installeren:$MISSING"
    $SUDO apt-get update -y
    $SUDO apt-get install -y $MISSING
else
    echo "git, python3 en venv zijn aanwezig"
fi

echo "== [2/4] Folders aanmaken =="
mkdir -p "$BASE_DIR/logs" "$BASE_DIR/run"
echo "  $BASE_DIR/{src,venv,logs,run}"

echo "== [3/4] Python virtual environment =="
if [ -x "$VENV_DIR/bin/python" ] && ! "$VENV_DIR/bin/python" -m pip --version >/dev/null 2>&1; then
    echo "Onvolledige venv (zonder pip) gevonden -> opnieuw aanmaken"
    rm -rf "$VENV_DIR"
fi
if [ ! -x "$VENV_DIR/bin/python" ]; then
    python3 -m venv "$VENV_DIR"
    echo "venv aangemaakt in $VENV_DIR"
else
    echo "venv bestaat al in $VENV_DIR"
fi
"$VENV_DIR/bin/python" -m pip install --quiet --upgrade pip

echo "== [4/4] Dependencies installeren uit requirements.txt =="
for app in $APPS; do
    req="$REPO_DIR/$app/requirements.txt"
    if [ -f "$req" ]; then
        echo "  $app: pip install -r requirements.txt"
        "$VENV_DIR/bin/python" -m pip install --quiet -r "$req"
    else
        echo "  $app: geen requirements.txt -> flask installeren"
        "$VENV_DIR/bin/python" -m pip install --quiet flask
    fi
done

echo "== Controle =="
"$VENV_DIR/bin/python" --version
"$VENV_DIR/bin/python" -c "import flask, importlib.metadata as m; print('Flask', m.version('flask'))"
echo "Prep-script voltooid."
