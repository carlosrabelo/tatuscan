#!/usr/bin/env bash
# Clean local tatuscan Docker Compose containers, volumes, and images.
set -euo pipefail

SCRIPT_DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"

echo "→ Cleaning Docker resources for tatuscan..."
cd "$SCRIPT_DIR/../deploy/docker"
docker compose down --rmi local --volumes 2>/dev/null || true
docker image rm carlosrabelo/tatuscan-api:latest 2>/dev/null || true
docker image rm carlosrabelo/tatuscan-web:latest 2>/dev/null || true
echo "✓ Docker resources cleaned (project-specific only)"
