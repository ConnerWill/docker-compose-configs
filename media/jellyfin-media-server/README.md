# Jellyfin Media Server

<!--toc:start-->
- [Jellyfin Media Server](#jellyfin-media-server)
  - [Features](#features)
  - [Prerequisites](#prerequisites)
  - [Directory Structure](#directory-structure)
  - [Getting Started](#getting-started)
    - [TLDR](#tldr)
    - [1. Create the project directory](#1-create-the-project-directory)
    - [2. Create the required directories](#2-create-the-required-directories)
    - [3. Set directory permissions](#3-set-directory-permissions)
    - [4. Configure environment variables (Optional)](#4-configure-environment-variables-optional)
    - [5. Validate the Compose configuration](#5-validate-the-compose-configuration)
    - [6. Pull the image](#6-pull-the-image)
    - [7. Start Jellyfin](#7-start-jellyfin)
    - [8. Access Jellyfin](#8-access-jellyfin)
  - [Managing Jellyfin](#managing-jellyfin)
    - [Start](#start)
    - [Stop](#stop)
    - [Restart](#restart)
    - [View container status](#view-container-status)
    - [Follow logs](#follow-logs)
    - [View the last 100 log lines](#view-the-last-100-log-lines)
    - [Update Jellyfin](#update-jellyfin)
    - [Force container recreation](#force-container-recreation)
    - [Open a shell inside the container](#open-a-shell-inside-the-container)
    - [Check container health](#check-container-health)
    - [Remove unused Docker images](#remove-unused-docker-images)
  - [Networking](#networking)
  - [Health Checks](#health-checks)
  - [Logging](#logging)
  - [Troubleshooting](#troubleshooting)
    - [Jellyfin container will not start](#jellyfin-container-will-not-start)
    - [Permission denied errors](#permission-denied-errors)
    - [Jellyfin is inaccessible](#jellyfin-is-inaccessible)
    - [Container reports unhealthy](#container-reports-unhealthy)
    - [Environment variable changes are not applied](#environment-variable-changes-are-not-applied)
  - [Backup and Recovery](#backup-and-recovery)
    - [Create a backup](#create-a-backup)
    - [Restore a backup](#restore-a-backup)
  - [References](#references)
<!--toc:end-->

Docker Compose deployment for [Jellyfin](https://jellyfin.org/), an open-source media server for organizing, managing, and streaming your personal media library.

## Features

- Docker Compose deployment
- Host networking for network discovery
- Persistent configuration and cache storage
- Configurable DNS and timezone
- Automatic container restarts
- Container health checks
- Log rotation
- Environment-variable-based configuration

## Prerequisites

- Linux host
- Docker Engine
- Docker Compose plugin
- Media storage directory

Verify Docker and Docker Compose are installed:

```bash
docker --version
docker compose version
```

## Directory Structure

The default configuration uses the following directory layout:

```text
/opt/
└── jellyfin/
    ├── config-dir/
    └── cache-dir/

/media/
└── ...
```

| Directory | Purpose |
|---|---|
| `/opt/jellyfin/config-dir` | Jellyfin configuration, database, metadata, and plugins |
| `/opt/jellyfin/cache-dir` | Cache and temporary files |
| `/media` | Media library mounted into Jellyfin |

## Getting Started

### TLDR

```bash
curl -fsSLO https://raw.githubusercontent.com/ConnerWill/docker-compose-configs/refs/heads/main/media/jellyfin-media-server/setup-jellyfin.sh && less ./setup-jellyfin.sh && bash ./setup-jellyfin.sh
```

### 1. Create the project directory

```bash
sudo mkdir -p /opt/docker/jellyfin
cd /opt/docker/jellyfin
```

Place your Docker Compose file in this directory and name it `compose.yaml`.

### 2. Create the required directories

```bash
sudo mkdir -p /opt/jellyfin/config-dir
sudo mkdir -p /opt/jellyfin/cache-dir
sudo mkdir -p /media
```

### 3. Set directory permissions

Determine your current UID and GID:

```bash
id
```

Assign ownership of the Jellyfin directories to your user:

```bash
sudo chown -R "$(id -u):$(id -g)" /opt/jellyfin
```

Adjust media permissions according to your existing storage and access requirements:

```bash
sudo chown -R "$(id -u):$(id -g)" /media
```

**Note:** The `user:` directive is currently commented out in the Compose file. The container therefore runs using the image's default user. Verify container permissions before enabling a custom UID/GID.

### 4. Configure environment variables (Optional)

Create a `.env` file alongside `compose.yaml`:

```dotenv
# General
TZ=America/Chicago
DNS1=1.1.1.1
DNS2=8.8.8.8

# Jellyfin
JELLYFIN_IMAGE=jellyfin/jellyfin
JELLYFIN_IMAGE_VERSION=latest
JELLYFIN_NAME=jellyfin
JELLYFIN_PORT=8096
JELLYFIN_CONFIG=/opt/jellyfin/config-dir
JELLYFIN_CACHE=/opt/jellyfin/cache-dir
JELLYFIN_MEDIA=/media
```

All variables have defaults in the Compose file, so this step is optional.

### 5. Validate the Compose configuration

```bash
docker compose config
```

### 6. Pull the image

```bash
docker compose pull
```

### 7. Start Jellyfin

```bash
docker compose up -d
```

Verify the container is running:

```bash
docker compose ps
```

View the logs:

```bash
docker compose logs -f jellyfin
```

### 8. Access Jellyfin

Open the following URL in your browser:

```text
http://<SERVER_IP>:8096
```

Complete the initial setup wizard:

1. Create your administrator account.
2. Select your preferred language.
3. Add your media libraries.
4. Configure metadata providers.
5. Configure playback and transcoding settings.

---

## Managing Jellyfin

Run these commands from the directory containing `compose.yaml`.

### Start

```bash
docker compose up -d
```

### Stop

```bash
docker compose down
```

### Restart

```bash
docker compose restart jellyfin
```

### View container status

```bash
docker compose ps
```

### Follow logs

```bash
docker compose logs -f jellyfin
```

### View the last 100 log lines

```bash
docker compose logs --tail=100 jellyfin
```

### Update Jellyfin

```bash
docker compose pull
docker compose up -d
```

### Force container recreation

```bash
docker compose up -d --force-recreate
```

### Open a shell inside the container

```bash
docker compose exec jellyfin /bin/bash
```

### Check container health

```bash
docker inspect --format '{{.State.Health.Status}}' jellyfin
```

### Remove unused Docker images

```bash
docker image prune -f
```

---

## Networking

Jellyfin uses Docker host networking:

```yaml
network_mode: host
```

This means Jellyfin shares the host's network namespace instead of using Docker bridge networking.

Advantages:

- Simplified network discovery
- Easier DLNA and multicast discovery
- No Docker port mapping required
- Direct access to host network interfaces

Jellyfin's default web interface is accessible at:

```text
http://<SERVER_IP>:8096
```

**DNS note:** Docker's service-level `dns` configuration is not supported with host networking. DNS resolution is controlled by the host's network configuration.

---

## Health Checks

Jellyfin includes a health check against its local health endpoint:

```yaml
healthcheck:
  test: ["CMD-SHELL", "curl -fsS http://127.0.0.1:${JELLYFIN_PORT:-8096}/health || exit 1"]
  interval: 30s
  retries: 3
  start_period: 20s
  timeout: 5s
```

Configuration:

| Setting | Value |
|---|---|
| Interval | 30 seconds |
| Retries | 3 |
| Start period | 20 seconds |
| Timeout | 5 seconds |

Check health status:

```bash
docker inspect --format '{{.State.Health.Status}}' jellyfin
```

---

## Logging

Jellyfin uses Docker's `json-file` logging driver with log rotation:

```yaml
logging:
  driver: json-file
  options:
    max-size: "10m"
    max-file: "3"
```

This limits retained container logs to approximately 30 MB across three files.

View logs:

```bash
docker compose logs -f jellyfin
```

---

## Troubleshooting

### Jellyfin container will not start

Inspect container logs:

```bash
docker compose logs --tail=100 jellyfin
```

Inspect container state:

```bash
docker inspect jellyfin
```

### Permission denied errors

Check directory ownership and permissions:

```bash
ls -ld /opt/jellyfin/config-dir
ls -ld /opt/jellyfin/cache-dir
ls -ld /media
```

Ensure the container's runtime user has the required read/write permissions.

### Jellyfin is inaccessible

Check whether Jellyfin is listening on port 8096:

```bash
sudo ss -tulpn | grep ':8096'
```

Check your host firewall and ensure TCP port 8096 is allowed.

### Container reports unhealthy

Inspect health-check output:

```bash
docker inspect --format '{{json .State.Health}}' jellyfin
```

Test the health endpoint manually:

```bash
curl -v http://127.0.0.1:8096/health
```

### Environment variable changes are not applied

Recreate the container:

```bash
docker compose up -d --force-recreate
```

---

## Backup and Recovery

Jellyfin's configuration contains important application state, including:

- User accounts
- Library configuration
- Metadata
- Plugins
- Application settings
- Database information

Back up the configuration directory regularly.

### Create a backup

Stop Jellyfin first to ensure a consistent backup:

```bash
docker compose stop jellyfin
```

Create the backup:

```bash
sudo tar -czf "/opt/jellyfin-backup-$(date +%F).tar.gz" \
    -C /opt/jellyfin config-dir
```

Start Jellyfin again:

```bash
docker compose start jellyfin
```

The cache directory is generally rebuildable and does not need to be included in routine backups.

### Restore a backup

Stop Jellyfin:

```bash
docker compose down
```

Restore the backup:

```bash
sudo tar -xzf /path/to/backup.tar.gz -C /opt/jellyfin
```

Start Jellyfin:

```bash
docker compose up -d
```

---

## References

- [Jellyfin Documentation](https://jellyfin.org/docs/)
- [Jellyfin Docker Installation](https://jellyfin.org/docs/general/installation/container/)
- [Docker Compose Documentation](https://docs.docker.com/compose/)
