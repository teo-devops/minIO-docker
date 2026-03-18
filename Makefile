.PHONY: help install-docker setup-disk harden up configure verify all

SCRIPTS_DIR := scripts
CONFIGS_DIR := configs

help:
	@echo "MinIO Deployment Orchestrator (Hardened Architecture)"
	@echo "  make install-docker  - Install Docker Engine"
	@echo "  make setup-disk      - Format and mount /dev/sdb"
	@echo "  make harden          - Apply OS Tuning (Limits & Sysctl)"
	@echo "  make up              - Start MinIO + Nginx Stack"
	@echo "  make configure       - Configure buckets, users, and policies"
	@echo "  make verify          - Check health and status"
	@echo "  make all             - Run full sequence"

install-docker:
	@chmod +x $(SCRIPTS_DIR)/install-docker.sh
	@sudo ./$(SCRIPTS_DIR)/install-docker.sh

setup-disk:
	@chmod +x $(SCRIPTS_DIR)/setup-disk.sh
	@sudo ./$(SCRIPTS_DIR)/setup-disk.sh

harden:
	@chmod +x $(SCRIPTS_DIR)/hardening.sh
	@./$(SCRIPTS_DIR)/hardening.sh

up:
	@if [ ! -f .env ]; then echo "Error: .env file missing. Copy .env.example to .env and edit it."; exit 1; fi
	@docker compose up -d

configure:
	@chmod +x $(SCRIPTS_DIR)/setup-buckets.sh
	@./$(SCRIPTS_DIR)/setup-buckets.sh

verify:
	@docker compose ps
	@echo "Checking health endpoint via Nginx..."
	@curl -I http://localhost:9000/minio/health/live || echo "Warning: Health check failed."

all: install-docker setup-disk harden up
	@echo "Waiting 15s for MinIO Distributed to start..."
	@sleep 15
	@$(MAKE) configure
	@$(MAKE) verify
