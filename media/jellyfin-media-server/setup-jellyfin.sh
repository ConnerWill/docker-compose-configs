#!/usr/bin/env bash

set -Eeuo pipefail

# =========================
# Dependency checks
# =========================

if ! command -v docker >/dev/null 2>&1; then
    printf '\x1B[0;38;5;146mDocker is not installed!\x1B[0m\n'
    exit 1
fi

if ! docker compose version >/dev/null 2>&1; then
    printf '\x1B[0;38;5;146mDocker Compose is not installed!\x1B[0m\n'
    exit 1
fi

if ! command -v git >/dev/null 2>&1; then
    printf '\x1B[0;38;5;146mGit is not installed!\x1B[0m\n'
    exit 1
fi

# =========================
# Configuration
# =========================

REPO_URL="https://github.com/ConnerWill/docker-compose-configs.git"
REPO_DIR="/opt/docker/docker-compose-configs"
JELLYFIN_DIR="${REPO_DIR}/media/jellyfin-media-server"
ID_USER="$(id -u)"
ID_GROUP="$(id -g)"

# =========================
# Clone repository
# =========================

sudo mkdir -p /opt/docker
sudo chown "${USER}:${USER}" /opt/docker

if [[ -d "${REPO_DIR}/.git" ]]; then
    printf 'Repository already exists: %s\n' "${REPO_DIR}"
else
    git clone "${REPO_URL}" "${REPO_DIR}"
fi

# =========================
# Navigate to Jellyfin directory
# =========================

cd "${JELLYFIN_DIR}"

# =========================
# Environment configuration
# =========================

if [[ ! -f EXAMPLE.env ]]; then
    printf '\x1B[0;38;5;146mEXAMPLE.env not found!\x1B[0m\n'
    exit 1
fi

if [[ ! -f .env ]]; then
    cp EXAMPLE.env .env
    printf 'Created .env from EXAMPLE.env\n'
else
    printf 'Existing .env found. Keeping current configuration.\n'
fi

# =========================
# Create directories
# =========================

sudo mkdir -pv \
    /opt/jellyfin/config-dir \
    /opt/jellyfin/cache-dir \
    /media

sudo chown -R "${ID_USER}:${ID_GROUP}" /opt/jellyfin
sudo chown -R "${ID_USER}:${ID_GROUP}" /media

# =========================
# Deploy Jellyfin
# =========================
docker compose pull
docker compose up -d

# =========================
# Deployment status
# =========================
docker compose ps

printf '\n\x1B[0;38;5;46mJellyfin deployment completed.\x1B[0m\n'
printf '\x1B[0;38;5;226mAccess Jellyfin at: \x1B[0;38;5;201mhttp://<SERVER_IP>:8096\x1B[0m\n'
