#!/bin/bash

# Quick Deployment Script for Oracle Cloud (OKE)
# This script automates the deployment process

set -e  # Exit on error

# Colors for output
RED='\033[0;31m'
GREEN='\033[0;32m'
YELLOW='\033[1;33m'
NC='\033[0m' # No Color

# Configuration
NAMESPACE="todo-app"
KAFKA_NAMESPACE="kafka"
DOCKER_USERNAME="${DOCKER_USERNAME:-your-dockerhub-username}"

echo -e "${GREEN}========================================${NC}"
echo -e "${GREEN}Todo App - Oracle Cloud Deployment${NC}"
echo -e "${GREEN}========================================${NC}"
echo ""

# Function to check if command exists
command_exists() {
    command -v "$1" >/dev/null 2>&1
}

# Check prerequisites
echo -e "${YELLOW}Checking prerequisites...${NC}"

if ! command_exists kubectl; then
    echo -e "${RED}Error: kubectl is not installed${NC}"
    exit 1
fi

if ! command_exists helm; then
    echo -e "${RED}Error: helm is not installed${NC}"
    exit 1
fi

if ! command_exists dapr; then
    echo -e "${RED}Error: dapr CLI is not installed${NC}"
    exit 1
fi

echo -e "${GREEN}✓ All prerequisites met${NC}"
echo ""

# Step 1: Create namespaces
echo -e "${YELLOW}Step 1: Creating namespaces...${NC}"
kubectl create namespace $NAMESPACE --dry-run=client -o yaml | kubectl apply -f -
kubectl create namespace $KAFKA_NAMESPACE --dry-run=client -o yaml | kubectl apply -f -
kubectl create namespace dapr-system --dry-run=client -o yaml | kubectl apply -f -
kubectl create namespace monitoring --dry-run=client -o yaml | kubectl apply -f -
echo -e "${GREEN}✓ Namespaces created${NC}"
echo ""

# Step 2: Install Strimzi Kafka Operator
echo -e "${YELLOW}Step 2: Installing Kafka (Strimzi)...${NC}"
kubectl create -f 'https://strimzi.io/install/latest?namespace=kafka' -n $KAFKA_NAMESPACE || echo "Strimzi already installed"
echo "Waiting for Strimzi operator to be ready..."
kubectl wait deployment/strimzi-cluster-operator --for=condition=Available --timeout=300s -n $KAFKA_NAMESPACE
echo -e "${GREEN}✓ Strimzi operator ready${NC}"
echo ""

# Step 3: Deploy Kafka cluster
echo -e "${YELLOW}Step 3: Deploying Kafka cluster...${NC}"
kubectl apply -f k8s/kafka/kafka-cluster.yaml
echo "Waiting for Kafka cluster to be ready (this may take 3-5 minutes)..."
kubectl wait kafka/todo-kafka --for=condition=Ready --timeout=600s -n $KAFKA_NAMESPACE
echo -e "${GREEN}✓ Kafka cluster ready${NC}"
echo ""

# Step 4: Create Kafka topics
echo -e "${YELLOW}Step 4: Creating Kafka topics...${NC}"
kubectl apply -f k8s/kafka/kafka-topics.yaml
sleep 10  # Wait for topics to be created
kubectl get kafkatopics -n $KAFKA_NAMESPACE
echo -e "${GREEN}✓ Kafka topics created${NC}"
echo ""

# Step 5: Install Dapr
echo -e "${YELLOW}Step 5: Installing Dapr...${NC}"
dapr init -k --wait --timeout 300
dapr status -k
echo -e "${GREEN}✓ Dapr installed${NC}"
echo ""

# Step 6: Create secrets
echo -e "${YELLOW}Step 6: Creating secrets...${NC}"
read -p "Enter DATABASE_URL: " DATABASE_URL
read -p "Enter BETTER_AUTH_SECRET: " BETTER_AUTH_SECRET
read -p "Enter OPENAI_API_KEY: " OPENAI_API_KEY

kubectl create secret generic todo-secrets \
  --from-literal=DATABASE_URL="$DATABASE_URL" \
  --from-literal=BETTER_AUTH_SECRET="$BETTER_AUTH_SECRET" \
  --from-literal=OPENAI_API_KEY="$OPENAI_API_KEY" \
  --namespace=$NAMESPACE \
  --dry-run=client -o yaml | kubectl apply -f -

echo -e "${GREEN}✓ Secrets created${NC}"
echo ""

# Step 7: Deploy Dapr components
echo -e "${YELLOW}Step 7: Deploying Dapr components...${NC}"
kubectl apply -f k8s/dapr/ -n $NAMESPACE
sleep 5
kubectl get components -n $NAMESPACE
echo -e "${GREEN}✓ Dapr components deployed${NC}"
echo ""

# Step 8: Update deployment manifests with Docker username
echo -e "${YELLOW}Step 8: Updating deployment manifests...${NC}"
for file in k8s/deployments/*.yaml; do
    sed -i "s/<your-dockerhub-username>/$DOCKER_USERNAME/g" "$file"
done
echo -e "${GREEN}✓ Deployment manifests updated${NC}"
echo ""

# Step 9: Deploy application
echo -e "${YELLOW}Step 9: Deploying application...${NC}"
kubectl apply -f k8s/deployments/backend-dapr.yaml
kubectl apply -f k8s/deployments/frontend-dapr.yaml
kubectl apply -f k8s/deployments/notification-service.yaml
kubectl apply -f k8s/deployments/recurring-task-service.yaml
echo -e "${GREEN}✓ Application deployed${NC}"
echo ""

# Step 10: Wait for deployments
echo -e "${YELLOW}Step 10: Waiting for deployments to be ready...${NC}"
kubectl rollout status deployment/todo-backend -n $NAMESPACE --timeout=5m
kubectl rollout status deployment/todo-frontend -n $NAMESPACE --timeout=5m
echo -e "${GREEN}✓ Deployments ready${NC}"
echo ""

# Step 11: Get application URL
echo -e "${YELLOW}Step 11: Getting application URL...${NC}"
echo "Waiting for LoadBalancer IP..."
for i in {1..30}; do
    EXTERNAL_IP=$(kubectl get svc todo-frontend -n $NAMESPACE -o jsonpath='{.status.loadBalancer.ingress[0].ip}')
    if [ -n "$EXTERNAL_IP" ]; then
        break
    fi
    echo "Waiting... ($i/30)"
    sleep 10
done

if [ -n "$EXTERNAL_IP" ]; then
    echo -e "${GREEN}========================================${NC}"
    echo -e "${GREEN}Deployment Complete!${NC}"
    echo -e "${GREEN}========================================${NC}"
    echo ""
    echo -e "Application URL: ${GREEN}http://${EXTERNAL_IP}${NC}"
    echo ""
    echo "Useful commands:"
    echo "  kubectl get pods -n $NAMESPACE"
    echo "  kubectl logs -f deployment/todo-backend -n $NAMESPACE"
    echo "  kubectl get svc -n $NAMESPACE"
    echo "  dapr dashboard -k"
else
    echo -e "${YELLOW}LoadBalancer IP not assigned yet. Check status with:${NC}"
    echo "  kubectl get svc todo-frontend -n $NAMESPACE"
fi

echo ""
echo -e "${GREEN}========================================${NC}"
