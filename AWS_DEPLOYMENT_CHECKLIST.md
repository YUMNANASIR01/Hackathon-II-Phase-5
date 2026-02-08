# AWS EKS Deployment Checklist

**Project:** Todo Application Phase V
**Target:** Amazon EKS
**Date:** February 7, 2026

---

## ✅ Pre-Deployment Checklist

### Before You Start

- [ ] Docker Desktop is installed and running
- [ ] Have AWS account (or ready to create one)
- [ ] Have credit card for AWS verification
- [ ] Have 90-120 minutes available
- [ ] Read `QUICK_START_AWS_EKS.md`

---

## 📝 Step-by-Step Checklist

### Phase 1: AWS Account Setup (15 minutes)

- [ ] Create AWS account at https://aws.amazon.com
- [ ] Email: yumnanasir719@gmail.com
- [ ] Account name chosen and confirmed
- [ ] Payment method added
- [ ] Phone number verified
- [ ] Free tier alerts enabled
- [ ] Can login to AWS Console

**Verification:**
```bash
# Login successful?
start https://console.aws.amazon.com
```

---

### Phase 2: Install Tools (15 minutes)

- [ ] AWS CLI installed
- [ ] kubectl installed
- [ ] eksctl installed
- [ ] Helm installed
- [ ] Dapr CLI installed

**Verification:**
```bash
aws --version          # Should show aws-cli/2.x.x
kubectl version        # Should show client version
eksctl version         # Should show 0.x.x
helm version          # Should show v3.x.x
dapr --version        # Should show 1.x.x
```

---

### Phase 3: AWS Configuration (5 minutes)

- [ ] Created Access Key in AWS Console
- [ ] Downloaded CSV with credentials
- [ ] Ran `aws configure`
- [ ] Entered Access Key ID
- [ ] Entered Secret Access Key
- [ ] Set region to us-east-1
- [ ] Set output format to json

**Verification:**
```bash
aws sts get-caller-identity
# Should show your account ID and user ARN
```

---

### Phase 4: Docker Images (15 minutes)

- [ ] Docker Desktop is running (check system tray)
- [ ] Created ECR repositories
- [ ] Logged in to ECR
- [ ] Built all Docker images:
  - [ ] todo-backend:v2
  - [ ] todo-frontend:v1
  - [ ] todo-agent:v5
  - [ ] notification-service:v1
  - [ ] recurring-tasks-service:v1
- [ ] Tagged images for ECR
- [ ] Pushed all images to ECR

**Verification:**
```bash
# Check images in ECR
aws ecr describe-images --repository-name todo-backend --region us-east-1
aws ecr describe-images --repository-name todo-frontend --region us-east-1
aws ecr describe-images --repository-name todo-agent --region us-east-1
```

---

### Phase 5: EKS Cluster (25 minutes)

- [ ] Created `eks-cluster-config.yaml`
- [ ] Ran `eksctl create cluster`
- [ ] Waited ~20-25 minutes for cluster creation
- [ ] Cluster shows "ready" status
- [ ] Updated kubeconfig
- [ ] Can connect to cluster

**Verification:**
```bash
kubectl cluster-info
kubectl get nodes
# Should show 2 nodes in Ready status
```

---

### Phase 6: Kubernetes Setup (10 minutes)

- [ ] Created namespace: todo-app
- [ ] Created namespace: kafka
- [ ] Created namespace: monitoring
- [ ] Created namespace: dapr-system
- [ ] Set default namespace to todo-app
- [ ] Installed Dapr on Kubernetes
- [ ] Dapr pods are running

**Verification:**
```bash
kubectl get namespaces
kubectl get pods -n dapr-system
# Should show 5 Dapr pods running
```

---

### Phase 7: Kafka Installation (10 minutes)

- [ ] Installed Strimzi operator
- [ ] Created Kafka cluster
- [ ] Waited for Kafka to be ready (~5-7 minutes)
- [ ] Created Kafka topics:
  - [ ] task-events
  - [ ] reminders
  - [ ] task-updates
  - [ ] recurring-tasks
  - [ ] audit-log
- [ ] All topics show "Ready"

**Verification:**
```bash
kubectl get kafka -n kafka
kubectl get kafkatopics -n kafka
# Should show Kafka cluster and 5 topics
```

---

### Phase 8: Secrets & Configuration (5 minutes)

- [ ] Created db-credentials secret
- [ ] Created openai-credentials secret
- [ ] Created auth-credentials secret
- [ ] Applied Dapr pubsub component
- [ ] Applied Dapr statestore component

**Verification:**
```bash
kubectl get secrets -n todo-app
kubectl get components -n todo-app
# Should show 3 secrets and 2 components
```

---

### Phase 9: Application Deployment (10 minutes)

- [ ] Updated deployment manifests with ECR URL
- [ ] Deployed backend
- [ ] Deployed frontend
- [ ] Deployed AI agent
- [ ] Deployed notification service
- [ ] Deployed recurring tasks service
- [ ] All pods are running (2/2 or 1/1)

**Verification:**
```bash
kubectl get pods -n todo-app
# Should show all pods with "Running" status

# Expected pods:
# backend-xxx                  2/2     Running
# frontend-xxx                 2/2     Running
# ai-agent-xxx                 2/2     Running
# notification-service-xxx     2/2     Running
# recurring-tasks-service-xxx  2/2     Running
```

---

### Phase 10: LoadBalancer & Testing (5 minutes)

- [ ] Frontend LoadBalancer has external IP
- [ ] Can access frontend URL in browser
- [ ] Can sign up new account
- [ ] Can login
- [ ] Can create task
- [ ] Task appears in list
- [ ] Backend logs show API calls
- [ ] Kafka topics show messages

**Verification:**
```bash
# Get frontend URL
kubectl get svc frontend -n todo-app
# Should show EXTERNAL-IP (e.g., xxx.elb.amazonaws.com)

# Test in browser
start http://<EXTERNAL-IP>

# Check logs
kubectl logs -n todo-app -l app=backend --tail=20
```

---

## 🎯 Post-Deployment Checklist

### Monitoring & Optimization

- [ ] Setup CloudWatch logging
- [ ] Configure billing alerts ($10, $50, $100)
- [ ] Install Prometheus/Grafana (optional)
- [ ] Setup auto-scaling (optional)
- [ ] Configure SSL certificate (optional)
- [ ] Setup custom domain (optional)

---

## 💰 Cost Verification

### Check Your AWS Bill

- [ ] Go to AWS Console → Billing Dashboard
- [ ] Check current month charges
- [ ] Verify free tier usage
- [ ] Confirm billing alerts are active

**Expected Costs:**
- EKS Control Plane: $0.10/hour (~$73/month)
- 2x t3.medium nodes: ~$60/month
- EBS storage: ~$4/month
- Load Balancer: ~$16/month
- **Total: ~$153/month** (or ~$123 with 1 node)

---

## 🐛 Troubleshooting Checklist

### If Something Goes Wrong

**Pods not starting:**
- [ ] Check pod status: `kubectl get pods -n todo-app`
- [ ] Describe pod: `kubectl describe pod <pod-name> -n todo-app`
- [ ] Check logs: `kubectl logs <pod-name> -n todo-app`
- [ ] Check events: `kubectl get events -n todo-app --sort-by='.lastTimestamp'`

**Image pull errors:**
- [ ] Verify ECR login
- [ ] Check image exists in ECR
- [ ] Verify image URL in deployment manifest
- [ ] Check IAM permissions for EKS nodes

**Database connection errors:**
- [ ] Verify DATABASE_URL secret
- [ ] Check Neon database is accessible
- [ ] Test connection from pod
- [ ] Check security group rules

**LoadBalancer stuck pending:**
- [ ] Wait 3-5 minutes (AWS provision time)
- [ ] Check service status: `kubectl describe svc frontend -n todo-app`
- [ ] Check AWS Console → EC2 → Load Balancers
- [ ] Verify subnet configuration

**Kafka not working:**
- [ ] Check Kafka pods: `kubectl get pods -n kafka`
- [ ] Check Kafka status: `kubectl get kafka -n kafka`
- [ ] Check Strimzi operator logs
- [ ] Verify topics created: `kubectl get kafkatopics -n kafka`

---

## 📊 Success Criteria

### You're Done When:

- ✅ All pods show "Running" status
- ✅ Frontend LoadBalancer has external IP
- ✅ Can access frontend in browser
- ✅ Can sign up and login
- ✅ Can create, update, and delete tasks
- ✅ Backend logs show API activity
- ✅ Kafka topics show messages
- ✅ All microservices are communicating
- ✅ Billing alerts are configured
- ✅ Costs are as expected (~$5-10/day)

---

## 🔧 Quick Commands Reference

### Most Used Commands

```bash
# Check all pods
kubectl get pods -n todo-app

# Check all services
kubectl get svc -n todo-app

# Get frontend URL
kubectl get svc frontend -n todo-app -o jsonpath='{.status.loadBalancer.ingress[0].hostname}'

# View backend logs
kubectl logs -n todo-app -l app=backend --tail=50 -f

# View frontend logs
kubectl logs -n todo-app -l app=frontend --tail=50 -f

# Restart deployment
kubectl rollout restart deployment backend -n todo-app

# Scale deployment
kubectl scale deployment backend --replicas=3 -n todo-app

# Delete and recreate pod
kubectl delete pod <pod-name> -n todo-app

# Check cluster health
kubectl get nodes
kubectl cluster-info

# Check Kafka
kubectl get kafka -n kafka
kubectl get pods -n kafka

# Check Dapr
dapr status -k
kubectl get pods -n dapr-system
```

---

## 🎉 Completion Certificate

### When Everything Works:

```
╔════════════════════════════════════════════════════════════╗
║                                                            ║
║         🎉 CONGRATULATIONS! 🎉                            ║
║                                                            ║
║     You've successfully deployed your Todo App to AWS!     ║
║                                                            ║
║  Architecture: Kubernetes + Dapr + Kafka                   ║
║  Platform: Amazon EKS                                      ║
║  Services: 5 microservices                                 ║
║  Status: Production Ready ✅                               ║
║                                                            ║
║  Frontend URL: http://<your-loadbalancer-url>              ║
║                                                            ║
║  Deployed by: Yumna Nasir                                  ║
║  Date: February 7, 2026                                    ║
║                                                            ║
╚════════════════════════════════════════════════════════════╝
```

### Share Your Success:

- [ ] Take screenshot of running application
- [ ] Save frontend URL
- [ ] Document any custom configurations
- [ ] Update project README with deployment details

---

## 📚 Additional Resources

### Documentation
- `AWS_EKS_DEPLOYMENT_GUIDE.md` - Full detailed guide
- `QUICK_START_AWS_EKS.md` - Quick start guide
- `SESSION_SUMMARY.md` - Previous session notes
- AWS EKS docs: https://docs.aws.amazon.com/eks/

### Scripts
- `deploy-to-aws.ps1` - Automated deployment script
- `eks-cluster-config.yaml` - Cluster configuration

### Support
- AWS Support: https://console.aws.amazon.com/support/
- EKS Forums: https://forums.aws.amazon.com/forum.jspa?forumID=313
- GitHub Issues: Report any issues in your repo

---

## 🧹 Cleanup Checklist (When Done)

### To Delete Everything:

- [ ] Delete application: `kubectl delete namespace todo-app`
- [ ] Delete Kafka: `kubectl delete namespace kafka`
- [ ] Delete monitoring: `kubectl delete namespace monitoring`
- [ ] Delete cluster: `eksctl delete cluster --name todo-app-cluster --region us-east-1`
- [ ] Delete ECR images: `aws ecr delete-repository --repository-name <name> --force`
- [ ] Verify in AWS Console no resources remain
- [ ] Check billing dashboard one last time

---

**Print this checklist and mark items as you complete them!**

**Good luck with your deployment! 🚀**

---

**Last Updated:** February 7, 2026
**Version:** 1.0
**Status:** Ready to Use
