# Local development shortcuts.
# Uses the local Docker Postgres (port 5433) unless DATABASE_URL is set in the shell,
# so apps/server/.env can keep pointing at a remote database without being touched.

DATABASE_URL ?= postgresql://inventory:inventory@localhost:5433/inventory?schema=public
export DATABASE_URL

# Use a global pnpm if installed, otherwise the version pinned in package.json via npx.
PNPM := $(shell command -v pnpm >/dev/null 2>&1 && echo pnpm || echo npx -y pnpm@9.15.0)

.PHONY: dev setup install db-up db-wait migrate seed studio stop help

help:
	@echo "make dev      - start Postgres, apply migrations, run API (:5000) + web (:5173)"
	@echo "make setup    - first-time setup: install deps, migrate, seed"
	@echo "make seed     - seed demo users + sample drop"
	@echo "make studio   - open Prisma Studio"
	@echo "make stop     - stop the Postgres container"

dev: db-up node_modules migrate
	$(PNPM) dev

setup: db-up install migrate seed

install:
	$(PNPM) install

node_modules:
	$(PNPM) install

db-up:
	docker compose up -d postgres
	@$(MAKE) --no-print-directory db-wait

db-wait:
	@echo "Waiting for Postgres..."
	@until docker compose exec -T postgres pg_isready -U inventory -d inventory >/dev/null 2>&1; do sleep 1; done
	@echo "Postgres is ready."

migrate:
	$(PNPM) db:generate
	$(PNPM) --filter @inventory/server exec prisma migrate deploy

seed:
	$(PNPM) db:seed

studio:
	$(PNPM) db:studio

stop:
	docker compose stop postgres
