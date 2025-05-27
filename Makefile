MAKEFLAGS += --no-print-directory

.DEFAULT_GOAL := help

.PHONY: help \
	build client-build client-build-windows client-build-all \
	api-build web-build tools-build \
	test client-test api-test web-test tools-test quality \
	client-run api-run web-run \
	client-install client-uninstall client-package \
	local-start local-stop local-test \
	stack-build stack-start stack-stop stack-logs stack-push \
	deploy release \
	pack-k8s \
	clean clean-bin clean-db clean-all

# ---------------------------------------------------------------------------
# Help (grouped)
# ---------------------------------------------------------------------------

help: ## Show targets by section
	@echo "tatuscan — monorepo orchestrator"
	@echo ""
	@echo "Build"
	@echo "  build                 Build client + api + web + tools"
	@echo "  client-build          Build client (Linux)"
	@echo "  client-build-windows  Build client (Windows)"
	@echo "  client-build-all      Build client (all platforms)"
	@echo "  api-build             Build API"
	@echo "  web-build             Build web panel"
	@echo "  tools-build           Build admin tools"
	@echo ""
	@echo "Test / quality"
	@echo "  test                  Test all components"
	@echo "  client-test api-test web-test tools-test"
	@echo "  quality               fmt + lint in all Go components"
	@echo ""
	@echo "Run locally (binaries, no Docker)"
	@echo "  local-start           Start API+web via .make/local.sh"
	@echo "  local-test            Unit tests + HTTP smoke (local)"
	@echo "  local-stop            Stop local-start processes"
	@echo "  api-run web-run client-run   Run one component (ARGS=… for client)"
	@echo ""
	@echo "Docker lab (this machine — deploy/docker)"
	@echo "  stack-build           Build Compose images"
	@echo "  stack-start           Build + up (ports 8040/8050)"
	@echo "  stack-stop            Compose down"
	@echo "  stack-logs            Follow Compose logs"
	@echo "  stack-push            Build + push images to registry"
	@echo ""
	@echo "Production (Docker host via SSH)"
	@echo "  deploy                Pull + up (requires HOST=…)"
	@echo "  release               stack-push then deploy"
	@echo "                        HOST=host  DEPLOY_DIR=/opt/make/tatuscan"
	@echo ""
	@echo "Client install"
	@echo "  client-install        Build + install binary to ~/.local/bin"
	@echo "  client-uninstall      Remove ~/.local/bin install"
	@echo "  client-package        Build + .deb (daemon enable --now)"
	@echo ""
	@echo "Optional packaging"
	@echo "  pack-k8s              Apply manifests under deploy/k8s/"
	@echo ""
	@echo "Clean"
	@echo "  clean                 Binaries + Docker cache"
	@echo "  clean-bin             Binaries only"
	@echo "  clean-db              Local database files"
	@echo "  clean-all             Binaries + database"

# ---------------------------------------------------------------------------
# Build
# ---------------------------------------------------------------------------

build: client-build api-build web-build tools-build
	@echo "✓ Full build completed"

client-build:
	@$(MAKE) -C client build

client-build-windows:
	@$(MAKE) -C client build-windows

client-build-all:
	@$(MAKE) -C client build-all

api-build:
	@$(MAKE) -C api build

web-build:
	@$(MAKE) -C web build

tools-build:
	@$(MAKE) -C tools build

# ---------------------------------------------------------------------------
# Test / quality
# ---------------------------------------------------------------------------

test: client-test api-test web-test tools-test

client-test:
	@$(MAKE) -C client test

api-test:
	@$(MAKE) -C api test

web-test:
	@$(MAKE) -C web test

tools-test:
	@$(MAKE) -C tools test

quality:
	@$(MAKE) -C client quality
	@$(MAKE) -C api quality
	@$(MAKE) -C web quality
	@$(MAKE) -C tools quality

# ---------------------------------------------------------------------------
# Run (binaries)
# ---------------------------------------------------------------------------

client-run:
	@$(MAKE) -C client run ARGS='$(ARGS)'

api-run:
	@$(MAKE) -C api run

web-run:
	@$(MAKE) -C web run

local-start:
	@./.make/local.sh start

local-test:
	@./.make/local.sh test

local-stop:
	@./.make/local.sh stop

# ---------------------------------------------------------------------------
# Client install / package
# ---------------------------------------------------------------------------

client-install:
	@$(MAKE) -C client install

client-uninstall:
	@$(MAKE) -C client uninstall

client-package:
	@$(MAKE) -C client package

# ---------------------------------------------------------------------------
# Docker lab (local Compose)
# ---------------------------------------------------------------------------

stack-build:
	@cd deploy/docker && docker compose build

stack-start: stack-build
	@cd deploy/docker && docker compose up -d

stack-stop:
	@cd deploy/docker && docker compose down

stack-logs:
	@cd deploy/docker && docker compose logs -f --tail=200

stack-push:
	@./.make/stack-push.sh

# ---------------------------------------------------------------------------
# Production (HOST required)
# ---------------------------------------------------------------------------

deploy:
	@HOST='$(HOST)' DEPLOY_DIR='$(DEPLOY_DIR)' ./.make/deploy.sh

release: stack-push deploy
	@echo "✓ release: images pushed and $(HOST) updated"

# ---------------------------------------------------------------------------
# Optional packaging (not d051)
# ---------------------------------------------------------------------------

pack-k8s:
	@$(MAKE) -C deploy k8s-deploy

# ---------------------------------------------------------------------------
# Clean
# ---------------------------------------------------------------------------

clean:
	@./.make/clean.sh

clean-bin:
	@./.make/clean-bin.sh

clean-db:
	@./.make/clean-db.sh

clean-all: clean-bin clean-db
	@echo "✓ Full cleanup completed (binaries + database)"
