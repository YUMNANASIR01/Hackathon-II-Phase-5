# Oracle Cloud (OKE) Deployment Guide - Phase V
## Todo App with Kafka, Dapr, and Advanced Features

**Last Updated:** February 2, 2026
**Target Platform:** Oracle Kubernetes Engine (OKE)
**Architecture:** Event-Driven Microservices with Dapr

---

## 📋 Table of Contents

1. [Prerequisites](#prerequisites)
2. [Oracle Cloud Setup](#oracle-cloud-setup)
3. [OKE Cluster Creation](#oke-cluster-creation)
4. [Local Development Setup](#local-development-setup)
5. [Kafka Deployment](#kafka-deployment)
6. [Dapr Installation](#dapr-installation)
7. [Application Deployment](#application-deployment)
8. [CI/CD Pipeline](#cicd-pipeline)
9. [Monitoring & Logging](#monitoring--logging)
10. [Troubleshooting](#troubleshooting)

---

## Prerequisites

### Required Tools
```bash
# Install kubectl
curl -LO "https://dl.k8s.io/release/$(curl -L -s https://dl.k8s.io/release/stable.txt)/bin/windows/amd64/kubectl.exe"

# Install Helm
choco install kubernetes-helm

# Install OCI CLI
powershell -NoProfile -ExecutionPolicy Bypass -Command "iex ((New-Object System.Net.WebClient).DownloadString('https://raw.githubusercontent.com/oracle/oci-cli/master/scripts/install/install.ps1'))"

# Install Dapr CLI
powershell -Command "iwr -useb https://raw.githubusercontent.com/dapr/cli/master/install/install.ps1 | iex"

# Install Docker Desktop (for building images)
# Download from: https://www.docker.com/products/docker-desktop
```

### Required Accounts
- Oracle Cloud Account (Always Free Tier available)
- Docker Hub account (for container registry)
- GitHub account (for CI/CD)
- Neon PostgreSQL database (already configured)

---

## Oracle Cloud Setup

### Step 1: Create Oracle Cloud Account

1. **Sign up for Oracle Cloud:**
   - Visit: https://www.oracle.com/cloud/free/
   - Click "Start for free"
   - Fill in your details (email, country, etc.)
   - Verify your email address
   - Add payment method (won't be charged for Always Free resources)

2. **Verify Account:**
   - Check your email for verification link
   - Complete identity verification
   - Wait for account activation (usually 5-10 minutes)

3. **Access Console:**
   - Login at: https://cloud.oracle.com/
   - Navigate to your home region (e.g., US East, EU Frankfurt)

### Step 2: Configure OCI CLI

```bash
# Configure OCI CLI
oci setup config

# Follow prompts:
# - Enter user OCID (from Oracle Cloud Console > Profile > User Settings)
# - Enter tenancy OCID (from Console > Tenancy Details)
# - Enter region (e.g., us-ashburn-1, eu-frankfurt-1)
# - Generate API key pair (Y)

# Upload public key to Oracle Cloud:
# Console > Profile > User Settings > API Keys > Add API Key
# Copy contents of ~/.oci/oci_api_key_public.pem

# Test configuration
oci iam region list
```

### Step 3: Create Compartment (Optional but Recommended)

```bash
# Create compartment for the project
oci iam compartment create \
  --compartment-id <root-compartment-ocid> \
  --name "hackathon-todo" \
  --description "Todo App Hackathon Phase V"

# Note the compartment OCID for later use
```

---

## OKE Cluster Creation

### Option A: Using Oracle Cloud Console (Recommended for Beginners)

1. **Navigate to OKE:**
   - Console > Developer Services > Kubernetes Clusters (OKE)
   - Click "Create Cluster"

2. **Quick Create Workflow:**
   - Select "Quick Create"
   - Name: `todo-app-cluster`
   - Kubernetes Version: Latest (1.28+)
   - Visibility Type: Public Endpoint
   - Shape: VM.Standard.E2.1.Micro (Always Free)
   - Number of Nodes: 2
   - Click "Next" and "Create Cluster"

3. **Wait for Creation:**
   - Cluster creation takes 5-10 minutes
   - Status will change from "Creating" to "Active"

### Option B: Using OCI CLI (Advanced)

```bash
# Set variables
export COMPARTMENT_ID="<your-compartment-ocid>"
export CLUSTER_NAME="todo-app-cluster"
export K8S_VERSION="v1.28.2"

# Create VCN (Virtual Cloud Network)
oci network vcn create \
  --compartment-id $COMPARTMENT_ID \
  --display-name "todo-vcn" \
  --cidr-block "10.0.0.0/16" \
  --dns-label "todovcn"

# Create OKE cluster
oci ce cluster create \
  --compartment-id $COMPARTMENT_ID \
  --name $CLUSTER_NAME \
  --kubernetes-version $K8S_VERSION \
  --vcn-id <vcn-ocid>

# Create node pool
oci ce node-pool create \
  --cluster-id <cluster-ocid> \
  --compartment-id $COMPARTMENT_ID \
  --name "todo-node-pool" \
  --node-shape "VM.Standard.E2.1.Micro" \
  --size 2 \
  --kubernetes-version $K8S_VERSION
```

### Step 4: Configure kubectl Access

```bash
# Get kubeconfig
oci ce cluster create-kubeconfig \
  --cluster-id <cluster-ocid> \
  --file $HOME/.kube/config \
  --region <your-region> \
  --token-version 2.0.0

# Verify connection
kubectl get nodes

# Expected output:
# NAME                        STATUS   ROLES   AGE   VERSION
# oke-node-pool-1-xxxxx       Ready    node    5m    v1.28.2
# oke-node-pool-1-yyyyy       Ready    node    5m    v1.28.2
```

---

## Local Development Setup

### Step 1: Install Minikube (for local testing)

```bash
# Install Minikube
choco install minikube

# Start Minikube with sufficient resources
minikube start --cpus=4 --memory=8192 --driver=docker

# Enable addons
minikube addons enable ingress
minikube addons enable metrics-server
```

### Step 2: Build Docker Images

```bash
# Navigate to project root
cd D:\Hackathone-II-Phase-5

# Build frontend image
cd frontend
docker build -t todo-frontend:v1 .

# Build backend image
cd ../backend
docker build -t todo-backend:v1 .

# Build agent image (if exists)
cd ../ai-agent
docker build -t todo-agent:v1 .

# Verify images
docker images | grep todo
```

### Step 3: Push Images to Docker Hub

```bash
# Login to Docker Hub
docker login

# Tag images
docker tag todo-frontend:v1 <your-dockerhub-username>/todo-frontend:v1
docker tag todo-backend:v1 <your-dockerhub-username>/todo-backend:v1
docker tag todo-agent:v1 <your-dockerhub-username>/todo-agent:v1

# Push images
docker push <your-dockerhub-username>/todo-frontend:v1
docker push <your-dockerhub-username>/todo-backend:v1
docker push <your-dockerhub-username>/todo-agent:v1
```

---

## Kafka Deployment

### Option A: Strimzi Kafka Operator (Recommended)

#### Step 1: Install Strimzi Operator

```bash
# Create Kafka namespace
kubectl create namespace kafka

# Install Strimzi operator
kubectl create -f 'https://strimzi.io/install/latest?namespace=kafka' -n kafka

# Wait for operator to be ready
kubectl wait deployment/strimzi-cluster-operator --for=condition=Available --timeout=300s -n kafka
```

#### Step 2: Deploy Kafka Cluster

Create `k8s/kafka/kafka-cluster.yaml`:

```yaml
apiVersion: kafka.strimzi.io/v1beta2
kind: Kafka
metadata:
  name: todo-kafka
  namespace: kafka
spec:
  kafka:
    version: 3.6.0
    replicas: 1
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
      offsets.topic.replication.factor: 1
      transaction.state.log.replication.factor: 1
      transaction.state.log.min.isr: 1
      default.replication.factor: 1
      min.insync.replicas: 1
      inter.broker.protocol.version: "3.6"
    storage:
      type: ephemeral
  zookeeper:
    replicas: 1
    storage:
      type: ephemeral
  entityOperator:
    topicOperator: {}
    userOperator: {}
```

```bash
# Apply Kafka cluster
kubectl apply -f k8s/kafka/kafka-cluster.yaml

# Wait for Kafka to be ready (takes 3-5 minutes)
kubectl wait kafka/todo-kafka --for=condition=Ready --timeout=300s -n kafka

# Verify Kafka pods
kubectl get pods -n kafka
```

#### Step 3: Create Kafka Topics

Create `k8s/kafka/kafka-topics.yaml`:

```yaml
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
    strimzi.io/cluster: todo-kafka
spec:
  partitions: 3
  replicas: 1
  config:
    retention.ms: 604800000
---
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
  config:
    retention.ms: 604800000
```

```bash
# Create topics
kubectl apply -f k8s/kafka/kafka-topics.yaml

# Verify topics
kubectl get kafkatopics -n kafka
```

### Option B: Redpanda (Simpler Alternative)

```bash
# Add Redpanda Helm repo
helm repo add redpanda https://charts.redpanda.com
helm repo update

# Install Redpanda
helm install redpanda redpanda/redpanda \
  --namespace kafka \
  --create-namespace \
  --set statefulset.replicas=1 \
  --set resources.cpu.cores=1 \
  --set resources.memory.container.max=2Gi

# Wait for Redpanda to be ready
kubectl wait --for=condition=ready pod -l app.kubernetes.io/name=redpanda -n kafka --timeout=300s
```

---

## Dapr Installation

### Step 1: Install Dapr on Kubernetes

```bash
# Initialize Dapr on Kubernetes
dapr init -k

# Verify Dapr installation
dapr status -k

# Expected output:
# NAME                   NAMESPACE    HEALTHY  STATUS   REPLICAS  VERSION  AGE  CREATED
# dapr-sidecar-injector  dapr-system  True     Running  1         1.12.0   1m   2024-02-02 12:00:00
# dapr-sentry            dapr-system  True     Running  1         1.12.0   1m   2024-02-02 12:00:00
# dapr-operator          dapr-system  True     Running  1         1.12.0   1m   2024-02-02 12:00:00
# dapr-placement         dapr-system  True     Running  1         1.12.0   1m   2024-02-02 12:00:00

# Verify Dapr pods
kubectl get pods -n dapr-system
```

### Step 2: Configure Dapr Components

#### Pub/Sub Component (Kafka)

Create `k8s/dapr/pubsub.yaml`:

```yaml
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
    value: "todo-kafka-kafka-bootstrap.kafka.svc.cluster.local:9092"
  - name: consumerGroup
    value: "todo-service"
  - name: clientId
    value: "todo-app"
  - name: authType
    value: "none"
  - name: maxMessageBytes
    value: "1024000"
```

#### State Store Component (PostgreSQL)

Create `k8s/dapr/statestore.yaml`:

```yaml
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
      name: todo-secrets
      key: DATABASE_URL
  - name: tableName
    value: "dapr_state"
  - name: metadataTableName
    value: "dapr_metadata"
  - name: timeoutInSeconds
    value: "30"
```

#### Secrets Component (Kubernetes)

Create `k8s/dapr/secrets.yaml`:

```yaml
apiVersion: dapr.io/v1alpha1
kind: Component
metadata:
  name: kubernetes-secrets
  namespace: default
spec:
  type: secretstores.kubernetes
  version: v1
  metadata: []
```

#### Bindings Component (Cron for Reminders)

Create `k8s/dapr/bindings.yaml`:

```yaml
apiVersion: dapr.io/v1alpha1
kind: Component
metadata:
  name: reminder-cron
  namespace: default
spec:
  type: bindings.cron
  version: v1
  metadata:
  - name: schedule
    value: "@every 1m"  # Check every minute
  - name: direction
    value: "input"
```

```bash
# Apply all Dapr components
kubectl apply -f k8s/dapr/
```

---

## Application Deployment

### Step 1: Create Kubernetes Namespace

```bash
# Create application namespace
kubectl create namespace todo-app

# Set as default namespace
kubectl config set-context --current --namespace=todo-app
```

### Step 2: Create Secrets

```bash
# Create secrets from your existing values
kubectl create secret generic todo-secrets \
  --from-literal=DATABASE_URL="postgresql://neondb_owner:npg_C3riNGTZKhu1@ep-tiny-rain-abl3qwkm-pooler.eu-west-2.aws.neon.tech/neondb?sslmode=require" \
  --from-literal=BETTER_AUTH_SECRET="admin1234" \
  --from-literal=OPENAI_API_KEY="your-openai-key" \
  -n todo-app
```

### Step 3: Update Deployment Manifests with Dapr

Create `k8s/deployments/backend-dapr.yaml`:

```yaml
apiVersion: apps/v1
kind: Deployment
metadata:
  name: todo-backend
  namespace: todo-app
  labels:
    app: todo-backend
spec:
  replicas: 2
  selector:
    matchLabels:
      app: todo-backend
  template:
    metadata:
      labels:
        app: todo-backend
      annotations:
        dapr.io/enabled: "true"
        dapr.io/app-id: "backend-service"
        dapr.io/app-port: "8000"
        dapr.io/enable-api-logging: "true"
    spec:
      containers:
      - name: backend
        image: <your-dockerhub-username>/todo-backend:v1
        ports:
        - containerPort: 8000
        env:
        - name: DATABASE_URL
          valueFrom:
            secretKeyRef:
              name: todo-secrets
              key: DATABASE_URL
        - name: BETTER_AUTH_SECRET
          valueFrom:
            secretKeyRef:
              name: todo-secrets
              key: BETTER_AUTH_SECRET
        - name: OPENAI_API_KEY
          valueFrom:
            secretKeyRef:
              name: todo-secrets
              key: OPENAI_API_KEY
        - name: DAPR_HTTP_PORT
          value: "3500"
        - name: DAPR_GRPC_PORT
          value: "50001"
        resources:
          requests:
            memory: "256Mi"
            cpu: "250m"
          limits:
            memory: "512Mi"
            cpu: "500m"
        livenessProbe:
          httpGet:
            path: /api/health
            port: 8000
          initialDelaySeconds: 30
          periodSeconds: 10
        readinessProbe:
          httpGet:
            path: /api/health
            port: 8000
          initialDelaySeconds: 10
          periodSeconds: 5
---
apiVersion: v1
kind: Service
metadata:
  name: todo-backend
  namespace: todo-app
spec:
  selector:
    app: todo-backend
  ports:
  - name: http
    port: 8000
    targetPort: 8000
  - name: dapr-http
    port: 3500
    targetPort: 3500
  - name: dapr-grpc
    port: 50001
    targetPort: 50001
  type: ClusterIP
```

Create `k8s/deployments/frontend-dapr.yaml`:

```yaml
apiVersion: apps/v1
kind: Deployment
metadata:
  name: todo-frontend
  namespace: todo-app
  labels:
    app: todo-frontend
spec:
  replicas: 2
  selector:
    matchLabels:
      app: todo-frontend
  template:
    metadata:
      labels:
        app: todo-frontend
      annotations:
        dapr.io/enabled: "true"
        dapr.io/app-id: "frontend-service"
        dapr.io/app-port: "3002"
    spec:
      containers:
      - name: frontend
        image: <your-dockerhub-username>/todo-frontend:v1
        ports:
        - containerPort: 3002
        env:
        - name: NEXT_PUBLIC_API_URL
          value: "http://todo-backend:8000"
        - name: PORT
          value: "3002"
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
  name: todo-frontend
  namespace: todo-app
spec:
  selector:
    app: todo-frontend
  ports:
  - port: 3002
    targetPort: 3002
  type: LoadBalancer
```

### Step 4: Deploy Application

```bash
# Copy Dapr components to todo-app namespace
kubectl apply -f k8s/dapr/ -n todo-app

# Deploy backend with Dapr
kubectl apply -f k8s/deployments/backend-dapr.yaml

# Deploy frontend with Dapr
kubectl apply -f k8s/deployments/frontend-dapr.yaml

# Verify deployments
kubectl get pods -n todo-app

# Check Dapr sidecars
kubectl logs <backend-pod-name> -c daprd -n todo-app
```

### Step 5: Expose Application

```bash
# Get LoadBalancer external IP
kubectl get svc todo-frontend -n todo-app

# Wait for EXTERNAL-IP to be assigned (may take 2-3 minutes)
# Access application at: http://<EXTERNAL-IP>:3002
```

---

## CI/CD Pipeline

### Step 1: Create GitHub Actions Workflow

Create `.github/workflows/deploy-oke.yml`:

```yaml
name: Deploy to Oracle Cloud (OKE)

on:
  push:
    branches: [ main ]
  pull_request:
    branches: [ main ]

env:
  DOCKER_USERNAME: ${{ secrets.DOCKER_USERNAME }}
  OCI_CLI_USER: ${{ secrets.OCI_CLI_USER }}
  OCI_CLI_TENANCY: ${{ secrets.OCI_CLI_TENANCY }}
  OCI_CLI_FINGERPRINT: ${{ secrets.OCI_CLI_FINGERPRINT }}
  OCI_CLI_KEY_CONTENT: ${{ secrets.OCI_CLI_KEY_CONTENT }}
  OCI_CLI_REGION: ${{ secrets.OCI_CLI_REGION }}
  OKE_CLUSTER_ID: ${{ secrets.OKE_CLUSTER_ID }}

jobs:
  build-and-push:
    runs-on: ubuntu-latest
    steps:
      - name: Checkout code
        uses: actions/checkout@v3

      - name: Set up Docker Buildx
        uses: docker/setup-buildx-action@v2

      - name: Login to Docker Hub
        uses: docker/login-action@v2
        with:
          username: ${{ secrets.DOCKER_USERNAME }}
          password: ${{ secrets.DOCKER_PASSWORD }}

      - name: Build and push backend
        uses: docker/build-push-action@v4
        with:
          context: ./backend
          push: true
          tags: ${{ secrets.DOCKER_USERNAME }}/todo-backend:${{ github.sha }},${{ secrets.DOCKER_USERNAME }}/todo-backend:latest

      - name: Build and push frontend
        uses: docker/build-push-action@v4
        with:
          context: ./frontend
          push: true
          tags: ${{ secrets.DOCKER_USERNAME }}/todo-frontend:${{ github.sha }},${{ secrets.DOCKER_USERNAME }}/todo-frontend:latest

  deploy-to-oke:
    needs: build-and-push
    runs-on: ubuntu-latest
    steps:
      - name: Checkout code
        uses: actions/checkout@v3

      - name: Install OCI CLI
        run: |
          curl -L https://raw.githubusercontent.com/oracle/oci-cli/master/scripts/install/install.sh | bash
          echo "$HOME/bin" >> $GITHUB_PATH

      - name: Configure OCI CLI
        run: |
          mkdir -p ~/.oci
          echo "${{ secrets.OCI_CLI_KEY_CONTENT }}" > ~/.oci/oci_api_key.pem
          chmod 600 ~/.oci/oci_api_key.pem
          cat > ~/.oci/config <<EOF
          [DEFAULT]
          user=${{ secrets.OCI_CLI_USER }}
          fingerprint=${{ secrets.OCI_CLI_FINGERPRINT }}
          tenancy=${{ secrets.OCI_CLI_TENANCY }}
          region=${{ secrets.OCI_CLI_REGION }}
          key_file=~/.oci/oci_api_key.pem
          EOF

      - name: Configure kubectl
        run: |
          oci ce cluster create-kubeconfig \
            --cluster-id ${{ secrets.OKE_CLUSTER_ID }} \
            --file $HOME/.kube/config \
            --region ${{ secrets.OCI_CLI_REGION }} \
            --token-version 2.0.0

      - name: Update deployment images
        run: |
          kubectl set image deployment/todo-backend \
            backend=${{ secrets.DOCKER_USERNAME }}/todo-backend:${{ github.sha }} \
            -n todo-app
          kubectl set image deployment/todo-frontend \
            frontend=${{ secrets.DOCKER_USERNAME }}/todo-frontend:${{ github.sha }} \
            -n todo-app

      - name: Wait for rollout
        run: |
          kubectl rollout status deployment/todo-backend -n todo-app
          kubectl rollout status deployment/todo-frontend -n todo-app

      - name: Verify deployment
        run: |
          kubectl get pods -n todo-app
          kubectl get svc -n todo-app
```

### Step 2: Configure GitHub Secrets

Go to GitHub Repository > Settings > Secrets and add:

```
DOCKER_USERNAME: your-dockerhub-username
DOCKER_PASSWORD: your-dockerhub-password
OCI_CLI_USER: ocid1.user.oc1..xxxxx
OCI_CLI_TENANCY: ocid1.tenancy.oc1..xxxxx
OCI_CLI_FINGERPRINT: xx:xx:xx:xx:xx:xx:xx:xx:xx:xx:xx:xx:xx:xx:xx:xx
OCI_CLI_KEY_CONTENT: (paste private key content)
OCI_CLI_REGION: us-ashburn-1
OKE_CLUSTER_ID: ocid1.cluster.oc1..xxxxx
```

---

## Monitoring & Logging

### Step 1: Install Prometheus & Grafana

```bash
# Add Helm repos
helm repo add prometheus-community https://prometheus-community.github.io/helm-charts
helm repo update

# Install Prometheus
helm install prometheus prometheus-community/kube-prometheus-stack \
  --namespace monitoring \
  --create-namespace

# Wait for pods
kubectl wait --for=condition=ready pod -l app.kubernetes.io/name=prometheus -n monitoring --timeout=300s

# Access Grafana
kubectl port-forward svc/prometheus-grafana 3000:80 -n monitoring
# Open: http://localhost:3000 (admin/prom-operator)
```

### Step 2: Configure Dapr Metrics

```bash
# Dapr automatically exposes metrics on port 9090
# Prometheus will auto-discover Dapr metrics

# View Dapr metrics
kubectl port-forward svc/dapr-dashboard 8080:8080 -n dapr-system
# Open: http://localhost:8080
```

### Step 3: Install Logging Stack (ELK/Loki)

```bash
# Install Loki for logging
helm repo add grafana https://grafana.github.io/helm-charts
helm install loki grafana/loki-stack \
  --namespace monitoring \
  --set grafana.enabled=false \
  --set promtail.enabled=true

# Loki will be available in Grafana as a data source
```

---

## Troubleshooting

### Common Issues

#### 1. Pods Not Starting

```bash
# Check pod status
kubectl get pods -n todo-app

# Describe pod for events
kubectl describe pod <pod-name> -n todo-app

# Check logs
kubectl logs <pod-name> -n todo-app

# Check Dapr sidecar logs
kubectl logs <pod-name> -c daprd -n todo-app
```

#### 2. Kafka Connection Issues

```bash
# Test Kafka connectivity
kubectl run kafka-test --rm -it --restart=Never \
  --image=confluentinc/cp-kafka:latest \
  --namespace=kafka \
  -- bash

# Inside pod:
kafka-topics --list --bootstrap-server todo-kafka-kafka-bootstrap:9092
```

#### 3. Dapr Component Issues

```bash
# Check Dapr components
kubectl get components -n todo-app

# Check component logs
kubectl logs -l app=dapr-operator -n dapr-system
```

#### 4. Database Connection Issues

```bash
# Test database connection
kubectl run psql-test --rm -it --restart=Never \
  --image=postgres:15 \
  --env="PGPASSWORD=your-password" \
  -- psql -h ep-tiny-rain-abl3qwkm-pooler.eu-west-2.aws.neon.tech -U neondb_owner -d neondb
```

### Useful Commands

```bash
# View all resources
kubectl get all -n todo-app

# Check resource usage
kubectl top nodes
kubectl top pods -n todo-app

# Restart deployment
kubectl rollout restart deployment/todo-backend -n todo-app

# Scale deployment
kubectl scale deployment/todo-backend --replicas=3 -n todo-app

# View events
kubectl get events -n todo-app --sort-by='.lastTimestamp'

# Execute into pod
kubectl exec -it <pod-name> -n todo-app -- /bin/bash
```

---

## Next Steps

1. **Implement Advanced Features:**
   - Add recurring tasks logic
   - Implement due dates and reminders
   - Add priorities, tags, search, filter, sort

2. **Enhance Kafka Integration:**
   - Implement event producers in backend
   - Create consumer services for reminders
   - Add audit logging service

3. **Configure Monitoring:**
   - Set up Grafana dashboards
   - Configure alerts
   - Add custom metrics

4. **Security Hardening:**
   - Enable TLS for Kafka
   - Configure network policies
   - Implement RBAC

5. **Performance Optimization:**
   - Configure HPA (Horizontal Pod Autoscaler)
   - Optimize resource limits
   - Add caching layer

---

## Resources

- **Oracle Cloud Documentation:** https://docs.oracle.com/en-us/iaas/Content/ContEng/home.htm
- **Dapr Documentation:** https://docs.dapr.io/
- **Strimzi Kafka:** https://strimzi.io/
- **Kubernetes Documentation:** https://kubernetes.io/docs/

---

**Document Status:** ACTIVE
**Last Updated:** February 2, 2026
**Maintainer:** Hackathon Team
