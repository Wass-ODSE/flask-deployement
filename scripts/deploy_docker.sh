#!/bin/bash
# deploy_docker.sh - draait OP de server: prep, git pull, images bouwen, oude containers vervangen
set -e

BASE_DIR="${BASE_DIR:-$HOME/flaskapps_docker}"
REPO_URL="${REPO_URL:-https://github.com/GITHUB-GEBRUIKER/flask-deployment.git}"
BRANCH="${BRANCH:-main}"
SRC="$BASE_DIR/src"
APP_VERSION="${APP_VERSION:-}"
DOCKER_BUILD_OPTS="${DOCKER_BUILD_OPTS:-}"   # optioneel, bv. "--network host" achter een proxy
SUDO=""; [ "$(id -u)" -ne 0 ] && SUDO="sudo"
declare -A PORTS=( [flask_app]=5050 [flask_app_login]=5051 )

echo "=== Stap 1: prep-script uitvoeren ==="
if [ -f "$SRC/scripts/prep_docker.sh" ]; then bash "$SRC/scripts/prep_docker.sh"; else bash "$(dirname "$0")/prep_docker.sh"; fi

echo "=== Stap 2: laatste versie van GitHub ophalen ==="
if [ -d "$SRC/.git" ]; then
    git -C "$SRC" fetch --quiet origin && git -C "$SRC" reset --hard --quiet "origin/$BRANCH"
else
    git clone --quiet --branch "$BRANCH" "$REPO_URL" "$SRC"
fi
COMMIT=$(git -C "$SRC" rev-parse --short HEAD)
echo "Commit: $(git -C "$SRC" log -1 --format='%h %s')"

for app in flask_app flask_app_login; do
    image="${app//_/-}-image"
    container="${app//_/-}"
    port=${PORTS[$app]}

    echo "=== Stap 3: image bouwen voor $app ==="
    $SUDO docker build -q ${DOCKER_BUILD_OPTS:-} -t "$image:$COMMIT" -t "$image:latest" "$SRC/$app"

    echo "=== Stap 4: vorige container $container stoppen en verwijderen ==="
    if [ -n "$($SUDO docker ps -aq --filter "name=^${container}$")" ]; then
        $SUDO docker stop "$container" >/dev/null && $SUDO docker rm "$container" >/dev/null
        echo "  oude container $container gestopt en verwijderd"
    else
        echo "  geen vorige container"
    fi

    echo "=== Stap 5: nieuwe container starten ($port:$port) ==="
    $SUDO docker run -d --name "$container" --restart unless-stopped \
        -p "$port:$port" ${APP_VERSION:+-e APP_VERSION=$APP_VERSION} "$image:latest" >/dev/null
done

sleep 3
$SUDO docker ps --filter "name=flask-app" --format 'table {{.Names}}\t{{.Image}}\t{{.Status}}\t{{.Ports}}'
for app in flask_app flask_app_login; do
    curl -fs "http://localhost:${PORTS[$app]}/health" && echo "  <- $app OK"
done
echo "=== Docker-deployment voltooid (commit $COMMIT) ==="
