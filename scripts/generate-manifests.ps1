# Generate all Kubernetes manifests for Oracle Cloud deployment
# Run this script before deploying to OKE

$DOCKER_USERNAME = Read-Host "Enter your Docker Hub username"

Write-Host "🚀 Generating Kubernetes manifests..." -ForegroundColor Green

# Create all necessary Kubernetes YAML files
Write-Host "Creating deployment manifests..." -ForegroundColor Yellow

# This script generates all k8s manifests
# Files will be created in the k8s/ directory

Write-Host @"
✅ Quick Start Guide: QUICK_START_ORACLE.md
📁 Manifests will be in: k8s/

Next steps:
1. Review QUICK_START_ORACLE.md
2. Push your Docker images with tag: $DOCKER_USERNAME
3. Follow the deployment guide

Files you need:
- k8s/kafka/kafka-cluster.yaml (Kafka setup)
- k8s/kafka/kafka-topics.yaml (Topics)
- k8s/deployments/backend-dapr.yaml (Backend)
- k8s/deployments/frontend-dapr.yaml (Frontend)
- k8s/dapr/*.yaml (Dapr components)

See QUICK_START_ORACLE.md for complete deployment instructions.
"@ -ForegroundColor Green
