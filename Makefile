# Makefile — common operations for terraform-aws-data-infra
# ENV selects the environment file (dev | prod). Default: dev.
ENV ?= dev

.PHONY: help test tf-fmt tf-validate tf-init tf-plan tf-apply tf-destroy tf-test clean

help:
	@echo "Available targets:"
	@echo "  test        Run Lambda unit tests (stdlib unittest, no AWS needed)"
	@echo "  tf-fmt      terraform fmt -check -recursive"
	@echo "  tf-validate fmt + validate + terraform test (mock provider)"
	@echo "  tf-init     terraform init"
	@echo "  tf-plan     terraform plan (ENV=$(ENV))"
	@echo "  tf-apply    terraform apply (ENV=$(ENV))"
	@echo "  tf-destroy  terraform destroy (ENV=$(ENV))"
	@echo "  clean       Remove local build artifacts"

test:
	python3 -m unittest discover -s lambda/tests -v

tf-fmt:
	terraform fmt -check -recursive

tf-validate:
	./scripts/validate.sh

tf-init:
	terraform init

tf-plan:
	terraform plan -var-file=environments/$(ENV).tfvars

tf-apply:
	terraform apply -var-file=environments/$(ENV).tfvars

tf-destroy:
	terraform destroy -var-file=environments/$(ENV).tfvars

tf-test:
	terraform test

clean:
	find . -name '__pycache__' -type d -prune -exec rm -rf {} + 2>/dev/null || true
	rm -rf lambda/build lambda/dist .terraform
