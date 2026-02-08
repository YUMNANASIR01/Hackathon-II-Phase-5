# AWS EKS Deployment Guide - Complete Step-by-Step

**Project:** Hackathon Todo App - Phase V
**Target:** Amazon EKS (Elastic Kubernetes Service)
**Estimated Time:** 90-120 minutes
**Cost:** ~$0.10/hour for development cluster (can be optimized)

---

## 📋 Table of Contents

1. [Prerequisites](#prerequisites)
2. [AWS Account Setup](#aws-account-setup)
3. [Install Required Tools](#install-required-tools)
4. [Create EKS Cluster](#create-eks-cluster)
5. [Configure kubectl](#configure-kubectl)
6. [Push Docker Images](#push-docker-images)
7. [Install Dapr](#install-dapr)
8. [Deploy Kafka](#deploy-kafka)
9. [Deploy Application](#deploy-application)
10. [Configure Load Balancer](#configure-load-balancer)
11. [Testing](#testing)
12. [Monitoring Setup](#monitoring-setup)
13. [Troubleshooting](#troubleshooting)

---

## Prerequisites

### What You Need

- ✅ AWS Account (Free tier available)
- ✅ Docker Desktop installed and running
- ✅ Credit card for AWS (won't be charged if using free tier)
- ✅ Basic command line knowledge
- ✅ Your Docker images ready (already have: todo-backend:v2, todo-frontend:v1, todo-agent:v5)

### Your Current Setup

```
Local Containers:
├── todo-backend:v2 (FastAPI)
├── todo-frontend:v1 (Next.js)
├── todo-agent:v5 (AI Agent)
├── notification-service (Python)
└── recurring-tasks-service (Python)

Database:
└── Neon PostgreSQL (Cloud) ✅ Already configured

Network:
└── todo-network
```

---

## 1. AWS Account Setup

### Step 1.1: Create AWS Account

1. Go to https://aws.amazon.com
2. Click "Create an AWS Account"
3. Enter email: `yumnanasir719@gmail.com`
4. Choose account name: `yumna-todo-app`
5. Set password (save it securely!)
6. Choose "Personal" account type
7. Enter billing information (credit card required, but won't be charged for free tier)
8. Verify phone number
9. Choose "Basic Support - Free"

**Time:** ~15 minutes

### Step 1.2: Enable Free Tier Alerts

1. Go to AWS Console: https://console.aws.amazon.com
2. Search for "Billing" in top search bar
3. Click "Billing Preferences"
4. Enable:
   - ✅ Receive Free Tier Usage Alerts
   - ✅ Receive Billing Alerts
5. Enter email: `yumnanasir719@gmail.com`
6. Save preferences

**Cost Alert:** Will notify if you exceed free tier limits

---

## 2. Install Required Tools

### Step 2.1: Install AWS CLI

**Windows (Using PowerShell as Administrator):**

```powershell
# Download AWS CLI installer
Invoke-WebRequest -Uri "https://awscli.amazonaws.com/AWSCLIV2.msi" -OutFile "$env:TEMP\AWSCLIV2.msi"

# Install
Start-Process msiexec.exe -ArgumentList "/i $env:TEMP\AWSCLIV2.msi /quiet" -Wait

# Verify installation
aws --version
# Should show: aws-cli/2.x.x
```

### Step 2.2: Configure AWS CLI

```bash
# Configure credentials
aws configure

# Enter when prompted:
AWS Access Key ID: <will get from AWS Console>
AWS Secret Access Key: <will get from AWS Console>
Default region name: us-east-1
Default output format: json
```

**Get AWS Credentials:**
1. Go to AWS Console
2. Click your name (top right) → Security Credentials
3. Scroll to "Access Keys"
4. Click "Create Access Key"
5. Choose "CLI"
6. Download CSV file (save securely!)
7. Copy Access Key ID and Secret Access Key

### Step 2.3: Install kubectl

```powershell
# Download kubectl
Invoke-WebRequest -Uri "https://dl.k8s.io/release/v1.28.0/bin/windows/amd64/kubectl.exe" -OutFile "C:\Windows\System32\kubectl.exe"

# Verify
kubectl version --client
```

### Step 2.4: Install eksctl

```powershell
# Download eksctl
Invoke-WebRequest -Uri "https://github.com/weaveworks/eksctl/releases/latest/download/eksctl_Windows_amd64.zip" -OutFile "$env:TEMP\eksctl.zip"

# Extract
Expand-Archive -Path "$env:TEMP\eksctl.zip" -DestinationPath "C:\Windows\System32" -Force

# Verify
eksctl version
```

### Step 2.5: Install Helm

```powershell
# Download Helm
Invoke-WebRequest -Uri "https://get.helm.sh/helm-v3.13.0-windows-amd64.zip" -OutFile "$env:TEMP\helm.zip"

# Extract
Expand-Archive -Path "$env:TEMP\helm.zip" -DestinationPath "$env:TEMP\helm" -Force

# Move to System32
Move-Item -Path "$env:TEMP\helm\windows-amd64\helm.exe" -Destination "C:\Windows\System32\helm.exe" -Force

# Verify
helm version
```

**Time:** ~15 minutes

---

## 3. Create EKS Cluster

### Step 3.1: Create Cluster Configuration

Create file: `eks-cluster-config.yaml`

```yaml
apiVersion: eksctl.io/v1alpha5
kind: ClusterConfig

metadata:
  name: todo-app-cluster
  region: us-east-1
  version: "1.28"

# VPC Configuration
vpc:
  cidr: 10.0.0.0/16
  nat:
    gateway: Single # Single NAT Gateway to save costs

# Node Groups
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
      Environment: production
    iam:
      withAddonPolicies:
        imageBuilder: true
        autoScaler: true
        externalDNS: true
        certManager: true
        appMesh: true
        ebs: true
        fsx: true
        efs: true
        albIngress: true
        xRay: true
        cloudWatch: true

# CloudWatch Logging
cloudWatch:
  clusterLogging:
    enableTypes: ["api", "audit", "authenticator", "controllerManager", "scheduler"]

# Add-ons
addons:
  - name: vpc-cni
    version: latest
  - name: coredns
    version: latest
  - name: kube-proxy
    version: latest
  - name: aws-ebs-csi-driver
    version: latest
```

### Step 3.2: Create the Cluster

```bash
# Navigate to your project directory
cd D:\Hackathone-II-Phase-5

# Create the cluster (this takes ~20-25 minutes)
eksctl create cluster -f eks-cluster-config.yaml

# Output should show:
# [✓]  EKS cluster "todo-app-cluster" in "us-east-1" region is ready
```

**Expected Output:**
```
2026-02-07 10:00:00 [ℹ]  eksctl version 0.x.x
2026-02-07 10:00:01 [ℹ]  using region us-east-1
2026-02-07 10:00:02 [ℹ]  setting availability zones to [us-east-1a us-east-1b]
2026-02-07 10:00:03 [ℹ]  subnets for us-east-1a - public:10.0.0.0/19 private:10.0.32.0/19
2026-02-07 10:00:03 [ℹ]  subnets for us-east-1b - public:10.0.64.0/19 private:10.0.96.0/19
...
2026-02-07 10:25:00 [✓]  EKS cluster "todo-app-cluster" in "us-east-1" region is ready
```

**Cost Breakdown:**
- EKS Control Plane: $0.10/hour (~$73/month)
- 2x t3.medium nodes: $0.0416/hour each (~$60/month total)
- **Total:** ~$133/month (can reduce to 1 node for dev: ~$103/month)

**Time:** ~25 minutes (AWS creates resources in background)

### Step 3.3: Verify Cluster

```bash
# Get cluster info
kubectl cluster-info

# Should show:
# Kubernetes control plane is running at https://xxx.eks.us-east-1.amazonaws.com

# Get nodes
kubectl get nodes

# Should show:
# NAME                          STATUS   ROLES    AGE   VERSION
# ip-10-0-x-x.ec2.internal      Ready    <none>   2m    v1.28.x
# ip-10-0-x-x.ec2.internal      Ready    <none>   2m    v1.28.x
```

---

## 4. Configure kubectl

### Step 4.1: Update kubeconfig

```bash
# Configure kubectl to use EKS cluster
aws eks update-kubeconfig --name todo-app-cluster --region us-east-1

# Verify context
kubectl config current-context

# Should show: arn:aws:eks:us-east-1:xxxx:cluster/todo-app-cluster
```

### Step 4.2: Create Namespaces

```bash
# Create namespaces for different components
kubectl create namespace todo-app
kubectl create namespace kafka
kubectl create namespace monitoring
kubectl create namespace dapr-system

# Set default namespace
kubectl config set-context --current --namespace=todo-app

# Verify namespaces
kubectl get namespaces
```

---

## 5. Push Docker Images

### Step 5.1: Create Amazon ECR Repositories

Amazon ECR (Elastic Container Registry) is AWS's Docker registry.

```bash
# Login to AWS
aws configure

# Create ECR repositories
aws ecr create-repository --repository-name todo-backend --region us-east-1
aws ecr create-repository --repository-name todo-frontend --region us-east-1
aws ecr create-repository --repository-name todo-agent --region us-east-1
aws ecr create-repository --repository-name notification-service --region us-east-1
aws ecr create-repository --repository-name recurring-tasks-service --region us-east-1

# Get registry URL (will be something like: 123456789.dkr.ecr.us-east-1.amazonaws.com)
aws ecr describe-repositories --region us-east-1 --query 'repositories[0].repositoryUri' --output text | cut -d'/' -f1
```

**Save this URL!** Example: `123456789012.dkr.ecr.us-east-1.amazonaws.com`

### Step 5.2: Login to ECR

```bash
# Get login password and login to Docker
aws ecr get-login-password --region us-east-1 | docker login --username AWS --password-stdin <YOUR_ECR_URL>

# Replace <YOUR_ECR_URL> with the URL from previous step
# Example: aws ecr get-login-password --region us-east-1 | docker login --username AWS --password-stdin 123456789012.dkr.ecr.us-east-1.amazonaws.com
```

### Step 5.3: Tag and Push Images

**First, start Docker Desktop if it's paused!**

```bash
# Set your ECR URL as variable (replace with your actual URL)
$ECR_URL = "123456789012.dkr.ecr.us-east-1.amazonaws.com"

# Tag images
docker tag todo-backend:v2 ${ECR_URL}/todo-backend:v2
docker tag todo-frontend:v1 ${ECR_URL}/todo-frontend:v1
docker tag todo-agent:v5 ${ECR_URL}/todo-agent:v5

# Tag microservices (build if not exists)
cd D:\Hackathone-II-Phase-5\services\notification
docker build -t notification-service:v1 .
docker tag notification-service:v1 ${ECR_URL}/notification-service:v1

cd D:\Hackathone-II-Phase-5\services\recurring-tasks
docker build -t recurring-tasks-service:v1 .
docker tag recurring-tasks-service:v1 ${ECR_URL}/recurring-tasks-service:v1

# Push all images
docker push ${ECR_URL}/todo-backend:v2
docker push ${ECR_URL}/todo-frontend:v1
docker push ${ECR_URL}/todo-agent:v5
docker push ${ECR_URL}/notification-service:v1
docker push ${ECR_URL}/recurring-tasks-service:v1
```

**Time:** ~10-15 minutes (depending on internet speed)

---

## 6. Install Dapr

### Step 6.1: Install Dapr CLI

```powershell
# Install Dapr CLI
powershell -Command "iwr -useb https://raw.githubusercontent.com/dapr/cli/master/install/install.ps1 | iex"

# Verify installation
dapr --version
```

### Step 6.2: Install Dapr on Kubernetes

```bash
# Initialize Dapr on Kubernetes cluster
dapr init -k --wait --timeout 600

# Verify Dapr installation
kubectl get pods -n dapr-system

# Should show:
# NAME                                    READY   STATUS    RESTARTS   AGE
# dapr-dashboard-xxx                      1/1     Running   0          1m
# dapr-operator-xxx                       1/1     Running   0          1m
# dapr-placement-server-xxx               1/1     Running   0          1m
# dapr-sentry-xxx                         1/1     Running   0          1m
# dapr-sidecar-injector-xxx               1/1     Running   0          1m

# Check Dapr status
dapr status -k
```

**Time:** ~5 minutes

---

## 7. Deploy Kafka

### Step 7.1: Install Strimzi Operator

```bash
# Create Kafka namespace
kubectl create namespace kafka

# Install Strimzi Operator
kubectl create -f 'https://strimzi.io/install/latest?namespace=kafka' -n kafka

# Wait for operator to be ready
kubectl wait --for=condition=ready pod -l name=strimzi-cluster-operator -n kafka --timeout=300s
```

### Step 7.2: Create Kafka Cluster

Create file: `k8s/kafka/kafka-cluster.yaml`

```yaml
apiVersion: kafka.strimzi.io/v1beta2
kind: Kafka
metadata:
  name: todo-kafka-cluster
  namespace: kafka
spec:
  kafka:
    version: 3.6.0
    replicas: 2
    listeners:
      - name: plain
        port: 9092
        type: internal
        tls: false
      - name: tls
        port: 9093
        type: internal
        tls: true
    config:
      offsets.topic.replication.factor: 2
      transaction.state.log.replication.factor: 2
      transaction.state.log.min.isr: 2
      default.replication.factor: 2
      min.insync.replicas: 2
      inter.broker.protocol.version: "3.6"
    storage:
      type: persistent-claim
      size: 10Gi
      class: gp3
      deleteClaim: false
  zookeeper:
    replicas: 2
    storage:
      type: persistent-claim
      size: 5Gi
      class: gp3
      deleteClaim: false
  entityOperator:
    topicOperator: {}
    userOperator: {}
```

### Step 7.3: Deploy Kafka

```bash
# Apply Kafka cluster configuration
kubectl apply -f k8s/kafka/kafka-cluster.yaml -n kafka

# Wait for Kafka to be ready (takes ~5-7 minutes)
kubectl wait kafka/todo-kafka-cluster --for=condition=Ready --timeout=600s -n kafka

# Verify Kafka pods
kubectl get pods -n kafka

# Should show:
# NAME                                          READY   STATUS    RESTARTS   AGE
# strimzi-cluster-operator-xxx                  1/1     Running   0          5m
# todo-kafka-cluster-kafka-0                    1/1     Running   0          3m
# todo-kafka-cluster-kafka-1                    1/1     Running   0          3m
# todo-kafka-cluster-zookeeper-0                1/1     Running   0          4m
# todo-kafka-cluster-zookeeper-1                1/1     Running   0          4m
# todo-kafka-cluster-entity-operator-xxx        3/3     Running   0          2m
```

### Step 7.4: Create Kafka Topics

Create file: `k8s/kafka/kafka-topics.yaml`

```yaml
apiVersion: kafka.strimzi.io/v1beta2
kind: KafkaTopic
metadata:
  name: task-events
  namespace: kafka
  labels:
    strimzi.io/cluster: todo-kafka-cluster
spec:
  partitions: 3
  replicas: 2
  config:
    retention.ms: 604800000  # 7 days
    segment.bytes: 1073741824
---
apiVersion: kafka.strimzi.io/v1beta2
kind: KafkaTopic
metadata:
  name: reminders
  namespace: kafka
  labels:
    strimzi.io/cluster: todo-kafka-cluster
spec:
  partitions: 3
  replicas: 2
  config:
    retention.ms: 604800000
---
apiVersion: kafka.strimzi.io/v1beta2
kind: KafkaTopic
metadata:
  name: task-updates
  namespace: kafka
  labels:
    strimzi.io/cluster: todo-kafka-cluster
spec:
  partitions: 3
  replicas: 2
  config:
    retention.ms: 604800000
---
apiVersion: kafka.strimzi.io/v1beta2
kind: KafkaTopic
metadata:
  name: recurring-tasks
  namespace: kafka
  labels:
    strimzi.io/cluster: todo-kafka-cluster
spec:
  partitions: 3
  replicas: 2
  config:
    retention.ms: 604800000
---
apiVersion: kafka.strimzi.io/v1beta2
kind: KafkaTopic
metadata:
  name: audit-log
  namespace: kafka
  labels:
    strimzi.io/cluster: todo-kafka-cluster
spec:
  partitions: 3
  replicas: 2
  config:
    retention.ms: 2592000000  # 30 days
```

```bash
# Create topics
kubectl apply -f k8s/kafka/kafka-topics.yaml -n kafka

# Verify topics
kubectl get kafkatopics -n kafka
```

**Time:** ~10 minutes

---

## 8. Deploy Application

### Step 8.1: Create Secrets

```bash
# Create database secret
kubectl create secret generic db-credentials \
  --from-literal=DATABASE_URL='YOUR_DATABASE_URL_HERE' \
  -n todo-app

# Create OpenAI secret
kubectl create secret generic openai-credentials \
  --from-literal=OPENAI_API_KEY='YOUR_OPENAI_API_KEY_HERE' \
  -n todo-app

# Create auth secret
kubectl create secret generic auth-credentials \
  --from-literal=BETTER_AUTH_SECRET='YOUR_STRONG_SECRET_HERE' \
  -n todo-app

# Verify secrets
kubectl get secrets -n todo-app
```

### Step 8.2: Create Dapr Components

Create file: `k8s/dapr/pubsub.yaml`

```yaml
apiVersion: dapr.io/v1alpha1
kind: Component
metadata:
  name: pubsub
  namespace: todo-app
spec:
  type: pubsub.kafka
  version: v1
  metadata:
    - name: brokers
      value: "todo-kafka-cluster-kafka-bootstrap.kafka.svc.cluster.local:9092"
    - name: consumerGroup
      value: "todo-app-group"
    - name: authRequired
      value: "false"
```

Create file: `k8s/dapr/statestore.yaml`

```yaml
apiVersion: dapr.io/v1alpha1
kind: Component
metadata:
  name: statestore
  namespace: todo-app
spec:
  type: state.postgresql
  version: v1
  metadata:
    - name: connectionString
      secretKeyRef:
        name: db-credentials
        key: DATABASE_URL
```

```bash
# Apply Dapr components
kubectl apply -f k8s/dapr/pubsub.yaml
kubectl apply -f k8s/dapr/statestore.yaml
```

### Step 8.3: Deploy Backend

Create file: `k8s/deployments/backend.yaml`

```yaml
apiVersion: apps/v1
kind: Deployment
metadata:
  name: backend
  namespace: todo-app
spec:
  replicas: 2
  selector:
    matchLabels:
      app: backend
  template:
    metadata:
      labels:
        app: backend
      annotations:
        dapr.io/enabled: "true"
        dapr.io/app-id: "backend"
        dapr.io/app-port: "8000"
        dapr.io/enable-api-logging: "true"
    spec:
      containers:
        - name: backend
          image: 123456789012.dkr.ecr.us-east-1.amazonaws.com/todo-backend:v2  # Replace with your ECR URL
          ports:
            - containerPort: 8000
          env:
            - name: DATABASE_URL
              valueFrom:
                secretKeyRef:
                  name: db-credentials
                  key: DATABASE_URL
            - name: BETTER_AUTH_SECRET
              valueFrom:
                secretKeyRef:
                  name: auth-credentials
                  key: BETTER_AUTH_SECRET
            - name: OPENAI_API_KEY
              valueFrom:
                secretKeyRef:
                  name: openai-credentials
                  key: OPENAI_API_KEY
            - name: KAFKA_BOOTSTRAP_SERVERS
              value: "todo-kafka-cluster-kafka-bootstrap.kafka.svc.cluster.local:9092"
          resources:
            requests:
              memory: "256Mi"
              cpu: "250m"
            limits:
              memory: "512Mi"
              cpu: "500m"
          livenessProbe:
            httpGet:
              path: /health
              port: 8000
            initialDelaySeconds: 30
            periodSeconds: 10
          readinessProbe:
            httpGet:
              path: /health
              port: 8000
            initialDelaySeconds: 10
            periodSeconds: 5
---
apiVersion: v1
kind: Service
metadata:
  name: backend
  namespace: todo-app
spec:
  selector:
    app: backend
  ports:
    - port: 8000
      targetPort: 8000
  type: ClusterIP
```

```bash
# Deploy backend
kubectl apply -f k8s/deployments/backend.yaml

# Verify deployment
kubectl get pods -n todo-app -l app=backend
kubectl logs -n todo-app -l app=backend
```

### Step 8.4: Deploy Frontend

Create file: `k8s/deployments/frontend.yaml`

```yaml
apiVersion: apps/v1
kind: Deployment
metadata:
  name: frontend
  namespace: todo-app
spec:
  replicas: 2
  selector:
    matchLabels:
      app: frontend
  template:
    metadata:
      labels:
        app: frontend
      annotations:
        dapr.io/enabled: "true"
        dapr.io/app-id: "frontend"
        dapr.io/app-port: "3000"
    spec:
      containers:
        - name: frontend
          image: 123456789012.dkr.ecr.us-east-1.amazonaws.com/todo-frontend:v1  # Replace with your ECR URL
          ports:
            - containerPort: 3000
          env:
            - name: NEXT_PUBLIC_API_BASE_URL
              value: "http://backend.todo-app.svc.cluster.local:8000"
            - name: PORT
              value: "3000"
          resources:
            requests:
              memory: "256Mi"
              cpu: "250m"
            limits:
              memory: "512Mi"
              cpu: "500m"
---
apiVersion: v1
kind: Service
metadata:
  name: frontend
  namespace: todo-app
spec:
  selector:
    app: frontend
  ports:
    - port: 80
      targetPort: 3000
  type: LoadBalancer
```

```bash
# Deploy frontend
kubectl apply -f k8s/deployments/frontend.yaml

# Get frontend LoadBalancer URL (takes ~2-3 minutes to provision)
kubectl get svc frontend -n todo-app -w
# Wait until EXTERNAL-IP shows a URL (not <pending>)
```

### Step 8.5: Deploy Microservices

Create file: `k8s/deployments/microservices.yaml`

```yaml
apiVersion: apps/v1
kind: Deployment
metadata:
  name: notification-service
  namespace: todo-app
spec:
  replicas: 1
  selector:
    matchLabels:
      app: notification-service
  template:
    metadata:
      labels:
        app: notification-service
      annotations:
        dapr.io/enabled: "true"
        dapr.io/app-id: "notification-service"
        dapr.io/app-port: "8002"
    spec:
      containers:
        - name: notification-service
          image: 123456789012.dkr.ecr.us-east-1.amazonaws.com/notification-service:v1  # Replace
          ports:
            - containerPort: 8002
          env:
            - name: KAFKA_BOOTSTRAP_SERVERS
              value: "todo-kafka-cluster-kafka-bootstrap.kafka.svc.cluster.local:9092"
          resources:
            requests:
              memory: "128Mi"
              cpu: "100m"
            limits:
              memory: "256Mi"
              cpu: "200m"
---
apiVersion: apps/v1
kind: Deployment
metadata:
  name: recurring-tasks-service
  namespace: todo-app
spec:
  replicas: 1
  selector:
    matchLabels:
      app: recurring-tasks-service
  template:
    metadata:
      labels:
        app: recurring-tasks-service
      annotations:
        dapr.io/enabled: "true"
        dapr.io/app-id: "recurring-tasks-service"
        dapr.io/app-port: "8003"
    spec:
      containers:
        - name: recurring-tasks-service
          image: 123456789012.dkr.ecr.us-east-1.amazonaws.com/recurring-tasks-service:v1  # Replace
          ports:
            - containerPort: 8003
          env:
            - name: DATABASE_URL
              valueFrom:
                secretKeyRef:
                  name: db-credentials
                  key: DATABASE_URL
            - name: KAFKA_BOOTSTRAP_SERVERS
              value: "todo-kafka-cluster-kafka-bootstrap.kafka.svc.cluster.local:9092"
          resources:
            requests:
              memory: "128Mi"
              cpu: "100m"
            limits:
              memory: "256Mi"
              cpu: "200m"
---
apiVersion: apps/v1
kind: Deployment
metadata:
  name: ai-agent
  namespace: todo-app
spec:
  replicas: 1
  selector:
    matchLabels:
      app: ai-agent
  template:
    metadata:
      labels:
        app: ai-agent
      annotations:
        dapr.io/enabled: "true"
        dapr.io/app-id: "ai-agent"
        dapr.io/app-port: "8001"
    spec:
      containers:
        - name: ai-agent
          image: 123456789012.dkr.ecr.us-east-1.amazonaws.com/todo-agent:v5  # Replace
          ports:
            - containerPort: 8001
          env:
            - name: OPENAI_API_KEY
              valueFrom:
                secretKeyRef:
                  name: openai-credentials
                  key: OPENAI_API_KEY
            - name: BACKEND_URL
              value: "http://backend.todo-app.svc.cluster.local:8000"
          resources:
            requests:
              memory: "256Mi"
              cpu: "200m"
            limits:
              memory: "512Mi"
              cpu: "400m"
---
apiVersion: v1
kind: Service
metadata:
  name: notification-service
  namespace: todo-app
spec:
  selector:
    app: notification-service
  ports:
    - port: 8002
      targetPort: 8002
---
apiVersion: v1
kind: Service
metadata:
  name: recurring-tasks-service
  namespace: todo-app
spec:
  selector:
    app: recurring-tasks-service
  ports:
    - port: 8003
      targetPort: 8003
---
apiVersion: v1
kind: Service
metadata:
  name: ai-agent
  namespace: todo-app
spec:
  selector:
    app: ai-agent
  ports:
    - port: 8001
      targetPort: 8001
```

```bash
# Deploy microservices
kubectl apply -f k8s/deployments/microservices.yaml

# Verify all deployments
kubectl get pods -n todo-app
kubectl get svc -n todo-app
```

**Time:** ~15 minutes

---

## 9. Configure Load Balancer

### Step 9.1: Get Frontend URL

```bash
# Get LoadBalancer external URL
kubectl get svc frontend -n todo-app

# Output will show:
# NAME       TYPE           CLUSTER-IP     EXTERNAL-IP                           PORT(S)
# frontend   LoadBalancer   10.100.x.x     a1234567.us-east-1.elb.amazonaws.com  80:xxxxx/TCP

# Test frontend
curl http://<EXTERNAL-IP>
```

### Step 9.2: Setup Ingress (Optional - for custom domain)

If you want to use a custom domain (e.g., todo.yourname.com):

```bash
# Install AWS Load Balancer Controller
helm repo add eks https://aws.github.io/eks-charts
helm repo update

helm install aws-load-balancer-controller eks/aws-load-balancer-controller \
  -n kube-system \
  --set clusterName=todo-app-cluster \
  --set serviceAccount.create=false \
  --set serviceAccount.name=aws-load-balancer-controller
```

---

## 10. Testing

### Step 10.1: Test Backend Health

```bash
# Port-forward backend for testing
kubectl port-forward -n todo-app svc/backend 8000:8000

# In another terminal, test API
curl http://localhost:8000/health
curl http://localhost:8000/docs  # Swagger UI
```

### Step 10.2: Test Frontend

```bash
# Get frontend URL
$FRONTEND_URL = kubectl get svc frontend -n todo-app -o jsonpath='{.status.loadBalancer.ingress[0].hostname}'

echo "Frontend URL: http://${FRONTEND_URL}"

# Open in browser
start http://${FRONTEND_URL}
```

### Step 10.3: Test End-to-End

1. **Open Frontend:** http://<FRONTEND_URL>
2. **Sign Up:** Create new account
3. **Login:** Sign in with credentials
4. **Create Task:** Add a new task
5. **Verify Backend:** Check API logs
6. **Verify Kafka:** Check Kafka topics

```bash
# Check backend logs
kubectl logs -n todo-app -l app=backend --tail=50

# Check Kafka messages
kubectl exec -n kafka todo-kafka-cluster-kafka-0 -- bin/kafka-console-consumer.sh \
  --bootstrap-server localhost:9092 \
  --topic task-events \
  --from-beginning \
  --max-messages 10
```

### Step 10.4: Test Microservices

```bash
# Check notification service logs
kubectl logs -n todo-app -l app=notification-service --tail=20

# Check recurring tasks service
kubectl logs -n todo-app -l app=recurring-tasks-service --tail=20

# Check AI agent
kubectl logs -n todo-app -l app=ai-agent --tail=20
```

---

## 11. Monitoring Setup

### Step 11.1: Install Prometheus

```bash
# Add Prometheus Helm repository
helm repo add prometheus-community https://prometheus-community.github.io/helm-charts
helm repo update

# Install Prometheus
helm install prometheus prometheus-community/kube-prometheus-stack \
  --namespace monitoring \
  --set prometheus.prometheusSpec.retention=7d \
  --set prometheus.prometheusSpec.storageSpec.volumeClaimTemplate.spec.resources.requests.storage=10Gi

# Wait for pods
kubectl wait --for=condition=ready pod -l app.kubernetes.io/name=prometheus -n monitoring --timeout=300s
```

### Step 11.2: Access Grafana

```bash
# Get Grafana password
kubectl get secret --namespace monitoring prometheus-grafana -o jsonpath="{.data.admin-password}" | base64 --decode

# Port-forward Grafana
kubectl port-forward -n monitoring svc/prometheus-grafana 3000:80

# Open Grafana
start http://localhost:3000
# Username: admin
# Password: <from previous command>
```

### Step 11.3: Add Dashboards

1. Import Kubernetes Dashboard (ID: 15760)
2. Import Kafka Dashboard (ID: 7589)
3. Import Dapr Dashboard (ID: 16334)

---

## 12. Troubleshooting

### Common Issues

#### Pods not starting

```bash
# Check pod status
kubectl get pods -n todo-app

# Describe pod to see errors
kubectl describe pod <pod-name> -n todo-app

# Check logs
kubectl logs <pod-name> -n todo-app

# Check events
kubectl get events -n todo-app --sort-by='.lastTimestamp'
```

#### Image pull errors

```bash
# Verify ECR login
aws ecr get-login-password --region us-east-1 | docker login --username AWS --password-stdin <ECR_URL>

# Check if image exists
aws ecr describe-images --repository-name todo-backend --region us-east-1

# Create pull secret (if needed)
kubectl create secret docker-registry ecr-secret \
  --docker-server=<ECR_URL> \
  --docker-username=AWS \
  --docker-password=$(aws ecr get-login-password --region us-east-1) \
  -n todo-app
```

#### Database connection errors

```bash
# Test connection from pod
kubectl exec -it -n todo-app <backend-pod-name> -- /bin/sh
# Inside pod:
python -c "import psycopg2; conn = psycopg2.connect('$DATABASE_URL'); print('Connected!')"
```

#### Kafka connection errors

```bash
# Check Kafka status
kubectl get kafka -n kafka

# Test Kafka connection
kubectl exec -n kafka todo-kafka-cluster-kafka-0 -- bin/kafka-broker-api-versions.sh \
  --bootstrap-server localhost:9092
```

#### LoadBalancer not getting external IP

```bash
# Check service status
kubectl describe svc frontend -n todo-app

# Check AWS Load Balancer Controller logs
kubectl logs -n kube-system -l app.kubernetes.io/name=aws-load-balancer-controller
```

### Useful Commands

```bash
# View all resources
kubectl get all -n todo-app

# View logs for all backend pods
kubectl logs -n todo-app -l app=backend --tail=100 -f

# Restart deployment
kubectl rollout restart deployment backend -n todo-app

# Scale deployment
kubectl scale deployment backend --replicas=3 -n todo-app

# Delete and recreate pod
kubectl delete pod <pod-name> -n todo-app

# Check resource usage
kubectl top nodes
kubectl top pods -n todo-app
```

---

## 13. Cost Optimization

### Reduce Costs

```bash
# Scale down to 1 node
eksctl scale nodegroup --cluster=todo-app-cluster --name=todo-app-nodes --nodes=1

# Reduce replicas
kubectl scale deployment backend --replicas=1 -n todo-app
kubectl scale deployment frontend --replicas=1 -n todo-app

# Stop cluster when not in use (saves ~80% cost)
eksctl delete cluster --name todo-app-cluster --region us-east-1
# To resume: eksctl create cluster -f eks-cluster-config.yaml
```

### Free Tier Eligible

- ❌ EKS Control Plane: Not free ($0.10/hour)
- ✅ 750 hours/month of t3.micro EC2 (but we use t3.medium)
- ✅ 30 GB EBS storage
- ✅ 1 GB ECR storage

**Estimated Monthly Cost:**
- Minimal dev usage (8 hours/day): ~$50-70/month
- Full-time usage: ~$130-150/month

---

## 14. Cleanup

### Delete Everything

```bash
# Delete application
kubectl delete namespace todo-app

# Delete Kafka
kubectl delete namespace kafka

# Delete monitoring
kubectl delete namespace monitoring

# Delete cluster (saves all costs!)
eksctl delete cluster --name todo-app-cluster --region us-east-1

# Delete ECR images
aws ecr delete-repository --repository-name todo-backend --force --region us-east-1
aws ecr delete-repository --repository-name todo-frontend --force --region us-east-1
aws ecr delete-repository --repository-name todo-agent --force --region us-east-1
aws ecr delete-repository --repository-name notification-service --force --region us-east-1
aws ecr delete-repository --repository-name recurring-tasks-service --force --region us-east-1
```

---

## 15. Next Steps

### After Successful Deployment

1. **Setup CI/CD Pipeline**
   - GitHub Actions
   - Auto-deploy on push

2. **Add Custom Domain**
   - Route53 DNS
   - SSL certificates

3. **Enable Auto-scaling**
   - Horizontal Pod Autoscaler
   - Cluster Autoscaler

4. **Setup Backups**
   - Database backups
   - Kubernetes snapshots

5. **Implement Logging**
   - CloudWatch Logs
   - Log aggregation

---

## Quick Reference

### Important URLs

```
AWS Console:     https://console.aws.amazon.com
EKS Clusters:    https://console.aws.amazon.com/eks/home?region=us-east-1#/clusters
ECR Registries:  https://console.aws.amazon.com/ecr/repositories?region=us-east-1
```

### Key Commands

```bash
# Cluster info
kubectl cluster-info
kubectl get nodes
kubectl get all -A

# Application status
kubectl get pods -n todo-app
kubectl get svc -n todo-app

# Logs
kubectl logs -n todo-app -l app=backend --tail=50 -f

# Frontend URL
kubectl get svc frontend -n todo-app -o jsonpath='{.status.loadBalancer.ingress[0].hostname}'

# Restart deployment
kubectl rollout restart deployment backend -n todo-app
```

---

**Deployment Status:** Ready to Deploy
**Total Time:** 90-120 minutes
**Cost:** ~$0.10/hour (~$70-150/month depending on usage)

**Good luck with your AWS EKS deployment! 🚀**
