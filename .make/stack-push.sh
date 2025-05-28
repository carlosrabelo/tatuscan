#!/usr/bin/env bash
# Build api+web images and push to the configured registry (Docker Hub by default).
set -euo pipefail

ROOT="$(cd "$(dirname "$0")/.." && pwd)"
export VERSION="${VERSION:-$(git -C "$ROOT" describe --tags --always --dirty 2>/dev/null || echo dev)}"
cd "$ROOT/deploy/docker"

echo "→ Building images (VERSION=${VERSION})…"
docker compose build

echo "→ Pushing images…"
docker compose push

echo "✓ Images pushed (API_IMAGE / WEB_IMAGE or carlosrabelo/tatuscan-*:latest, VERSION=${VERSION})"
