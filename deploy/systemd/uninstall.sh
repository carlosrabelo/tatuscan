#!/usr/bin/env bash
# Remove api+web systemd units and binaries installed by install.sh.
# Leaves /var/lib/tatuscan (DB) and logs unless PURGE=1.
set -euo pipefail

INSTALL_DIR="/opt/tatuscan"
DATA_DIR="/var/lib/tatuscan"
LOG_DIR="/var/log/tatuscan"

if [[ $EUID -ne 0 ]]; then
  echo "[ERROR] This script must be run as root"
  exit 1
fi

systemctl disable --now tatuscan-web.service 2>/dev/null || true
systemctl disable --now tatuscan-api.service 2>/dev/null || true
# legacy units
systemctl disable --now tatuscan.socket 2>/dev/null || true
systemctl disable --now tatuscan.service 2>/dev/null || true

rm -f /etc/systemd/system/tatuscan-api.service
rm -f /etc/systemd/system/tatuscan-web.service
rm -f /etc/systemd/system/tatuscan.service
rm -f /etc/systemd/system/tatuscan.socket
rm -f /etc/systemd/system/tatuscan@.service
systemctl daemon-reload

rm -f "$INSTALL_DIR/bin/tatuscan-api" "$INSTALL_DIR/bin/tatuscan-web"
rmdir "$INSTALL_DIR/bin" 2>/dev/null || true
rmdir "$INSTALL_DIR" 2>/dev/null || true

if [[ "${PURGE:-}" == "1" ]]; then
  rm -rf "$DATA_DIR" "$LOG_DIR"
  echo "[INFO] Purged data ($DATA_DIR) and logs ($LOG_DIR)"
else
  echo "[INFO] Left data/logs intact ($DATA_DIR, $LOG_DIR). Purge with: PURGE=1 $0"
fi

echo "[INFO] Systemd units and binaries removed"
echo "[INFO] Status: systemctl status tatuscan-api tatuscan-web || true"
