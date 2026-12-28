# =============================================
# Project Manifest Generator Makefile
# Author: Dung Tran
# Last Modified: 2025-06-02
# =============================================

## ---------------------
## Configuration Section
## ---------------------

export PROJECT_NAME ?= placeholder
export ENV ?= dev
export MODULE_NAME ?= placeholder
export MODULE_PORT ?= 8080
export NAMESPACE ?= ptp
export INGRESS_ENABLE ?= no
export SECRET_ENABLE ?= no
export SCALE_ENABLE ?= no
export CONFIGMAP_ENABLE ?= no
export PROJECT_TYPE ?= service
export CHART_VERSION ?= 0.1.0
export APP_VERSION ?= 1.0
export ACCOUNT_ID ?= 123456789012

# Calculate image name by stripping project prefix if it exists
MODULE_WITHOUT_PREFIX := $(patsubst $(PROJECT_NAME)-%,%,$(MODULE_NAME))
export IMAGE_NAME := $(PROJECT_NAME)-$(ENV)-$(MODULE_WITHOUT_PREFIX)

# Tooling checks
HAS_ENVSUBST := $(shell command -v envsubst 2>/dev/null)
HAS_YQ := $(shell command -v yq 2>/dev/null)

## ---------------------
## Path Definitions
## ---------------------

TEMPLATE_DIR := ./templates
TEMPLATE_APP_DIR := $(TEMPLATE_DIR)/project-app
TEMPLATE_VALUES_DIR := $(TEMPLATE_DIR)/project-value
TEMPLATE_BOOTSTRAP_DIR := $(TEMPLATE_DIR)/project-bootstrap
TEMPLATE_ROOT_DIR := $(TEMPLATE_DIR)/project-root

# Project directories
PROJECT_APP_DIR := project-app/$(PROJECT_NAME)-$(ENV)/$(PROJECT_TYPE)
PROJECT_VALUE_DIR := project-value/$(PROJECT_NAME)-$(ENV)/$(PROJECT_TYPE)/$(MODULE_NAME)
PROJECT_BOOTSTRAP_DIR := project-bootstrap/$(ENV)
PROJECT_ROOT_DIR := project-root

# Template files
APP_FILES := Chart.yaml values.yaml
VALUE_FILES := Chart.yaml values.yaml
BOOTSTRAP_FILES := Chart.yaml values.yaml
ROOT_FILES := application-root-$(ENV).yaml

## ---------------------
## PHONY Targets
## ---------------------
.PHONY: help check-envsubst check-yq generate-project-structure init-project init-argocd-app init-helm-values init-bootstrap init-root-app add-service-to-app verify clean configure-service-flags

.DELETE_ON_ERROR:

help:
	@echo "Available targets:"
	@echo "  init-project      - Initialize the complete project structure"
	@echo "  init-argocd-app   - Create ArgoCD application chart in project-app"
	@echo "  init-helm-values  - Create Helm values files in project-value"
	@echo "  init-bootstrap    - Create bootstrap configuration"
	@echo "  init-root-app     - Create ArgoCD root application"
	@echo "  generate-project-structure - Create directory structure only"
	@echo "  verify            - Verify generated files"
	@echo "  clean             - Clean generated files"
	@echo ""
	@echo "Environment Variables:"
	@echo "  PROJECT_NAME      - Name of the project (default: placeholder)"
	@echo "  ENV               - Environment (dev/staging/prod, default: dev)"
	@echo "  MODULE_NAME       - Name of the module/service (default: placeholder)"
	@echo "  MODULE_PORT       - Port number (default: 8080)"
	@echo "  PROJECT_TYPE      - Type: service or platform (default: service)"
	@echo "  NAMESPACE         - Kubernetes namespace (default: ptp)"
	@echo "  ACCOUNT_ID        - AWS account ID (default: 123456789012)"
	@echo "  INGRESS_ENABLE    - Enable ingress (yes=add config, no=remove section, default: no)"
	@echo "  SECRET_ENABLE     - Enable secrets (yes=add config, no=remove section, default: no)"
	@echo "  SCALE_ENABLE      - Enable scaling (yes=add config, no=remove section, default: no)"
	@echo "  CONFIGMAP_ENABLE  - Enable configmap (yes=add config, no=remove section, default: no)"

## ---------------------
## Core Rules
## ---------------------

check-envsubst:
ifndef HAS_ENVSUBST
	$(error "envsubst is not installed. Please install gettext package")
endif

check-yq:
ifndef HAS_YQ
	$(error "yq is not installed. Please install yq: brew install yq")
endif

generate-project-structure:
	@echo "Creating structure for project $(PROJECT_NAME) in environment $(ENV)"
	@mkdir -p $(PROJECT_APP_DIR) $(PROJECT_VALUE_DIR) $(PROJECT_BOOTSTRAP_DIR) $(PROJECT_ROOT_DIR)

# Simplified pattern rules for file generation
$(PROJECT_APP_DIR)/%: $(TEMPLATE_APP_DIR)/% check-envsubst
	@[ ! -f "$@" ] && (mkdir -p $(@D) && envsubst < $< > $@) || true

$(PROJECT_VALUE_DIR)/%: $(TEMPLATE_VALUES_DIR)/% check-envsubst
	@[ ! -f "$@" ] && (mkdir -p $(@D) && envsubst < $< > $@) || true

$(PROJECT_BOOTSTRAP_DIR)/%: $(TEMPLATE_BOOTSTRAP_DIR)/% check-envsubst
	@[ ! -f "$@" ] && (mkdir -p $(@D) && envsubst < $< > $@) || true

$(PROJECT_ROOT_DIR)/%: $(TEMPLATE_ROOT_DIR)/% check-envsubst
	@[ ! -f "$@" ] && (mkdir -p $(@D) && envsubst < $< > $@) || true

# Configure feature flags in values.yaml
configure-service-flags: check-yq
	@echo "Configuring service feature flags for $(MODULE_NAME)..."
	@[ "$(INGRESS_ENABLE)" = "yes" ] && yq eval '.vnsilicon-service.ingress.enabled = true' -i "$(PROJECT_VALUE_DIR)/values.yaml" || yq eval 'del(.vnsilicon-service.ingress)' -i "$(PROJECT_VALUE_DIR)/values.yaml"
	@[ "$(SCALE_ENABLE)" = "yes" ] && yq eval '.vnsilicon-service.scaledObject.enabled = true' -i "$(PROJECT_VALUE_DIR)/values.yaml" || yq eval 'del(.vnsilicon-service.scaledObject)' -i "$(PROJECT_VALUE_DIR)/values.yaml"
	@[ "$(CONFIGMAP_ENABLE)" = "yes" ] && yq eval '.vnsilicon-service.configmap.enabled = true' -i "$(PROJECT_VALUE_DIR)/values.yaml" || yq eval 'del(.vnsilicon-service.configmap)' -i "$(PROJECT_VALUE_DIR)/values.yaml"
	@[ "$(SECRET_ENABLE)" = "yes" ] && yq eval '.vnsilicon-service.externalSecret.enabled = true' -i "$(PROJECT_VALUE_DIR)/values.yaml" || yq eval 'del(.vnsilicon-service.externalSecret)' -i "$(PROJECT_VALUE_DIR)/values.yaml"
	@echo "  ✅ Feature flags configured for $(MODULE_NAME)"

# Individual initialization targets
init-argocd-app: generate-project-structure $(addprefix $(PROJECT_APP_DIR)/,$(APP_FILES))
	@echo "ArgoCD application generated in $(PROJECT_APP_DIR)"

init-helm-values: generate-project-structure $(addprefix $(PROJECT_VALUE_DIR)/,$(VALUE_FILES)) configure-service-flags
	@echo "Helm values generated in $(PROJECT_VALUE_DIR)"

init-bootstrap: generate-project-structure $(addprefix $(PROJECT_BOOTSTRAP_DIR)/,$(BOOTSTRAP_FILES)) check-yq
	@echo "Adding $(PROJECT_NAME)-$(ENV) to bootstrap configuration..."
	@[ ! -f "$(PROJECT_BOOTSTRAP_DIR)/values.yaml" ] && envsubst < "$(TEMPLATE_BOOTSTRAP_DIR)/values.yaml" > "$(PROJECT_BOOTSTRAP_DIR)/values.yaml" || true
	@yq eval '.vnsilicon-argocd.spec.project[] | select(.name == "$(PROJECT_NAME)-$(ENV)")' "$(PROJECT_BOOTSTRAP_DIR)/values.yaml" | grep -q "$(PROJECT_NAME)-$(ENV)" || yq eval '.vnsilicon-argocd.spec.project += [{"name": "$(PROJECT_NAME)-$(ENV)"}]' -i "$(PROJECT_BOOTSTRAP_DIR)/values.yaml"
	@yq eval '.vnsilicon-argocd.spec.application[] | select(.name == "$(PROJECT_NAME)-$(PROJECT_TYPE)-$(ENV)")' "$(PROJECT_BOOTSTRAP_DIR)/values.yaml" | grep -q "$(PROJECT_NAME)-$(PROJECT_TYPE)-$(ENV)" || yq eval '.vnsilicon-argocd.spec.application += [{"name": "$(PROJECT_NAME)-$(PROJECT_TYPE)-$(ENV)", "project": "$(PROJECT_NAME)-$(ENV)", "source": {"path": "project-app/$(PROJECT_NAME)-$(ENV)/$(PROJECT_TYPE)"}}]' -i "$(PROJECT_BOOTSTRAP_DIR)/values.yaml"
	@echo "Bootstrap configuration generated in $(PROJECT_BOOTSTRAP_DIR)"

init-root-app: generate-project-structure $(addprefix $(PROJECT_ROOT_DIR)/,$(ROOT_FILES))
	@echo "ArgoCD root application generated in $(PROJECT_ROOT_DIR)"

# Add service to ArgoCD application values.yaml
add-service-to-app: check-yq check-envsubst
	@echo "Adding $(MODULE_NAME) to ArgoCD application configuration..."
	@[ ! -f "$(PROJECT_APP_DIR)/values.yaml" ] && (mkdir -p "$(PROJECT_APP_DIR)" && envsubst < "$(TEMPLATE_APP_DIR)/values.yaml" > "$(PROJECT_APP_DIR)/values.yaml") || true
	@yq eval '.project."$(PROJECT_NAME)-$(ENV)" | has("$(MODULE_NAME)")' "$(PROJECT_APP_DIR)/values.yaml" | grep -q true || yq eval '.project."$(PROJECT_NAME)-$(ENV)"."$(MODULE_NAME)" = {"enabled": false, "autoSync": false}' -i "$(PROJECT_APP_DIR)/values.yaml"
	@echo "  ✅ $(MODULE_NAME) added to ArgoCD application"

# Main target - generates all components
init-project: init-argocd-app init-helm-values init-bootstrap init-root-app add-service-to-app
	@echo "✅ Complete project structure generated successfully!"
	@echo ""
	@echo "Generated structure:"
	@echo "  📁 $(PROJECT_APP_DIR)/"
	@echo "  📁 $(PROJECT_VALUE_DIR)/"
	@echo "  📁 $(PROJECT_BOOTSTRAP_DIR)/"
	@echo "  📁 $(PROJECT_ROOT_DIR)/"
	@echo ""
	@echo "✅ Service $(MODULE_NAME) added to ArgoCD application configuration"
	@echo ""
	@echo "Next steps:"
	@echo "  1. Review and customize the generated values.yaml files"
	@echo "  2. Update the ArgoCD application configurations if needed"
	@echo "  3. Commit changes to Git"
	@echo "  4. Apply the root application: kubectl apply -f $(PROJECT_ROOT_DIR)/application-root-$(ENV).yaml"

verify:
	@echo "Verifying generated files..."
	@test -d $(PROJECT_APP_DIR) || (echo "❌ Project app directory missing: $(PROJECT_APP_DIR)"; exit 1)
	@test -d $(PROJECT_VALUE_DIR) || (echo "❌ Project value directory missing: $(PROJECT_VALUE_DIR)"; exit 1)
	@test -d $(PROJECT_BOOTSTRAP_DIR) || (echo "❌ Bootstrap directory missing: $(PROJECT_BOOTSTRAP_DIR)"; exit 1)
	@test -d $(PROJECT_ROOT_DIR) || (echo "❌ Root directory missing: $(PROJECT_ROOT_DIR)"; exit 1)
	@for f in $(APP_FILES); do \
		test -f $(PROJECT_APP_DIR)/$$f || (echo "❌ Missing ArgoCD app file: $(PROJECT_APP_DIR)/$$f"; exit 1); \
	done
	@for f in $(VALUE_FILES); do \
		test -f $(PROJECT_VALUE_DIR)/$$f || (echo "❌ Missing values file: $(PROJECT_VALUE_DIR)/$$f"; exit 1); \
	done
	@for f in $(BOOTSTRAP_FILES); do \
		test -f $(PROJECT_BOOTSTRAP_DIR)/$$f || (echo "❌ Missing bootstrap file: $(PROJECT_BOOTSTRAP_DIR)/$$f"; exit 1); \
	done
	@echo "✅ Verification passed - all required files are present"

clean:
	@echo "Cleaning generated files..."
	@if [ -d "project-app/$(PROJECT_NAME)-$(ENV)" ]; then \
		echo "Removing project-app/$(PROJECT_NAME)-$(ENV)/"; \
		rm -rf project-app/$(PROJECT_NAME)-$(ENV); \
	fi
	@if [ -d "project-value/$(PROJECT_NAME)-$(ENV)" ]; then \
		echo "Removing project-value/$(PROJECT_NAME)-$(ENV)/"; \
		rm -rf project-value/$(PROJECT_NAME)-$(ENV); \
	fi
	@if [ -f "$(PROJECT_ROOT_DIR)/application-root-$(ENV).yaml" ]; then \
		echo "Removing $(PROJECT_ROOT_DIR)/application-root-$(ENV).yaml"; \
		rm -f $(PROJECT_ROOT_DIR)/application-root-$(ENV).yaml; \
	fi
	@echo "✅ Cleanup completed"

# Utility targets for common workflows
init-with-ingress:
	@$(MAKE) init-project INGRESS_ENABLE=yes

init-with-secrets:
	@$(MAKE) init-project SECRET_ENABLE=yes CONFIGMAP_ENABLE=yes

init-full-featured:
	@$(MAKE) init-project INGRESS_ENABLE=yes SECRET_ENABLE=yes SCALE_ENABLE=yes CONFIGMAP_ENABLE=yes

# Module-specific target to add a new service to existing project
add-module: init-helm-values add-service-to-app
	@echo "✅ Module $(MODULE_NAME) added to $(PROJECT_NAME)-$(ENV)"
	@echo "✅ Service configuration automatically updated in ArgoCD application"
