#!/usr/bin/env bash
# Pull latest api+web images and recreate containers on the production host.
# Host comes from HOST (required). Optional DEPLOY_DIR (default /opt/make/tatuscan).
set -euo pipefail

if [[ -z "${HOST:-}" ]]; then
	echo "error: set HOST (example: make deploy HOST=d051)" >&2
	exit 1
fi

DIR="${DEPLOY_DIR:-/opt/make/tatuscan}"

echo "→ Deploying to ${HOST}:${DIR}"
ssh -o BatchMode=yes "$HOST" "cd '$DIR' && sudo docker compose pull && sudo docker compose up -d"

echo "→ Health"
ssh -o BatchMode=yes "$HOST" \
	'sudo docker inspect tatuscan-api tatuscan-web --format "{{.Name}} {{.State.Status}}{{if .State.Health}} health={{.State.Health.Status}}{{end}}"'

echo "✓ Deploy finished on ${HOST}"
