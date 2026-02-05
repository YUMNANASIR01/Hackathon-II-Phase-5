# Phase V Deployment - Quick Start Guide

## 🚀 Quick Deployment to Oracle Cloud (OKE)

This guide provides a streamlined path to deploy your Todo application to Oracle Kubernetes Engine with Kafka and Dapr.

---

## Prerequisites Checklist

- [ ] Oracle Cloud account created
- [ ] OCI CLI installed and configured
- [ ] kubectl installed
- [ ] Helm installed
- [ ] Dapr CLI installed
- [ ] Docker installed
- [ ] Docker Hub account
- [ ] GitHub account (for CI/CD)

---

## 5-Minute Local Test (Minikube)

```bash
# 1. Start Minikube
minikube start --cpus=4 --memory=8192

# 2. Install Kafka
kubectl create namespace kafka
kubectl create -f 'https://strimzi.io/install/latest?namespace=kafka' -n kafka
kubectl apply -f k8s/kafka/kafka-cluster.yaml
kubectl wait kafka/todo-kafka --for=condition=Ready --timeout=600s -n kafka

# 3. Install Dapr
dapr init -k

# 4. Create secrets
kubectl create namespace todo-app
kubectl create secret generic todo-secrets \
  --from-literal=DATABASE_URL="your-neon-db-url" \
  --from-literal=BETTER_AUTH_SECRET="admin1234" \
  --from-literal=OPENAI_API_KEY="your-key" \
  -n todo-app

# 5. Deploy Dapr components
kubectl apply -f k8s/dapr/ -n todo-app

# 6. Deploy application
kubectl apply -f k8s/deployments/ -n todo-app

# 7. Access application
minikube service todo-frontend -n todo-app
```

---

## Oracle Cloud Deployment (Step-by-Step)

### Step 1: Create Oracle Cloud Account (5 minutes)

1. Visit: https://www.oracle.com/cloud/free/
2. Click "Start for free"
3. Complete registration
4. Verify email
5. Add payment method (won't be charged for Always Free resources)

### Step 2: Install Required Tools (10 minutes)

**Windows:**
```powershell
# Install Chocolatey (if not installed)
Set-ExecutionPolicy Bypass -Scope Process -Force; [System.Net.ServicePointManager]::SecurityProtocol = [System.Net.ServicePointManager]::SecurityProtocol -bor 3072; iex ((New-Object System.Net.WebClient).DownloadString('https://community.chocolatey.org/install.ps1'))

# Install tools
choco install kubernetes-cli kubernetes-helm docker-desktop -y

# Install OCI CLI
powershell -NoProfile -ExecutionPolicy Bypass -Command "iex ((New-Object System.Net.WebClient).DownloadString('https://raw.githubusercontent.com/oracle/oci-cli/master/scripts/install/install.ps1'))"

# Install Dapr CLI
powershell -Command "iwr -useb https://raw.githubusercontent.com/dapr/cli/master/install/install.ps1 | iex"
```

**Linux/macOS:**
```bash
# Install kubectl
curl -LO "https://dl.k8s.io/release/$(curl -L -s https://dl.k8s.io/release/stable.txt)/bin/linux/amd64/kubectl"
sudo install -o root -g root -m 0755 kubectl /usr/local/bin/kubectl

# Install Helm
curl https://raw.githubusercontent.com/helm/helm/main/scripts/get-helm-3 | bash

# Install OCI CLI
bash -c "$(curl -L https://raw.githubusercontent.com/oracle/oci-cli/master/scripts/install/install.sh)"

# Install Dapr CLI
wget -q https://raw.githubusercontent.com/dapr/cli/master/install/install.sh -O - | /bin/bash
```

### Step 3: Configure OCI CLI (5 minutes)

```bash
# Run configuration wizard
oci setup config

# You'll need:
# - User OCID (from Console > Profile > User Settings)
# - Tenancy OCID (from Console > Tenancy Details)
# - Region (e.g., us-ashburn-1)

# Test configuration
oci iam region list
```

### Step 4: Create OKE Cluster (10 minutes)

**Option A: Using Console (Recommended)**

1. Login to Oracle Cloud Console
2. Navigate to: Developer Services > Kubernetes Clusters (OKE)
3. Click "Create Cluster"
4. Select "Quick Create"
5. Configure:
   - Name: `todo-app-cluster`
   - Kubernetes Version: Latest (1.28+)
   - Node Shape: `VM.Standard.E2.1.Micro` (Always Free)
   - Number of Nodes: 2
6. Click "Create Cluster"
7. Wait 5-10 minutes for cluster creation

**Option B: Using CLI**

```bash
# Set variables
export COMPARTMENT_ID="<your-compartment-ocid>"

# Create cluster (simplified)
oci ce cluster create \
  --compartment-id $COMPARTMENT_ID \
  --name todo-app-cluster \
  --kubernetes-version v1.28.2 \
  --vcn-id <vcn-ocid>
```

### Step 5: Configure kubectl (2 minutes)

```bash
# Get cluster OCID from console or:
oci ce cluster list --compartment-id $COMPARTMENT_ID

# Configure kubectl
oci ce cluster create-kubeconfig \
  --cluster-id <cluster-ocid> \
  --file $HOME/.kube/config \
  --region <your-region> \
  --token-version 2.0.0

# Verify connection
kubectl get nodes
```

### Step 6: Build and Push Docker Images (10 minutes)

```bash
# Login to Docker Hub
docker login

# Set your Docker Hub username
export DOCKER_USERNAME="your-dockerhub-username"

# Build images
cd backend
docker build -t $DOCKER_USERNAME/todo-backend:v1 .
docker push $DOCKER_USERNAME/todo-backend:v1

cd ../frontend
docker build -t $DOCKER_USERNAME/todo-frontend:v1 .
docker push $DOCKER_USERNAME/todo-frontend:v1

cd ../services/notification
docker build -t $DOCKER_USERNAME/notification-service:v1 .
docker push $DOCKER_USERNAME/notification-service:v1

cd ../recurring-tasks
docker build -t $DOCKER_USERNAME/recurring-task-service:v1 .
docker push $DOCKER_USERNAME/recurring-task-service:v1
```

### Step 7: Run Automated Deployment Script (15 minutes)

```bash
# Navigate to project root
cd D:\Hackathone-II-Phase-5

# Make script executable (Linux/macOS)
chmod +x scripts/deploy-oke.sh

# Run deployment script
export DOCKER_USERNAME="your-dockerhub-username"
bash scripts/deploy-oke.sh

# Or deploy manually:
# See ORACLE_DEPLOYMENT_GUIDE.md for detailed steps
```

### Step 8: Verify Deployment (5 minutes)

```bash
# Check all pods are running
kubectl get pods -n todo-app

# Expected output:
# NAME                                    READY   STATUS    RESTARTS   AGE
# todo-backend-xxxxx-xxxxx                2/2     Running   0          2m
# todo-backend-xxxxx-yyyyy                2/2     Running   0          2m
# todo-frontend-xxxxx-xxxxx               2/2     Running   0          2m
# notification-service-xxxxx-xxxxx        2/2     Running   0          2m
# recurring-task-service-xxxxx-xxxxx      2/2     Running   0          2m

# Check services
kubectl get svc -n todo-app

# Get application URL
kubectl get svc todo-frontend -n todo-app -o jsonpath='{.status.loadBalancer.ingress[0].ip}'
```

### Step 9: Access Application

```bash
# Get external IP
EXTERNAL_IP=$(kubectl get svc todo-frontend -n todo-app -o jsonpath='{.status.loadBalancer.ingress[0].ip}')

echo "Application URL: http://${EXTERNAL_IP}"

# Open in browser
# Windows: start http://${EXTERNAL_IP}
# macOS: open http://${EXTERNAL_IP}
# Linux: xdg-open http://${EXTERNAL_IP}
```

---

## Monitoring & Observability

### Access Dapr Dashboard

```bash
# Forward Dapr dashboard port
dapr dashboard -k

# Open: http://localhost:8080
```

### Access Grafana (if installed)

```bash
# Forward Grafana port
kubectl port-forward svc/prometheus-grafana 3000:80 -n monitoring

# Open: http://localhost:3000
# Default credentials: admin / prom-operator
```

### View Logs

```bash
# Backend logs
kubectl logs -f deployment/todo-backend -c backend -n todo-app

# Dapr sidecar logs
kubectl logs -f deployment/todo-backend -c daprd -n todo-app

# Notification service logs
kubectl logs -f deployment/notification-service -n todo-app

# Kafka logs
kubectl logs -f todo-kafka-kafka-0 -n kafka
```

---

## Testing the Deployment

### 1. Test Backend API

```bash
# Get backend cluster IP
BACKEND_IP=$(kubectl get svc todo-backend -n todo-app -o jsonpath='{.spec.clusterIP}')

# Test health endpoint
kubectl run curl-test --image=curlimages/curl:latest --rm -it --restart=Never -- \
  curl http://${BACKEND_IP}:8000/api/health
```

### 2. Test Kafka

```bash
# List topics
kubectl exec -it todo-kafka-kafka-0 -n kafka -- \
  bin/kafka-topics.sh --list --bootstrap-server localhost:9092

# Expected output:
# task-events
# reminders
# task-updates
# recurring-tasks
# audit-log
```

### 3. Test Dapr Components

```bash
# Check Dapr components
kubectl get components -n todo-app

# Expected output:
# NAME                  AGE
# kafka-pubsub          5m
# statestore            5m
# kubernetes-secrets    5m
# reminder-cron         5m
# recurring-task-cron   5m
```

### 4. Test Event Flow

```bash
# Publish test event to Kafka via Dapr
kubectl exec -it deployment/todo-backend -c backend -n todo-app -- \
  curl -X POST http://localhost:3500/v1.0/publish/kafka-pubsub/task-events \
  -H "Content-Type: application/json" \
  -d '{"event_type":"test","task_id":1,"user_id":"test-user"}'

# Check notification service received the event
kubectl logs -f deployment/notification-service -n todo-app | grep "test"
```

---

## Common Issues & Solutions

### Issue 1: Pods Not Starting

```bash
# Check pod status
kubectl describe pod <pod-name> -n todo-app

# Common causes:
# - Image pull errors: Check Docker Hub credentials
# - Resource limits: Increase node resources
# - Secrets missing: Verify secrets exist
```

### Issue 2: LoadBalancer IP Not Assigned

```bash
# Check service status
kubectl describe svc todo-frontend -n todo-app

# Oracle Cloud may take 2-3 minutes to assign IP
# If stuck, check:
# - Security lists allow ingress on port 80
# - Subnet has available IPs
```

### Issue 3: Kafka Not Ready

```bash
# Check Kafka status
kubectl get kafka -n kafka

# If not ready after 10 minutes:
kubectl logs -f deployment/strimzi-cluster-operator -n kafka

# Common fix: Increase resources or wait longer
```

### Issue 4: Dapr Sidecar Not Injecting

```bash
# Verify Dapr is installed
dapr status -k

# Check pod annotations
kubectl get pod <pod-name> -n todo-app -o yaml | grep dapr

# Restart deployment if needed
kubectl rollout restart deployment/todo-backend -n todo-app
```

---

## Cleanup

### Remove Application

```bash
# Delete application
kubectl delete namespace todo-app

# Delete Kafka
kubectl delete namespace kafka

# Delete Dapr
dapr uninstall -k

# Delete monitoring
kubectl delete namespace monitoring
```

### Delete OKE Cluster

**Using Console:**
1. Navigate to: Developer Services > Kubernetes Clusters
2. Select cluster
3. Click "Delete"
4. Confirm deletion

**Using CLI:**
```bash
oci ce cluster delete --cluster-id <cluster-ocid>
```

---

## Next Steps

1. **Configure Custom Domain:**
   - Update Ingress with your domain
   - Configure DNS records
   - Enable TLS with cert-manager

2. **Set Up CI/CD:**
   - Configure GitHub Actions secrets
   - Push to main branch to trigger deployment

3. **Enable Monitoring:**
   - Install Prometheus & Grafana
   - Configure alerts
   - Set up log aggregation

4. **Implement Advanced Features:**
   - Add recurring tasks logic
   - Implement reminder notifications
   - Add priorities, tags, search

5. **Security Hardening:**
   - Enable network policies
   - Configure RBAC
   - Implement secrets rotation

---

## Support & Resources

- **Documentation:** See `ORACLE_DEPLOYMENT_GUIDE.md` for detailed guide
- **Oracle Cloud Docs:** https://docs.oracle.com/en-us/iaas/Content/ContEng/home.htm
- **Dapr Docs:** https://docs.dapr.io/
- **Strimzi Kafka:** https://strimzi.io/docs/

---

**Estimated Total Time:** 60-90 minutes
**Cost:** $0 (using Always Free tier)
**Difficulty:** Intermediate

Good luck with your deployment! 🚀
