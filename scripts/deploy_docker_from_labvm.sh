#!/bin/bash
# deploy_docker_from_labvm.sh - automatische Docker-deployment vanuit LABVM (DEEL 2)
# Gebruik: ./deploy_docker_from_labvm.sh <user@server|local> [ssh-poort]
set -e
TARGET="${1:?Gebruik: $0 <user@server|local> [ssh-poort]}"
SSH_PORT="${2:-22}"
REPO_URL="${REPO_URL:-https://github.com/Wass-ODSE/flask-deployement.git}"
BRANCH="${BRANCH:-main}"

# Het deploy-script zelf wordt mee naar de server gestuurd en daar uitgevoerd
SCRIPT="$(dirname "$0")/deploy_docker.sh"
ENV="REPO_URL=$REPO_URL BRANCH=$BRANCH"

if [ "$TARGET" = "local" ]; then
    env REPO_URL="$REPO_URL" BRANCH="$BRANCH" DOCKER_BUILD_OPTS="${DOCKER_BUILD_OPTS:-}" bash "$SCRIPT"
else
    # tr verwijdert Windows-regeleinden (CRLF), anders struikelt bash op de server erover
    tr -d '\r' < "$SCRIPT" | ssh -p "$SSH_PORT" -o StrictHostKeyChecking=accept-new "$TARGET" "$ENV bash -s"
fi
