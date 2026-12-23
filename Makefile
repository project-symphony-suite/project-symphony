SHELL := /bin/bash
.DEFAULT_GOAL := help
PATH := $(HOME)/.local/bin:$(PATH)
export PATH

.PHONY: help hooks check check-all fmt fmt-check lint typecheck test build scan
.PHONY: fmt-check-platform lint-platform typecheck-platform test-platform build-platform scan-platform

help: ## Show available commands
	@grep -E '^[a-zA-Z_-]+:.*?## ' $(MAKEFILE_LIST) | awk 'BEGIN {FS=":.*?## "}; {printf "\033[36m%-20s\033[0m %s\n", $$1, $$2}'

hooks: ## Install git hooks (no --no-verify workflow)
	@git config core.hooksPath .githooks
	@chmod +x .githooks/*
	@echo "Git hooks installed (.githooks)."

fmt: ## Format repo files (md/yaml/scripts where supported)
	@./scripts/fmt.sh

fmt-check: fmt-check-platform ## Check formatting (non-zero on drift)

lint: lint-platform ## Lint repo files

typecheck: typecheck-platform ## Type/static checks

test: test-platform ## Run tests

build: build-platform ## Build/validate

scan: scan-platform ## Secret/dependency scan (local practical)

check: ## Run local quality gates (platform now; services when added)
	@./scripts/check.sh

check-all: check ## Alias for full local quality gates

fmt-check-platform:
	@./scripts/fmt-check.sh

lint-platform:
	@./scripts/lint.sh

typecheck-platform:
	@./scripts/typecheck.sh

test-platform:
	@./scripts/test.sh

build-platform:
	@./scripts/build.sh

scan-platform:
	@./scripts/scan.sh

.PHONY: up up-core up-full down clean logs ps infra-check infra-reset

up: ## Start core dependencies plus observability stack
	@docker compose --profile core --profile observability up -d

up-core: ## Start core dependencies only (Postgres, Redis, Kafka, RabbitMQ)
	@docker compose --profile core up -d

up-full: ## Start all data dependencies and observability (resource intensive)
	@docker compose --profile core --profile full --profile observability up -d

down: ## Stop local Compose services; preserve named data volumes
	@docker compose --profile core --profile full --profile observability down

clean: down ## Stop local Compose services and preserve named data volumes

logs: ## Follow local Compose logs
	@docker compose --profile core --profile full --profile observability logs -f --tail=100

ps: ## Show local Compose service status
	@docker compose --profile core --profile full --profile observability ps

infra-check: ## Validate Compose/configs and check running dependency health
	@docker compose --profile core --profile full --profile observability config --quiet
	@./scripts/infra-check.sh

infra-reset: ## Remove local Compose services and all their named data volumes
	@docker compose --profile core --profile full --profile observability down --volumes --remove-orphans

.PHONY: topics
topics: ## Ensure Kafka v1 event and dead-letter topics in local Compose
	@bash scripts/ensure-topics.sh
