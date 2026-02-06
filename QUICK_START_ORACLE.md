# 🚀 Quick Start: Deploy to Oracle Cloud (OKE)

**Time to Deploy:** ~60 minutes
**Cost:** FREE (Oracle Always Free tier)

---

## ⚡ Prerequisites (5 min)

```bash
# 1. Sign up for Oracle Cloud
https://www.oracle.com/cloud/free/

# 2. Install tools
choco install kubernetes-helm kubectl

# 3. Install Dapr CLI
powershell -Command "iwr -useb https://raw.githubusercontent.com/dapr/cli/master/install/install.ps1 | iex"

# 4. Set your Docker Hub username
export DOCKER_USERNAME="your-dockerhub-username"
```

---

## 📦 Step 1: Push Images to Docker Hub (10 min)

```bash
cd D:\Hackathone-II-Phase-5

# Login to Docker Hub
docker login

# Tag and push existing images
docker tag todo-backend:v2 $DOCKER_USERNAME/todo-backend:v2
docker tag todo-frontend:v1 $DOCKER_USERNAME/todo-frontend:v1
docker tag todo-agent:v5 $DOCKER_USERNAME/todo-agent:v5

docker push $DOCKER_USERNAME/todo-backend:v2
docker push $DOCKER_USERNAME/todo-frontend:v1
docker push $DOCKER_USERNAME/todo-agent:v5
```

---

## ☁️ Step 2: Create OKE Cluster (15 min)

### Option A: Via Oracle Cloud Console (Easiest)

1. Go to: https://cloud.oracle.com
2. **Navigation Menu** → **Developer Services** → **Kubernetes Clusters (OKE)**
3. Click **Create Cluster** → **Quick Create**
4. Settings:
   - Name: `todo-app-cluster`
   - Kubernetes Version: Latest
   - Node Shape: `VM.Standard.E2.1.Micro` (Always Free)
   - Number of Nodes: `2`
5. Click **Create Cluster**
6. Wait ~10 minutes for cluster creation

### Option B: Via OCI CLI

```bash
# Install OCI CLI
bash -c "$(curl -L https://raw.githubusercontent.com/oracle/oci-cli/master/scripts/install/install.sh)"

# Configure OCI CLI
oci setup config

# Create cluster (adjust compartment-id)
oci ce cluster create \
  --compartment-id <your-compartment-id> \
  --name todo-app-cluster \
  --kubernetes-version v1.28.2 \
  --node-shape VM.Standard.E2.1.Micro
```

---

## 🔧 Step 3: Configure kubectl (5 min)

```bash
# Download kubeconfig from Oracle Cloud Console:
# Cluster Details → Access Cluster → Local Access → Copy command

# Or via CLI:
oci ce cluster create-kubeconfig \
  --cluster-id <cluster-id> \
  --file $HOME/.kube/config \
  --region <region>

# Test connection
kubectl get nodes
```

**Expected output:**
```
NAME                                   STATUS   ROLES   AGE   VERSION
oke-node-pool-1-node-1                 Ready    node    5m    v1.28.2
oke-node-pool-1-node-2                 Ready    node    5m    v1.28.2
```

---

## 🔐 Step 4: Create Secrets (2 min)

```bash
# Create namespace
kubectl create namespace todo-app

# Create secrets (use your actual values)
kubectl create secret generic todo-secrets \
  --from-literal=DATABASE_URL="postgresql://neondb_owner:npg_C3riNGTZKhu1@ep-tiny-rain-abl3qwkm-pooler.eu-west-2.aws.neon.tech/neondb?sslmode=require" \
  --from-literal=BETTER_AUTH_SECRET="admin1234" \
  --from-literal=OPENAI_API_KEY="sk-proj-..." \
  -n todo-app

# Verify
kubectl get secrets -n todo-app
```

---

## 🎯 Step 5: Install Dapr (5 min)

```bash
# Initialize Dapr on Kubernetes
dapr init -k

# Verify installation
dapr status -k

# Wait for all pods to be ready
kubectl wait --for=condition=ready pod -l app=dapr-operator -n dapr-system --timeout=300s
```

**Expected output:**
```
NAME                   NAMESPACE    HEALTHY  STATUS   REPLICAS  VERSION  AGE  CREATED
dapr-operator          dapr-system  True     Running  1         1.12.0   1m   2024-02-06 10:00.00
dapr-sidecar-injector  dapr-system  True     Running  1         1.12.0   1m   2024-02-06 10:00.00
dapr-sentry            dapr-system  True     Running  1         1.12.0   1m   2024-02-06 10:00.00
dapr-placement-server  dapr-system  True     Running  1         1.12.0   1m   2024-02-06 10:00.00
```

---

## 📨 Step 6: Install Kafka (10 min)

```bash
# Create Kafka namespace
kubectl create namespace kafka

# Install Strimzi operator
kubectl create -f 'https://strimzi.io/install/latest?namespace=kafka' -n kafka

# Wait for operator
kubectl wait --for=condition=ready pod -l name=strimzi-cluster-operator -n kafka --timeout=300s

# Deploy Kafka cluster
kubectl apply -f k8s/kafka/kafka-cluster.yaml

# Wait for Kafka (this takes ~5 minutes)
kubectl wait kafka/todo-kafka --for=condition=Ready --timeout=600s -n kafka

# Create topics
kubectl apply -f k8s/kafka/kafka-topics.yaml

# Verify
kubectl get kafka -n kafka
kubectl get kafkatopics -n kafka
```

---

## 🚀 Step 7: Deploy Application (5 min)

```bash
# Update image names in deployments
# Edit k8s/deployments/*.yaml and replace "your-dockerhub-username" with your actual username

# Deploy Dapr components
kubectl apply -f k8s/dapr/

# Deploy backend
kubectl apply -f k8s/deployments/backend-dapr.yaml

# Wait for backend
kubectl wait --for=condition=available deployment/todo-backend -n todo-app --timeout=300s

# Deploy frontend
kubectl apply -f k8s/deployments/frontend-dapr.yaml

# Check status
kubectl get pods -n todo-app
```

---

## 🌐 Step 8: Access Application (2 min)

```bash
# Get frontend external IP
kubectl get svc todo-frontend -n todo-app

# Wait for EXTERNAL-IP (may take 2-3 minutes)
# Once you see an IP address:
export FRONTEND_IP=$(kubectl get svc todo-frontend -n todo-app -o jsonpath='{.status.loadBalancer.ingress[0].ip}')

echo "🎉 Frontend URL: http://$FRONTEND_IP:3002"
echo "📡 Backend URL: http://$FRONTEND_IP:8000"
```

---

## ✅ Verification Checklist

```bash
# 1. Check all pods are running
kubectl get pods -n todo-app
kubectl get pods -n kafka
kubectl get pods -n dapr-system

# 2. Check services
kubectl get svc -n todo-app

# 3. Test backend health
kubectl run curl-test --rm -it --restart=Never --image=curlimages/curl:latest -- \
  curl http://todo-backend.todo-app.svc.cluster.local:8000/api/health

# 4. Check Dapr components
kubectl get components -n todo-app

# 5. Check Kafka topics
kubectl get kafkatopics -n kafka
```

---

## 🐛 Quick Troubleshooting

### Pods not starting?
```bash
kubectl describe pod <pod-name> -n todo-app
kubectl logs <pod-name> -n todo-app
```

### Can't access frontend?
```bash
# Check service
kubectl get svc todo-frontend -n todo-app

# Check if LoadBalancer is provisioning
kubectl describe svc todo-frontend -n todo-app
```

### Dapr issues?
```bash
# Check Dapr sidecar logs
kubectl logs <pod-name> -c daprd -n todo-app

# Restart Dapr
kubectl rollout restart deployment/todo-backend -n todo-app
```

---

## 🎯 What You've Deployed

```
┌────────────────────────────────────────────┐
│         Oracle Cloud (OKE)                 │
│                                            │
│  ┌──────────────────────────────────────┐ │
│  │  Frontend (Next.js) + Dapr           │ │
│  │  Port: 3002 (LoadBalancer)           │ │
│  └──────────────┬───────────────────────┘ │
│                 │                          │
│  ┌──────────────▼───────────────────────┐ │
│  │  Backend (FastAPI) + Dapr            │ │
│  │  Port: 8000 (ClusterIP)              │ │
│  └──────────────┬───────────────────────┘ │
│                 │                          │
│  ┌──────────────▼───────────────────────┐ │
│  │  Kafka Cluster (Strimzi)             │ │
│  │  Topics: task-events, reminders      │ │
│  └──────────────┬───────────────────────┘ │
│                 │                          │
│  ┌──────────────▼───────────────────────┐ │
│  │  Dapr Control Plane                  │ │
│  │  - Pub/Sub, State, Secrets           │ │
│  └──────────────────────────────────────┘ │
└────────────────────────────────────────────┘
                 │
      ┌──────────▼──────────┐
      │  Neon PostgreSQL    │
      │  (External Cloud)   │
      └─────────────────────┘
```

---

## 📊 Resource Usage (Oracle Free Tier)

- **Nodes:** 2x VM.Standard.E2.1.Micro (2 OCPUs, 2GB RAM total)
- **Backend:** 2 replicas (256Mi RAM, 250m CPU each)
- **Frontend:** 2 replicas (256Mi RAM, 250m CPU each)
- **Kafka:** 1 broker (512Mi RAM, 500m CPU)
- **Dapr:** ~6 sidecars (~50Mi RAM, 50m CPU each)

**Total: ~1.8GB RAM, ~1.5 CPU - well within free tier limits!**

---

## 🔄 Next Steps

1. **Add CI/CD:** Set up GitHub Actions for automated deployments
2. **Add Monitoring:** Install Prometheus + Grafana
3. **Add More Services:** Deploy notification and recurring-task services
4. **Scale Up:** Increase replicas as needed
5. **Add Domain:** Point your domain to the LoadBalancer IP

---

## 📚 Additional Resources

- **Full Guide:** `ORACLE_DEPLOYMENT_GUIDE.md`
- **K8s Manifests:** `k8s/` directory
- **Scripts:** `scripts/` directory
- **Oracle Docs:** https://docs.oracle.com/en-us/iaas/Content/ContEng/home.htm
- **Dapr Docs:** https://docs.dapr.io/
- **Strimzi Docs:** https://strimzi.io/

---

## 🆘 Need Help?

1. Check logs: `kubectl logs <pod-name> -n todo-app`
2. Check events: `kubectl get events -n todo-app --sort-by='.lastTimestamp'`
3. Describe resource: `kubectl describe pod <pod-name> -n todo-app`

---

**🎉 Congratulations! Your Todo App is now running on Oracle Cloud with Kubernetes, Dapr, and Kafka!**

**Total Time:** ~60 minutes
**Status:** Production-ready, scalable, event-driven architecture
**Cost:** $0 (Always Free tier)
