.PHONY: help up down logs tf-init-local tf-apply-local tf-destroy-local test lint

TF_LOCAL = AWS_ACCESS_KEY_ID=test AWS_SECRET_ACCESS_KEY=test terraform -chdir=terraform

help: ## Affiche les commandes disponibles
	@grep -E '^[a-zA-Z_-]+:.*?## ' $(MAKEFILE_LIST) | awk 'BEGIN {FS = ":.*?## "}; {printf "  %-18s %s\n", $$1, $$2}'

up: ## Lance Airflow + LocalStack
	docker compose up -d --build

down: ## Arrête l'environnement local
	docker compose down

logs: ## Suit les logs Airflow
	docker compose logs -f airflow-scheduler

tf-init-local: ## Initialise Terraform
	$(TF_LOCAL) init

tf-apply-local: ## Crée l'infra sur LocalStack
	$(TF_LOCAL) apply -var="use_localstack=true" -auto-approve

tf-destroy-local: ## Détruit l'infra sur LocalStack
	$(TF_LOCAL) destroy -var="use_localstack=true" -auto-approve

test: ## Lance les tests
	pytest -q

lint: ## Vérifie le style du code
	ruff check .
