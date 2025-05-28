MAKEFLAGS += --no-print-directory

.DEFAULT_GOAL := help

.PHONY: help k8s-delete k8s-deploy k8s-logs k8s-port-forward k8s-status \
	systemd-install systemd-status systemd-uninstall

help: ## Show available targets
	@echo "tatuscan deploy — optional k8s and systemd helpers"
	@echo ""
	@grep -hE '^[a-zA-Z0-9_-]+:.*## ' $(MAKEFILE_LIST) \
		| sort \
		| awk 'BEGIN {FS = ":.*## "} {printf "  %-20s %s\n", $$1, $$2}'
	@echo ""
	@echo "Docker lab and production deploys run from repo root:"
	@echo "  make stack-* | make deploy HOST=... | make release HOST=..."

# ---------------------------------------------------------------------------
# Kubernetes (optional)
# ---------------------------------------------------------------------------

k8s-deploy: ## Apply Kubernetes manifests
	@echo "→ Deploying to Kubernetes…"
	@kubectl apply -f k8s/namespace.yaml
	@kubectl apply -f k8s/configmap.yaml
	@kubectl apply -f k8s/secret.yaml
	@kubectl apply -f k8s/pvc.yaml
	@kubectl apply -f k8s/deployment.yaml
	@kubectl apply -f k8s/service.yaml
	@echo "✓ Kubernetes apply completed"
	@echo "Ingress (optional): kubectl apply -f k8s/ingress.yaml"

k8s-delete: ## Delete Kubernetes resources
	@echo "→ Deleting Kubernetes resources…"
	@kubectl delete -f k8s/ingress.yaml --ignore-not-found=true
	@kubectl delete -f k8s/service.yaml --ignore-not-found=true
	@kubectl delete -f k8s/deployment.yaml --ignore-not-found=true
	@kubectl delete -f k8s/pvc.yaml --ignore-not-found=true
	@kubectl delete -f k8s/secret.yaml --ignore-not-found=true
	@kubectl delete -f k8s/configmap.yaml --ignore-not-found=true
	@kubectl delete -f k8s/namespace.yaml --ignore-not-found=true

k8s-status: ## Show status in namespace tatuscan
	@echo "Kubernetes status (namespace tatuscan):"
	@kubectl get all -n tatuscan

k8s-logs: ## Follow API deployment logs
	@kubectl logs -f deployment/tatuscan-api -n tatuscan

k8s-port-forward: ## Port forward API:8040 and Web:8050 locally
	@echo "Port forwarding API:8040 and Web:8050…"
	@trap 'kill $$PID 2>/dev/null || true' INT TERM EXIT; \
	kubectl port-forward service/tatuscan-api 8040:8040 -n tatuscan & \
	PID=$$!; \
	kubectl port-forward service/tatuscan-web 8050:8050 -n tatuscan

# ---------------------------------------------------------------------------
# Systemd (optional — api + web only)
# ---------------------------------------------------------------------------

systemd-install: ## Install api + web systemd units under /opt/tatuscan
	@echo "→ Installing systemd units…"
	@cd systemd && sudo ./install.sh

systemd-uninstall: ## Remove systemd units and binaries (PURGE=1 drops DB/logs)
	@echo "→ Uninstalling systemd units…"
	@cd systemd && sudo env PURGE="$(PURGE)" ./uninstall.sh

systemd-status: ## Show systemd unit status and recent logs
	@systemctl status tatuscan-api.service tatuscan-web.service || true
	@journalctl -u tatuscan-api.service -u tatuscan-web.service -n 20 --no-pager || true
