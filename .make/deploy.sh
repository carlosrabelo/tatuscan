#!/usr/bin/env bash
# Sync deploy/prod/ descriptor bundle, pull latest api+web images, and recreate
# containers on the production host under /opt/<HOST>/tatuscan.
# Host comes from HOST (required). Optional DEPLOY_DIR (default /opt/<HOST>/tatuscan).
set -euo pipefail

if [[ -z "${HOST:-}" ]]; then
	echo "error: set HOST (example: make deploy HOST=d051)" >&2
	exit 1
fi

ROOT="$(cd "$(dirname "$0")/.." && pwd)"
DIR="${DEPLOY_DIR:-/opt/${HOST}/tatuscan}"
NET="${HOST}-net"
printf -v DIR_Q '%q' "$DIR"

echo "→ Syncing deploy/prod/ to ${HOST}:${DIR}"
tar -C "$ROOT/deploy/prod" -cf - service.yml docker-compose.yml nginx |
	ssh -o BatchMode=yes "$HOST" "sudo mkdir -p $DIR_Q && sudo tar -xf - -C $DIR_Q"

echo "→ Deploying to ${HOST}:${DIR}"
printf -v REMOTE_CMD 'sudo bash -s -- %q %q %q %q %q %q %q' \
	"$DIR" \
	"$NET" \
	"${TIMEZONE:-America/Cuiaba}" \
	"${LOG_LEVEL:-INFO}" \
	"${TATUSCAN_LANG:-en}" \
	"${TATUSCAN_API_TOKEN:-}" \
	"${TATUSCAN_VERSION:-latest}"

ssh -o BatchMode=yes "$HOST" "$REMOTE_CMD" <<'EOF'
set -euo pipefail
DIR="$1"
NET="$2"
TIMEZONE="$3"
LOG_LEVEL="$4"
TATUSCAN_LANG="$5"
TATUSCAN_API_TOKEN="$6"
TATUSCAN_VERSION="$7"

if [[ ! -d "$DIR/data" ]]; then
	install -d -m 0775 -o 1000 -g 1000 "$DIR/data"
fi

if [[ ! -f "$DIR/.env" ]]; then
	umask 077
	cat >"$DIR/.env" <<ENV
HOST_NET=${NET}
DATA_DIR=${DIR}
RESTART_POLICY=unless-stopped
TIMEZONE=${TIMEZONE}
LOG_LEVEL=${LOG_LEVEL}
TATUSCAN_LANG=${TATUSCAN_LANG}
TATUSCAN_API_TOKEN=${TATUSCAN_API_TOKEN}
TATUSCAN_VERSION=${TATUSCAN_VERSION}
ENV
fi

docker network inspect "$NET" >/dev/null 2>&1 || docker network create "$NET" >/dev/null

cd "$DIR"
docker compose pull
docker compose up -d --remove-orphans
EOF

echo "→ Health"
ssh -o BatchMode=yes "$HOST" \
	'sudo docker inspect tatuscan-api tatuscan-web --format "{{.Name}} {{.State.Status}}{{if .State.Health}} health={{.State.Health.Status}}{{end}}"'

echo "✓ Deploy finished on ${HOST}"
