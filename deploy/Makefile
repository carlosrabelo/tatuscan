# Makefile — packaging helpers under deploy/
# Production ship lives at the repo root: make deploy / make release (host d051).

MAKEFLAGS += --no-print-directory
.RECIPEPREFIX := >
.SHELL := /usr/bin/env bash

.DEFAULT_GOAL := help

.PHONY: help \
	docker-build docker-up docker-down docker-logs docker-clean \
	k8s-deploy k8s-delete k8s-status k8s-logs k8s-port-forward \
	systemd-install systemd-uninstall systemd-status \
	clean

help:
> @echo "deploy/ — packaging helpers (not the d051 production path)"
> @echo ""
> @echo "Prefer from repo root:"
> @echo "  make stack-*     Docker lab on this machine"
> @echo "  make deploy HOST=…    Production pull+up over SSH"
> @echo "  make release HOST=…   stack-push + deploy"
> @echo ""
> @echo "Docker lab (same as root stack-*; run from deploy/)"
> @echo "  docker-build     Build Compose images"
> @echo "  docker-up        Compose up -d"
> @echo "  docker-down      Compose down"
> @echo "  docker-logs      Follow logs"
> @echo "  docker-clean     down -v + prune"
> @echo ""
> @echo "Kubernetes (optional)"
> @echo "  k8s-deploy       Apply manifests"
> @echo "  k8s-delete       Delete resources"
> @echo "  k8s-status       Status in namespace tatuscan"
> @echo "  k8s-logs         API deployment logs"
> @echo "  k8s-port-forward Local 8040/8050"
> @echo ""
> @echo "Systemd (optional, this host — api+web only)"
> @echo "  systemd-install     Install units under /opt/tatuscan"
> @echo "  systemd-uninstall   Remove units + binaries (PURGE=1 drops DB/logs)"
> @echo "  systemd-status"
> @echo ""
> @echo "  clean            Docker lab cleanup"

# =========================
# Docker lab
# =========================
docker-build:
> @echo "→ Building Docker images…"
> cd docker && docker compose build

docker-up:
> @echo "→ Starting Docker services…"
> cd docker && docker compose up -d

docker-down:
> @echo "→ Stopping Docker services…"
> cd docker && docker compose down

docker-logs:
> @echo "→ Showing Docker logs…"
> cd docker && docker compose logs -f

docker-clean:
> @echo "→ Cleaning Docker artifacts…"
> cd docker && docker compose down -v
> docker system prune -f

# =========================
# Kubernetes
# =========================
k8s-deploy:
> @echo "→ Deploying to Kubernetes…"
> kubectl apply -f k8s/namespace.yaml
> kubectl apply -f k8s/configmap.yaml
> kubectl apply -f k8s/secret.yaml
> kubectl apply -f k8s/pvc.yaml
> kubectl apply -f k8s/deployment.yaml
> kubectl apply -f k8s/service.yaml
> @echo "✓ Kubernetes apply completed"
> @echo "Ingress (optional): kubectl apply -f k8s/ingress.yaml"

k8s-delete:
> @echo "→ Deleting Kubernetes resources…"
> kubectl delete -f k8s/ingress.yaml --ignore-not-found=true
> kubectl delete -f k8s/service.yaml --ignore-not-found=true
> kubectl delete -f k8s/deployment.yaml --ignore-not-found=true
> kubectl delete -f k8s/pvc.yaml --ignore-not-found=true
> kubectl delete -f k8s/secret.yaml --ignore-not-found=true
> kubectl delete -f k8s/configmap.yaml --ignore-not-found=true
> kubectl delete -f k8s/namespace.yaml --ignore-not-found=true

k8s-status:
> @echo "Kubernetes status (namespace tatuscan):"
> kubectl get all -n tatuscan

k8s-logs:
> kubectl logs -f deployment/tatuscan-api -n tatuscan

k8s-port-forward:
> @echo "Port forwarding API:8040 and Web:8050…"
> kubectl port-forward service/tatuscan-api 8040:8040 -n tatuscan &
> kubectl port-forward service/tatuscan-web 8050:8050 -n tatuscan

# =========================
# Systemd
# =========================
systemd-install:
> @echo "→ Installing systemd units…"
> cd systemd && sudo ./install.sh

systemd-uninstall:
> @echo "→ Uninstalling systemd units…"
> cd systemd && sudo env PURGE="$(PURGE)" ./uninstall.sh

systemd-status:
> systemctl status tatuscan-api.service tatuscan-web.service || true
> journalctl -u tatuscan-api.service -u tatuscan-web.service -n 20 --no-pager || true

# =========================
# Clean
# =========================
clean:
> @echo "→ Cleaning Docker lab artifacts…"
> cd docker && docker compose down -v 2>/dev/null || true
> docker system prune -f
> @echo "✓ Cleanup completed"
