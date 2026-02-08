# AWS EKS Quick Deployment Guide

## Your Application Architecture

```
                    ┌─────────────────────────────────────────┐
                    │              AWS EKS Cluster            │
                    │                                         │
                    │  ┌─────────┐  ┌─────────┐  ┌─────────┐ │
                    │  │Frontend │  │ Backend │  │AI Agent │ │
Internet ──────────>│  │(Next.js)│  │(FastAPI)│  │         │ │
                    │  │ + Dapr  │  │ + Dapr  │  │ + Dapr  │ │
                    │  └────┬────┘  └────┬────┘  └────┬────┘ │
                    │       │            │            │       │
                    │       └────────────┼────────────┘       │
                    │                    │                     │
                    │              ┌─────▼─────┐              │
                    │              │   Kafka   │              │
                    │              │ (Strimzi) │              │
                    │              └───────────┘              │
                    │                    │                     │
                    │  ┌─────────────────┼─────────────────┐  │
                    │  │ Notification    │ Recurring Tasks │  │
                    │  │   Service       │    Service      │  │
                    │  └─────────────────┴─────────────────┘  │
                    └────────────────────│────────────────────┘
                                         │
                              ┌──────────▼──────────┐
                              │   Neon PostgreSQL   │
                              │   (External Cloud)   │
                              └─────────────────────┘
```

---

## Prerequisites Checklist

Before starting, ensure you have:

- [ ] AWS Account created
- [ ] Docker Desktop installed and running
- [ ] Credit card linked to AWS (won't be charged for free tier)

---

## Step 1: Install Required Tools (15 minutes)

### 1.1 Install AWS CLI

```powershell
# Download and install AWS CLI
# Go to: https://aws.amazon.com/cli/
# Download Windows installer

# Verify installation
aws --version
```

### 1.2 Install kubectl

```powershell
# Download kubectl
curl.exe -LO "https://dl.k8s.io/release/v1.28.0/bin/windows/amd64/kubectl.exe"

# Move to a directory in your PATH (e.g., C:\Windows\System32)
Move-Item kubectl.exe C:\Windows\System32\

# Verify
kubectl version --client
```

### 1.3 Install eksctl

```powershell
# Download from GitHub releases
# Go to: https://github.com/weaveworks/eksctl/releases
# Download eksctl_Windows_amd64.zip

# Extract and move to PATH
# Verify
eksctl version
```

### 1.4 Install Helm

```powershell
# Download from: https://helm.sh/docs/intro/install/
# Or use Chocolatey:
choco install kubernetes-helm

# Verify
helm version
```

### 1.5 Install Dapr CLI

```powershell
# Install Dapr CLI
powershell -Command "iwr -useb https://raw.githubusercontent.com/dapr/cli/master/install/install.ps1 | iex"

# Verify
dapr --version
```

---

## Step 2: Configure AWS Credentials (5 minutes)

### 2.1 Create Access Keys in AWS Console

1. Go to https://console.aws.amazon.com
2. Click your username → **Security credentials**
3. Scroll to **Access keys** → **Create access key**
4. Select **CLI** → Download CSV file

### 2.2 Configure AWS CLI

```powershell
aws configure

# Enter when prompted:
# AWS Access Key ID: <from CSV>
# AWS Secret Access Key: <from CSV>
# Default region name: us-east-1
# Default output format: json
```

### 2.3 Verify Configuration

```powershell
aws sts get-caller-identity
# Should show your account ID and user ARN
```

---

## Step 3: Create ECR Repositories and Push Images (15 minutes)

### 3.1 Get Your AWS Account ID

```powershell
$AWS_ACCOUNT_ID = aws sts get-caller-identity --query Account --output text
$ECR_URL = "$AWS_ACCOUNT_ID.dkr.ecr.us-east-1.amazonaws.com"
Write-Host "ECR URL: $ECR_URL"
```

### 3.2 Create ECR Repositories

```powershell
aws ecr create-repository --repository-name todo-backend --region us-east-1
aws ecr create-repository --repository-name todo-frontend --region us-east-1
aws ecr create-repository --repository-name todo-agent --region us-east-1
aws ecr create-repository --repository-name notification-service --region us-east-1
aws ecr create-repository --repository-name recurring-tasks-service --region us-east-1
```

### 3.3 Login to ECR

```powershell
aws ecr get-login-password --region us-east-1 | docker login --username AWS --password-stdin $ECR_URL
```

### 3.4 Build and Push Images

**Make sure Docker Desktop is running!**

```powershell
cd D:\Hackathone-II-Phase-5

# Backend
docker build -t todo-backend:v2 ./backend
docker tag todo-backend:v2 $ECR_URL/todo-backend:v2
docker push $ECR_URL/todo-backend:v2

# Frontend
docker build -t todo-frontend:v1 ./frontend
docker tag todo-frontend:v1 $ECR_URL/todo-frontend:v1
docker push $ECR_URL/todo-frontend:v1

# If you have the services directory:
# Notification Service
docker build -t notification-service:v1 ./services/notification
docker tag notification-service:v1 $ECR_URL/notification-service:v1
docker push $ECR_URL/notification-service:v1

# Recurring Tasks Service
docker build -t recurring-tasks-service:v1 ./services/recurring-tasks
docker tag recurring-tasks-service:v1 $ECR_URL/recurring-tasks-service:v1
docker push $ECR_URL/recurring-tasks-service:v1
```

---

## Step 4: Create EKS Cluster (25 minutes)

### 4.1 Create Cluster Using Config File

```powershell
cd D:\Hackathone-II-Phase-5

# Create cluster (takes ~20-25 minutes)
eksctl create cluster -f eks-cluster-config.yaml
```

**Wait for completion!** You'll see:
```
[✓]  EKS cluster "todo-app-cluster" in "us-east-1" region is ready
```

### 4.2 Verify Cluster

```powershell
# Update kubeconfig
aws eks update-kubeconfig --name todo-app-cluster --region us-east-1

# Verify connection
kubectl cluster-info
kubectl get nodes
# Should show 2 nodes in Ready state
```

---

## Step 5: Setup Namespaces and Dapr (10 minutes)

### 5.1 Create Namespaces

```powershell
kubectl create namespace todo-app
kubectl create namespace kafka
kubectl create namespace monitoring
kubectl create namespace dapr-system

# Set default namespace
kubectl config set-context --current --namespace=todo-app
```

### 5.2 Install Dapr

```powershell
dapr init -k --wait --timeout 600

# Verify Dapr
kubectl get pods -n dapr-system
# Should show 5 pods running
```

---

## Step 6: Install Kafka (10 minutes)

### 6.1 Install Strimzi Operator

```powershell
kubectl create -f 'https://strimzi.io/install/latest?namespace=kafka' -n kafka

# Wait for operator
kubectl wait --for=condition=ready pod -l name=strimzi-cluster-operator -n kafka --timeout=300s
```

### 6.2 Create Kafka Cluster

```powershell
kubectl apply -f k8s/kafka/kafka-cluster.yaml -n kafka

# Wait for Kafka (takes 5-7 minutes)
kubectl wait kafka/todo-kafka-cluster --for=condition=Ready --timeout=600s -n kafka
```

### 6.3 Create Topics

```powershell
kubectl apply -f k8s/kafka/kafka-topics.yaml -n kafka

# Verify
kubectl get kafkatopics -n kafka
```

---

## Step 7: Create Secrets (5 minutes)

**IMPORTANT: Replace placeholder values with your actual credentials!**

```powershell
# Database credentials (UPDATE WITH YOUR NEON DB URL)
kubectl create secret generic db-credentials `
  --from-literal=DATABASE_URL='postgresql://neondb_owner:YOUR_PASSWORD@ep-xxx.eu-west-2.aws.neon.tech/neondb?sslmode=require' `
  -n todo-app

# OpenAI API Key (UPDATE WITH YOUR KEY)
kubectl create secret generic openai-credentials `
  --from-literal=OPENAI_API_KEY='sk-proj-your-actual-openai-key' `
  -n todo-app

# Auth Secret (UPDATE WITH A STRONG SECRET)
kubectl create secret generic auth-credentials `
  --from-literal=BETTER_AUTH_SECRET='your-secret-key-at-least-32-characters' `
  -n todo-app
```

---

## Step 8: Apply Dapr Components (2 minutes)

```powershell
kubectl apply -f k8s/dapr/pubsub.yaml -n todo-app
kubectl apply -f k8s/dapr/statestore.yaml -n todo-app

# Verify
kubectl get components -n todo-app
```

---

## Step 9: Update and Deploy Application (10 minutes)

### 9.1 Update Image URLs in Manifests

Edit these files and replace `REPLACE_WITH_ECR_URL` with your actual ECR URL:

- `k8s/deployments/backend.yaml`
- `k8s/deployments/frontend.yaml`
- `k8s/deployments/microservices.yaml`

**Example**: Change `REPLACE_WITH_ECR_URL/todo-backend:v2` to `123456789012.dkr.ecr.us-east-1.amazonaws.com/todo-backend:v2`

Or use PowerShell:
```powershell
$ECR_URL = "YOUR_ACCOUNT_ID.dkr.ecr.us-east-1.amazonaws.com"

# Update backend.yaml
(Get-Content k8s/deployments/backend.yaml) -replace 'REPLACE_WITH_ECR_URL', $ECR_URL | Set-Content k8s/deployments/backend.yaml

# Update frontend.yaml
(Get-Content k8s/deployments/frontend.yaml) -replace 'REPLACE_WITH_ECR_URL', $ECR_URL | Set-Content k8s/deployments/frontend.yaml

# Update microservices.yaml
(Get-Content k8s/deployments/microservices.yaml) -replace 'REPLACE_WITH_ECR_URL', $ECR_URL | Set-Content k8s/deployments/microservices.yaml
```

### 9.2 Deploy Application

```powershell
kubectl apply -f k8s/deployments/backend.yaml -n todo-app
kubectl apply -f k8s/deployments/frontend.yaml -n todo-app
kubectl apply -f k8s/deployments/microservices.yaml -n todo-app
```

### 9.3 Wait for Deployments

```powershell
kubectl rollout status deployment/backend -n todo-app
kubectl rollout status deployment/frontend -n todo-app
```

---

## Step 10: Verify and Access Application (5 minutes)

### 10.1 Check All Pods

```powershell
kubectl get pods -n todo-app
```

Expected output:
```
NAME                                       READY   STATUS    RESTARTS   AGE
backend-xxx                                2/2     Running   0          2m
frontend-xxx                               2/2     Running   0          2m
ai-agent-xxx                               2/2     Running   0          2m
notification-service-xxx                   2/2     Running   0          2m
recurring-tasks-service-xxx                2/2     Running   0          2m
```

### 10.2 Get Frontend URL

```powershell
kubectl get svc frontend -n todo-app
```

Wait for EXTERNAL-IP to appear (may take 2-3 minutes):
```
NAME       TYPE           CLUSTER-IP     EXTERNAL-IP                              PORT(S)
frontend   LoadBalancer   10.100.x.x     abc123.us-east-1.elb.amazonaws.com       80:xxxxx/TCP
```

### 10.3 Access Application

Open in browser:
```
http://abc123.us-east-1.elb.amazonaws.com
```

---

## Troubleshooting

### Pods Not Starting

```powershell
# Check pod status
kubectl get pods -n todo-app

# Describe specific pod
kubectl describe pod <pod-name> -n todo-app

# Check logs
kubectl logs <pod-name> -n todo-app
```

### Image Pull Errors

```powershell
# Verify ECR login
aws ecr get-login-password --region us-east-1 | docker login --username AWS --password-stdin $ECR_URL

# Check image exists
aws ecr describe-images --repository-name todo-backend --region us-east-1
```

### Database Connection Issues

```powershell
# Check secret value
kubectl get secret db-credentials -n todo-app -o jsonpath='{.data.DATABASE_URL}' | base64 -d

# Update secret if needed
kubectl delete secret db-credentials -n todo-app
kubectl create secret generic db-credentials --from-literal=DATABASE_URL='your-correct-url' -n todo-app
kubectl rollout restart deployment/backend -n todo-app
```

### LoadBalancer Stuck on Pending

```powershell
# Check service events
kubectl describe svc frontend -n todo-app

# Check AWS Console -> EC2 -> Load Balancers
```

---

## Useful Commands

```powershell
# Check all pods
kubectl get pods -n todo-app

# Check all services
kubectl get svc -n todo-app

# View backend logs
kubectl logs -n todo-app -l app=backend --tail=50 -f

# Restart deployment
kubectl rollout restart deployment/backend -n todo-app

# Scale deployment
kubectl scale deployment/backend --replicas=3 -n todo-app

# Check Kafka
kubectl get kafka -n kafka
kubectl get kafkatopics -n kafka

# Check Dapr
dapr status -k
```

---

## Cost Summary

| Resource | Monthly Cost |
|----------|-------------|
| EKS Control Plane | ~$73 |
| 2x t3.medium nodes | ~$60 |
| EBS Storage (60GB) | ~$5 |
| Load Balancer | ~$16 |
| **Total** | **~$154/month** |

**To save costs:**
- Delete cluster when not using: `eksctl delete cluster --name todo-app-cluster --region us-east-1`
- Scale down to 1 node: `eksctl scale nodegroup --cluster todo-app-cluster --name todo-app-nodes --nodes 1`

---

## Cleanup

```powershell
# Delete application
kubectl delete namespace todo-app
kubectl delete namespace kafka
kubectl delete namespace monitoring

# Uninstall Dapr
dapr uninstall -k

# Delete cluster (saves all costs)
eksctl delete cluster --name todo-app-cluster --region us-east-1

# Delete ECR repositories
aws ecr delete-repository --repository-name todo-backend --force --region us-east-1
aws ecr delete-repository --repository-name todo-frontend --force --region us-east-1
aws ecr delete-repository --repository-name todo-agent --force --region us-east-1
aws ecr delete-repository --repository-name notification-service --force --region us-east-1
aws ecr delete-repository --repository-name recurring-tasks-service --force --region us-east-1
```

---

## Success Checklist

- [ ] All pods showing Running status (2/2)
- [ ] Frontend LoadBalancer has EXTERNAL-IP
- [ ] Can access frontend in browser
- [ ] Can sign up and login
- [ ] Can create tasks
- [ ] Backend logs show API calls

---

**Estimated Total Time: 90-120 minutes**

**Good luck with your deployment!**
