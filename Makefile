MAKEFLAGS += --no-print-directory

.DEFAULT_GOAL := help

.PHONY: api-build api-run api-test build clean clean-all clean-db clean-docker \
	client-build client-build-all client-build-windows client-install \
	client-package client-run client-test client-uninstall deploy help \
	local-start local-stop local-test quality release stack-build stack-logs \
	stack-push stack-start stack-stop test tools-build tools-test web-build \
	web-run web-test

help: ## Show available targets
	@echo "tatuscan — monorepo orchestrator"
	@echo ""
	@grep -hE '^[a-zA-Z0-9_-]+:.*## ' $(MAKEFILE_LIST) \
		| sort \
		| awk 'BEGIN {FS = ":.*## "} {printf "  %-22s %s\n", $$1, $$2}'
	@echo ""
	@echo "Vars: HOST=... [DEPLOY_DIR=/opt/<HOST>/tatuscan] (deploy/release), ARGS=... (client-run)"
	@echo "Optional k8s/systemd packaging: make -C deploy help"

# ---------------------------------------------------------------------------
# Build
# ---------------------------------------------------------------------------

build: client-build api-build web-build tools-build ## Build client, API, web, and tools
	@echo "✓ Full build completed"

client-build: ## Build client (Linux)
	@$(MAKE) -C client build

client-build-windows: ## Build client (Windows)
	@$(MAKE) -C client build-windows

client-build-all: ## Build client (all platforms)
	@$(MAKE) -C client build-all

api-build: ## Build API
	@$(MAKE) -C api build

web-build: ## Build web panel
	@$(MAKE) -C web build

tools-build: ## Build admin tools
	@$(MAKE) -C tools build

# ---------------------------------------------------------------------------
# Test / quality
# ---------------------------------------------------------------------------

test: client-test api-test web-test tools-test ## Run unit tests in all components

client-test: ## Run client tests
	@$(MAKE) -C client test

api-test: ## Run API tests
	@$(MAKE) -C api test

web-test: ## Run web tests
	@$(MAKE) -C web test

tools-test: ## Run tools tests
	@$(MAKE) -C tools test

quality: ## Run fmt + vet in all Go components
	@$(MAKE) -C client quality
	@$(MAKE) -C api quality
	@$(MAKE) -C web quality
	@$(MAKE) -C tools quality

# ---------------------------------------------------------------------------
# Run locally (binaries, no Docker)
# ---------------------------------------------------------------------------

client-run: ## Run client agent locally (pass ARGS=...)
	@$(MAKE) -C client run ARGS='$(ARGS)'

api-run: ## Run API locally
	@$(MAKE) -C api run

web-run: ## Run web panel locally
	@$(MAKE) -C web run

local-start: ## Start local API + web (no Docker)
	@./.make/local.sh start

local-test: ## Run unit tests + local HTTP smoke
	@./.make/local.sh test

local-stop: ## Stop processes started by local-start
	@./.make/local.sh stop

# ---------------------------------------------------------------------------
# Client install / package
# ---------------------------------------------------------------------------

client-install: ## Install client to ~/.local/bin (requires prior make client-build)
	@$(MAKE) -C client install

client-uninstall: ## Remove client from ~/.local/bin
	@$(MAKE) -C client uninstall

client-package: ## Build client .deb into client/dist/ (requires prior make client-build)
	@$(MAKE) -C client package

# ---------------------------------------------------------------------------
# Docker lab (local Compose)
# ---------------------------------------------------------------------------

stack-build: ## Build local Compose images
	@cd deploy/docker && VERSION="$$(git describe --tags --always --dirty 2>/dev/null || echo dev)" docker compose build

stack-start: stack-build ## Build and start local Compose stack (ports 8040/8050)
	@cd deploy/docker && docker compose up -d

stack-stop: ## Stop local Compose stack
	@cd deploy/docker && docker compose down

stack-logs: ## Follow local Compose logs
	@cd deploy/docker && docker compose logs -f --tail=200

stack-push: ## Build and push API + web images to registry
	@./.make/stack-push.sh

# ---------------------------------------------------------------------------
# Production (HOST required)
# ---------------------------------------------------------------------------

deploy: ## Sync deploy/prod and pull + up on HOST (requires HOST=...)
	@HOST='$(HOST)' DEPLOY_DIR='$(DEPLOY_DIR)' ./.make/deploy.sh

release: ## Build, push images, and deploy to HOST (requires HOST=...)
	@test -n "$(HOST)" || { echo "error: set HOST (example: make release HOST=d051)" >&2; exit 1; }
	@$(MAKE) stack-push
	@$(MAKE) deploy HOST='$(HOST)' DEPLOY_DIR='$(DEPLOY_DIR)'
	@echo "✓ release: images pushed and $(HOST) updated"

# ---------------------------------------------------------------------------
# Clean
# ---------------------------------------------------------------------------

clean: ## Remove binaries and packages across all components
	@$(MAKE) -C client clean
	@$(MAKE) -C api clean
	@$(MAKE) -C web clean
	@$(MAKE) -C tools clean

clean-docker: ## Remove local tatuscan Docker containers, volumes, and images
	@./.make/clean-docker.sh

clean-db: ## Remove local SQLite database files (interactive)
	@./.make/clean-db.sh

clean-all: clean clean-docker clean-db ## Remove binaries, local Docker lab resources, and local DB
	@echo "✓ Full cleanup completed"
