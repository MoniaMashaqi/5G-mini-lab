#!/usr/bin/env bash
# setup.sh - one-time preparation of the 5G mini lab
set -e
cd "$(dirname "$0")"
COMMIT=ff41a305959d1d7bd75c4ca935d5a8edc70d965a

need() { command -v "$1" >/dev/null || { echo "[FAIL] Missing: $1"; exit 1; }; }
need docker; need git; need ip
docker compose version >/dev/null 2>&1 || { echo "[FAIL] Missing: docker compose"; exit 1; }
docker info >/dev/null 2>&1 || { echo "[FAIL] Docker not running (or no permission)"; exit 1; }
echo "[OK] Docker, Compose and git found"

echo "[1/4] Downloading upstream project (pinned version)"
[ -d docker_open5gs ] || git clone https://github.com/herlesupreeth/docker_open5gs
(cd docker_open5gs && git checkout -q $COMMIT)

echo "[2/4] Pulling Docker images (large download, be patient)"
docker pull ghcr.io/herlesupreeth/docker_open5gs:master
docker tag ghcr.io/herlesupreeth/docker_open5gs:master docker_open5gs
docker pull ghcr.io/herlesupreeth/docker_ueransim:master
docker tag ghcr.io/herlesupreeth/docker_ueransim:master docker_ueransim

echo "[3/4] Detecting this machine's IP"
IP=$(ip route get 1.1.1.1 | awk '{for(i=1;i<=NF;i++) if($i=="src") print $(i+1)}')
[ -n "$IP" ] || { echo "[FAIL] Could not detect IP"; exit 1; }
sed -i "s/^DOCKER_HOST_IP=.*/DOCKER_HOST_IP=$IP/" docker_open5gs/.env
echo "      DOCKER_HOST_IP=$IP"

echo "[4/4] Ready. Now run:  ./lab.sh all"
