#!/bin/bash
# prep_docker.sh - bereidt de Linux-server voor op het draaien van Docker-containers
set -e

BASE_DIR="${BASE_DIR:-$HOME/flaskapps_docker}"
SUDO=""; [ "$(id -u)" -ne 0 ] && SUDO="sudo"

echo "== [1/4] Folders aanmaken =="
mkdir -p "$BASE_DIR"
echo "  $BASE_DIR"

echo "== [2/4] Docker installeren indien nodig =="
# Sommige images (zoals ubuntu-te in CML) hebben al een Docker-pakketbron zonder de
# bijhorende GPG-sleutel. Dan faalt 'apt-get update'. Ontbreekt de sleutel, dan halen
# we de officiële sleutel van download.docker.com op, naar het pad uit 'signed-by='.
for list in /etc/apt/sources.list.d/*docker*.list; do
    [ -f "$list" ] || continue
    keyring=$(grep -o 'signed-by=[^] ]*' "$list" | head -1 | cut -d= -f2)
    if [ -n "$keyring" ] && [ ! -s "$keyring" ]; then
        echo "Docker-sleutel ontbreekt ($keyring) -> ophalen van download.docker.com"
        $SUDO mkdir -p "$(dirname "$keyring")"
        curl -fsSL https://download.docker.com/linux/ubuntu/gpg | $SUDO gpg --batch --yes --dearmor -o "$keyring"
    fi
done
if command -v docker >/dev/null; then
    echo "Docker is al geïnstalleerd: $(docker --version)"
else
    $SUDO apt-get update -y
    $SUDO apt-get install -y docker.io git curl
fi

echo "== [3/4] Docker-service activeren en starten =="
if command -v systemctl >/dev/null && [ -d /run/systemd/system ]; then
    $SUDO systemctl enable --now docker
    systemctl is-active docker
else
    echo "Geen systemd: Docker-daemon wordt verondersteld al te draaien"
fi

echo "== [4/4] Werking van Docker controleren =="
$SUDO docker info --format 'Docker server versie: {{.ServerVersion}}  containers: {{.Containers}}'
$SUDO docker run --rm hello-world | grep "Hello from Docker"
echo "Prep-script (docker) voltooid."
