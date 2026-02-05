# Phase V Quick Reference Cheat Sheet

## 🚀 Essential Commands

### Deployment

```bash
# Automated deployment (recommended)
export DOCKER_USERNAME="your-dockerhub-username"
bash scripts/deploy-oke.sh

# Test deployment
bash scripts/test-deployment.sh

# Monitor deployment
bash scripts/monitor.sh

# Cleanup
bash scripts/cleanup.sh
```

### Kubectl Essentials

```bash
# View all resources
kubectl get all -n todo-app

# View pods
kubectl get pods -n todo-app -o wide

# View logs
kubectl logs -f <pod-name> -c <container-name> -n todo-app

# Describe pod
kubectl describe pod <pod-name> -n todo-app

# Execute into pod
kubectl exec -it <pod-name> -c <container-name> -n todo-app -- /bin/bash

# Port forward
kubectl port-forward svc/todo-backend 8000:8000 -n todo-app

# Scale deployment
kubectl scale deployment todo-backend --replicas=3 -n todo-app

# Restart deployment
kubectl rollout restart deployment/todo-backend -n todo-app

# View events
kubectl get events -n todo-app --sort-by='.lastTimestamp'
```

### Kafka Commands

```bash
# List topics
kubectl exec -it todo-kafka-kafka-0 -n kafka -- \
  bin/kafka-topics.sh --list --bootstrap-server localhost:9092

# Describe topic
kubectl exec -it todo-kafka-kafka-0 -n kafka -- \
  bin/kafka-topics.sh --describe --topic task-events --bootstrap-server localhost:9092

# Consume messages
kubectl exec -it todo-kafka-kafka-0 -n kafka -- \
  bin/kafka-console-consumer.sh --bootstrap-server localhost:9092 \
  --topic task-events --from-beginning

# Produce test message
kubectl exec -it todo-kafka-kafka-0 -n kafka -- \
  bin/kafka-console-producer.sh --broker-list localhost:9092 --topic task-events
```

### Dapr Commands

```bash
# Check Dapr status
dapr status -k

# Open Dapr dashboard
dapr dashboard -k

# View Dapr components
kubectl get components -n todo-app

# View Dapr logs
kubectl logs <pod-name> -c daprd -n todo-app

# Test Dapr Pub/Sub
kubectl exec -n todo-app <backend-pod> -c backend -- \
  curl -X POST http://localhost:3500/v1.0/publish/kafka-pubsub/task-events \
  -H "Content-Type: application/json" \
  -d '{"event_type":"test","task_id":1}'
```

### Monitoring Commands

```bash
# View resource usage
kubectl top nodes
kubectl top pods -n todo-app

# View Grafana (if installed)
kubectl port-forward svc/prometheus-grafana 3000:80 -n monitoring

# View Prometheus (if installed)
kubectl port-forward svc/prometheus-kube-prometheus-prometheus 9090:9090 -n monitoring

# Stream logs
kubectl logs -f -l app=todo-backend -c backend -n todo-app --prefix=true
```

### Troubleshooting Commands

```bash
# Check pod status
kubectl get pods -n todo-app
kubectl describe pod <pod-name> -n todo-app

# Check service endpoints
kubectl get endpoints -n todo-app

# Check secrets
kubectl get secret todo-secrets -n todo-app -o yaml

# Test backend health
BACKEND_IP=$(kubectl get svc todo-backend -n todo-app -o jsonpath='{.spec.clusterIP}')
kubectl run curl-test --rm -it --restart=Never --image=curlimages/curl:latest -- \
  curl http://${BACKEND_IP}:8000/api/health

# Check Kafka status
kubectl get kafka -n kafka
kubectl get kafkatopics -n kafka

# Check Dapr installation
kubectl get pods -n dapr-system

# View all events
kubectl get events --all-namespaces --sort-by='.lastTimestamp'
```

---

## 📁 File Locations

### Documentation
- `ORACLE_DEPLOYMENT_GUIDE.md` - Complete deployment guide
- `QUICK_START_PHASE5.md` - Quick start (5-min local, 60-min cloud)
- `ARCHITECTURE_PHASE5.md` - Architecture diagrams
- `TROUBLESHOOTING_PHASE5.md` - Troubleshooting guide
- `README_PHASE5.md` - Main documentation
- `PHASE5_DEPLOYMENT_SUMMARY.md` - Complete summary

### Kubernetes Manifests
- `k8s/kafka/kafka-cluster.yaml` - Kafka cluster
- `k8s/kafka/kafka-topics.yaml` - Kafka topics
- `k8s/dapr/pubsub.yaml` - Dapr Pub/Sub
- `k8s/dapr/statestore.yaml` - Dapr state store
- `k8s/dapr/bindings.yaml` - Dapr bindings
- `k8s/dapr/secrets.yaml` - Dapr secrets
- `k8s/deployments/backend-dapr.yaml` - Backend deployment
- `k8s/deployments/frontend-dapr.yaml` - Frontend deployment
- `k8s/deployments/notification-service.yaml` - Notification service
- `k8s/deployments/recurring-task-service.yaml` - Recurring task service
- `k8s/monitoring/servicemonitors.yaml` - Prometheus monitors
- `k8s/monitoring/grafana-dashboard.yaml` - Grafana dashboard
- `k8s/ingress.yaml` - Ingress configuration
- `k8s/network-policies.yaml` - Network policies

### Services
- `services/notification/main.py` - Notification service
- `services/notification/Dockerfile` - Notification Dockerfile
- `services/notification/requirements.txt` - Notification dependencies
- `services/recurring-tasks/main.py` - Recurring task service
- `services/recurring-tasks/Dockerfile` - Recurring task Dockerfile
- `services/recurring-tasks/requirements.txt` - Recurring task dependencies

### Scripts
- `scripts/deploy-oke.sh` - Automated deployment
- `scripts/test-deployment.sh` - Testing script
- `scripts/monitor.sh` - Monitoring helper
- `scripts/cleanup.sh` - Cleanup script
- `scripts/migrate-database.sh` - Database migration

### CI/CD
- `.github/workflows/deploy-oke.yml` - GitHub Actions workflow

---

## 🔧 Configuration

### Environment Variables

```bash
# Required
export DOCKER_USERNAME="your-dockerhub-username"
export DATABASE_URL="postgresql://user:pass@host/db"
export BETTER_AUTH_SECRET="your-secret-key"
export OPENAI_API_KEY="your-openai-key"

# Optional
export OCI_CLI_USER="ocid1.user.oc1..xxxxx"
export OCI_CLI_TENANCY="ocid1.tenancy.oc1..xxxxx"
export OCI_CLI_REGION="us-ashburn-1"
export OKE_CLUSTER_ID="ocid1.cluster.oc1..xxxxx"
```

### Kubernetes Secrets

```bash
# Create secrets
kubectl create secret generic todo-secrets \
  --from-literal=DATABASE_URL="$DATABASE_URL" \
  --from-literal=BETTER_AUTH_SECRET="$BETTER_AUTH_SECRET" \
  --from-literal=OPENAI_API_KEY="$OPENAI_API_KEY" \
  -n todo-app

# View secrets
kubectl get secret todo-secrets -n todo-app -o yaml

# Decode secret
kubectl get secret todo-secrets -n todo-app -o jsonpath='{.data.DATABASE_URL}' | base64 -d
```

---

## 🎯 Common Tasks

### Deploy Application

```bash
# 1. Build images
docker build -t $DOCKER_USERNAME/todo-backend:v1 backend/
docker build -t $DOCKER_USERNAME/todo-frontend:v1 frontend/
docker build -t $DOCKER_USERNAME/notification-service:v1 services/notification/
docker build -t $DOCKER_USERNAME/recurring-task-service:v1 services/recurring-tasks/

# 2. Push images
docker push $DOCKER_USERNAME/todo-backend:v1
docker push $DOCKER_USERNAME/todo-frontend:v1
docker push $DOCKER_USERNAME/notification-service:v1
docker push $DOCKER_USERNAME/recurring-task-service:v1

# 3. Deploy
kubectl apply -f k8s/deployments/
```

### Update Application

```bash
# Update image
kubectl set image deployment/todo-backend \
  backend=$DOCKER_USERNAME/todo-backend:v2 \
  -n todo-app

# Wait for rollout
kubectl rollout status deployment/todo-backend -n todo-app

# Rollback if needed
kubectl rollout undo deployment/todo-backend -n todo-app
```

### Scale Application

```bash
# Manual scaling
kubectl scale deployment todo-backend --replicas=5 -n todo-app

# Auto-scaling
kubectl autoscale deployment todo-backend \
  --cpu-percent=70 --min=2 --max=10 -n todo-app

# View HPA
kubectl get hpa -n todo-app
```

### Debug Issues

```bash
# 1. Check pod status
kubectl get pods -n todo-app

# 2. View logs
kubectl logs <pod-name> -c backend -n todo-app --tail=100

# 3. Describe pod
kubectl describe pod <pod-name> -n todo-app

# 4. Execute into pod
kubectl exec -it <pod-name> -c backend -n todo-app -- /bin/bash

# 5. Test connectivity
kubectl exec -it <pod-name> -c backend -n todo-app -- \
  curl http://todo-backend:8000/api/health
```

---

## 📊 Monitoring

### View Metrics

```bash
# Node metrics
kubectl top nodes

# Pod metrics
kubectl top pods -n todo-app

# Specific pod
kubectl top pod <pod-name> -n todo-app
```

### View Logs

```bash
# Backend logs
kubectl logs -f deployment/todo-backend -c backend -n todo-app

# Dapr logs
kubectl logs -f deployment/todo-backend -c daprd -n todo-app

# All logs
kubectl logs -f -l app=todo-backend --all-containers=true -n todo-app
```

### Dashboards

```bash
# Dapr dashboard
dapr dashboard -k
# Access: http://localhost:8080

# Grafana (if installed)
kubectl port-forward svc/prometheus-grafana 3000:80 -n monitoring
# Access: http://localhost:3000 (admin/prom-operator)

# Kubernetes dashboard
kubectl proxy
# Access: http://localhost:8001/api/v1/namespaces/kubernetes-dashboard/services/https:kubernetes-dashboard:/proxy/
```

---

## 🔐 Security

### Network Policies

```bash
# View network policies
kubectl get networkpolicies -n todo-app

# Test connectivity
kubectl run test-pod --rm -it --restart=Never \
  --image=nicolaka/netshoot -n todo-app -- bash
```

### Secrets Management

```bash
# Create secret
kubectl create secret generic my-secret \
  --from-literal=key=value -n todo-app

# Update secret
kubectl create secret generic my-secret \
  --from-literal=key=newvalue -n todo-app \
  --dry-run=client -o yaml | kubectl apply -f -

# Delete secret
kubectl delete secret my-secret -n todo-app
```

---

## 🧪 Testing

### Run Tests

```bash
# All tests
bash scripts/test-deployment.sh

# Backend API test
BACKEND_IP=$(kubectl get svc todo-backend -n todo-app -o jsonpath='{.spec.clusterIP}')
kubectl run curl-test --rm -it --restart=Never --image=curlimages/curl:latest -- \
  curl http://${BACKEND_IP}:8000/api/health

# Kafka test
kubectl exec -it todo-kafka-kafka-0 -n kafka -- \
  bin/kafka-topics.sh --list --bootstrap-server localhost:9092

# Dapr test
kubectl exec -n todo-app <backend-pod> -c backend -- \
  curl http://localhost:3500/v1.0/healthz
```

---

## 🆘 Emergency Procedures

### Restart Everything

```bash
kubectl rollout restart deployment/todo-backend -n todo-app
kubectl rollout restart deployment/todo-frontend -n todo-app
kubectl rollout restart deployment/notification-service -n todo-app
kubectl rollout restart deployment/recurring-task-service -n todo-app
```

### Complete Reset

```bash
# Delete and redeploy
kubectl delete namespace todo-app
kubectl delete namespace kafka
dapr uninstall -k

# Redeploy
bash scripts/deploy-oke.sh
```

### Backup

```bash
# Backup resources
kubectl get all -n todo-app -o yaml > backup-$(date +%Y%m%d).yaml

# Backup database
pg_dump $DATABASE_URL > backup-$(date +%Y%m%d).sql
```

---

## 📞 Quick Links

- **Oracle Cloud Console**: https://cloud.oracle.com/
- **Neon Database**: https://console.neon.tech/
- **Docker Hub**: https://hub.docker.com/
- **GitHub**: https://github.com/

---

## 💡 Tips & Tricks

### Aliases

```bash
# Add to ~/.bashrc or ~/.zshrc
alias k='kubectl'
alias kgp='kubectl get pods -n todo-app'
alias kgpa='kubectl get pods --all-namespaces'
alias kl='kubectl logs -f'
alias kd='kubectl describe'
alias ke='kubectl exec -it'
alias kdel='kubectl delete'
```

### Watch Resources

```bash
# Watch pods
watch kubectl get pods -n todo-app

# Watch services
watch kubectl get svc -n todo-app

# Watch events
watch kubectl get events -n todo-app --sort-by='.lastTimestamp'
```

### Quick Debugging

```bash
# Get pod name
BACKEND_POD=$(kubectl get pods -n todo-app -l app=todo-backend -o jsonpath='{.items[0].metadata.name}')

# View logs
kubectl logs -f $BACKEND_POD -c backend -n todo-app

# Execute command
kubectl exec -it $BACKEND_POD -c backend -n todo-app -- python --version
```

---

**Last Updated**: February 2, 2026
**Version**: 1.0

**Print this page for quick reference during deployment!** 📄
