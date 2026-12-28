# Project Manifest Generator

A Makefile-based tool for generating ArgoCD application manifests and Helm charts for Kubernetes deployments. This tool automates the creation of project structures, configuration files, and deployment manifests for microservices architecture.

## Prerequisites

- `envsubst` (from gettext package)
- `yq` (YAML processor)

### Installation

```bash
# macOS
brew install gettext yq

# Ubuntu/Debian
sudo apt-get install gettext-base
sudo snap install yq
```

## Quick Start

### Basic Usage

Initialize a complete project structure:

```bash
make init-project PROJECT_NAME=ptp ENV=prod MODULE_NAME=ptp-controller-be
```

This generates:

- ArgoCD application charts in `project-app/`
- Helm values in `project-value/`
- Bootstrap configuration in `project-bootstrap/`
- Root ArgoCD application in `project-root/`

### Common Examples

**Backend service with secrets and config:**

```bash
make init-project \
    PROJECT_NAME=ptp \
    ENV=prod \
    MODULE_NAME=ptp-controller-be \
    SECRET_ENABLE=yes \
    CONFIGMAP_ENABLE=yes
```

**Frontend service with ingress:**

```bash
make init-project \
    PROJECT_NAME=ptp \
    ENV=prod \
    MODULE_NAME=ptp-webapp \
    INGRESS_ENABLE=yes
```

**Scalable service with all features:**

```bash
make init-project \
    PROJECT_NAME=ptp \
    ENV=prod \
    MODULE_NAME=ptp-api \
    INGRESS_ENABLE=yes \
    SECRET_ENABLE=yes \
    SCALE_ENABLE=yes \
    CONFIGMAP_ENABLE=yes
```

## Available Targets

### Core Targets

- `init-project` - Initialize complete project structure
- `init-argocd-app` - Create ArgoCD application chart only
- `init-helm-values` - Create Helm values files only
- `init-bootstrap` - Create bootstrap configuration only
- `init-root-app` - Create ArgoCD root application only

### Utility Targets

- `init-with-ingress` - Initialize project with ingress enabled
- `init-with-secrets` - Initialize project with secrets and configmap
- `init-full-featured` - Initialize project with all features enabled
- `add-module` - Add new service to existing project
- `verify` - Verify generated files
- `clean` - Clean generated files

### Management Targets

- `generate-project-structure` - Create directory structure only
- `help` - Show available targets and options

## Configuration Variables

| Variable           | Description                  | Default        | Example                  |
| ------------------ | ---------------------------- | -------------- | ------------------------ |
| `PROJECT_NAME`     | Name of the project          | `placeholder`  | `ptp`                    |
| `ENV`              | Environment                  | `dev`          | `dev`, `staging`, `prod` |
| `MODULE_NAME`      | Name of the service/module   | `placeholder`  | `ptp-controller-be`      |
| `MODULE_PORT`      | Service port number          | `8080`         | `3000`, `8080`, `9000`   |
| `PROJECT_TYPE`     | Type of project              | `service`      | `service`, `platform`    |
| `NAMESPACE`        | Kubernetes namespace         | `ptp`          | `ptp`, `md`, `aidata`    |
| `ACCOUNT_ID`       | AWS Account ID               | `123456789012` | Your AWS account ID      |
| `INGRESS_ENABLE`   | Enable ingress configuration | `no`           | `yes`, `no`              |
| `SECRET_ENABLE`    | Enable external secrets      | `no`           | `yes`, `no`              |
| `SCALE_ENABLE`     | Enable autoscaling (KEDA)    | `no`           | `yes`, `no`              |
| `CONFIGMAP_ENABLE` | Enable configmap             | `no`           | `yes`, `no`              |

## Feature Flags Behavior

When feature flags are set to `yes`, the corresponding configuration is added to the service values.yaml.
When set to `no`, the entire configuration section is **removed** from the file, keeping it clean.

### Features:

- **Ingress**: Nginx ingress with external-dns annotations
- **Secrets**: External secrets using AWS Secrets Manager
- **Scaling**: KEDA-based autoscaling with CPU/memory triggers
- **ConfigMap**: Environment-specific configuration

## Generated Structure

```
project-app/
├── {PROJECT_NAME}-{ENV}/
│   └── {PROJECT_TYPE}/
│       ├── Chart.yaml
│       └── values.yaml

project-value/
├── {PROJECT_NAME}-{ENV}/
│   └── {PROJECT_TYPE}/
│       └── {MODULE_NAME}/
│           ├── Chart.yaml
│           └── values.yaml

project-bootstrap/
├── {ENV}/
│   ├── Chart.yaml
│   └── values.yaml

project-root/
└── application-root-{ENV}.yaml
```

## Workflow Examples

### 1. New Project Setup

```bash
# Create complete PTP production environment
make init-project PROJECT_NAME=ptp ENV=prod MODULE_NAME=ptp-api

# Verify the setup
make verify PROJECT_NAME=ptp ENV=prod MODULE_NAME=ptp-api
```

### 2. Add Service to Existing Project

```bash
# Add new backend service
make add-module \
    PROJECT_NAME=ptp \
    ENV=prod \
    MODULE_NAME=ptp-worker \
    SECRET_ENABLE=yes \
    CONFIGMAP_ENABLE=yes
```

### 3. Different Service Types

```bash
# Web service with ingress
make init-with-ingress PROJECT_NAME=ptp ENV=prod MODULE_NAME=ptp-frontend

# API service with secrets
make init-with-secrets PROJECT_NAME=ptp ENV=prod MODULE_NAME=ptp-backend

# Full-featured service
make init-full-featured PROJECT_NAME=ptp ENV=prod MODULE_NAME=ptp-gateway
```

## Deployment

After generating the manifests:

1. **Review and customize** the generated values.yaml files
2. **Commit changes** to Git
3. **Apply the root application**:
   ```bash
   kubectl apply -f project-root/application-root-{ENV}.yaml
   ```

## Tips

- Use `make help` to see all available options
- Start with basic setup, then add features incrementally
- Use `make verify` to ensure all files are generated correctly
- Use `make clean` to remove generated files for fresh start

## Troubleshooting

**Missing dependencies:**

```bash
# Check if tools are installed
which envsubst yq

# Install missing tools
brew install gettext yq  # macOS
```

**Permission issues:**

```bash
# Ensure you have write permissions in the project directory
ls -la
```

**Verification failures:**

```bash
# Clean and regenerate
make clean PROJECT_NAME=yourproject ENV=yourenv
make init-project PROJECT_NAME=yourproject ENV=yourenv MODULE_NAME=yourmodule
```
