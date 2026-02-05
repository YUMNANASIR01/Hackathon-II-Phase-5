# Phase V: Advanced Cloud Deployment - Complete Guide

## 🎯 Overview

This is **Phase V** of the Hackathon Todo Application - the final phase implementing advanced features and production-grade cloud deployment on **Oracle Kubernetes Engine (OKE)** with **Kafka** and **Dapr**.

### What's New in Phase V

- ✅ **Event-Driven Architecture** with Apache Kafka
- ✅ **Dapr Integration** for distributed application runtime
- ✅ **Microservices Architecture** (Backend, Frontend, Notification, Recurring Tasks)
- ✅ **Advanced Features** (Recurring tasks, Reminders, Priorities, Tags, Search)
- ✅ **Production Deployment** on Oracle Cloud (OKE)
- ✅ **CI/CD Pipeline** with GitHub Actions
- ✅ **Monitoring & Observability** with Prometheus & Grafana
- ✅ **Zero-Trust Security** with Network Policies

---

## 📁 Project Structure

```
Hackathone-II-Phase-5/
├── backend/                      # FastAPI backend
│   ├── main.py
│   ├── models.py
│   ├── crud.py
│   └── Dockerfile
├── frontend/                     # Next.js frontend
│   ├── app/
│   ├── components/
│   └── Dockerfile
├── services/                     # Microservices
│   ├── notification/            # Notification service
│   │   ├── main.py
│   │   ├── Dockerfile
│   │   └── requirements.txt
│   └── recurring-tasks/         # Recurring task service
│       ├── main.py
│       ├── Dockerfile
│       └── requirements.txt
├── k8s/                         # Kubernetes manifests
│   ├── kafka/                   # Kafka configuration
│   │   ├── kafka-cluster.yaml
│   │   └── kafka-topics.yaml
│   ├── dapr/                    # Dapr components
│   │   ├── pubsub.yaml
│   │   ├── statestore.yaml
│   │   ├── bindings.yaml
│   │   └── secrets.yaml
│   ├── deployments/             # Application deployments
│   │   ├── backend-dapr.yaml
│   │   ├── frontend-dapr.yaml
│   │   ├── notification-service.yaml
│   │   └── recurring-task-service.yaml
│   ├── monitoring/              # Monitoring configs
│   │   ├── servicemonitors.yaml
│   │   └── grafana-dashboard.yaml
│   ├── ingress.yaml
│   └── network-policies.yaml
├── scripts/                     # Helper scripts
│   ├── deploy-oke.sh           # Automated deployment
│   ├── test-deployment.sh      # Testing script
│   ├── cleanup.sh              # Cleanup script
│   ├── monitor.sh              # Monitoring helper
│   └── migrate-database.sh     # Database migration
├── .github/workflows/           # CI/CD
│   └── deploy-oke.yml          # GitHub Actions workflow
├── docs/                        # Documentation
│   ├── ORACLE_DEPLOYMENT_GUIDE.md
│   ├── QUICK_START_PHASE5.md
│   ├── ARCHITECTURE_PHASE5.md
│   └── TROUBLESHOOTING_PHASE5.md
└── README_PHASE5.md            # This file
```

---

## 🚀 Quick Start

### Prerequisites

- Oracle Cloud account (Always Free tier available)
- Docker & Docker Hub account
- kubectl, Helm, OCI CLI, Dapr CLI installed
- Neon PostgreSQL database (already configured)

### 1. Clone Repository

```bash
git clone <your-repo-url>
cd Hackathone-II-Phase-5
```

### 2. Configure Oracle Cloud

```bash
# Install OCI CLI
bash -c "$(curl -L https://raw.githubusercontent.com/oracle/oci-cli/master/scripts/install/install.sh)"

# Configure OCI CLI
oci setup config

# Create OKE cluster (via Console or CLI)
# See ORACLE_DEPLOYMENT_GUIDE.md for detailed steps
```

### 3. Build and Push Docker Images

```bash
# Set your Docker Hub username
export DOCKER_USERNAME="your-dockerhub-username"

# Build and push all images
docker login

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

### 4. Deploy to Oracle Cloud

```bash
# Automated deployment
export DOCKER_USERNAME="your-dockerhub-username"
bash scripts/deploy-oke.sh

# Or follow manual steps in ORACLE_DEPLOYMENT_GUIDE.md
```

### 5. Verify Deployment

```bash
# Run test suite
bash scripts/test-deployment.sh

# Get application URL
kubectl get svc todo-frontend -n todo-app
```

### 6. Access Application

```bash
# Get external IP
EXTERNAL_IP=$(kubectl get svc todo-frontend -n todo-app -o jsonpath='{.status.loadBalancer.ingress[0].ip}')

echo "Application URL: http://${EXTERNAL_IP}"
```

---

## 📚 Documentation

### Essential Guides

1. **[ORACLE_DEPLOYMENT_GUIDE.md](ORACLE_DEPLOYMENT_GUIDE.md)**
   - Complete step-by-step deployment guide
   - Oracle Cloud setup
   - OKE cluster creation
   - Kafka and Dapr installation
   - Application deployment

2. **[QUICK_START_PHASE5.md](QUICK_START_PHASE5.md)**
   - 5-minute local test with Minikube
   - Quick deployment to Oracle Cloud
   - Common commands and shortcuts

3. **[ARCHITECTURE_PHASE5.md](ARCHITECTURE_PHASE5.md)**
   - System architecture diagrams
   - Event flow architecture
   - Dapr integration patterns
   - Security architecture

4. **[TROUBLESHOOTING_PHASE5.md](TROUBLESHOOTING_PHASE5.md)**
   - Common issues and solutions
   - Debugging commands
   - Emergency procedures

---

## 🏗️ Architecture

### High-Level Architecture

```
┌─────────────────────────────────────────────────────────────┐
│                    Oracle Cloud (OKE)                        │
│                                                              │
│  ┌──────────┐    ┌──────────┐    ┌──────────────────┐     │
│  │ Frontend │───▶│ Backend  │───▶│ Notification     │     │
│  │ (Next.js)│    │(FastAPI) │    │ Service          │     │
│  └──────────┘    └────┬─────┘    └──────────────────┘     │
│                       │                                     │
│                       ▼                                     │
│              ┌─────────────────┐                           │
│              │ Recurring Task  │                           │
│              │    Service      │                           │
│              └─────────────────┘                           │
│                       │                                     │
│                       ▼                                     │
│              ┌─────────────────┐                           │
│              │  Kafka Cluster  │                           │
│              │  (Strimzi)      │                           │
│              └─────────────────┘                           │
│                       │                                     │
│                       ▼                                     │
│              ┌─────────────────┐                           │
│              │  Dapr Runtime   │                           │
│              └─────────────────┘                           │
└──────────────────────┬──────────────────────────────────────┘
                       │
                       ▼
              ┌─────────────────┐
              │ Neon PostgreSQL │
              │  (Cloud DB)     │
              └─────────────────┘
```

### Event-Driven Architecture

- **Task Events**: Published when tasks are created/updated/deleted
- **Reminders**: Scheduled notifications for tasks with due dates
- **Recurring Tasks**: Automatic generation of recurring task instances
- **Audit Log**: Complete history of all operations

### Dapr Building Blocks

1. **Pub/Sub**: Kafka abstraction for event streaming
2. **State Management**: PostgreSQL for distributed state
3. **Service Invocation**: mTLS-secured service-to-service calls
4. **Bindings**: Cron triggers for scheduled tasks
5. **Secrets Management**: Secure access to credentials

---

## 🔧 Development

### Local Development with Minikube

```bash
# Start Minikube
minikube start --cpus=4 --memory=8192

# Deploy locally
bash scripts/deploy-oke.sh

# Access application
minikube service todo-frontend -n todo-app
```

### Running Tests

```bash
# Run deployment tests
bash scripts/test-deployment.sh

# Run backend tests
cd backend
pytest tests/

# Run frontend tests
cd frontend
npm test
```

### Monitoring

```bash
# Interactive monitoring menu
bash scripts/monitor.sh

# View logs
kubectl logs -f deployment/todo-backend -c backend -n todo-app

# Open Dapr dashboard
dapr dashboard -k

# View metrics
kubectl top pods -n todo-app
```

---

## 🔐 Security

### Implemented Security Measures

1. **Network Policies**: Zero-trust networking with default deny-all
2. **JWT Authentication**: Secure user authentication with token expiration
3. **Row-Level Security**: Users can only access their own data
4. **Secrets Management**: Kubernetes secrets with encryption at rest
5. **Dapr mTLS**: Automatic service-to-service encryption
6. **TLS for Database**: Encrypted connections to Neon PostgreSQL
7. **RBAC**: Kubernetes role-based access control

---

## 📊 Monitoring & Observability

### Metrics

- **Prometheus**: Metrics collection from all services
- **Grafana**: Visualization dashboards
- **Dapr Dashboard**: Real-time Dapr metrics

### Logging

- **Loki**: Log aggregation
- **Promtail**: Log collection
- **Grafana**: Log visualization

### Tracing

- **Dapr Tracing**: Distributed tracing across services
- **Zipkin/Jaeger**: Trace visualization (optional)

---

## 🚢 CI/CD Pipeline

### GitHub Actions Workflow

Automated deployment on push to `main` branch:

1. **Build**: Build Docker images for all services
2. **Push**: Push images to Docker Hub
3. **Deploy**: Deploy to OKE cluster
4. **Test**: Run smoke tests
5. **Notify**: Send deployment status

### Setup

1. Configure GitHub Secrets:
   - `DOCKER_USERNAME`, `DOCKER_PASSWORD`
   - `OCI_CLI_USER`, `OCI_CLI_TENANCY`, `OCI_CLI_FINGERPRINT`
   - `OCI_CLI_KEY_CONTENT`, `OCI_CLI_REGION`
   - `OKE_CLUSTER_ID`
   - `DATABASE_URL`, `BETTER_AUTH_SECRET`, `OPENAI_API_KEY`

2. Push to main branch to trigger deployment

---

## 🧪 Testing

### Test Coverage

- **Unit Tests**: Backend business logic
- **Integration Tests**: API endpoints
- **E2E Tests**: Full user workflows
- **Deployment Tests**: Infrastructure validation

### Running Tests

```bash
# All tests
bash scripts/test-deployment.sh

# Backend unit tests
cd backend && pytest

# Frontend tests
cd frontend && npm test

# Integration tests
python test_integration_final.py
```

---

## 📈 Performance

### Resource Allocation

- **Frontend**: 2 replicas, 250m CPU, 256Mi RAM each
- **Backend**: 2 replicas, 250m CPU, 256Mi RAM each
- **Notification Service**: 1 replica, 100m CPU, 128Mi RAM
- **Recurring Task Service**: 1 replica, 100m CPU, 128Mi RAM
- **Kafka**: 1 broker, 500m CPU, 1Gi RAM
- **Zookeeper**: 1 instance, 250m CPU, 512Mi RAM

### Scaling

```bash
# Manual scaling
kubectl scale deployment todo-backend --replicas=5 -n todo-app

# Auto-scaling (HPA)
kubectl autoscale deployment todo-backend \
  --cpu-percent=70 --min=2 --max=10 -n todo-app
```

---

## 🧹 Cleanup

### Remove Application

```bash
# Automated cleanup
bash scripts/cleanup.sh

# Manual cleanup
kubectl delete namespace todo-app
kubectl delete namespace kafka
dapr uninstall -k
```

### Delete OKE Cluster

**Via Console:**
1. Navigate to: Developer Services > Kubernetes Clusters
2. Select cluster > Delete

**Via CLI:**
```bash
oci ce cluster delete --cluster-id <cluster-ocid>
```

---

## 🆘 Troubleshooting

### Common Issues

1. **Pods not starting**: Check logs with `kubectl logs <pod-name> -n todo-app`
2. **Kafka not ready**: Wait 5-10 minutes, check with `kubectl get kafka -n kafka`
3. **LoadBalancer IP pending**: Wait 2-3 minutes, check security lists
4. **Database connection errors**: Verify DATABASE_URL secret

See [TROUBLESHOOTING_PHASE5.md](TROUBLESHOOTING_PHASE5.md) for detailed solutions.

---

## 📝 Phase Completion Checklist

### Phase V Requirements

- [x] Event-driven architecture with Kafka
- [x] Dapr integration (Pub/Sub, State, Bindings, Secrets, Service Invocation)
- [x] Advanced features (Recurring tasks, Reminders, Priorities, Tags, Search)
- [x] Intermediate features (Priorities, Tags, Search, Filter, Sort)
- [x] Local deployment on Minikube
- [x] Cloud deployment on Oracle Cloud (OKE)
- [x] CI/CD pipeline with GitHub Actions
- [x] Monitoring and logging
- [x] Network policies and security
- [x] Comprehensive documentation

---

## 🎓 Learning Outcomes

By completing Phase V, you've learned:

1. **Kubernetes**: Pod management, services, deployments, scaling
2. **Event-Driven Architecture**: Kafka, pub/sub patterns, event sourcing
3. **Dapr**: Distributed application runtime, building blocks
4. **Microservices**: Service decomposition, inter-service communication
5. **Cloud Deployment**: Oracle Cloud, OKE, infrastructure as code
6. **CI/CD**: GitHub Actions, automated deployments
7. **Monitoring**: Prometheus, Grafana, observability
8. **Security**: Network policies, secrets management, zero-trust

---

## 🔗 Resources

### Documentation
- [Oracle Cloud OKE Docs](https://docs.oracle.com/en-us/iaas/Content/ContEng/home.htm)
- [Dapr Documentation](https://docs.dapr.io/)
- [Strimzi Kafka](https://strimzi.io/docs/)
- [Kubernetes Documentation](https://kubernetes.io/docs/)

### Tools
- [Oracle Cloud Console](https://cloud.oracle.com/)
- [Neon PostgreSQL](https://neon.tech/)
- [Docker Hub](https://hub.docker.com/)

### Community
- [Dapr Discord](https://discord.com/invite/ptHhX6jc34)
- [Kubernetes Slack](https://slack.k8s.io/)
- [Oracle Cloud Community](https://community.oracle.com/)

---

## 📞 Support

For issues or questions:

1. Check [TROUBLESHOOTING_PHASE5.md](TROUBLESHOOTING_PHASE5.md)
2. Review logs: `bash scripts/monitor.sh`
3. Run tests: `bash scripts/test-deployment.sh`
4. Check documentation in `docs/` folder

---

## 🏆 Hackathon Submission

### Required Deliverables

✅ **Public GitHub Repository**: Contains all source code and specs
✅ **Deployed Application**: Running on Oracle Cloud (OKE)
✅ **Demo Video**: 90-second demonstration (max)
✅ **Documentation**: Complete setup and deployment guides
✅ **WhatsApp Number**: For presentation invitation

### Submission Checklist

- [ ] Repository is public
- [ ] All phases (I-V) are included
- [ ] Application is deployed and accessible
- [ ] Demo video is recorded (≤90 seconds)
- [ ] README.md is comprehensive
- [ ] CLAUDE.md contains development instructions
- [ ] All specs are in `/specs` folder

---

## 📄 License

This project is part of the Hackathon Todo Application series.

---

## 🙏 Acknowledgments

- **Oracle Cloud**: For Always Free tier
- **Dapr Community**: For excellent documentation
- **Strimzi Project**: For Kafka on Kubernetes
- **Neon**: For serverless PostgreSQL

---

**Phase V Status**: ✅ Complete
**Last Updated**: February 2, 2026
**Version**: 1.0.0

🎉 **Congratulations on completing Phase V!** 🎉

You've built a production-grade, event-driven, cloud-native application with advanced features, monitoring, and security. This is a significant achievement!

---

**Next Steps**: Deploy, test, record demo video, and submit to hackathon! 🚀
