# =============================================================================
# AWS EKS Deployment Script for Todo Application
# =============================================================================
# This script automates the deployment of the Todo App to Amazon EKS
#
# Prerequisites:
# - AWS CLI installed and configured
# - kubectl installed
# - eksctl installed
# - Docker Desktop running
# - Helm installed
# - Dapr CLI installed
# =============================================================================

param(
    [Parameter(Mandatory=$false)]
    [string]$Region = "us-east-1",

    [Parameter(Mandatory=$false)]
    [string]$ClusterName = "todo-app-cluster",

    [Parameter(Mandatory=$false)]
    [switch]$SkipClusterCreation,

    [Parameter(Mandatory=$false)]
    [switch]$SkipImageBuild
)

$ErrorActionPreference = "Stop"

# Colors for output
function Write-Step { param($msg) Write-Host "`n=== $msg ===" -ForegroundColor Cyan }
function Write-Success { param($msg) Write-Host "[OK] $msg" -ForegroundColor Green }
function Write-Warning { param($msg) Write-Host "[WARN] $msg" -ForegroundColor Yellow }
function Write-Error { param($msg) Write-Host "[ERROR] $msg" -ForegroundColor Red }

# =============================================================================
# Configuration
# =============================================================================
$AWS_ACCOUNT_ID = ""
$ECR_URL = ""

Write-Step "Starting AWS EKS Deployment"
Write-Host "Region: $Region"
Write-Host "Cluster: $ClusterName"

# =============================================================================
# Step 1: Verify Prerequisites
# =============================================================================
Write-Step "Step 1: Verifying Prerequisites"

# Check AWS CLI
try {
    $awsVersion = aws --version
    Write-Success "AWS CLI: $awsVersion"
} catch {
    Write-Error "AWS CLI not found. Install from https://aws.amazon.com/cli/"
    exit 1
}

# Check kubectl
try {
    $kubectlVersion = kubectl version --client --short 2>&1
    Write-Success "kubectl: $kubectlVersion"
} catch {
    Write-Error "kubectl not found. Install from https://kubernetes.io/docs/tasks/tools/"
    exit 1
}

# Check eksctl
try {
    $eksctlVersion = eksctl version
    Write-Success "eksctl: $eksctlVersion"
} catch {
    Write-Error "eksctl not found. Install from https://eksctl.io/"
    exit 1
}

# Check Docker
try {
    $dockerVersion = docker --version
    Write-Success "Docker: $dockerVersion"
} catch {
    Write-Error "Docker not found. Install Docker Desktop"
    exit 1
}

# Check Helm
try {
    $helmVersion = helm version --short
    Write-Success "Helm: $helmVersion"
} catch {
    Write-Error "Helm not found. Install from https://helm.sh/"
    exit 1
}

# Check Dapr CLI
try {
    $daprVersion = dapr --version
    Write-Success "Dapr CLI: $daprVersion"
} catch {
    Write-Warning "Dapr CLI not found. Will install during deployment"
}

# Get AWS Account ID
try {
    $AWS_ACCOUNT_ID = aws sts get-caller-identity --query Account --output text
    $ECR_URL = "$AWS_ACCOUNT_ID.dkr.ecr.$Region.amazonaws.com"
    Write-Success "AWS Account ID: $AWS_ACCOUNT_ID"
    Write-Success "ECR URL: $ECR_URL"
} catch {
    Write-Error "Failed to get AWS Account ID. Run 'aws configure' first"
    exit 1
}

# =============================================================================
# Step 2: Create ECR Repositories
# =============================================================================
Write-Step "Step 2: Creating ECR Repositories"

$repos = @("todo-backend", "todo-frontend", "todo-agent", "notification-service", "recurring-tasks-service")

foreach ($repo in $repos) {
    try {
        $existing = aws ecr describe-repositories --repository-names $repo --region $Region 2>&1
        Write-Success "Repository $repo already exists"
    } catch {
        Write-Host "Creating repository: $repo"
        aws ecr create-repository --repository-name $repo --region $Region | Out-Null
        Write-Success "Created repository: $repo"
    }
}

# Login to ECR
Write-Host "Logging in to ECR..."
aws ecr get-login-password --region $Region | docker login --username AWS --password-stdin $ECR_URL
Write-Success "Logged in to ECR"

# =============================================================================
# Step 3: Build and Push Docker Images
# =============================================================================
if (-not $SkipImageBuild) {
    Write-Step "Step 3: Building and Pushing Docker Images"

    $projectRoot = $PSScriptRoot

    # Backend
    Write-Host "Building backend image..."
    docker build -t todo-backend:v2 "$projectRoot\backend"
    docker tag todo-backend:v2 "$ECR_URL/todo-backend:v2"
    docker push "$ECR_URL/todo-backend:v2"
    Write-Success "Backend image pushed"

    # Frontend
    Write-Host "Building frontend image..."
    docker build -t todo-frontend:v1 "$projectRoot\frontend"
    docker tag todo-frontend:v1 "$ECR_URL/todo-frontend:v1"
    docker push "$ECR_URL/todo-frontend:v1"
    Write-Success "Frontend image pushed"

    # AI Agent (if exists)
    if (Test-Path "$projectRoot\backend\simple_agent.py") {
        Write-Host "Building AI agent image..."
        docker build -t todo-agent:v5 -f "$projectRoot\backend\Dockerfile.agent" "$projectRoot\backend" 2>$null
        if ($LASTEXITCODE -eq 0) {
            docker tag todo-agent:v5 "$ECR_URL/todo-agent:v5"
            docker push "$ECR_URL/todo-agent:v5"
            Write-Success "AI Agent image pushed"
        } else {
            Write-Warning "AI Agent Dockerfile not found, skipping"
        }
    }

    # Notification Service (if exists)
    if (Test-Path "$projectRoot\services\notification") {
        Write-Host "Building notification service image..."
        docker build -t notification-service:v1 "$projectRoot\services\notification"
        docker tag notification-service:v1 "$ECR_URL/notification-service:v1"
        docker push "$ECR_URL/notification-service:v1"
        Write-Success "Notification service image pushed"
    }

    # Recurring Tasks Service (if exists)
    if (Test-Path "$projectRoot\services\recurring-tasks") {
        Write-Host "Building recurring tasks service image..."
        docker build -t recurring-tasks-service:v1 "$projectRoot\services\recurring-tasks"
        docker tag recurring-tasks-service:v1 "$ECR_URL/recurring-tasks-service:v1"
        docker push "$ECR_URL/recurring-tasks-service:v1"
        Write-Success "Recurring tasks service image pushed"
    }
} else {
    Write-Warning "Skipping image build (--SkipImageBuild flag set)"
}

# =============================================================================
# Step 4: Create EKS Cluster
# =============================================================================
if (-not $SkipClusterCreation) {
    Write-Step "Step 4: Creating EKS Cluster"
    Write-Warning "This will take approximately 20-25 minutes..."

    $clusterConfigPath = "$PSScriptRoot\eks-cluster-config.yaml"

    if (Test-Path $clusterConfigPath) {
        eksctl create cluster -f $clusterConfigPath
    } else {
        eksctl create cluster `
            --name $ClusterName `
            --region $Region `
            --version 1.28 `
            --nodegroup-name todo-app-nodes `
            --node-type t3.medium `
            --nodes 2 `
            --nodes-min 2 `
            --nodes-max 4 `
            --managed
    }

    Write-Success "EKS cluster created"
} else {
    Write-Warning "Skipping cluster creation (--SkipClusterCreation flag set)"
}

# Update kubeconfig
Write-Host "Updating kubeconfig..."
aws eks update-kubeconfig --name $ClusterName --region $Region
Write-Success "kubeconfig updated"

# Verify cluster connection
Write-Host "Verifying cluster connection..."
kubectl cluster-info
kubectl get nodes
Write-Success "Connected to EKS cluster"

# =============================================================================
# Step 5: Create Namespaces
# =============================================================================
Write-Step "Step 5: Creating Namespaces"

$namespaces = @("todo-app", "kafka", "monitoring", "dapr-system")

foreach ($ns in $namespaces) {
    $exists = kubectl get namespace $ns 2>&1
    if ($LASTEXITCODE -ne 0) {
        kubectl create namespace $ns
        Write-Success "Created namespace: $ns"
    } else {
        Write-Success "Namespace $ns already exists"
    }
}

# Set default namespace
kubectl config set-context --current --namespace=todo-app
Write-Success "Default namespace set to todo-app"

# =============================================================================
# Step 6: Install Dapr
# =============================================================================
Write-Step "Step 6: Installing Dapr"

try {
    $daprStatus = dapr status -k 2>&1
    Write-Success "Dapr already installed"
} catch {
    Write-Host "Installing Dapr on Kubernetes..."
    dapr init -k --wait --timeout 600
    Write-Success "Dapr installed"
}

# Verify Dapr
kubectl get pods -n dapr-system
Write-Success "Dapr pods running"

# =============================================================================
# Step 7: Install Kafka (Strimzi)
# =============================================================================
Write-Step "Step 7: Installing Kafka with Strimzi"

# Install Strimzi operator
Write-Host "Installing Strimzi operator..."
kubectl create -f 'https://strimzi.io/install/latest?namespace=kafka' -n kafka 2>$null
if ($LASTEXITCODE -ne 0) {
    Write-Warning "Strimzi operator may already be installed"
}

# Wait for operator to be ready
Write-Host "Waiting for Strimzi operator..."
Start-Sleep -Seconds 30
kubectl wait --for=condition=ready pod -l name=strimzi-cluster-operator -n kafka --timeout=300s

# Apply Kafka cluster
Write-Host "Creating Kafka cluster..."
kubectl apply -f "$PSScriptRoot\k8s\kafka\kafka-cluster.yaml" -n kafka

# Wait for Kafka to be ready
Write-Host "Waiting for Kafka cluster (this may take 5-7 minutes)..."
Start-Sleep -Seconds 60
kubectl wait kafka/todo-kafka-cluster --for=condition=Ready --timeout=600s -n kafka

# Create topics
Write-Host "Creating Kafka topics..."
kubectl apply -f "$PSScriptRoot\k8s\kafka\kafka-topics.yaml" -n kafka
Write-Success "Kafka installed and topics created"

# =============================================================================
# Step 8: Create Secrets
# =============================================================================
Write-Step "Step 8: Creating Kubernetes Secrets"

Write-Warning "You need to provide your actual secret values!"
Write-Host ""
Write-Host "Creating secrets with placeholder values..."
Write-Host "UPDATE THESE with your actual values using:"
Write-Host "  kubectl edit secret db-credentials -n todo-app"
Write-Host "  kubectl edit secret openai-credentials -n todo-app"
Write-Host "  kubectl edit secret auth-credentials -n todo-app"
Write-Host ""

# Check if secrets exist
$dbSecretExists = kubectl get secret db-credentials -n todo-app 2>&1
if ($LASTEXITCODE -ne 0) {
    # Create db-credentials secret (UPDATE WITH YOUR VALUES)
    kubectl create secret generic db-credentials `
        --from-literal=DATABASE_URL='postgresql://YOUR_USER:YOUR_PASS@YOUR_HOST/YOUR_DB?sslmode=require' `
        -n todo-app
    Write-Warning "Created db-credentials - UPDATE with your actual DATABASE_URL"
}

$openaiSecretExists = kubectl get secret openai-credentials -n todo-app 2>&1
if ($LASTEXITCODE -ne 0) {
    # Create openai-credentials secret (UPDATE WITH YOUR VALUES)
    kubectl create secret generic openai-credentials `
        --from-literal=OPENAI_API_KEY='sk-your-openai-api-key' `
        -n todo-app
    Write-Warning "Created openai-credentials - UPDATE with your actual OPENAI_API_KEY"
}

$authSecretExists = kubectl get secret auth-credentials -n todo-app 2>&1
if ($LASTEXITCODE -ne 0) {
    # Create auth-credentials secret (UPDATE WITH YOUR VALUES)
    kubectl create secret generic auth-credentials `
        --from-literal=BETTER_AUTH_SECRET='your-secure-auth-secret-at-least-32-chars' `
        -n todo-app
    Write-Warning "Created auth-credentials - UPDATE with your actual BETTER_AUTH_SECRET"
}

Write-Success "Secrets created (remember to update with actual values!)"

# =============================================================================
# Step 9: Apply Dapr Components
# =============================================================================
Write-Step "Step 9: Applying Dapr Components"

kubectl apply -f "$PSScriptRoot\k8s\dapr\pubsub.yaml" -n todo-app
kubectl apply -f "$PSScriptRoot\k8s\dapr\statestore.yaml" -n todo-app

Write-Success "Dapr components applied"

# =============================================================================
# Step 10: Update Deployment Manifests with ECR URL
# =============================================================================
Write-Step "Step 10: Updating Deployment Manifests"

$deploymentFiles = @(
    "$PSScriptRoot\k8s\deployments\backend.yaml",
    "$PSScriptRoot\k8s\deployments\frontend.yaml",
    "$PSScriptRoot\k8s\deployments\microservices.yaml"
)

foreach ($file in $deploymentFiles) {
    if (Test-Path $file) {
        $content = Get-Content $file -Raw
        $updatedContent = $content -replace "REPLACE_WITH_ECR_URL", $ECR_URL
        Set-Content -Path $file -Value $updatedContent
        Write-Success "Updated ECR URL in $file"
    }
}

# =============================================================================
# Step 11: Deploy Application
# =============================================================================
Write-Step "Step 11: Deploying Application"

kubectl apply -f "$PSScriptRoot\k8s\deployments\backend.yaml" -n todo-app
kubectl apply -f "$PSScriptRoot\k8s\deployments\frontend.yaml" -n todo-app
kubectl apply -f "$PSScriptRoot\k8s\deployments\microservices.yaml" -n todo-app

Write-Host "Waiting for deployments to be ready..."
Start-Sleep -Seconds 30

kubectl rollout status deployment/backend -n todo-app --timeout=300s
kubectl rollout status deployment/frontend -n todo-app --timeout=300s

Write-Success "Application deployed"

# =============================================================================
# Step 12: Verify Deployment
# =============================================================================
Write-Step "Step 12: Verifying Deployment"

Write-Host "`nPods:"
kubectl get pods -n todo-app

Write-Host "`nServices:"
kubectl get svc -n todo-app

Write-Host "`nKafka:"
kubectl get kafka -n kafka
kubectl get kafkatopics -n kafka

Write-Host "`nDapr Components:"
kubectl get components -n todo-app

# =============================================================================
# Step 13: Get Application URL
# =============================================================================
Write-Step "Step 13: Getting Application URL"

Write-Host "Waiting for LoadBalancer to provision (may take 2-3 minutes)..."
Start-Sleep -Seconds 60

$frontendUrl = kubectl get svc frontend -n todo-app -o jsonpath='{.status.loadBalancer.ingress[0].hostname}'

if ($frontendUrl) {
    Write-Host ""
    Write-Host "============================================" -ForegroundColor Green
    Write-Host "  DEPLOYMENT COMPLETE!" -ForegroundColor Green
    Write-Host "============================================" -ForegroundColor Green
    Write-Host ""
    Write-Host "Frontend URL: http://$frontendUrl" -ForegroundColor Cyan
    Write-Host ""
    Write-Host "Next Steps:" -ForegroundColor Yellow
    Write-Host "1. Update secrets with actual values:"
    Write-Host "   kubectl edit secret db-credentials -n todo-app"
    Write-Host "   kubectl edit secret openai-credentials -n todo-app"
    Write-Host "   kubectl edit secret auth-credentials -n todo-app"
    Write-Host ""
    Write-Host "2. Restart deployments after updating secrets:"
    Write-Host "   kubectl rollout restart deployment/backend -n todo-app"
    Write-Host "   kubectl rollout restart deployment/frontend -n todo-app"
    Write-Host ""
    Write-Host "3. Test the application:"
    Write-Host "   Start-Process http://$frontendUrl"
    Write-Host ""
} else {
    Write-Warning "LoadBalancer still provisioning. Check with:"
    Write-Host "  kubectl get svc frontend -n todo-app -w"
}

Write-Step "Deployment Script Complete"
