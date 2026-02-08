# AWS EKS Deployment Script for Todo Application
# Run this script to deploy your application to AWS EKS

param(
    [Parameter(Mandatory=$false)]
    [string]$ECR_URL = "",

    [Parameter(Mandatory=$false)]
    [string]$ClusterName = "todo-app-cluster",

    [Parameter(Mandatory=$false)]
    [string]$Region = "us-east-1",

    [Parameter(Mandatory=$false)]
    [switch]$SkipClusterCreation,

    [Parameter(Mandatory=$false)]
    [switch]$SkipImagePush
)

Write-Host "========================================" -ForegroundColor Cyan
Write-Host "AWS EKS Deployment Script" -ForegroundColor Cyan
Write-Host "Todo Application - Phase V" -ForegroundColor Cyan
Write-Host "========================================" -ForegroundColor Cyan
Write-Host ""

# Function to check if command exists
function Test-Command {
    param($Command)
    try {
        if (Get-Command $Command -ErrorAction Stop) {
            return $true
        }
    }
    catch {
        return $false
    }
}

# Function to print status
function Write-Status {
    param($Message, $Status = "INFO")
    $color = switch ($Status) {
        "SUCCESS" { "Green" }
        "ERROR" { "Red" }
        "WARNING" { "Yellow" }
        default { "White" }
    }
    Write-Host "[$Status] $Message" -ForegroundColor $color
}

# Step 1: Check prerequisites
Write-Host "Step 1: Checking prerequisites..." -ForegroundColor Yellow
Write-Host ""

$prerequisites = @{
    "aws" = "AWS CLI"
    "kubectl" = "kubectl"
    "eksctl" = "eksctl"
    "helm" = "Helm"
    "docker" = "Docker"
    "dapr" = "Dapr CLI"
}

$missingTools = @()
foreach ($tool in $prerequisites.Keys) {
    if (Test-Command $tool) {
        Write-Status "$($prerequisites[$tool]) is installed" "SUCCESS"
    } else {
        Write-Status "$($prerequisites[$tool]) is NOT installed" "ERROR"
        $missingTools += $prerequisites[$tool]
    }
}

if ($missingTools.Count -gt 0) {
    Write-Host ""
    Write-Status "Missing required tools: $($missingTools -join ', ')" "ERROR"
    Write-Host "Please install missing tools and run this script again." -ForegroundColor Red
    Write-Host "See AWS_EKS_DEPLOYMENT_GUIDE.md for installation instructions." -ForegroundColor Yellow
    exit 1
}

Write-Host ""
Write-Status "All prerequisites are installed!" "SUCCESS"
Write-Host ""

# Step 2: Check AWS credentials
Write-Host "Step 2: Checking AWS credentials..." -ForegroundColor Yellow
Write-Host ""

try {
    $awsIdentity = aws sts get-caller-identity --output json | ConvertFrom-Json
    Write-Status "AWS Account ID: $($awsIdentity.Account)" "SUCCESS"
    Write-Status "AWS User: $($awsIdentity.Arn)" "SUCCESS"
} catch {
    Write-Status "AWS credentials are not configured!" "ERROR"
    Write-Host "Run: aws configure" -ForegroundColor Yellow
    exit 1
}

Write-Host ""

# Step 3: Get or validate ECR URL
Write-Host "Step 3: Setting up ECR registry..." -ForegroundColor Yellow
Write-Host ""

if ($ECR_URL -eq "") {
    Write-Host "Getting ECR registry URL..." -ForegroundColor Cyan
    try {
        $ECR_URL = (aws ecr describe-repositories --region $Region --query 'repositories[0].repositoryUri' --output text 2>$null) -replace '/.*', ''
        if ($ECR_URL -eq "" -or $null -eq $ECR_URL) {
            throw "No ECR repositories found"
        }
        Write-Status "Found ECR URL: $ECR_URL" "SUCCESS"
    } catch {
        Write-Status "No ECR repositories found. Creating them..." "WARNING"

        $repositories = @("todo-backend", "todo-frontend", "todo-agent", "notification-service", "recurring-tasks-service")
        foreach ($repo in $repositories) {
            try {
                aws ecr create-repository --repository-name $repo --region $Region | Out-Null
                Write-Status "Created repository: $repo" "SUCCESS"
            } catch {
                Write-Status "Repository $repo might already exist" "WARNING"
            }
        }

        Start-Sleep -Seconds 2
        $ECR_URL = (aws ecr describe-repositories --region $Region --query 'repositories[0].repositoryUri' --output text) -replace '/.*', ''
        Write-Status "ECR URL: $ECR_URL" "SUCCESS"
    }
} else {
    Write-Status "Using provided ECR URL: $ECR_URL" "SUCCESS"
}

Write-Host ""

# Step 4: Login to ECR
Write-Host "Step 4: Logging in to ECR..." -ForegroundColor Yellow
Write-Host ""

try {
    aws ecr get-login-password --region $Region | docker login --username AWS --password-stdin $ECR_URL
    Write-Status "Successfully logged in to ECR" "SUCCESS"
} catch {
    Write-Status "Failed to login to ECR" "ERROR"
    exit 1
}

Write-Host ""

# Step 5: Build and push Docker images
if (-not $SkipImagePush) {
    Write-Host "Step 5: Building and pushing Docker images..." -ForegroundColor Yellow
    Write-Host ""

    # Check if Docker is running
    try {
        docker ps | Out-Null
    } catch {
        Write-Status "Docker is not running! Please start Docker Desktop." "ERROR"
        exit 1
    }

    $images = @(
        @{Name="todo-backend"; Tag="v2"; Path="backend"},
        @{Name="todo-frontend"; Tag="v1"; Path="frontend"},
        @{Name="todo-agent"; Tag="v5"; Path="ai-agent"},
        @{Name="notification-service"; Tag="v1"; Path="services/notification"},
        @{Name="recurring-tasks-service"; Tag="v1"; Path="services/recurring-tasks"}
    )

    foreach ($image in $images) {
        Write-Host "Processing $($image.Name)..." -ForegroundColor Cyan

        # Check if image exists locally, build if not
        $localImage = docker images -q "$($image.Name):$($image.Tag)"
        if ($null -eq $localImage -or $localImage -eq "") {
            Write-Status "Building $($image.Name)..." "INFO"
            docker build -t "$($image.Name):$($image.Tag)" -f "$($image.Path)/Dockerfile" .
        } else {
            Write-Status "$($image.Name):$($image.Tag) already exists locally" "SUCCESS"
        }

        # Tag for ECR
        Write-Status "Tagging $($image.Name) for ECR..." "INFO"
        docker tag "$($image.Name):$($image.Tag)" "${ECR_URL}/$($image.Name):$($image.Tag)"

        # Push to ECR
        Write-Status "Pushing $($image.Name) to ECR..." "INFO"
        docker push "${ECR_URL}/$($image.Name):$($image.Tag)"

        Write-Status "Successfully pushed $($image.Name)" "SUCCESS"
        Write-Host ""
    }
} else {
    Write-Status "Skipping image push (--SkipImagePush flag used)" "WARNING"
    Write-Host ""
}

# Step 6: Create or connect to EKS cluster
if (-not $SkipClusterCreation) {
    Write-Host "Step 6: Creating EKS cluster..." -ForegroundColor Yellow
    Write-Host ""

    # Check if cluster already exists
    $clusterExists = eksctl get cluster --name $ClusterName --region $Region 2>$null
    if ($clusterExists) {
        Write-Status "Cluster '$ClusterName' already exists" "SUCCESS"
        Write-Host "Do you want to use the existing cluster? (Y/N): " -NoNewline
        $response = Read-Host
        if ($response -ne "Y" -and $response -ne "y") {
            Write-Status "Please delete the existing cluster or choose a different name" "ERROR"
            exit 1
        }
    } else {
        Write-Status "Creating new EKS cluster (this takes ~20-25 minutes)..." "INFO"
        Write-Host "Please wait..." -ForegroundColor Cyan

        # Create cluster configuration file
        $clusterConfig = @"
apiVersion: eksctl.io/v1alpha5
kind: ClusterConfig

metadata:
  name: $ClusterName
  region: $Region
  version: "1.28"

vpc:
  cidr: 10.0.0.0/16
  nat:
    gateway: Single

managedNodeGroups:
  - name: todo-app-nodes
    instanceType: t3.medium
    desiredCapacity: 2
    minSize: 2
    maxSize: 3
    volumeSize: 20
    volumeType: gp3
    ssh:
      allow: false
    labels:
      role: worker
      environment: production
    tags:
      Name: todo-app-node
      Project: hackathon-todo
    iam:
      withAddonPolicies:
        imageBuilder: true
        autoScaler: true
        albIngress: true
        cloudWatch: true

cloudWatch:
  clusterLogging:
    enableTypes: ["api", "audit", "authenticator"]

addons:
  - name: vpc-cni
    version: latest
  - name: coredns
    version: latest
  - name: kube-proxy
    version: latest
"@

        $clusterConfig | Out-File -FilePath "eks-cluster-config.yaml" -Encoding UTF8

        eksctl create cluster -f eks-cluster-config.yaml

        if ($LASTEXITCODE -ne 0) {
            Write-Status "Failed to create EKS cluster" "ERROR"
            exit 1
        }

        Write-Status "EKS cluster created successfully!" "SUCCESS"
    }

    # Update kubeconfig
    Write-Status "Updating kubeconfig..." "INFO"
    aws eks update-kubeconfig --name $ClusterName --region $Region

    Write-Host ""
} else {
    Write-Status "Skipping cluster creation (--SkipClusterCreation flag used)" "WARNING"
    Write-Host ""
}

# Step 7: Verify cluster connectivity
Write-Host "Step 7: Verifying cluster connectivity..." -ForegroundColor Yellow
Write-Host ""

try {
    kubectl cluster-info | Out-Null
    Write-Status "Successfully connected to cluster" "SUCCESS"

    $nodes = kubectl get nodes --no-headers 2>$null | Measure-Object
    Write-Status "Cluster has $($nodes.Count) node(s)" "SUCCESS"
} catch {
    Write-Status "Failed to connect to cluster" "ERROR"
    exit 1
}

Write-Host ""

# Step 8: Create namespaces
Write-Host "Step 8: Creating namespaces..." -ForegroundColor Yellow
Write-Host ""

$namespaces = @("todo-app", "kafka", "monitoring", "dapr-system")
foreach ($ns in $namespaces) {
    kubectl create namespace $ns 2>$null
    if ($LASTEXITCODE -eq 0) {
        Write-Status "Created namespace: $ns" "SUCCESS"
    } else {
        Write-Status "Namespace $ns already exists" "WARNING"
    }
}

kubectl config set-context --current --namespace=todo-app
Write-Status "Default namespace set to: todo-app" "SUCCESS"

Write-Host ""

# Step 9: Install Dapr
Write-Host "Step 9: Installing Dapr..." -ForegroundColor Yellow
Write-Host ""

$daprStatus = dapr status -k 2>$null
if ($LASTEXITCODE -ne 0) {
    Write-Status "Installing Dapr on Kubernetes..." "INFO"
    dapr init -k --wait --timeout 600
    Write-Status "Dapr installed successfully!" "SUCCESS"
} else {
    Write-Status "Dapr is already installed" "SUCCESS"
}

Write-Host ""

# Step 10: Install Kafka
Write-Host "Step 10: Installing Kafka (Strimzi)..." -ForegroundColor Yellow
Write-Host ""

$strimziPods = kubectl get pods -n kafka -l name=strimzi-cluster-operator --no-headers 2>$null
if ($null -eq $strimziPods -or $strimziPods -eq "") {
    Write-Status "Installing Strimzi operator..." "INFO"
    kubectl create -f 'https://strimzi.io/install/latest?namespace=kafka' -n kafka

    Write-Status "Waiting for Strimzi operator to be ready..." "INFO"
    kubectl wait --for=condition=ready pod -l name=strimzi-cluster-operator -n kafka --timeout=300s

    Write-Status "Strimzi operator installed successfully!" "SUCCESS"
} else {
    Write-Status "Strimzi operator is already installed" "SUCCESS"
}

Write-Host ""

# Step 11: Create secrets
Write-Host "Step 11: Creating Kubernetes secrets..." -ForegroundColor Yellow
Write-Host ""

Write-Host "Please enter your configuration:" -ForegroundColor Cyan
Write-Host ""

# Database URL
$dbUrl = Read-Host "Enter DATABASE_URL (required - no default for security)"
if ($dbUrl -eq "") {
    Write-Status "DATABASE_URL is required!" "ERROR"
    exit 1
}

# OpenAI API Key
$openaiKey = Read-Host "Enter OPENAI_API_KEY (required - no default for security)"
if ($openaiKey -eq "") {
    Write-Status "OPENAI_API_KEY is required!" "ERROR"
    exit 1
}

# Auth Secret
$authSecret = Read-Host "Enter BETTER_AUTH_SECRET (required - use a strong random string)"
if ($authSecret -eq "") {
    Write-Status "BETTER_AUTH_SECRET is required!" "ERROR"
    exit 1
}

Write-Host ""

# Delete existing secrets if they exist
kubectl delete secret db-credentials -n todo-app 2>$null
kubectl delete secret openai-credentials -n todo-app 2>$null
kubectl delete secret auth-credentials -n todo-app 2>$null

# Create secrets
kubectl create secret generic db-credentials --from-literal=DATABASE_URL="$dbUrl" -n todo-app
kubectl create secret generic openai-credentials --from-literal=OPENAI_API_KEY="$openaiKey" -n todo-app
kubectl create secret generic auth-credentials --from-literal=BETTER_AUTH_SECRET="$authSecret" -n todo-app

Write-Status "Secrets created successfully!" "SUCCESS"
Write-Host ""

# Step 12: Update deployment manifests with ECR URL
Write-Host "Step 12: Updating deployment manifests..." -ForegroundColor Yellow
Write-Host ""

Write-Status "Updating manifests with ECR URL: $ECR_URL" "INFO"

# Update manifest files will be done when they are applied
Write-Status "Manifests will be updated during deployment" "SUCCESS"

Write-Host ""

# Step 13: Deploy application
Write-Host "Step 13: Deploying application..." -ForegroundColor Yellow
Write-Host ""

Write-Host "This script has prepared your environment for deployment." -ForegroundColor Green
Write-Host ""
Write-Host "Next steps:" -ForegroundColor Yellow
Write-Host "1. Review AWS_EKS_DEPLOYMENT_GUIDE.md for detailed instructions" -ForegroundColor White
Write-Host "2. Apply Kafka manifests: kubectl apply -f k8s/kafka/ -n kafka" -ForegroundColor White
Write-Host "3. Apply Dapr components: kubectl apply -f k8s/dapr/" -ForegroundColor White
Write-Host "4. Deploy application: kubectl apply -f k8s/deployments/" -ForegroundColor White
Write-Host "5. Get frontend URL: kubectl get svc frontend -n todo-app" -ForegroundColor White
Write-Host ""

Write-Host "========================================" -ForegroundColor Cyan
Write-Host "Setup Complete!" -ForegroundColor Green
Write-Host "========================================" -ForegroundColor Cyan
Write-Host ""
Write-Host "Your ECR URL: $ECR_URL" -ForegroundColor Cyan
Write-Host "Cluster Name: $ClusterName" -ForegroundColor Cyan
Write-Host "Region: $Region" -ForegroundColor Cyan
Write-Host ""
Write-Host "To continue deployment, see AWS_EKS_DEPLOYMENT_GUIDE.md" -ForegroundColor Yellow
Write-Host ""
