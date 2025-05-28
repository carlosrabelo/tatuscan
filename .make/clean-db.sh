#!/usr/bin/env bash
# Clean local TatuScan SQLite database files only.
set -euo pipefail

SCRIPT_DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"
PROJECT_ROOT="$(dirname "$SCRIPT_DIR")"
DATA_DIR="$PROJECT_ROOT/data"

echo "→ Cleaning database..."
echo "  WARNING: This will delete all local database files!"
echo ""

# Ask for confirmation
read -p "  Are you sure you want to delete database files? [y/N] " -n 1 -r
echo ""

if [[ ! $REPLY =~ ^[Yy]$ ]]; then
    echo "✗ Database cleanup cancelled"
    exit 0
fi

if [ -d "$DATA_DIR" ]; then
    rm -rf "$DATA_DIR"
    echo "  ✓ Removed $DATA_DIR"
fi

for comp in api client web; do
  for ext in db db-shm db-wal; do
    if compgen -G "$PROJECT_ROOT/$comp/*.$ext" > /dev/null 2>&1; then
      rm -f "$PROJECT_ROOT/$comp"/*."$ext"
      echo "  ✓ Removed $comp/*.$ext files"
    fi
  done
done
rm -f /tmp/tatuscan.db /tmp/tatuscan.db-shm /tmp/tatuscan.db-wal 2>/dev/null || true

echo "✓ Database cleanup completed"
