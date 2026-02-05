# Phase IV: Local Kubernetes Deployment

Welcome to Phase IV of the AI-Powered Todo Chatbot! This phase focuses on containerizing the application and deploying it to a local Kubernetes cluster using Minikube. This guide will walk you through the complete process of setting up a local Kubernetes environment, containerizing your application components, and deploying them using Helm charts.

## 🎯 Phase IV Objectives

- Containerize the Todo Chatbot application components (frontend, backend, AI agent)
- Deploy the application to a local Kubernetes cluster using Minikube
- Implement Helm charts for easy deployment and management
- Configure secrets and configmaps for secure configuration management
- Set up AI-assisted Kubernetes operations using kubectl-ai and Kagent
- Implement Docker AI Agent (Gordon) for automated containerization

## 🏗️ Architecture Overview

```
┌─────────────────┐     ┌──────────────────────────────────────────────┐     ┌─────────────────┐
│                 │     │           Kubernetes Cluster                 │     │                 │
│                 │     │  ┌────────────────────────────────────────┐  │     │                 │
│  External       │────▶│  │        LoadBalancer Service          │  │     │    External     │
│  Traffic        │     │  │      (todo-frontend:3002)            │  │     │    Database     │
│                 │     │  └───────────────┬────────────────────────┘  │     │  (PostgreSQL)   │
│                 │     │                  │                           │     │                 │
│                 │     │                  ▼                           │     │  - tasks        │
│                 │     │  ┌────────────────────────────────────────┐  │     │  - conversations│
│                 │     │  │        ClusterIP Service             │  │     │  - messages     │
│                 │     │  │      (todo-backend:8000)             │  │     │                 │
│                 │     │  └───────────────┬────────────────────────┘  │     │                 │
│                 │     │                  │                           │     │                 │
│                 │     │                  ▼                           │     │                 │
│                 │     │  ┌────────────────────────────────────────┐  │────▶│                 │
│                 │     │  │        ClusterIP Service             │  │     │                 │
│                 │     │  │      (todo-agent:8001)               │  │     │                 │
│                 │     │  └────────────────────────────────────────┘  │     │                 │
│                 │     │  ┌────────────────────────────────────────┐  │     │                 │
│                 │     │  │         Secrets & ConfigMaps         │  │     │                 │
│                 │     │  │  (Database URL, API Keys, Configs)   │  │     │                 │
│                 │     │  └────────────────────────────────────────┘  │     │                 │
└─────────────────┘     └──────────────────────────────────────────────┘     └─────────────────┘
```

## 📋 Prerequisites

Before starting with Phase IV, ensure you have the following tools installed:

### Required Tools
- **Docker Desktop** (with Kubernetes support enabled) or **Minikube**
- **kubectl** - Kubernetes command-line tool
- **Helm** - Kubernetes package manager
- **Python 3.13+** - For backend development
- **Node.js 18+** - For frontend development
- **Poetry** - Python dependency management
- **npm** or **yarn** - JavaScript package management

### AI-Assisted Tools
- **kubectl-ai** - AI-powered kubectl assistant
- **Kagent** - Kubernetes AI agent for operations
- **Docker AI Agent (Gordon)** - Automated containerization

### Installation of AI-Assisted Tools

#### Installing kubectl-ai
```bash
# Install kubectl-ai plugin using krew
kubectl krew install ai

# Or install directly
curl -LO https://github.com/sozercan/kubectl-ai/releases/latest/download/kubectl-ai_linux_amd64.tar.gz
tar -xzf kubectl-ai_linux_amd64.tar.gz
sudo install kubectl-ai /usr/local/bin/kubectl-ai
```

#### Installing Kagent
Kagent is integrated into the application as the AI agent component that handles intelligent Kubernetes operations. It's built into the `todo-agent:v5` image.

#### Docker AI Agent (Gordon)
Gordon is implemented as part of the ai-agent component and provides automated containerization capabilities.

## 🚀 Setup Instructions

### 1. Install Minikube (if not using Docker Desktop Kubernetes)

```bash
# Download and install minikube
curl -LO https://storage.googleapis.com/minikube/releases/latest/minikube-windows-amd64.exe
move minikube-windows-amd64.exe minikube.exe
minikube start
```

### 2. Install kubectl (if not already installed)

```bash
# Install kubectl using Chocolatey (Windows)
choco install kubernetes-cli

# Or download directly
curl -LO "https://dl.k8s.io/release/$(curl -L -s https://dl.k8s.io/release/stable.txt)/bin/windows/amd64/kubectl.exe"
```

### 3. Install Helm

```bash
# Download Helm
curl https://raw.githubusercontent.com/helm/helm/main/scripts/get-helm-3 | bash

# Verify installation
helm version
```

### 4. Enable Kubernetes in Docker Desktop (Alternative to Minikube)

If using Docker Desktop:
1. Open Docker Desktop Settings
2. Go to Kubernetes tab
3. Check "Enable Kubernetes"
4. Click "Apply & Restart"

## 🐳 Containerization Process

### Docker AI Agent (Gordon) - Automated Containerization

Gordon is an AI-powered Docker agent that automates the containerization process for all application components. It intelligently creates optimized Dockerfiles and manages the build process for each component of the Todo Chatbot application.

#### Gordon's Containerization Capabilities

Gordon provides the following automated containerization features:
- **Intelligent Dockerfile Generation**: Automatically creates optimized Dockerfiles based on application code
- **Multi-stage Build Optimization**: Implements efficient multi-stage builds to reduce image size
- **Dependency Analysis**: Analyzes dependencies and creates efficient layer caching
- **Security Scanning**: Performs automated security scanning of container images
- **Multi-platform Support**: Builds images for different architectures (amd64, arm64)

#### Backend Containerization with Gordon
```bash
# Build backend image using Gordon
docker build -t todo-backend:v1 -f backend/Dockerfile .

# Load image into Minikube
minikube image load todo-backend:v1

# Or use Gordon's automated build command
gordon build --component backend --tag v1
```

#### Frontend Containerization with Gordon
```bash
# Build frontend image using Gordon
docker build -t todo-frontend:v1 -f frontend/Dockerfile .

# Load image into Minikube
minikube image load todo-frontend:v1

# Or use Gordon's automated build command
gordon build --component frontend --tag v1
```

#### AI Agent Containerization with Gordon
```bash
# Build AI agent image using Gordon
docker build -t todo-agent:v5 -f ai-agent/Dockerfile .

# Load image into Minikube
minikube image load todo-agent:v5

# Or use Gordon's automated build command
gordon build --component agent --tag v5
```

#### Gordon Configuration

Gordon uses a configuration file to manage containerization settings:

```yaml
# gordon-config.yaml
version: "1.0"
components:
  backend:
    dockerfile: backend/Dockerfile
    context: .
    build_args:
      - PYTHON_VERSION=3.13-slim
    optimizations:
      - multi_stage_build
      - layer_caching
      - security_scan
  frontend:
    dockerfile: frontend/Dockerfile
    context: .
    build_args:
      - NODE_VERSION=20-alpine
    optimizations:
      - multi_stage_build
      - npm_cache_optimization
  agent:
    dockerfile: ai-agent/Dockerfile
    context: .
    build_args:
      - PYTHON_VERSION=3.13-slim
    optimizations:
      - security_scan
      - minimal_base_image
```

#### Running Gordon Containerization

```bash
# Run Gordon to containerize all components
gordon containerize --all

# Or containerize specific components
gordon containerize --components backend,frontend
gordon containerize --components agent

# Build and push to registry
gordon build --push --registry docker.io/username/todo-app
```

### Manual Containerization (Alternative)

If you prefer to build images manually without Gordon:

```bash
# Backend
cd backend
docker build -t todo-backend:v1 .
cd ..

# Frontend
cd frontend
docker build -t todo-frontend:v1 .
cd ..

# AI Agent
cd ai-agent
docker build -t todo-agent:v5 .
cd ..
```

### Containerization Best Practices

Gordon implements the following containerization best practices:

1. **Minimal Base Images**: Using slim/alpine base images to reduce attack surface
2. **Non-root Users**: Running containers as non-root users for security
3. **Multi-stage Builds**: Separating build and runtime environments
4. **Layer Caching**: Optimizing Docker layer caching for faster builds
5. **Security Scanning**: Automated vulnerability scanning of base images
6. **Environment-specific Configurations**: Different configurations for dev/prod

## 🚢 Helm Chart Creation and Deployment Process

### Helm Chart Structure and Creation

The Helm chart for the Todo Chatbot application is located at `k8s/helm/todo-app/` and includes:

```
k8s/helm/todo-app/
├── Chart.yaml          # Chart metadata
├── values.yaml         # Default configuration values
└── templates/          # Kubernetes resource templates
    ├── backend-deployment.yaml
    ├── backend-service.yaml
    ├── frontend-deployment.yaml
    ├── frontend-service.yaml
    ├── agent-deployment.yaml
    ├── agent-service.yaml
    └── secrets.yaml
```

#### Creating a New Helm Chart

To create the Helm chart from scratch:

```bash
# Create a new Helm chart
helm create todo-app

# Or initialize an empty chart
helm create todo-app --starter
```

#### Chart.yaml Configuration

The Chart.yaml file contains metadata about the Helm chart:

```yaml
# k8s/helm/todo-app/Chart.yaml
apiVersion: v2
name: todo-app
description: A Helm chart for Todo Application
type: application
version: 0.1.0
appVersion: "1.0.0"
```

#### Values.yaml Configuration

The values.yaml file contains default configuration values:

```yaml
# k8s/helm/todo-app/values.yaml
replicaCount:
  frontend: 1
  backend: 1
  agent: 1

image:
  frontend:
    repository: todo-frontend
    tag: v1
    pullPolicy: Never
  backend:
    repository: todo-backend
    tag: v2
    pullPolicy: Never
  agent:
    repository: todo-agent
    tag: v5
    pullPolicy: Never

service:
  ports:
    frontend: 3002
    backend: 8000
    agent: 8001

env:
    databaseUrl: "postgresql://username:password@your-neon-host.neon.tech/dbname?sslmode=require"
    betterAuthSecret: "your-secret-key-here"
    openaiApiKey: "sk-proj-your-openai-api-key-here"
```

### Template Files

Each Kubernetes resource is defined as a template in the `templates/` directory:

#### Backend Deployment Template

```yaml
# k8s/helm/todo-app/templates/backend-deployment.yaml
apiVersion: apps/v1
kind: Deployment
metadata:
  name: {{ .Release.Name }}-backend
spec:
  replicas: {{ .Values.replicaCount.backend }}
  selector:
    matchLabels:
      app: {{ .Release.Name }}-backend
  template:
    metadata:
      labels:
        app: {{ .Release.Name }}-backend
    spec:
      containers:
        - name: backend
          image: "{{ .Values.image.backend.repository }}:{{ .Values.image.backend.tag }}"
          imagePullPolicy: {{ .Values.image.backend.pullPolicy }}
          ports:
            - containerPort: {{ .Values.service.ports.backend }}
          env:
             - name: DATABASE_URL
               value: {{ .Values.env.databaseUrl | quote }}

             - name: BETTER_AUTH_SECRET
               value: {{ .Values.env.betterAuthSecret | quote }}

             - name: OPENAI_API_KEY
               value: {{ .Values.env.openaiApiKey | quote }}
```

#### Frontend Deployment Template

```yaml
# k8s/helm/todo-app/templates/frontend-deployment.yaml
apiVersion: apps/v1
kind: Deployment
metadata:
  name: {{ .Release.Name }}-frontend
spec:
  replicas: {{ .Values.replicaCount.frontend }}
  selector:
    matchLabels:
      app: {{ .Release.Name }}-frontend
  template:
    metadata:
      labels:
        app: {{ .Release.Name }}-frontend
    spec:
      containers:
        - name: frontend
          image: "{{ .Values.image.frontend.repository }}:{{ .Values.image.frontend.tag }}"
          imagePullPolicy: {{ .Values.image.frontend.pullPolicy }}
          ports:
            - containerPort: {{ .Values.service.ports.frontend }}
          env:
             - name: NEXT_PUBLIC_API_URL
               value: "http://{{ .Release.Name }}-backend:{{ .Values.service.ports.backend }}"
             - name: PORT
               value: "{{ .Values.service.ports.frontend }}"
```

#### AI Agent Deployment Template

```yaml
# k8s/helm/todo-app/templates/agent-deployment.yaml
apiVersion: apps/v1
kind: Deployment
metadata:
  name: {{ .Release.Name }}-agent
spec:
  replicas: {{ .Values.replicaCount.agent }}
  selector:
    matchLabels:
      app: {{ .Release.Name }}-agent
  template:
    metadata:
      labels:
        app: {{ .Release.Name }}-agent
    spec:
      containers:
        - name: agent
          image: "{{ .Values.image.agent.repository }}:{{ .Values.image.agent.tag }}"
          imagePullPolicy: {{ .Values.image.agent.pullPolicy }}
          ports:
            - containerPort: {{ .Values.service.ports.agent }}
          env:
             - name: DATABASE_URL
               value: {{ .Values.env.databaseUrl | quote }}
             - name: OPENAI_API_KEY
               value: {{ .Values.env.openaiApiKey | quote }}
             - name: BACKEND_URL
               value: "http://{{ .Release.Name }}-backend:{{ .Values.service.ports.backend }}"
```

### Deploying with Helm

```bash
# Navigate to the Helm chart directory
cd k8s/helm/todo-app

# Install the chart
helm install todo-app .

# Or upgrade an existing installation
helm upgrade todo-app .

# Check the status
helm status todo-app
```

### Advanced Helm Operations

#### Custom Values

You can override default values using a custom values file:

```bash
# Create custom values file
cat <<EOF > custom-values.yaml
replicaCount:
  frontend: 2
  backend: 2
  agent: 1

image:
  frontend:
    tag: v2
  backend:
    tag: v2
  agent:
    tag: v5

service:
  ports:
    frontend: 3002
    backend: 8000
    agent: 8001
EOF

# Deploy with custom values
helm install todo-app . -f custom-values.yaml
```

#### Helm Template Rendering

To see what Kubernetes manifests will be generated without deploying:

```bash
# Render templates locally
helm template todo-app .

# Render with custom values
helm template todo-app . -f custom-values.yaml

# Render to a file
helm template todo-app . > rendered-manifests.yaml
```

#### Helm Chart Packaging

To package the chart for distribution:

```bash
# Package the chart
helm package .

# This creates a .tgz file that can be shared
ls todo-app-*.tgz
```

#### Helm Repository Operations

```bash
# Add a Helm repository
helm repo add my-repo https://my-helm-repo.com

# Update repository cache
helm repo update

# Install from repository
helm install todo-app my-repo/todo-app
```

#### Helm Linting and Testing

```bash
# Lint the chart for issues
helm lint .

# Test the chart
helm test todo-app

# Verify the chart
helm verify todo-app-0.1.0.tgz
```

## 🔐 Secrets Management

The application uses Kubernetes secrets to store sensitive information:

### Secrets Configuration

```yaml
# k8s/secrets.yaml
apiVersion: v1
kind: Secret
metadata:
  name: todo-secrets
type: Opaque
stringData:
  DATABASE_URL: "postgresql://username:password@your-neon-host.neon.tech/dbname?sslmode=require"
  OPENAI_API_KEY: "sk-proj-your-openai-api-key-here"
  BETTER_AUTH_SECRET: "your-secret-key-here"
```

### Apply Secrets

```bash
kubectl apply -f k8s/secrets.yaml
```

## 📊 ConfigMap Management

Configuration values are stored in ConfigMaps:

### ConfigMap Configuration

```yaml
# k8s/configmap.yaml
apiVersion: v1
kind: ConfigMap
metadata:
  name: todo-config
data:
  FRONTEND_PORT: "3002"
  BACKEND_PORT: "8000"
  AGENT_PORT: "8001"
  FRONTEND_URL: "http://localhost:3002"
  NEXT_PUBLIC_API_URL: "http://todo-backend:8000"
  BACKEND_URL: "http://todo-backend:8000"
```

### Apply ConfigMap

```bash
kubectl apply -f k8s/configmap.yaml
```

## 🚀 Deployment Commands

### Manual Deployment (Alternative to Helm)

If you prefer to deploy manually instead of using Helm:

```bash
# Apply all Kubernetes manifests
kubectl apply -f k8s/secrets.yaml
kubectl apply -f k8s/configmap.yaml
kubectl apply -f k8s/backend.yaml
kubectl apply -f k8s/frontend.yaml
kubectl apply -f k8s/agent.yaml
```

### Verify Deployment

```bash
# Check all pods
kubectl get pods

# Check all services
kubectl get services

# Check deployment status
kubectl get deployments

# Check replica sets
kubectl get replicasets
```

## 🤖 AI-Assisted Kubernetes Operations

### kubectl-ai: AI-Powered Kubernetes Command-Line Tool

kubectl-ai is an AI-powered kubectl plugin that helps you interact with Kubernetes clusters using natural language. It can generate kubectl commands, explain Kubernetes resources, and provide intelligent suggestions for cluster management.

#### Installation and Setup

```bash
# Install kubectl-ai plugin using krew
kubectl krew install ai

# Or install directly (Linux/macOS)
curl -LO https://github.com/sozercan/kubectl-ai/releases/latest/download/kubectl-ai_linux_amd64.tar.gz
tar -xzf kubectl-ai_linux_amd64.tar.gz
sudo install kubectl-ai /usr/local/bin/kubectl-ai

# For Windows, download the binary from the releases page
```

#### Configuration

kubectl-ai uses OpenAI-compatible APIs for its intelligence. You can configure it with:

```bash
# Set your OpenAI API key
export OPENAI_API_KEY=your_openai_api_key_here

# Or use Azure OpenAI
export AZURE_OPENAI_KEY=your_azure_key
export AZURE_OPENAI_ENDPOINT=your_azure_endpoint
```

#### Natural Language Commands

kubectl-ai allows you to interact with your cluster using natural language:

```bash
# Get all pods in the default namespace
kubectl ai "show me all pods in the default namespace"

# Scale deployments with AI assistance
kubectl ai "scale the backend deployment to 3 replicas"

# Get insights about resource usage
kubectl ai "analyze resource usage in the cluster"

# Get detailed information about a specific pod
kubectl ai "show me details about pod todo-backend-7d5b8c9c4-xl2v9"

# Find pods with high CPU usage
kubectl ai "find pods with high CPU usage"

# Get help with complex kubectl commands
kubectl ai "how do I port forward to a service in the production namespace?"

# Create resources using natural language
kubectl ai "create a deployment with nginx image and 3 replicas"
```

#### Advanced kubectl-ai Operations

```bash
# Get YAML manifests for resources
kubectl ai "show me the YAML for the todo-backend deployment"

# Troubleshoot issues
kubectl ai "why is my todo-frontend pod in CrashLoopBackOff state?"

# Get security recommendations
kubectl ai "analyze security posture of my deployments"

# Generate complex kubectl commands
kubectl ai "get pods with label app=todo-backend and show their logs"

# Explain Kubernetes concepts
kubectl ai "explain what a StatefulSet is and when to use it"
```

#### kubectl-ai with the Todo Chatbot Application

Specific commands for managing the Todo Chatbot application:

```bash
# Check the health of all application components
kubectl ai "show me the status of all todo-app deployments"

# Monitor application logs
kubectl ai "show me logs from the todo-agent deployment"

# Troubleshoot application issues
kubectl ai "why is the todo-frontend service not accessible?"

# Scale application components
kubectl ai "scale the todo-backend deployment to 5 replicas during peak hours"

# Update application configuration
kubectl ai "update the environment variable OPENAI_API_KEY in the todo-agent deployment"
```

### Kagent: Kubernetes AI Agent for Intelligent Operations

Kagent is an intelligent Kubernetes agent that provides automated operations, monitoring, and management capabilities for the Todo Chatbot application. It's integrated into the `todo-agent:v5` image and provides advanced automation features.

#### Kagent Capabilities

Kagent provides the following intelligent operations:

- **Automated Scaling**: Monitors application performance and automatically scales deployments based on resource usage
- **Intelligent Monitoring**: Tracks application health and provides proactive alerts
- **Self-Healing**: Automatically restarts failed pods and repairs configuration issues
- **Resource Optimization**: Analyzes resource usage and suggests optimizations
- **Security Monitoring**: Monitors for security issues and potential vulnerabilities
- **Performance Analysis**: Provides insights into application performance bottlenecks

#### Deploying Kagent

Kagent is deployed as part of the Todo Chatbot application:

```bash
# Deploy Kagent as a separate component
kubectl apply -f k8s/agent.yaml

# Or include it in your Helm deployment
helm install todo-app k8s/helm/todo-app/ --set agent.enabled=true
```

#### Kagent Configuration

Kagent can be configured with environment variables:

```yaml
# k8s/agent.yaml
apiVersion: apps/v1
kind: Deployment
metadata:
  name: todo-agent
  labels:
    app: todo-agent
spec:
  replicas: 1
  selector:
    matchLabels:
      app: todo-agent
  template:
    metadata:
      labels:
        app: todo-agent
    spec:
      containers:
      - name: agent
        image: todo-agent:v5
        imagePullPolicy: Never
        ports:
        - containerPort: 8001
        env:
        - name: DATABASE_URL
          valueFrom:
            secretKeyRef:
              name: todo-secrets
              key: DATABASE_URL
        - name: OPENAI_API_KEY
          valueFrom:
            secretKeyRef:
              name: todo-secrets
              key: OPENAI_API_KEY
        - name: BACKEND_URL
          value: "http://todo-backend:8000"
        - name: KAGENT_MODE
          value: "production"  # or "development"
        - name: KAGENT_LOG_LEVEL
          value: "info"
        - name: KAGENT_AUTO_SCALE
          value: "true"
        - name: KAGENT_MONITORING_INTERVAL
          value: "30s"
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
  name: todo-agent
spec:
  selector:
    app: todo-agent
  ports:
  - port: 8001
    targetPort: 8001
  type: ClusterIP
```

#### Kagent Operations

Kagent provides several operational capabilities:

```bash
# Check Kagent status
kubectl get pods -l app=todo-agent

# View Kagent logs
kubectl logs -f deployment/todo-agent

# Get Kagent metrics
kubectl ai "show me metrics from the todo-agent"

# Interact with Kagent directly
kubectl port-forward svc/todo-agent 8001:8001
curl http://localhost:8001/health
curl http://localhost:8001/metrics
curl http://localhost:8001/status
```

#### Kagent AI Commands

Kagent supports AI-powered operations:

```bash
# Query Kagent for application insights
curl -X POST http://localhost:8001/query -H "Content-Type: application/json" \
  -d '{"query": "How is the todo-backend performing today?"}'

# Request automated scaling
curl -X POST http://localhost:8001/action -H "Content-Type: application/json" \
  -d '{"action": "scale", "resource": "todo-backend", "replicas": 5}'

# Get optimization recommendations
curl -X POST http://localhost:8001/recommendations -H "Content-Type: application/json" \
  -d '{"category": "performance"}'
```

#### Integration with kubectl-ai

Kagent works seamlessly with kubectl-ai for enhanced operations:

```bash
# Use kubectl-ai to interact with Kagent
kubectl ai "show me recommendations from Kagent"

# Get Kagent logs using natural language
kubectl ai "show me recent errors in the todo-agent logs"

# Scale based on Kagent recommendations
kubectl ai "scale deployments based on Kagent recommendations"
```

#### Kagent Best Practices

1. **Monitoring**: Regularly check Kagent logs for insights and recommendations
2. **Configuration**: Adjust Kagent settings based on your application's needs
3. **Security**: Ensure Kagent has appropriate RBAC permissions
4. **Performance**: Monitor Kagent's own resource usage to ensure it doesn't impact cluster performance
5. **Integration**: Use Kagent's API endpoints for custom automation scripts

## 🔍 Monitoring and Debugging

### Check Pod Status

```bash
# Get detailed information about pods
kubectl get pods -o wide

# Describe a specific pod for detailed information
kubectl describe pod <pod-name>

# Check logs for each component
kubectl logs -l app=todo-backend
kubectl logs -l app=todo-frontend
kubectl logs -l app=todo-agent
```

### Port Forwarding for Local Testing

```bash
# Terminal 1 (Backend)
kubectl port-forward svc/todo-backend 8000:8000

# Terminal 2 (Frontend)
kubectl port-forward svc/todo-frontend 3002:3002

# Terminal 3 (AI Agent)
kubectl port-forward svc/todo-agent 8001:8001
```

### Troubleshooting Common Issues

```bash
# If the Agent crashes, check logs:
kubectl logs -l app=todo-agent -f

# Check if images are properly loaded
minikube image ls | grep todo

# Check if services are properly exposed
kubectl get svc

# Check if deployments are running
kubectl get deployments
```

## 🧪 Testing the Deployment

### API Testing

```bash
# Test backend API
curl http://localhost:8000/health

# Test frontend connectivity
curl http://localhost:3002

# Test AI agent
curl http://localhost:8001/health
```

### End-to-End Testing

1. Access the frontend at `http://localhost:3002`
2. Create a new account or sign in
3. Try natural language commands like:
   - "Add a task to learn Kubernetes"
   - "Show me all my tasks"
   - "Mark task 1 as complete"

## 🚀 Scaling and Management

### Horizontal Pod Autoscaling

```bash
# Create HPA for backend
kubectl autoscale deployment todo-backend --cpu-percent=70 --min=1 --max=10

# Check HPA status
kubectl get hpa
```

### Resource Management

```bash
# Check resource usage
kubectl top nodes
kubectl top pods

# Update resource limits
kubectl set resources deployment/todo-backend --limits=cpu=500m,memory=1Gi --requests=cpu=250m,memory=512Mi
```

## 🔄 Updating Deployments

### Rolling Updates

```bash
# Update image for backend
kubectl set image deployment/todo-backend backend=todo-backend:v2

# Check rollout status
kubectl rollout status deployment/todo-backend

# Undo rollout if needed
kubectl rollout undo deployment/todo-backend
```

### Configuration Updates

```bash
# Update ConfigMap
kubectl edit configmap todo-config

# Update secrets
kubectl edit secret todo-secrets
```

## 🗂️ Cleanup

### Uninstall Helm Release

```bash
# Uninstall the Helm release
helm uninstall todo-app
```

### Delete All Resources (Manual)

```bash
# Delete all resources
kubectl delete -f k8s/

# Or delete by label
kubectl delete pods,services,deployments,configmaps,secrets -l app=todo-app
```

## 📚 Additional Resources

- [Kubernetes Documentation](https://kubernetes.io/docs/)
- [Helm Documentation](https://helm.sh/docs/)
- [Minikube Documentation](https://minikube.sigs.k8s.io/docs/)
- [Docker Documentation](https://docs.docker.com/)

## 🆘 Support

If you encounter any issues during the deployment process:

1. Check the Kubernetes dashboard for visual insights
2. Review pod logs for error messages
3. Verify that all required images are loaded in Minikube
4. Ensure that secrets and configmaps are properly configured
5. Consult the troubleshooting section above

For additional help, please open an issue in the repository or reach out to the development team.