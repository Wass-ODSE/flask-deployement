#!/bin/bash
# deploy_venv_from_labvm.sh - automatische deployment vanuit LABVM naar de CML Linux-server (DEEL 1: venv)
#
# Gebruik:
#   ./deploy_venv_from_labvm.sh <ssh-doel> [ssh-poort]
#   ./deploy_venv_from_labvm.sh cisco@<router-externe-IP> 2222     (via static PAT op router-1)
#   ./deploy_venv_from_labvm.sh cisco@10.123.0.254                 (vanuit het interne netwerk)
#   ./deploy_venv_from_labvm.sh local                              (test op de eigen machine)
set -e

TARGET="${1:?Gebruik: $0 <user@server|local> [ssh-poort]}"
SSH_PORT="${2:-22}"
REPO_URL="${REPO_URL:-https://github.com/GITHUB-GEBRUIKER/flask-deployment.git}"
BRANCH="${BRANCH:-main}"

REMOTE_SCRIPT=$(cat <<REMOTE
set -e
BASE_DIR=\$HOME/flaskapps
mkdir -p \$BASE_DIR
command -v git >/dev/null || { sudo apt-get update -y && sudo apt-get install -y git; }

echo "=== Stap 1: laatste versie ophalen uit GitHub ==="
if [ -d \$BASE_DIR/src/.git ]; then
    git -C \$BASE_DIR/src fetch --quiet origin
    git -C \$BASE_DIR/src reset --hard --quiet origin/$BRANCH
else
    git clone --quiet --branch $BRANCH $REPO_URL \$BASE_DIR/src
fi
echo "Commit: \$(git -C \$BASE_DIR/src log -1 --format='%h %s')"

echo "=== Stap 2: prep-script uitvoeren ==="
bash \$BASE_DIR/src/scripts/prep_venv.sh \$BASE_DIR/src

echo "=== Stap 3: beide Flask-apps starten in de venv ==="
bash \$BASE_DIR/src/scripts/start_venv_apps.sh \$BASE_DIR/src
REMOTE
)

if [ "$TARGET" = "local" ]; then
    bash -c "$REMOTE_SCRIPT"
else
    ssh -p "$SSH_PORT" -o StrictHostKeyChecking=accept-new "$TARGET" "bash -s" <<< "$REMOTE_SCRIPT"
fi
echo "=== Deployment (venv) voltooid op $TARGET ==="
