# Quick Start - Deploy to AWS EKS in 60 Minutes

**For:** Yumna - Hackathon Todo App Phase V
**Goal:** Deploy complete application to AWS EKS
**Time:** 60-90 minutes
**Cost:** ~$0.10/hour

---

## 🎯 Before You Start

### What You Have (Already Working Locally)
- ✅ Backend container (todo-backend:v2)
- ✅ Frontend container (todo-frontend:v1)
- ✅ AI Agent container (todo-agent:v5)
- ✅ Neon PostgreSQL database (cloud)
- ✅ Docker network configured

### What You Need
- AWS Account (create one: https://aws.amazon.com)
- Credit card for AWS verification (won't charge on free tier)
- 60-90 minutes of time

---

## 🚀 Super Quick Start (5 Commands!)

### Option 1: Automated Deployment (Recommended)

```powershell
# 1. Open PowerShell as Administrator
cd D:\Hackathone-II-Phase-5

# 2. Install AWS CLI, kubectl, eksctl, helm (see step-by-step below if needed)

# 3. Configure AWS credentials
aws configure
# Enter Access Key ID, Secret Key, region (us-east-1), format (json)

# 4. Run automated deployment script
.\deploy-to-aws.ps1

# 5. Follow the prompts!
```

**That's it!** The script will:
- Check prerequisites
- Create ECR repositories
- Build and push Docker images
- Create EKS cluster
- Install Dapr and Kafka
- Create secrets
- Guide you through final deployment steps

---

## 📋 Step-by-Step Manual Process

### Step 1: Create AWS Account (15 min)

1. Go to https://aws.amazon.com
2. Click "Create an AWS Account"
3. Enter email: `yumnanasir719@gmail.com`
4. Choose account name: `yumna-todo-2026`
5. Enter password and save it!
6. Choose "Personal" account
7. Enter credit card (won't be charged)
8. Verify phone number
9. Choose "Basic Support - Free"
10. Login to AWS Console: https://console.aws.amazon.com

**Enable Free Tier Alerts:**
- Go to Billing → Preferences
- Enable "Receive Free Tier Usage Alerts"
- Enter your email

### Step 2: Install Tools (15 min)

Open PowerShell as Administrator and run:

```powershell
# Install AWS CLI
Invoke-WebRequest -Uri "https://awscli.amazonaws.com/AWSCLIV2.msi" -OutFile "$env:TEMP\AWSCLIV2.msi"
Start-Process msiexec.exe -ArgumentList "/i $env:TEMP\AWSCLIV2.msi /quiet" -Wait

# Install kubectl
Invoke-WebRequest -Uri "https://dl.k8s.io/release/v1.28.0/bin/windows/amd64/kubectl.exe" -OutFile "C:\Windows\System32\kubectl.exe"

# Install eksctl
Invoke-WebRequest -Uri "https://github.com/weaveworks/eksctl/releases/latest/download/eksctl_Windows_amd64.zip" -OutFile "$env:TEMP\eksctl.zip"
Expand-Archive -Path "$env:TEMP\eksctl.zip" -DestinationPath "C:\Windows\System32" -Force

# Install Helm
Invoke-WebRequest -Uri "https://get.helm.sh/helm-v3.13.0-windows-amd64.zip" -OutFile "$env:TEMP\helm.zip"
Expand-Archive -Path "$env:TEMP\helm.zip" -DestinationPath "$env:TEMP\helm" -Force
Move-Item -Path "$env:TEMP\helm\windows-amd64\helm.exe" -Destination "C:\Windows\System32\helm.exe" -Force

# Install Dapr CLI
powershell -Command "iwr -useb https://raw.githubusercontent.com/dapr/cli/master/install/install.ps1 | iex"

# Verify installations
aws --version
kubectl version --client
eksctl version
helm version
dapr --version
```

### Step 3: Get AWS Credentials (5 min)

```powershell
# 1. Go to AWS Console
start https://console.aws.amazon.com

# 2. Click your name (top right) → Security Credentials

# 3. Scroll to "Access Keys" → Click "Create Access Key"

# 4. Choose "CLI" → Click Next → Create

# 5. Download CSV file and save it!

# 6. Configure AWS CLI
aws configure
# AWS Access Key ID: <from CSV>
# AWS Secret Access Key: <from CSV>
# Default region name: us-east-1
# Default output format: json

# 7. Test connection
aws sts get-caller-identity
```

### Step 4: Run Deployment Script (30 min)

```powershell
cd D:\Hackathone-II-Phase-5

# Start Docker Desktop first!
# Make sure Docker is running (check system tray)

# Run deployment script
.\deploy-to-aws.ps1

# The script will:
# - Create ECR repositories
# - Build and push Docker images (~10 min)
# - Create EKS cluster (~20 min)
# - Install Dapr and Kafka (~5 min)
# - Create secrets
# - Guide you through deployment
```

**Script will prompt you for:**
- DATABASE_URL (press Enter to use your Neon DB)
- OPENAI_API_KEY (press Enter to use existing)
- BETTER_AUTH_SECRET (press Enter to use existing)

### Step 5: Deploy Kafka and Application (10 min)

After the script completes, run these commands:

```powershell
# 1. Deploy Kafka cluster
kubectl apply -f k8s/kafka/kafka-cluster.yaml -n kafka

# Wait for Kafka to be ready (~5 min)
kubectl wait kafka/todo-kafka-cluster --for=condition=Ready --timeout=600s -n kafka

# 2. Create Kafka topics
kubectl apply -f k8s/kafka/kafka-topics.yaml -n kafka

# 3. Deploy Dapr components
kubectl apply -f k8s/dapr/pubsub.yaml
kubectl apply -f k8s/dapr/statestore.yaml

# 4. Deploy application
kubectl apply -f k8s/deployments/backend.yaml
kubectl apply -f k8s/deployments/frontend.yaml
kubectl apply -f k8s/deployments/microservices.yaml

# 5. Wait for pods to be ready
kubectl get pods -n todo-app -w
# Press Ctrl+C when all pods show "Running"
```

### Step 6: Get Your Application URL (2 min)

```powershell
# Get frontend URL (may take 2-3 minutes to provision LoadBalancer)
kubectl get svc frontend -n todo-app -w

# When EXTERNAL-IP shows a URL (not <pending>), copy it!
# Example: a1234567890.us-east-1.elb.amazonaws.com

# Open in browser
start http://<EXTERNAL-IP>
```

---

## ✅ Verification Checklist

### Check Everything is Working

```powershell
# 1. Check all pods are running
kubectl get pods -n todo-app

# Should show:
# backend-xxx                  2/2     Running
# frontend-xxx                 2/2     Running
# ai-agent-xxx                 2/2     Running
# notification-service-xxx     2/2     Running
# recurring-tasks-service-xxx  2/2     Running

# 2. Check services
kubectl get svc -n todo-app

# 3. Check backend logs
kubectl logs -n todo-app -l app=backend --tail=20

# 4. Check frontend logs
kubectl logs -n todo-app -l app=frontend --tail=20

# 5. Test backend health
kubectl port-forward -n todo-app svc/backend 8000:8000
# In another terminal:
curl http://localhost:8000/health

# 6. Test frontend
# Open the LoadBalancer URL in browser
# Try signup, login, create task
```

---

## 🎮 Common Commands

### View Resources
```powershell
# All resources
kubectl get all -n todo-app

# Pods only
kubectl get pods -n todo-app

# Services
kubectl get svc -n todo-app

# Deployments
kubectl get deployments -n todo-app
```

### View Logs
```powershell
# Backend logs
kubectl logs -n todo-app -l app=backend --tail=50 -f

# Frontend logs
kubectl logs -n todo-app -l app=frontend --tail=50 -f

# AI Agent logs
kubectl logs -n todo-app -l app=ai-agent --tail=50 -f
```

### Restart Deployments
```powershell
# Restart backend
kubectl rollout restart deployment backend -n todo-app

# Restart all
kubectl rollout restart deployment -n todo-app
```

### Scale Deployments
```powershell
# Scale backend to 3 replicas
kubectl scale deployment backend --replicas=3 -n todo-app

# Scale down to save costs
kubectl scale deployment backend --replicas=1 -n todo-app
kubectl scale deployment frontend --replicas=1 -n todo-app
```

---

## 💰 Cost Information

### What AWS Charges For

**EKS Control Plane:**
- $0.10 per hour
- ~$73 per month
- **Cannot be reduced** (fixed cost)

**EC2 Nodes (t3.medium x2):**
- $0.0416 per hour each
- ~$30 per node per month
- ~$60 per month for 2 nodes
- **Can reduce to 1 node for dev** (~$30/month)

**EBS Storage (20GB per node):**
- $0.10 per GB per month
- ~$4 per month total

**Load Balancer:**
- ~$16 per month

**Total Monthly Cost:**
- 2 nodes (production): ~$153/month
- 1 node (development): ~$123/month

### How to Reduce Costs

```powershell
# Option 1: Scale to 1 node (saves ~$30/month)
eksctl scale nodegroup --cluster=todo-app-cluster --name=todo-app-nodes --nodes=1

# Option 2: Stop cluster when not using (saves 80%+)
# Delete cluster
eksctl delete cluster --name todo-app-cluster --region us-east-1

# Recreate when needed
eksctl create cluster -f eks-cluster-config.yaml
```

### Free Tier (First 12 Months)
- ❌ EKS Control Plane: Not free
- ✅ 750 hours/month of t2.micro/t3.micro EC2 (but we use t3.medium)
- ✅ 30 GB EBS storage (we use 40GB)
- ✅ 1 GB ECR storage

**Bottom line:** ~$120-150/month for full production setup
**Development usage (8 hours/day):** ~$50-70/month

---

## 🐛 Troubleshooting

### Problem: Docker images won't push

```powershell
# Solution: Make sure Docker Desktop is running!
# Check system tray for Docker icon

# Restart Docker Desktop if needed
# Then retry: .\deploy-to-aws.ps1 --SkipClusterCreation
```

### Problem: Pods stuck in "Pending"

```powershell
# Check what's wrong
kubectl describe pod <pod-name> -n todo-app

# Common causes:
# 1. Image pull error - check ECR login
# 2. Insufficient resources - scale down other pods
# 3. Node not ready - check nodes: kubectl get nodes
```

### Problem: LoadBalancer stuck in "pending"

```powershell
# Check service status
kubectl describe svc frontend -n todo-app

# Usually takes 2-3 minutes, if longer:
# Check AWS Console → EC2 → Load Balancers
```

### Problem: Can't connect to backend

```powershell
# Check if backend pods are running
kubectl get pods -n todo-app -l app=backend

# Check logs for errors
kubectl logs -n todo-app -l app=backend --tail=100

# Test database connection
kubectl exec -it -n todo-app <backend-pod-name> -- /bin/sh
# Inside pod:
curl http://localhost:8000/health
```

### Problem: Kafka not working

```powershell
# Check Kafka status
kubectl get kafka -n kafka
kubectl get pods -n kafka

# If Kafka pods not running, restart:
kubectl delete kafka todo-kafka-cluster -n kafka
kubectl apply -f k8s/kafka/kafka-cluster.yaml -n kafka
```

---

## 🧹 Cleanup (Delete Everything)

### When You're Done

```powershell
# Delete application
kubectl delete namespace todo-app

# Delete Kafka
kubectl delete namespace kafka

# Delete monitoring (if installed)
kubectl delete namespace monitoring

# Delete EKS cluster (SAVES ALL COSTS!)
eksctl delete cluster --name todo-app-cluster --region us-east-1

# Delete ECR images (saves storage costs)
aws ecr delete-repository --repository-name todo-backend --force --region us-east-1
aws ecr delete-repository --repository-name todo-frontend --force --region us-east-1
aws ecr delete-repository --repository-name todo-agent --force --region us-east-1
aws ecr delete-repository --repository-name notification-service --force --region us-east-1
aws ecr delete-repository --repository-name recurring-tasks-service --force --region us-east-1
```

---

## 📚 What Each File Does

```
D:\Hackathone-II-Phase-5\
├── AWS_EKS_DEPLOYMENT_GUIDE.md     ← Full detailed guide
├── QUICK_START_AWS_EKS.md          ← This file (quick start)
├── deploy-to-aws.ps1                ← Automated deployment script
├── eks-cluster-config.yaml          ← Cluster configuration
└── k8s/                             ← Kubernetes manifests
    ├── deployments/                 ← App deployments
    │   ├── backend.yaml
    │   ├── frontend.yaml
    │   └── microservices.yaml
    ├── dapr/                        ← Dapr components
    │   ├── pubsub.yaml
    │   └── statestore.yaml
    └── kafka/                       ← Kafka configuration
        ├── kafka-cluster.yaml
        └── kafka-topics.yaml
```

---

## 🎯 Success Criteria

You'll know everything is working when:

1. ✅ All pods show "Running" status
2. ✅ Frontend LoadBalancer has external IP
3. ✅ Can open frontend in browser
4. ✅ Can sign up and create tasks
5. ✅ Backend logs show API calls
6. ✅ Kafka topics show messages

---

## 📞 Quick Reference

### Important URLs
- AWS Console: https://console.aws.amazon.com
- EKS Clusters: https://console.aws.amazon.com/eks/home?region=us-east-1#/clusters
- ECR Registries: https://console.aws.amazon.com/ecr/repositories?region=us-east-1

### Project Paths
```
Project: D:\Hackathone-II-Phase-5
Logs: kubectl logs -n todo-app -l app=<service-name>
Frontend URL: kubectl get svc frontend -n todo-app
```

### Emergency Commands
```powershell
# Restart everything
kubectl rollout restart deployment -n todo-app

# Delete and recreate pod
kubectl delete pod <pod-name> -n todo-app

# Check cluster health
kubectl get nodes
kubectl get pods -A
```

---

## 🎉 What to Do After Deployment

### Next Steps

1. **Test Everything**
   - Sign up with new account
   - Create, update, delete tasks
   - Test AI agent
   - Check notifications

2. **Monitor Resources**
   - Install Prometheus/Grafana (see full guide)
   - Check AWS billing dashboard
   - Set up CloudWatch alarms

3. **Setup CI/CD**
   - GitHub Actions for auto-deployment
   - Automated testing
   - Rolling updates

4. **Add Custom Domain**
   - Buy domain (e.g., mytodo.com)
   - Configure Route53
   - Setup SSL certificates

5. **Optimize Costs**
   - Use Spot Instances
   - Enable cluster autoscaling
   - Schedule cluster shutdown for non-work hours

---

## 💡 Pro Tips

1. **Always check costs:** https://console.aws.amazon.com/billing/
2. **Set billing alerts:** Get notified at $10, $50, $100
3. **Use development mode:** Scale to 1 node when testing
4. **Stop cluster overnight:** Save ~50% of costs
5. **Monitor free tier:** https://console.aws.amazon.com/billing/home#/freetier

---

**Ready to deploy? Run this:**

```powershell
cd D:\Hackathone-II-Phase-5
.\deploy-to-aws.ps1
```

**Good luck! 🚀**

---

**Questions? Check:**
- Full guide: `AWS_EKS_DEPLOYMENT_GUIDE.md`
- Session summary: `SESSION_SUMMARY.md`
- AWS docs: https://docs.aws.amazon.com/eks/

**Time to deploy: 60-90 minutes**
**Cost: ~$0.10/hour (~$120-150/month for production)**
**Free tier: Minimal savings on EKS**

Let's deploy to the cloud! 🌟
