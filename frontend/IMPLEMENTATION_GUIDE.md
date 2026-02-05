# Phase 4 Implementation Guide - Kubernetes Deployment

**Framework:** Kubernetes with Helm Charts
**Language:** YAML, Dockerfile, Shell Scripts
**Development Methodology:** Infrastructure as Code (IaC)
**Status:** Ready for Implementation

---

## 🎯 Implementation Workflow (IaC-Driven)

### The IaC Cycle
```
1. PLAN INFRASTRUCTURE
   └─ Define Kubernetes resources (Deployments, Services, etc.)
   └─ Create Helm chart structure
   └─ Define values.yaml configurations

2. BUILD CONTAINERS
   └─ Create Dockerfiles for all services
   └─ Build and tag Docker images
   └─ Push images to registry (if needed)

3. DEPLOY TO CLUSTER
   └─ Install Helm chart
   └─ Verify deployment status
   └─ Test service connectivity

4. MONITOR AND VERIFY
   └─ Check pod status and logs
   └─ Verify service endpoints
   └─ Test application functionality

5. DOCUMENT AND OPTIMIZE
   └─ Create deployment documentation
   └─ Optimize resource configurations
   └─ Document troubleshooting procedures

6. REPEAT for improvements and updates
```

---

## 📋 Before Starting Each Task

### Pre-Implementation Checklist
- [ ] Verify Kubernetes cluster is accessible
- [ ] Check that kubectl, Helm, and Docker are installed
- [ ] Review Phase 4 requirements and specifications
- [ ] Ensure all application code is ready for deployment
- [ ] Verify Docker images are built and available
- [ ] Check resource requirements and cluster capacity
- [ ] Review security requirements and best practices

---

## 🐳 CONTAINERIZATION PHASE: Create Docker Images

### Backend Dockerfile Template

**File:** `backend/Dockerfile`

```dockerfile
# Use Python 3.11 slim image
FROM python:3.11-slim

# Set working directory
WORKDIR /app

# Install system dependencies
RUN apt-get update && apt-get install -y \
    gcc \
    g++ \
    && rm -rf /var/lib/apt/lists/*

# Copy requirements first for better caching
COPY requirements.txt .

# Install Python dependencies
RUN pip install --no-cache-dir -r requirements.txt

# Copy application code
COPY . .

# Create non-root user
RUN useradd --create-home --shell /bin/bash app \
    && chown -R app:app /app
USER app

# Expose port
EXPOSE 8000

# Health check
HEALTHCHECK --interval=30s --timeout=3s --start-period=5s --retries=3 \
    CMD curl -f http://localhost:8000/health || exit 1

# Run the application
CMD ["uvicorn", "main:app", "--host", "0.0.0.0", "--port", "8000"]
```

### Frontend Dockerfile Template

**File:** `frontend/Dockerfile`

```dockerfile
# Multi-stage build
# Build stage
FROM node:18-alpine AS builder

WORKDIR /app
COPY package*.json ./
RUN npm ci --only=production

# Build the Next.js application
COPY . .
RUN npm run build

# Production stage
FROM node:18-alpine AS runner

WORKDIR /app

# Create non-root user
RUN addgroup -g 1001 -S nodejs && \
    adduser -S nextjs -u 1001

# Copy built application from builder stage
COPY --from=builder --chown=nextjs:nodejs /app/.next/standalone ./
COPY --from=builder --chown=nextjs:nodejs /app/.next/static ./.next/static
COPY --from=builder --chown=nextjs:nodejs /app/public ./public
COPY --from=builder --chown=nextjs:nodejs /app/package.json ./package.json

USER nextjs

EXPOSE 3002

ENV PORT=3002
ENV HOSTNAME="0.0.0.0"

HEALTHCHECK --interval=30s --timeout=3s --start-period=10s --retries=3 \
    CMD curl -f http://localhost:3002/health || exit 1

CMD ["node", "server.js"]
```

### AI Agent Dockerfile Template

**File:** `ai_agent/Dockerfile`

```dockerfile
FROM python:3.11-slim

WORKDIR /app

# Install system dependencies
RUN apt-get update && apt-get install -y \
    gcc \
    g++ \
    curl \
    && rm -rf /var/lib/apt/lists/*

# Copy requirements and install dependencies
COPY requirements.txt .
RUN pip install --no-cache-dir -r requirements.txt

# Copy application code
COPY . .

# Create non-root user
RUN useradd --create-home --shell /bin/bash app \
    && chown -R app:app /app
USER app

EXPOSE 8001

HEALTHCHECK --interval=30s --timeout=3s --start-period=5s --retries=3 \
    CMD curl -f http://localhost:8001/health || exit 1

CMD ["python", "main.py"]
```

---

## 📦 HELM CHART DEVELOPMENT

### Helm Chart Structure

```
todo-app/
├── Chart.yaml
├── values.yaml
├── charts/
├── templates/
│   ├── NOTES.txt
│   ├── _helpers.tpl
│   ├── backend/
│   │   ├── deployment.yaml
│   │   ├── service.yaml
│   │   ├── hpa.yaml (if needed)
│   │   └── configmap.yaml
│   ├── frontend/
│   │   ├── deployment.yaml
│   │   ├── service.yaml
│   │   ├── hpa.yaml (if needed)
│   │   └── configmap.yaml
│   ├── agent/
│   │   ├── deployment.yaml
│   │   ├── service.yaml
│   │   ├── hpa.yaml (if needed)
│   │   └── configmap.yaml
│   ├── database/
│   │   ├── deployment.yaml
│   │   ├── service.yaml
│   │   ├── pvc.yaml
│   │   └── secret.yaml
│   └── ingress.yaml (if needed)
└── README.md
```

### Chart.yaml Template

```yaml
apiVersion: v2
name: todo-app
description: A Helm chart for the Todo application
type: application
version: 0.1.0
appVersion: "1.0.0"
```

### values.yaml Template

```yaml
# Default values for todo-app

# Backend configuration
backend:
  image:
    repository: todo-backend
    tag: latest
    pullPolicy: IfNotPresent
  replicaCount: 1
  service:
    type: ClusterIP
    port: 8000
  resources:
    limits:
      cpu: 500m
      memory: 1Gi
    requests:
      cpu: 250m
      memory: 512Mi
  env:
    - name: DATABASE_URL
      valueFrom:
        secretKeyRef:
          name: todo-db-secret
          key: url
    - name: SECRET_KEY
      valueFrom:
        secretKeyRef:
          name: todo-backend-secret
          key: secret_key
  healthCheck:
    path: /health
    initialDelaySeconds: 10
    periodSeconds: 10

# Frontend configuration
frontend:
  image:
    repository: todo-frontend
    tag: latest
    pullPolicy: IfNotPresent
  replicaCount: 1
  service:
    type: NodePort
    port: 3002
    nodePort: 30002
  resources:
    limits:
      cpu: 300m
      memory: 512Mi
    requests:
      cpu: 100m
      memory: 256Mi
  env:
    - name: NEXT_PUBLIC_API_URL
      value: "http://todo-backend:8000"
  healthCheck:
    path: /health
    initialDelaySeconds: 15
    periodSeconds: 15

# AI Agent configuration
agent:
  image:
    repository: todo-agent
    tag: latest
    pullPolicy: IfNotPresent
  replicaCount: 1
  service:
    type: ClusterIP
    port: 8001
  resources:
    limits:
      cpu: 500m
      memory: 1Gi
    requests:
      cpu: 250m
      memory: 512Mi
  env:
    - name: BACKEND_URL
      value: "http://todo-backend:8000"
    - name: OPENAI_API_KEY
      valueFrom:
        secretKeyRef:
          name: todo-agent-secret
          key: openai_api_key
  healthCheck:
    path: /health
    initialDelaySeconds: 10
    periodSeconds: 10

# Database configuration
database:
  image:
    repository: postgres
    tag: 15
    pullPolicy: IfNotPresent
  replicaCount: 1
  service:
    type: ClusterIP
    port: 5432
  resources:
    limits:
      cpu: 500m
      memory: 1Gi
    requests:
      cpu: 250m
      memory: 512Mi
  persistence:
    enabled: true
    size: 10Gi
    storageClass: ""
  env:
    - name: POSTGRES_DB
      value: "todo_db"
    - name: POSTGRES_USER
      value: "todo_user"
    - name: POSTGRES_PASSWORD
      valueFrom:
        secretKeyRef:
          name: todo-db-secret
          key: password

# Global configurations
global:
  imagePullSecrets: []
  storageClass: ""
```

### Backend Deployment Template

**File:** `todo-app/templates/backend/deployment.yaml`

```yaml
apiVersion: apps/v1
kind: Deployment
metadata:
  name: {{ include "todo-app.backend.fullname" . }}
  labels:
    {{- include "todo-app.labels" . | nindent 4 }}
    app: todo-backend
spec:
  replicas: {{ .Values.backend.replicaCount }}
  selector:
    matchLabels:
      {{- include "todo-app.selectorLabels" . | nindent 6 }}
      app: todo-backend
  template:
    metadata:
      labels:
        {{- include "todo-app.selectorLabels" . | nindent 8 }}
        app: todo-backend
    spec:
      containers:
        - name: backend
          image: "{{ .Values.backend.image.repository }}:{{ .Values.backend.image.tag }}"
          imagePullPolicy: {{ .Values.backend.image.pullPolicy }}
          ports:
            - containerPort: 8000
              name: http
          env:
            {{- toYaml .Values.backend.env | nindent 12 }}
          resources:
            {{- toYaml .Values.backend.resources | nindent 12 }}
          livenessProbe:
            httpGet:
              path: {{ .Values.backend.healthCheck.path }}
              port: http
            initialDelaySeconds: {{ .Values.backend.healthCheck.initialDelaySeconds }}
            periodSeconds: {{ .Values.backend.healthCheck.periodSeconds }}
          readinessProbe:
            httpGet:
              path: {{ .Values.backend.healthCheck.path }}
              port: http
            initialDelaySeconds: {{ .Values.backend.healthCheck.initialDelaySeconds }}
            periodSeconds: {{ .Values.backend.healthCheck.periodSeconds }}
```

### Backend Service Template

**File:** `todo-app/templates/backend/service.yaml`

```yaml
apiVersion: v1
kind: Service
metadata:
  name: {{ include "todo-app.backend.fullname" . }}
  labels:
    {{- include "todo-app.labels" . | nindent 4 }}
    app: todo-backend
spec:
  type: {{ .Values.backend.service.type }}
  ports:
    - port: {{ .Values.backend.service.port }}
      targetPort: 8000
      protocol: TCP
      name: http
  selector:
    {{- include "todo-app.selectorLabels" . | nindent 4 }}
    app: todo-backend
```

---

## 🚀 DEPLOYMENT PHASE: Install and Verify

### Helm Installation Commands

```bash
# Add the kubectl-ai plugin for AI-assisted deployment
kubectl krew install ai

# Verify cluster connectivity
kubectl cluster-info
kubectl get nodes

# Build Docker images for all services
cd backend && docker build -t todo-backend:latest . && cd ..
cd frontend && docker build -t todo-frontend:latest . && cd ..
cd ai_agent && docker build -t todo-agent:latest . && cd ..

# Install the Helm chart
helm install todo-app ./todo-app

# Verify installation status
helm status todo-app

# Check all pods are running
kubectl get pods

# Check all services are available
kubectl get services

# Check deployments are ready
kubectl get deployments
```

### Verification Commands

```bash
# Check pod status
kubectl get pods -l app=todo-backend
kubectl get pods -l app=todo-frontend
kubectl get pods -l app=todo-agent
kubectl get pods -l app=todo-db

# Check service endpoints
kubectl get svc todo-app-backend
kubectl get svc todo-app-frontend
kubectl get svc todo-app-agent
kubectl get svc todo-app-database

# Check deployment status
kubectl rollout status deployment/todo-app-backend
kubectl rollout status deployment/todo-app-frontend
kubectl rollout status deployment/todo-app-agent
kubectl rollout status deployment/todo-app-database

# View application logs
kubectl logs -l app=todo-backend
kubectl logs -l app=todo-frontend
kubectl logs -l app=todo-agent
kubectl logs -l app=todo-db

# Test application connectivity
kubectl port-forward svc/todo-app-frontend 3002:3002 &
kubectl port-forward svc/todo-app-backend 8000:8000 &
kubectl port-forward svc/todo-app-agent 8001:8001 &
```

---

## 🔍 TROUBLESHOOTING PHASE: Identify and Resolve Issues

### Common Issues and Solutions

```bash
# If pods are not starting
kubectl describe pod <pod-name>

# If services are not accessible
kubectl describe svc <service-name>

# If deployments are not ready
kubectl describe deployment <deployment-name>

# Check resource limits
kubectl top nodes
kubectl top pods

# Use kubectl-ai for troubleshooting
kubectl ai "why is my todo-frontend pod in CrashLoopBackOff state?"
kubectl ai "show me logs from pods with label app=todo-backend"
kubectl ai "find pods with high CPU usage"
```

### Health Check Endpoints

```bash
# Backend health check
curl http://localhost:8000/health

# Frontend health check
curl http://localhost:3002/health

# Agent health check
curl http://localhost:8001/health
```

---

## 📊 MONITORING AND LOGGING

### Log Collection Commands

```bash
# View logs for all components
kubectl logs -l app=todo-backend --tail=100
kubectl logs -l app=todo-frontend --tail=100
kubectl logs -l app=todo-agent --tail=100
kubectl logs -l app=todo-db --tail=100

# Follow logs in real-time
kubectl logs -l app=todo-backend -f
kubectl logs -l app=todo-frontend -f
kubectl logs -l app=todo-agent -f
kubectl logs -l app=todo-db -f

# View logs for specific time range
kubectl logs -l app=todo-backend --since=1h
```

### Resource Monitoring

```bash
# Check resource usage
kubectl top nodes
kubectl top pods

# Check resource limits and requests
kubectl describe pod <pod-name>

# Monitor with kubectl-ai
kubectl ai "show me resource usage for all pods in default namespace"
kubectl ai "find pods consuming more than 80% of their CPU limit"
```

---

## 🔐 SECURITY IMPLEMENTATION

### Secret Management

```bash
# Create secrets for sensitive data
kubectl create secret generic todo-db-secret \
  --from-literal=url=postgresql://todo_user:password@todo-app-database:5432/todo_db \
  --from-literal=password=password

kubectl create secret generic todo-backend-secret \
  --from-literal=secret_key=your-super-secret-key

kubectl create secret generic todo-agent-secret \
  --from-literal=openai_api_key=your-openai-api-key
```

### Security Best Practices

- Use non-root users in containers
- Implement network policies
- Use RBAC for access control
- Encrypt secrets at rest
- Regular security scanning of images

---

## 🔄 UPDATING DEPLOYMENTS

### Rolling Updates

```bash
# Update image for backend
kubectl set image deployment/todo-app-backend backend=todo-backend:v2

# Check rollout status
kubectl rollout status deployment/todo-app-backend

# Undo rollout if needed
kubectl rollout undo deployment/todo-app-backend
```

### Helm Upgrade

```bash
# Update values.yaml with new configuration
# Then upgrade the release
helm upgrade todo-app .

# Or upgrade with custom values
helm upgrade todo-app . -f custom-values.yaml
```

---

## 🗂️ CLEANUP PROCEDURES

### Uninstall Helm Release

```bash
# Uninstall the Helm release
helm uninstall todo-app
```

### Delete All Resources

```bash
# Delete all resources created by the chart
kubectl delete -f todo-app/templates/
```

---

## 📚 ADDITIONAL RESOURCES

- [Kubernetes Documentation](https://kubernetes.io/docs/)
- [Helm Documentation](https://helm.sh/docs/)
- [Minikube Documentation](https://minikube.sigs.k8s.io/docs/)
- [Docker Documentation](https://docs.docker.com/)
- [kubectl-ai Documentation](https://github.com/sozercan/kubectl-ai)

---

## 🆘 TROUBLESHOOTING

### Common Issues

```bash
# If the Agent crashes, check logs:
kubectl logs -l app=todo-agent -f

# Check if images are properly loaded
minikube image ls | grep todo

# Check if services are properly exposed
kubectl get svc

# Check if deployments are running
kubectl get deployments

# Describe a specific pod for detailed information
kubectl describe pod <pod-name>
```

### AI-Assisted Troubleshooting

```bash
# Use kubectl-ai for troubleshooting
kubectl ai "why is my todo-frontend pod in CrashLoopBackOff state?"
kubectl ai "show me logs from pods with label app=todo-backend"
kubectl ai "find pods with high CPU usage"
```

---

## ✅ SUCCESS CRITERIA

Implementation is successful when:

- ✅ All Helm templates are created and validated
- ✅ Docker images are built for all services
- ✅ Helm chart installs without errors
- ✅ All pods are running and ready
- ✅ All services are accessible
- ✅ Application functionality verified end-to-end
- ✅ Health checks passing
- ✅ Security best practices implemented
- ✅ Documentation complete
- ✅ Troubleshooting procedures documented

---

**Document Status:** IMPLEMENTATION READY
**Last Updated:** January 5, 2026

