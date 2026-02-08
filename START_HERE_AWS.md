# 🚀 START HERE - AWS EKS Deployment

**Welcome!** This guide will help you deploy your Todo application to AWS EKS in about 90 minutes.

---

## 📁 What Files Do I Need?

Your project now has complete AWS deployment resources:

```
D:\Hackathone-II-Phase-5\
├── 📖 START_HERE_AWS.md                 ← YOU ARE HERE!
├── 📖 QUICK_START_AWS_EKS.md            ← Quick deployment guide
├── 📖 AWS_EKS_DEPLOYMENT_GUIDE.md       ← Detailed step-by-step guide
├── 📖 AWS_DEPLOYMENT_CHECKLIST.md       ← Printable checklist
├── 🔧 deploy-to-aws.ps1                 ← Automated deployment script
├── ⚙️  eks-cluster-config.yaml           ← EKS cluster configuration
└── k8s/                                 ← Kubernetes manifests
    ├── deployments/
    │   ├── backend.yaml                 ← Backend deployment
    │   ├── frontend.yaml                ← Frontend deployment
    │   └── microservices.yaml           ← All microservices
    ├── dapr/
    │   ├── pubsub.yaml                  ← Dapr Kafka pub/sub
    │   └── statestore.yaml              ← Dapr state store
    └── kafka/
        ├── kafka-cluster.yaml           ← Kafka cluster
        └── kafka-topics.yaml            ← Kafka topics
```

---

## 🎯 Which Guide Should I Follow?

### Choose Your Path:

**Option 1: Automated (Recommended) 🤖**
- Use: `deploy-to-aws.ps1` script
- Time: ~60 minutes
- Difficulty: Easy
- Best for: First-time users

**Option 2: Quick Start 🏃**
- Read: `QUICK_START_AWS_EKS.md`
- Time: ~90 minutes
- Difficulty: Medium
- Best for: Users who want to understand what's happening

**Option 3: Detailed Manual 📚**
- Read: `AWS_EKS_DEPLOYMENT_GUIDE.md`
- Time: ~120 minutes
- Difficulty: Medium
- Best for: Users who want complete control and understanding

**Option 4: Checklist Only ✅**
- Print: `AWS_DEPLOYMENT_CHECKLIST.md`
- Time: Varies
- Difficulty: Advanced
- Best for: Experienced users who know AWS/Kubernetes

---

## 🚀 Quick Start (5 Steps)

### For First-Time Users:

**Step 1: Prerequisites (5 minutes)**

Check you have:
- ✅ Windows PC with PowerShell
- ✅ Docker Desktop installed
- ✅ Internet connection
- ✅ Credit card (for AWS verification)
- ✅ 90 minutes of time

**Step 2: Create AWS Account (15 minutes)**

1. Go to https://aws.amazon.com
2. Click "Create an AWS Account"
3. Use email: yumnanasir719@gmail.com
4. Choose account name (try: yumna-todo-2026)
5. Add payment method
6. Verify phone number
7. Choose "Basic Support - Free"

**Step 3: Install Tools (15 minutes)**

Open PowerShell as Administrator:

```powershell
# AWS CLI
Invoke-WebRequest -Uri "https://awscli.amazonaws.com/AWSCLIV2.msi" -OutFile "$env:TEMP\AWSCLIV2.msi"
Start-Process msiexec.exe -ArgumentList "/i $env:TEMP\AWSCLIV2.msi /quiet" -Wait

# kubectl
Invoke-WebRequest -Uri "https://dl.k8s.io/release/v1.28.0/bin/windows/amd64/kubectl.exe" -OutFile "C:\Windows\System32\kubectl.exe"

# eksctl
Invoke-WebRequest -Uri "https://github.com/weaveworks/eksctl/releases/latest/download/eksctl_Windows_amd64.zip" -OutFile "$env:TEMP\eksctl.zip"
Expand-Archive -Path "$env:TEMP\eksctl.zip" -DestinationPath "C:\Windows\System32" -Force

# Helm
Invoke-WebRequest -Uri "https://get.helm.sh/helm-v3.13.0-windows-amd64.zip" -OutFile "$env:TEMP\helm.zip"
Expand-Archive -Path "$env:TEMP\helm.zip" -DestinationPath "$env:TEMP\helm" -Force
Move-Item -Path "$env:TEMP\helm\windows-amd64\helm.exe" -Destination "C:\Windows\System32\helm.exe" -Force

# Dapr
powershell -Command "iwr -useb https://raw.githubusercontent.com/dapr/cli/master/install/install.ps1 | iex"

# Verify
aws --version
kubectl version --client
eksctl version
helm version
dapr --version
```

**Step 4: Configure AWS (5 minutes)**

```powershell
# Get AWS credentials first:
# 1. Login to AWS Console: https://console.aws.amazon.com
# 2. Click your name → Security Credentials
# 3. Create Access Key → Download CSV

# Then configure:
aws configure
# Enter Access Key ID (from CSV)
# Enter Secret Access Key (from CSV)
# Region: us-east-1
# Format: json

# Test
aws sts get-caller-identity
```

**Step 5: Deploy! (60 minutes)**

```powershell
cd D:\Hackathone-II-Phase-5

# Make sure Docker Desktop is running!
# Check system tray for Docker icon

# Run automated deployment
.\deploy-to-aws.ps1

# Follow the prompts!
# Script will:
# - Create ECR repositories
# - Push Docker images (~10 min)
# - Create EKS cluster (~20 min)
# - Install Dapr & Kafka (~10 min)
# - Deploy application (~10 min)
```

---

## 📋 What Happens During Deployment?

### Timeline:

```
Minutes 0-5:   ✅ Prerequisites check
Minutes 5-15:  🐳 Build and push Docker images
Minutes 15-40: ☁️  Create EKS cluster (AWS builds in background)
Minutes 40-50: 🔧 Install Dapr and Kafka
Minutes 50-60: 🚀 Deploy application
Minutes 60-65: ✅ Verify deployment
Minutes 65-70: 🎉 Access your app!
```

### What Gets Created:

**AWS Resources:**
- EKS Cluster (2 t3.medium nodes)
- ECR Repositories (5 Docker registries)
- Load Balancer (for frontend)
- VPC, Subnets, Security Groups
- IAM Roles and Policies

**Kubernetes Resources:**
- 4 Namespaces (todo-app, kafka, monitoring, dapr-system)
- 5 Deployments (backend, frontend, ai-agent, notification, recurring-tasks)
- 5 Services
- Dapr sidecars (automatic)
- Kafka cluster (2 brokers, 2 zookeepers)
- 5 Kafka topics

---

## 💰 Cost Information

### What Will This Cost?

**Development Usage (8 hours/day):**
- ~$2-3 per day
- ~$50-70 per month

**Full Production (24/7):**
- ~$5 per day
- ~$150 per month

**Breakdown:**
- EKS Control Plane: $0.10/hour (~$73/month) - FIXED
- 2x t3.medium nodes: ~$60/month
- Storage: ~$4/month
- Load Balancer: ~$16/month

### How to Save Money:

```powershell
# Option 1: Use 1 node instead of 2 (saves ~$30/month)
eksctl scale nodegroup --cluster=todo-app-cluster --name=todo-app-nodes --nodes=1

# Option 2: Delete cluster when not using (saves 80%+)
eksctl delete cluster --name todo-app-cluster --region us-east-1
# Recreate when needed: .\deploy-to-aws.ps1

# Option 3: Use smaller instance type (not recommended for production)
# Edit eks-cluster-config.yaml: change t3.medium to t3.small
```

### Set Up Cost Alerts:

1. Go to AWS Console → Billing → Preferences
2. Enable "Receive Billing Alerts"
3. Set alerts at:
   - $10 (warning)
   - $50 (review usage)
   - $100 (investigate)

---

## ✅ How Do I Know It's Working?

### Success Indicators:

**1. Cluster is Ready:**
```powershell
kubectl get nodes
# Should show: 2 nodes in "Ready" status
```

**2. Pods are Running:**
```powershell
kubectl get pods -n todo-app
# Should show: All pods "Running" with 2/2 or 1/1 ready
```

**3. Frontend is Accessible:**
```powershell
kubectl get svc frontend -n todo-app
# Should show: EXTERNAL-IP with a URL (not <pending>)

# Open in browser:
start http://<EXTERNAL-IP>
```

**4. Application Works:**
- Can see login page ✅
- Can sign up new account ✅
- Can login ✅
- Can create task ✅
- Task appears in list ✅

**5. Backend is Responding:**
```powershell
kubectl logs -n todo-app -l app=backend --tail=20
# Should show: API requests being processed
```

---

## 🐛 Common Problems & Solutions

### Problem 1: "Docker is not running"

**Solution:**
```powershell
# Check Docker Desktop is running (look in system tray)
# If not, start Docker Desktop
# Wait for Docker icon to show "running"
# Then retry: .\deploy-to-aws.ps1 --SkipClusterCreation
```

### Problem 2: "AWS credentials not configured"

**Solution:**
```powershell
# Get credentials from AWS Console:
# 1. Login: https://console.aws.amazon.com
# 2. Click name → Security Credentials
# 3. Create Access Key
# 4. Download CSV

# Configure:
aws configure
# Enter credentials from CSV
```

### Problem 3: "Cluster creation failed"

**Solution:**
```powershell
# Delete failed cluster
eksctl delete cluster --name todo-app-cluster --region us-east-1

# Wait 5 minutes, then retry
eksctl create cluster -f eks-cluster-config.yaml
```

### Problem 4: "Pods stuck in Pending"

**Solution:**
```powershell
# Check what's wrong
kubectl describe pod <pod-name> -n todo-app

# Common fixes:
# - Image pull error: Check ECR login
# - Insufficient memory: Scale down replicas
# - Node not ready: Check nodes: kubectl get nodes
```

### Problem 5: "LoadBalancer pending forever"

**Solution:**
```powershell
# Usually takes 2-3 minutes
# If longer than 5 minutes:

# Check service status
kubectl describe svc frontend -n todo-app

# Check AWS Console
start https://console.aws.amazon.com/ec2/v2/home?region=us-east-1#LoadBalancers:

# If still stuck, delete and recreate
kubectl delete svc frontend -n todo-app
kubectl apply -f k8s/deployments/frontend.yaml
```

---

## 📞 Where to Get Help?

### Documentation:
1. **Quick Start:** `QUICK_START_AWS_EKS.md` - Fast deployment guide
2. **Detailed Guide:** `AWS_EKS_DEPLOYMENT_GUIDE.md` - Complete instructions
3. **Checklist:** `AWS_DEPLOYMENT_CHECKLIST.md` - Step-by-step checklist

### Online Resources:
- AWS EKS Docs: https://docs.aws.amazon.com/eks/
- Kubernetes Docs: https://kubernetes.io/docs/
- Dapr Docs: https://docs.dapr.io/
- Strimzi Kafka: https://strimzi.io/docs/

### Commands to Debug:
```powershell
# Check everything
kubectl get all -n todo-app

# Check logs
kubectl logs -n todo-app -l app=backend --tail=50
kubectl logs -n todo-app -l app=frontend --tail=50

# Check events
kubectl get events -n todo-app --sort-by='.lastTimestamp'

# Describe resource
kubectl describe pod <pod-name> -n todo-app
kubectl describe svc <service-name> -n todo-app

# Restart deployment
kubectl rollout restart deployment <name> -n todo-app
```

---

## 🎉 What to Do After Deployment

### Immediate Next Steps:

1. **Test Everything:**
   - Sign up with test account
   - Create multiple tasks
   - Update tasks
   - Delete tasks
   - Test AI agent

2. **Monitor Costs:**
   - Check billing dashboard daily
   - Review free tier usage
   - Confirm alerts are working

3. **Setup Monitoring:**
   - Install Prometheus/Grafana (optional)
   - Configure CloudWatch logs
   - Setup uptime monitoring

### Future Enhancements:

1. **Custom Domain:**
   - Buy domain (e.g., mytodo.com)
   - Configure Route53
   - Setup SSL certificate

2. **CI/CD Pipeline:**
   - GitHub Actions
   - Automated deployments
   - Automated testing

3. **Auto-scaling:**
   - Horizontal Pod Autoscaler
   - Cluster Autoscaler
   - Cost optimization

4. **Backup & Recovery:**
   - Database backups
   - Kubernetes snapshots
   - Disaster recovery plan

---

## 🔄 Daily Operations

### Start Your Day:
```powershell
# Check cluster health
kubectl get nodes
kubectl get pods -n todo-app

# Get frontend URL
kubectl get svc frontend -n todo-app -o jsonpath='{.status.loadBalancer.ingress[0].hostname}'

# Check logs for errors
kubectl logs -n todo-app -l app=backend --tail=50 --since=1h
```

### End Your Day (Optional - Save Costs):
```powershell
# Scale down to save money (not recommended if users are active)
kubectl scale deployment --replicas=0 -n todo-app --all

# Or delete cluster entirely (for development only)
eksctl delete cluster --name todo-app-cluster --region us-east-1
```

### Weekly Maintenance:
```powershell
# Update deployments
kubectl rollout restart deployment -n todo-app

# Check resource usage
kubectl top nodes
kubectl top pods -n todo-app

# Review logs for issues
kubectl logs -n todo-app -l app=backend --tail=100 --since=7d | grep -i error
```

---

## 📊 Monitoring Dashboard

### Key Metrics to Watch:

**Application Health:**
- Pods running: `kubectl get pods -n todo-app`
- Service endpoints: `kubectl get svc -n todo-app`
- Frontend URL accessible: Test in browser

**Resource Usage:**
- CPU: `kubectl top nodes`
- Memory: `kubectl top pods -n todo-app`
- Disk: Check AWS Console → EC2 → Volumes

**Costs:**
- Daily: AWS Console → Billing → Bills
- Monthly: AWS Console → Billing → Cost Explorer
- Alerts: AWS Console → Billing → Preferences

**Errors:**
- Application logs: `kubectl logs -n todo-app -l app=backend`
- Kubernetes events: `kubectl get events -n todo-app`
- AWS CloudWatch: AWS Console → CloudWatch → Logs

---

## 🎯 Your Deployment Journey

```
┌─────────────────────────────────────────────────────────────┐
│                                                             │
│  Step 1: Prerequisites ✓                                    │
│  ├── Docker Desktop installed                               │
│  ├── AWS account created                                    │
│  └── Tools installed (aws, kubectl, eksctl, helm, dapr)     │
│                                                             │
│  Step 2: Configuration ⏳                                    │
│  ├── AWS credentials configured                             │
│  ├── Docker images built                                    │
│  └── ECR repositories created                               │
│                                                             │
│  Step 3: Infrastructure ⏳                                   │
│  ├── EKS cluster created                                    │
│  ├── Namespaces setup                                       │
│  ├── Dapr installed                                         │
│  └── Kafka deployed                                         │
│                                                             │
│  Step 4: Application ⏳                                      │
│  ├── Secrets created                                        │
│  ├── Backend deployed                                       │
│  ├── Frontend deployed                                      │
│  └── Microservices deployed                                 │
│                                                             │
│  Step 5: Verification ⏳                                     │
│  ├── All pods running                                       │
│  ├── LoadBalancer accessible                                │
│  ├── Application works                                      │
│  └── Costs monitored                                        │
│                                                             │
│  Status: READY TO START! 🚀                                 │
│                                                             │
└─────────────────────────────────────────────────────────────┘
```

---

## 🏁 Ready to Deploy?

### Choose Your Method:

**Method 1: Automated Script (Easiest)**
```powershell
cd D:\Hackathone-II-Phase-5
.\deploy-to-aws.ps1
```

**Method 2: Follow Quick Start Guide**
```powershell
# Open guide
notepad QUICK_START_AWS_EKS.md

# Or view in browser
start QUICK_START_AWS_EKS.md
```

**Method 3: Use Detailed Guide**
```powershell
# Open comprehensive guide
notepad AWS_EKS_DEPLOYMENT_GUIDE.md
```

**Method 4: Print Checklist**
```powershell
# Print and follow step-by-step
notepad AWS_DEPLOYMENT_CHECKLIST.md
```

---

## 📝 Final Checklist Before Starting

- [ ] Docker Desktop is running
- [ ] Have at least 2 hours available
- [ ] AWS account is ready (or will create one)
- [ ] Have credit card for AWS
- [ ] Read this document completely
- [ ] Understand the costs (~$150/month)
- [ ] Ready to follow instructions carefully

---

**Everything ready? Let's deploy to AWS! 🚀**

```powershell
cd D:\Hackathone-II-Phase-5
.\deploy-to-aws.ps1
```

**Good luck! You've got this! 💪**

---

**Last Updated:** February 7, 2026
**Version:** 1.0
**Author:** Claude (helping Yumna)
**Status:** Ready to Deploy
