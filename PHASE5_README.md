# Phase V: Advanced Cloud Deployment

Welcome to Phase V of the AI-Powered Todo Chatbot! This phase focuses on implementing advanced features, event-driven architecture with Kafka and Dapr, and deploying to production-grade Kubernetes on cloud platforms (Azure AKS, Google Cloud GKE, or Oracle OKE).

## 🎯 Phase V Objectives

### Part A: Advanced Features
- Implement Advanced Level features (Recurring Tasks, Due Dates & Reminders)
- Implement Intermediate Level features (Priorities, Tags, Search, Filter, Sort)
- Add event-driven architecture with Kafka
- Implement Dapr for distributed application runtime

### Part B: Local Deployment
- Deploy to Minikube with full Dapr integration
- Configure Dapr components: Pub/Sub, State, Bindings (cron), Secrets, Service Invocation

### Part C: Cloud Deployment
- Deploy to Azure (AKS) / Google Cloud (GKE) / Oracle (OKE)
- Deploy Dapr on cloud Kubernetes cluster
- Integrate Kafka via Confluent/Redpanda Cloud
- Set up CI/CD pipeline using GitHub Actions
- Configure monitoring and logging

---

## 🏗️ Architecture Overview

### Event-Driven Architecture with Kafka and Dapr

```
┌──────────────────────────────────────────────────────────────────────────────────────┐
│                              KUBERNETES CLUSTER                                       │
│                                                                                       │
│  ┌─────────────────────┐   ┌─────────────────────┐   ┌─────────────────────┐        │
│  │    Frontend Pod     │   │    Backend Pod      │   │  Notification Pod   │        │
│  │ ┌───────┐ ┌───────┐ │   │ ┌───────┐ ┌───────┐ │   │ ┌───────┐ ┌───────┐ │        │
│  │ │ Next  │ │ Dapr  │ │   │ │FastAPI│ │ Dapr  │ │   │ │Notif  │ │ Dapr  │ │        │
│  │ │  App  │◀┼▶Sidecar│ │   │ │+ MCP  │◀┼▶Sidecar│ │   │ │Service│◀┼▶Sidecar│ │        │
│  │ └───────┘ └───────┘ │   │ └───────┘ └───────┘ │   │ └───────┘ └───────┘ │        │
│  └──────────┬──────────┘   └──────────┬──────────┘   └──────────┬──────────┘        │
│             │                         │                         │                    │
│             └─────────────────────────┼─────────────────────────┘                    │
│                                       │                                              │
│                          ┌────────────▼────────────┐                                 │
│                          │    DAPR COMPONENTS      │                                 │
│                          │  ┌──────────────────┐   │                                 │
│                          │  │ pubsub.kafka     │───┼────▶ Kafka Cluster              │
│                          │  ├──────────────────┤   │                                 │
│                          │  │ state.postgresql │───┼────▶ Neon DB                    │
│                          │  ├──────────────────┤   │                                 │
│                          │  │ Jobs API         │   │  (Scheduled triggers)           │
│                          │  ├──────────────────┤   │                                 │
│                          │  │ secretstores.k8s │   │  (API keys, credentials)        │
│                          │  └──────────────────┘   │                                 │
│                          └─────────────────────────┘                                 │
└──────────────────────────────────────────────────────────────────────────────────────┘
```

### Kafka Use Cases

#### 1. Reminder/Notification System
```
┌─────────────────┐     ┌─────────────────┐     ┌─────────────────┐     ┌─────────────────┐
│                 │     │                 │     │                 │     │                 │
│  Todo Service   │────▶│  Kafka Topic    │────▶│  Notification   │────▶│  User Device    │
│  (Producer)     │     │  "reminders"    │     │  Service        │     │  (Push/Email)   │
│                 │     │                 │     │  (Consumer)     │     │                 │
└─────────────────┘     └─────────────────┘     └─────────────────┘     └─────────────────┘
```

#### 2. Recurring Task Engine
```
┌─────────────────┐     ┌─────────────────┐     ┌─────────────────┐
│                 │     │                 │     │                 │
│  Task Completed │────▶│  Kafka Topic    │────▶│  Recurring Task │
│  Event          │     │  "task-events"  │     │  Service        │
│                 │     │                 │     │  (Creates next) │
└─────────────────┘     └─────────────────┘     └─────────────────┘
```

#### 3. Activity/Audit Log
```
┌─────────────────┐     ┌─────────────────┐     ┌─────────────────┐
│                 │     │                 │     │                 │
│  All Task       │────▶│  Kafka Topic    │────▶│  Audit Service  │
│  Operations     │     │  "task-events"  │     │  (Stores log)   │
│                 │     │                 │     │                 │
└─────────────────┘     └─────────────────┘     └─────────────────┘
```

#### 4. Real-time Sync Across Clients
```
┌─────────────────┐     ┌─────────────────┐     ┌─────────────────┐     ┌─────────────────┐
│                 │     │                 │     │                 │     │                 │
│  Task Changed   │────▶│  Kafka Topic    │────▶│  WebSocket      │────▶│  All Connected  │
│  (Any Client)   │     │  "task-updates" │     │  Service        │     │  Clients        │
│                 │     │                 │     │                 │     │                 │
└─────────────────┘     └─────────────────┘     └─────────────────┘     └─────────────────┘
```

---

## 📋 Prerequisites

### Required Tools
- **Docker Desktop** or **Minikube** - Container runtime
- **kubectl** - Kubernetes command-line tool
- **Helm** - Kubernetes package manager
- **Dapr CLI** - Distributed Application Runtime CLI
- **Python 3.13+** - Backend development
- **Node.js 18+** - Frontend development
- **Poetry** - Python dependency management

### Cloud Provider Accounts (choose one)
- **Azure** - $200 credits for 30 days ([Sign up](https://azure.microsoft.com/en-us/free/))
- **Google Cloud** - $300 credits for 90 days ([Sign up](https://cloud.google.com/free))
- **Oracle Cloud** - Always free tier with 4 OCPUs, 24GB RAM ([Sign up](https://www.oracle.com/cloud/free/))

### Kafka Service (choose one)
- **Redpanda Cloud** - Free serverless tier (Recommended)
- **Confluent Cloud** - $400 credit for 30 days
- **Self-hosted (Strimzi)** - Free within Kubernetes cluster

---

## 🚀 Part A: Advanced Features Implementation

### Task Model Extensions

#### Enhanced Task Schema
```python
# models/task.py
from sqlmodel import SQLModel, Field
from datetime import datetime
from typing import Optional
from enum import Enum

class Priority(str, Enum):
    LOW = "low"
    MEDIUM = "medium"
    HIGH = "high"
    URGENT = "urgent"

class RecurrencePattern(str, Enum):
    DAILY = "daily"
    WEEKLY = "weekly"
    MONTHLY = "monthly"
    YEARLY = "yearly"

class Task(SQLModel, table=True):
    id: Optional[int] = Field(default=None, primary_key=True)
    user_id: str = Field(index=True)
    title: str
    description: Optional[str] = None
    completed: bool = False

    # Intermediate Features
    priority: Priority = Priority.MEDIUM
    tags: Optional[str] = None  # JSON array stored as string

    # Advanced Features
    due_date: Optional[datetime] = None
    remind_at: Optional[datetime] = None
    is_recurring: bool = False
    recurrence_pattern: Optional[RecurrencePattern] = None
    parent_task_id: Optional[int] = None  # For recurring task chains

    created_at: datetime = Field(default_factory=datetime.utcnow)
    updated_at: datetime = Field(default_factory=datetime.utcnow)
```

### Kafka Topics Configuration

| Topic | Producer | Consumer | Purpose |
|-------|----------|----------|---------|
| `task-events` | Chat API (MCP Tools) | Recurring Task Service, Audit Service | All task CRUD operations |
| `reminders` | Chat API (when due date set) | Notification Service | Scheduled reminder triggers |
| `task-updates` | Chat API | WebSocket Service | Real-time client sync |

### Event Schema Examples

#### Task Event
```json
{
  "event_type": "created",  // "created", "updated", "completed", "deleted"
  "task_id": 123,
  "task_data": {
    "title": "Buy groceries",
    "priority": "high",
    "due_date": "2024-12-30T10:00:00Z"
  },
  "user_id": "user-uuid-here",
  "timestamp": "2024-12-28T15:30:00Z"
}
```

#### Reminder Event
```json
{
  "task_id": 123,
  "title": "Buy groceries",
  "due_at": "2024-12-30T10:00:00Z",
  "remind_at": "2024-12-30T09:00:00Z",
  "user_id": "user-uuid-here"
}
```

---

## 🔧 Dapr Integration

### What is Dapr?

Dapr (Distributed Application Runtime) is a portable, event-driven runtime that simplifies building microservices. It runs as a sidecar next to your application and provides building blocks via HTTP/gRPC APIs.

### Dapr Building Blocks for Todo App

| Building Block | Use Case |
|----------------|----------|
| **Pub/Sub** | Kafka abstraction – publish/subscribe without Kafka client code |
| **State Management** | Conversation state storage |
| **Service Invocation** | Frontend → Backend communication with built-in retries |
| **Bindings** | Cron triggers for scheduled reminders |
| **Secrets Management** | Store API keys, DB credentials securely |
| **Jobs API** | Schedule exact-time reminders |

### Installing Dapr

```bash
# Install Dapr CLI
# Windows (PowerShell)
powershell -Command "iwr -useb https://raw.githubusercontent.com/dapr/cli/master/install/install.ps1 | iex"

# macOS/Linux
curl -fsSL https://raw.githubusercontent.com/dapr/cli/master/install/install.sh | bash

# Initialize Dapr on Kubernetes
dapr init -k

# Verify installation
dapr status -k
```

### Dapr Component Configurations

#### Kafka Pub/Sub Component
```yaml
# dapr-components/kafka-pubsub.yaml
apiVersion: dapr.io/v1alpha1
kind: Component
metadata:
  name: kafka-pubsub
  namespace: default
spec:
  type: pubsub.kafka
  version: v1
  metadata:
    - name: brokers
      value: "kafka:9092"  # Or your Redpanda Cloud broker URL
    - name: consumerGroup
      value: "todo-service"
    - name: authType
      value: "none"  # Use "password" for cloud services
```

#### State Store Component (PostgreSQL)
```yaml
# dapr-components/statestore.yaml
apiVersion: dapr.io/v1alpha1
kind: Component
metadata:
  name: statestore
  namespace: default
spec:
  type: state.postgresql
  version: v1
  metadata:
    - name: connectionString
      secretKeyRef:
        name: dapr-secrets
        key: DATABASE_URL
```

#### Secrets Store Component
```yaml
# dapr-components/secrets.yaml
apiVersion: dapr.io/v1alpha1
kind: Component
metadata:
  name: kubernetes-secrets
  namespace: default
spec:
  type: secretstores.kubernetes
  version: v1
```

### Using Dapr in Application Code

#### Publishing Events (Without Kafka Library)
```python
import httpx

async def publish_task_event(event_type: str, task_id: int, task_data: dict, user_id: str):
    """Publish task event via Dapr sidecar - no Kafka library needed!"""
    await httpx.post(
        "http://localhost:3500/v1.0/publish/kafka-pubsub/task-events",
        json={
            "event_type": event_type,
            "task_id": task_id,
            "task_data": task_data,
            "user_id": user_id,
            "timestamp": datetime.utcnow().isoformat()
        }
    )
```

#### Scheduling Reminders (Dapr Jobs API)
```python
import httpx
from datetime import datetime

async def schedule_reminder(task_id: int, remind_at: datetime, user_id: str):
    """Schedule reminder using Dapr Jobs API."""
    await httpx.post(
        f"http://localhost:3500/v1.0-alpha1/jobs/reminder-task-{task_id}",
        json={
            "dueTime": remind_at.strftime("%Y-%m-%dT%H:%M:%SZ"),
            "data": {
                "task_id": task_id,
                "user_id": user_id,
                "type": "reminder"
            }
        }
    )
```

#### Handling Job Callbacks
```python
from fastapi import FastAPI, Request

app = FastAPI()

@app.post("/api/jobs/trigger")
async def handle_job_trigger(request: Request):
    """Dapr calls this endpoint at the exact scheduled time."""
    job_data = await request.json()

    if job_data["data"]["type"] == "reminder":
        # Publish to notification service via Dapr PubSub
        await publish_event("reminders", "reminder.due", job_data["data"])

    return {"status": "SUCCESS"}
```

#### Service Invocation
```typescript
// Frontend calling backend via Dapr sidecar
const response = await fetch(
  "http://localhost:3500/v1.0/invoke/backend-service/method/api/chat",
  {
    method: "POST",
    headers: { "Content-Type": "application/json" },
    body: JSON.stringify({ message: "Add a task" })
  }
);
```

---

## 🖥️ Part B: Local Deployment (Minikube)

### Step 1: Start Minikube

```bash
# Start Minikube with sufficient resources
minikube start --cpus=4 --memory=8192 --driver=docker

# Enable required addons
minikube addons enable ingress
minikube addons enable metrics-server
```

### Step 2: Install Dapr on Minikube

```bash
# Initialize Dapr on Kubernetes
dapr init -k --wait

# Verify Dapr installation
dapr status -k

# Expected output:
#   NAME                   NAMESPACE    HEALTHY  STATUS   REPLICAS  VERSION  AGE
#   dapr-sentry            dapr-system  True     Running  1         1.12.0   30s
#   dapr-operator          dapr-system  True     Running  1         1.12.0   30s
#   dapr-sidecar-injector  dapr-system  True     Running  1         1.12.0   30s
#   dapr-placement-server  dapr-system  True     Running  1         1.12.0   30s
#   dapr-dashboard         dapr-system  True     Running  1         0.14.0   30s
```

### Step 3: Deploy Kafka (Strimzi) on Minikube

```bash
# Create Kafka namespace
kubectl create namespace kafka

# Install Strimzi operator
kubectl apply -f https://strimzi.io/install/latest?namespace=kafka -n kafka

# Wait for operator to be ready
kubectl wait --for=condition=ready pod -l name=strimzi-cluster-operator -n kafka --timeout=300s

# Deploy Kafka cluster
cat <<EOF | kubectl apply -f -
apiVersion: kafka.strimzi.io/v1beta2
kind: Kafka
metadata:
  name: todo-kafka
  namespace: kafka
spec:
  kafka:
    replicas: 1
    listeners:
      - name: plain
        port: 9092
        type: internal
        tls: false
    storage:
      type: ephemeral
    config:
      offsets.topic.replication.factor: 1
      transaction.state.log.replication.factor: 1
      transaction.state.log.min.isr: 1
  zookeeper:
    replicas: 1
    storage:
      type: ephemeral
EOF

# Wait for Kafka to be ready
kubectl wait kafka/todo-kafka --for=condition=Ready --timeout=300s -n kafka
```

### Step 4: Create Kafka Topics

```bash
# Create task-events topic
cat <<EOF | kubectl apply -f -
apiVersion: kafka.strimzi.io/v1beta2
kind: KafkaTopic
metadata:
  name: task-events
  namespace: kafka
  labels:
    strimzi.io/cluster: todo-kafka
spec:
  partitions: 3
  replicas: 1
EOF

# Create reminders topic
cat <<EOF | kubectl apply -f -
apiVersion: kafka.strimzi.io/v1beta2
kind: KafkaTopic
metadata:
  name: reminders
  namespace: kafka
  labels:
    strimzi.io/cluster: todo-kafka
spec:
  partitions: 3
  replicas: 1
EOF

# Create task-updates topic
cat <<EOF | kubectl apply -f -
apiVersion: kafka.strimzi.io/v1beta2
kind: KafkaTopic
metadata:
  name: task-updates
  namespace: kafka
  labels:
    strimzi.io/cluster: todo-kafka
spec:
  partitions: 3
  replicas: 1
EOF
```

### Step 5: Deploy Dapr Components

```bash
# Apply Dapr components
kubectl apply -f dapr-components/
```

### Step 6: Build and Load Docker Images

```bash
# Build images
docker build -t todo-backend:v2 -f backend/Dockerfile .
docker build -t todo-frontend:v2 -f frontend/Dockerfile .
docker build -t todo-agent:v6 -f ai-agent/Dockerfile .
docker build -t notification-service:v1 -f services/notification/Dockerfile .
docker build -t recurring-task-service:v1 -f services/recurring/Dockerfile .

# Load images into Minikube
minikube image load todo-backend:v2
minikube image load todo-frontend:v2
minikube image load todo-agent:v6
minikube image load notification-service:v1
minikube image load recurring-task-service:v1
```

### Step 7: Deploy Application with Helm

```bash
# Navigate to Helm chart directory
cd k8s/helm/todo-app-phase5

# Install with Dapr annotations
helm install todo-app . \
  --set dapr.enabled=true \
  --set kafka.brokers="todo-kafka-kafka-bootstrap.kafka:9092"

# Verify deployment
kubectl get pods
```

### Step 8: Access the Application

```bash
# Get service URL
minikube service todo-frontend --url

# Or use port forwarding
kubectl port-forward svc/todo-frontend 3002:3002
kubectl port-forward svc/todo-backend 8000:8000
```

---

## ☁️ Part C: Cloud Deployment

### Option 1: Azure Kubernetes Service (AKS)

#### Create AKS Cluster

```bash
# Login to Azure
az login

# Create resource group
az group create --name todo-app-rg --location eastus

# Create AKS cluster
az aks create \
  --resource-group todo-app-rg \
  --name todo-aks-cluster \
  --node-count 2 \
  --node-vm-size Standard_B2s \
  --enable-addons monitoring \
  --generate-ssh-keys

# Get credentials
az aks get-credentials --resource-group todo-app-rg --name todo-aks-cluster

# Verify connection
kubectl get nodes
```

#### Install Dapr on AKS

```bash
# Initialize Dapr
dapr init -k --wait

# Verify installation
dapr status -k
```

### Option 2: Google Kubernetes Engine (GKE)

#### Create GKE Cluster

```bash
# Set project
gcloud config set project YOUR_PROJECT_ID

# Create cluster
gcloud container clusters create todo-gke-cluster \
  --zone us-central1-a \
  --num-nodes 2 \
  --machine-type e2-medium \
  --enable-autoscaling \
  --min-nodes 1 \
  --max-nodes 5

# Get credentials
gcloud container clusters get-credentials todo-gke-cluster --zone us-central1-a

# Verify connection
kubectl get nodes
```

### Option 3: Oracle Kubernetes Engine (OKE) - Recommended for Always Free

#### Create OKE Cluster

1. Login to Oracle Cloud Console
2. Navigate to Developer Services > Kubernetes Clusters
3. Create cluster with:
   - Quick Create
   - Shape: VM.Standard.A1.Flex (4 OCPUs, 24GB RAM - Always Free)
   - Node count: 2

```bash
# Configure OCI CLI
oci setup config

# Get kubeconfig
oci ce cluster create-kubeconfig \
  --cluster-id <cluster-ocid> \
  --file $HOME/.kube/config \
  --region <region> \
  --token-version 2.0.0

# Verify connection
kubectl get nodes
```

### Configure Kafka on Cloud (Redpanda Cloud)

#### Step 1: Create Redpanda Cluster

1. Sign up at [redpanda.com/cloud](https://redpanda.com/cloud)
2. Create a Serverless cluster (free tier)
3. Create topics: `task-events`, `reminders`, `task-updates`
4. Note the bootstrap server URL and credentials

#### Step 2: Update Dapr Kafka Component for Cloud

```yaml
# dapr-components/kafka-pubsub-cloud.yaml
apiVersion: dapr.io/v1alpha1
kind: Component
metadata:
  name: kafka-pubsub
  namespace: default
spec:
  type: pubsub.kafka
  version: v1
  metadata:
    - name: brokers
      value: "YOUR-CLUSTER.cloud.redpanda.com:9092"
    - name: consumerGroup
      value: "todo-service"
    - name: authType
      value: "password"
    - name: saslUsername
      secretKeyRef:
        name: kafka-secrets
        key: username
    - name: saslPassword
      secretKeyRef:
        name: kafka-secrets
        key: password
    - name: saslMechanism
      value: "SCRAM-SHA-256"
    - name: initialOffset
      value: "oldest"
```

### Push Images to Container Registry

#### Azure Container Registry

```bash
# Create ACR
az acr create --resource-group todo-app-rg --name todoacr --sku Basic

# Login to ACR
az acr login --name todoacr

# Tag and push images
docker tag todo-backend:v2 todoacr.azurecr.io/todo-backend:v2
docker push todoacr.azurecr.io/todo-backend:v2

docker tag todo-frontend:v2 todoacr.azurecr.io/todo-frontend:v2
docker push todoacr.azurecr.io/todo-frontend:v2
```

#### Google Container Registry

```bash
# Configure Docker for GCR
gcloud auth configure-docker

# Tag and push images
docker tag todo-backend:v2 gcr.io/YOUR_PROJECT/todo-backend:v2
docker push gcr.io/YOUR_PROJECT/todo-backend:v2

docker tag todo-frontend:v2 gcr.io/YOUR_PROJECT/todo-frontend:v2
docker push gcr.io/YOUR_PROJECT/todo-frontend:v2
```

### Deploy to Cloud with Helm

```bash
# Add secrets
kubectl create secret generic todo-secrets \
  --from-literal=DATABASE_URL="your-neon-connection-string" \
  --from-literal=OPENAI_API_KEY="your-openai-key" \
  --from-literal=BETTER_AUTH_SECRET="your-auth-secret"

kubectl create secret generic kafka-secrets \
  --from-literal=username="your-kafka-username" \
  --from-literal=password="your-kafka-password"

# Deploy Dapr components
kubectl apply -f dapr-components/

# Deploy application
helm install todo-app k8s/helm/todo-app-phase5 \
  --set image.registry="todoacr.azurecr.io" \
  --set dapr.enabled=true \
  --set environment=production
```

---

## 🔄 CI/CD Pipeline with GitHub Actions

### GitHub Actions Workflow

```yaml
# .github/workflows/deploy.yaml
name: Build and Deploy to Cloud

on:
  push:
    branches: [main]
  pull_request:
    branches: [main]

env:
  REGISTRY: ghcr.io
  IMAGE_NAME: ${{ github.repository }}

jobs:
  build:
    runs-on: ubuntu-latest
    permissions:
      contents: read
      packages: write

    steps:
      - name: Checkout repository
        uses: actions/checkout@v4

      - name: Set up Docker Buildx
        uses: docker/setup-buildx-action@v3

      - name: Log in to Container Registry
        uses: docker/login-action@v3
        with:
          registry: ${{ env.REGISTRY }}
          username: ${{ github.actor }}
          password: ${{ secrets.GITHUB_TOKEN }}

      - name: Build and push Backend
        uses: docker/build-push-action@v5
        with:
          context: .
          file: ./backend/Dockerfile
          push: true
          tags: ${{ env.REGISTRY }}/${{ env.IMAGE_NAME }}/backend:${{ github.sha }}

      - name: Build and push Frontend
        uses: docker/build-push-action@v5
        with:
          context: .
          file: ./frontend/Dockerfile
          push: true
          tags: ${{ env.REGISTRY }}/${{ env.IMAGE_NAME }}/frontend:${{ github.sha }}

  deploy:
    needs: build
    runs-on: ubuntu-latest
    if: github.ref == 'refs/heads/main'

    steps:
      - name: Checkout repository
        uses: actions/checkout@v4

      - name: Set up kubectl
        uses: azure/setup-kubectl@v3

      - name: Set up Helm
        uses: azure/setup-helm@v3

      # For Azure AKS
      - name: Azure Login
        uses: azure/login@v1
        with:
          creds: ${{ secrets.AZURE_CREDENTIALS }}

      - name: Set AKS context
        uses: azure/aks-set-context@v3
        with:
          resource-group: todo-app-rg
          cluster-name: todo-aks-cluster

      - name: Deploy with Helm
        run: |
          helm upgrade --install todo-app k8s/helm/todo-app-phase5 \
            --set image.tag=${{ github.sha }} \
            --set dapr.enabled=true \
            --wait
```

---

## 📊 Monitoring and Logging

### Enable Monitoring

#### Azure Monitor (AKS)

```bash
# Enable monitoring addon
az aks enable-addons \
  --resource-group todo-app-rg \
  --name todo-aks-cluster \
  --addons monitoring

# View in Azure Portal > Kubernetes services > Insights
```

#### Google Cloud Operations (GKE)

```bash
# Enable logging and monitoring
gcloud container clusters update todo-gke-cluster \
  --zone us-central1-a \
  --logging=SYSTEM,WORKLOAD \
  --monitoring=SYSTEM,WORKLOAD

# View in Cloud Console > Operations > Monitoring
```

### Dapr Dashboard

```bash
# Forward Dapr dashboard
kubectl port-forward svc/dapr-dashboard 8080:8080 -n dapr-system

# Access at http://localhost:8080
```

### Application Logging

```bash
# View backend logs
kubectl logs -l app=todo-backend -f

# View notification service logs
kubectl logs -l app=notification-service -f

# View Dapr sidecar logs
kubectl logs -l app=todo-backend -c daprd -f
```

---

## 🧪 Testing the Deployment

### Verify Dapr Components

```bash
# Check Dapr components
kubectl get components

# Test pub/sub
dapr publish --publish-app-id todo-backend --pubsub kafka-pubsub --topic task-events --data '{"test": "message"}'
```

### Test Advanced Features

1. **Create task with due date and reminder:**
   ```
   "Add a task to submit report due tomorrow at 10am, remind me 1 hour before"
   ```

2. **Create recurring task:**
   ```
   "Create a daily task to check emails every morning at 9am"
   ```

3. **Set priority and tags:**
   ```
   "Add a high priority task to review PR, tag it as work and urgent"
   ```

4. **Search and filter:**
   ```
   "Show me all high priority tasks tagged as work"
   ```

### End-to-End Test

```bash
# Test backend API
curl -X POST https://your-domain/api/chat \
  -H "Content-Type: application/json" \
  -H "Authorization: Bearer $TOKEN" \
  -d '{"message": "Add a task with due date tomorrow"}'

# Verify Kafka events
kubectl exec -it todo-kafka-kafka-0 -n kafka -- \
  bin/kafka-console-consumer.sh \
  --bootstrap-server localhost:9092 \
  --topic task-events \
  --from-beginning
```

---

## 📁 Project Structure for Phase V

```
hackathon-todo/
├── PHASE5_README.md              # This file
├── backend/
│   ├── Dockerfile
│   ├── main.py
│   ├── models/
│   │   └── task.py              # Extended task model
│   ├── services/
│   │   ├── kafka_producer.py    # Event publishing
│   │   └── dapr_client.py       # Dapr integration
│   └── routes/
│       └── tasks.py             # Extended task endpoints
├── frontend/
│   └── ...
├── services/
│   ├── notification/            # Notification microservice
│   │   ├── Dockerfile
│   │   └── main.py
│   └── recurring/               # Recurring task microservice
│       ├── Dockerfile
│       └── main.py
├── dapr-components/
│   ├── kafka-pubsub.yaml
│   ├── statestore.yaml
│   ├── secrets.yaml
│   └── subscription.yaml
├── k8s/
│   └── helm/
│       └── todo-app-phase5/
│           ├── Chart.yaml
│           ├── values.yaml
│           ├── values-production.yaml
│           └── templates/
│               ├── backend-deployment.yaml
│               ├── frontend-deployment.yaml
│               ├── notification-deployment.yaml
│               ├── recurring-deployment.yaml
│               └── dapr-components.yaml
└── .github/
    └── workflows/
        └── deploy.yaml
```

---

## ✅ Phase V Completion Checklist

### Part A: Advanced Features
- [ ] Extended Task model with priorities, tags, due dates
- [ ] Recurring task implementation
- [ ] Reminder system with Dapr Jobs API
- [ ] Search, filter, and sort functionality
- [ ] Kafka event publishing for all task operations

### Part B: Local Deployment
- [ ] Minikube cluster running
- [ ] Dapr installed and initialized
- [ ] Kafka (Strimzi) deployed
- [ ] All Dapr components configured
- [ ] Application deployed with Dapr sidecars
- [ ] Notification service consuming events
- [ ] Recurring task service operational

### Part C: Cloud Deployment
- [ ] Cloud Kubernetes cluster created (AKS/GKE/OKE)
- [ ] Dapr installed on cloud cluster
- [ ] Kafka configured (Redpanda Cloud or Confluent)
- [ ] Container images pushed to registry
- [ ] Secrets and ConfigMaps configured
- [ ] Application deployed to cloud
- [ ] CI/CD pipeline configured
- [ ] Monitoring and logging enabled
- [ ] SSL/TLS configured
- [ ] Domain configured

---

## 📚 Additional Resources

### Documentation
- [Dapr Documentation](https://docs.dapr.io/)
- [Strimzi Kafka Operator](https://strimzi.io/documentation/)
- [Redpanda Cloud Docs](https://docs.redpanda.com/current/deploy/deployment-option/cloud/)
- [Azure AKS Documentation](https://docs.microsoft.com/en-us/azure/aks/)
- [Google GKE Documentation](https://cloud.google.com/kubernetes-engine/docs)
- [Oracle OKE Documentation](https://docs.oracle.com/en-us/iaas/Content/ContEng/home.htm)

### Kafka Service Comparison

| Service | Free Tier | Pros | Cons |
|---------|-----------|------|------|
| Redpanda Cloud | Free Serverless | Kafka-compatible, no Zookeeper, fast | Newer ecosystem |
| Confluent Cloud | $400 credit/30 days | Industry standard, Schema Registry | Credit expires |
| Strimzi (Self-hosted) | Free (compute only) | Full control, learning experience | More complex setup |

---

## 🆘 Troubleshooting

### Common Issues

**Dapr sidecar not injecting:**
```bash
# Check if namespace has Dapr annotation
kubectl get namespace default -o yaml | grep dapr

# Add annotation if missing
kubectl label namespace default dapr.io/enabled=true
```

**Kafka connection issues:**
```bash
# Test Kafka connectivity
kubectl run kafka-test --rm -it --image=quay.io/strimzi/kafka:latest-kafka-3.6.1 -- \
  bin/kafka-console-producer.sh --bootstrap-server todo-kafka-kafka-bootstrap.kafka:9092 --topic test
```

**Dapr pub/sub not working:**
```bash
# Check Dapr component status
kubectl get components
kubectl describe component kafka-pubsub

# Check Dapr sidecar logs
kubectl logs <pod-name> -c daprd
```

**Cloud authentication issues:**
```bash
# Azure
az aks get-credentials --resource-group todo-app-rg --name todo-aks-cluster --overwrite-existing

# GKE
gcloud container clusters get-credentials todo-gke-cluster --zone us-central1-a
```

---

## 📄 Related Documents

- `README.md` - Main project documentation
- `PHASE4_README.md` - Local Kubernetes deployment guide
- `CLAUDE.md` - Development guide
- `CONSTITUTION.md` - Project governance
- `specs/phase2-web/` - Phase II specifications

---

**Document Status:** ACTIVE
**Phase:** V - Advanced Cloud Deployment
**Last Updated:** December 2024
