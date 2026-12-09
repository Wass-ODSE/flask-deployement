#!/bin/bash
# show_users.sh - toont de gebruikers uit de database van flask_app_login (draait OP de server)
# Wachtwoorden staan er alleen als hash in: het echte wachtwoord is niet terug te lezen.
# Gebruik vanaf de LABVM:  ssh -p 2222 cisco@10.10.20.1 'bash ~/flaskapps_docker/src/scripts/show_users.sh'
SUDO=""; [ "$(id -u)" -ne 0 ] && SUDO="sudo"
CONTAINER="${CONTAINER:-flask-app-login}"

$SUDO docker exec -i "$CONTAINER" python - <<'PY'
import os, sqlite3
db = os.environ.get("DB_PATH", "/data/users.db")
rows = sqlite3.connect(db).execute(
    "SELECT id, username, created_at, password_hash FROM users ORDER BY id").fetchall()
print(f"Database: {db}  ({len(rows)} gebruikers)")
print(f"{'ID':<4}{'GEBRUIKER':<20}{'AANGEMAAKT':<21}WACHTWOORD-HASH")
for r in rows:
    print(f"{r[0]:<4}{r[1]:<20}{r[2]:<21}{r[3]}")
PY
