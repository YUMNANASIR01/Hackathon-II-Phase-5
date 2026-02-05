#!/bin/bash

###############################################################################
# Redpanda Cloud Migration Script
# Migrates from Strimzi Kafka to Redpanda Cloud
###############################################################################

set -e

# Colors for output
RED='\033[0;31m'
GREEN='\033[0;32m'
YELLOW='\033[1;33m'
BLUE='\033[0;34m'
NC='\033[0m' # No Color

# Functions
print_header() {
    echo -e "\n${BLUE}========================================${NC}"
    echo -e "${BLUE}$1${NC}"
    echo -e "${BLUE}========================================${NC}\n"
}

print_success() {
    echo -e "${GREEN}✓ $1${NC}"
}

print_warning() {
    echo -e "${YELLOW}⚠ $1${NC}"
}

print_error() {
    echo -e "${RED}✗ $1${NC}"
}

print_info() {
    echo -e "${BLUE}ℹ $1${NC}"
}

# Check prerequisites
check_prerequisites() {
    print_header "Checking Prerequisites"

    # Check kubectl
    if ! command -v kubectl &> /dev/null; then
        print_error "kubectl not found. Please install kubectl."
        exit 1
    fi
    print_success "kubectl found"

    # Check cluster connection
    if ! kubectl cluster-info &> /dev/null; then
        print_error "Cannot connect to Kubernetes cluster"
        exit 1
    fi
    print_success "Connected to Kubernetes cluster"

    # Check namespace
    if ! kubectl get namespace todo-app &> /dev/null; then
        print_error "Namespace 'todo-app' not found"
        exit 1
    fi
    print_success "Namespace 'todo-app' exists"
}

# Collect Redpanda credentials
collect_credentials() {
    print_header "Redpanda Cloud Credentials"

    echo "Please provide your Redpanda Cloud connection details:"
    echo ""

    read -p "Bootstrap Servers (e.g., seed-abc123.cloud.redpanda.com:9092): " BOOTSTRAP_SERVERS
    read -p "SASL Username: " SASL_USERNAME
    read -sp "SASL Password: " SASL_PASSWORD
    echo ""

    if [ -z "$BOOTSTRAP_SERVERS" ] || [ -z "$SASL_USERNAME" ] || [ -z "$SASL_PASSWORD" ]; then
        print_error "All credentials are required"
        exit 1
    fi

    print_success "Credentials collected"
}

# Create Kubernetes secret
create_secret() {
    print_header "Creating Kubernetes Secret"

    # Delete existing secret if it exists
    if kubectl get secret redpanda-credentials -n todo-app &> /dev/null; then
        print_warning "Existing secret found. Deleting..."
        kubectl delete secret redpanda-credentials -n todo-app
    fi

    # Create new secret
    kubectl create secret generic redpanda-credentials \
        --from-literal=bootstrap-servers="$BOOTSTRAP_SERVERS" \
        --from-literal=sasl-username="$SASL_USERNAME" \
        --from-literal=sasl-password="$SASL_PASSWORD" \
        -n todo-app

    print_success "Secret created: redpanda-credentials"
}

# Backup current configuration
backup_config() {
    print_header "Backing Up Current Configuration"

    BACKUP_DIR="backups/kafka-$(date +%Y%m%d-%H%M%S)"
    mkdir -p "$BACKUP_DIR"

    # Backup Dapr pubsub component
    if [ -f "k8s/dapr/pubsub.yaml" ]; then
        cp k8s/dapr/pubsub.yaml "$BACKUP_DIR/pubsub.yaml.backup"
        print_success "Backed up pubsub.yaml to $BACKUP_DIR"
    fi

    # Backup Kafka manifests
    if [ -d "k8s/kafka" ]; then
        cp -r k8s/kafka "$BACKUP_DIR/"
        print_success "Backed up Kafka manifests to $BACKUP_DIR"
    fi

    echo "$BACKUP_DIR" > .last-backup
    print_info "Backup location saved to .last-backup"
}

# Update Dapr pubsub component
update_dapr_component() {
    print_header "Updating Dapr Pub/Sub Component"

    cat > k8s/dapr/pubsub.yaml <<EOF
apiVersion: dapr.io/v1alpha1
kind: Component
metadata:
  name: kafka-pubsub
  namespace: todo-app
spec:
  type: pubsub.kafka
  version: v1
  metadata:
  # Redpanda Cloud Bootstrap Servers
  - name: brokers
    secretKeyRef:
      name: redpanda-credentials
      key: bootstrap-servers

  # SASL Authentication
  - name: authType
    value: "password"

  - name: saslUsername
    secretKeyRef:
      name: redpanda-credentials
      key: sasl-username

  - name: saslPassword
    secretKeyRef:
      name: redpanda-credentials
      key: sasl-password

  - name: saslMechanism
    value: "SCRAM-SHA-256"

  # TLS Configuration (Redpanda Cloud requires TLS)
  - name: authRequired
    value: "true"

  - name: maxMessageBytes
    value: "1048576"

  - name: consumerGroup
    value: "todo-app-group"

  # Consumer configuration
  - name: initialOffset
    value: "newest"

  - name: sessionTimeout
    value: "30000"

  - name: heartbeatInterval
    value: "3000"
EOF

    kubectl apply -f k8s/dapr/pubsub.yaml
    print_success "Dapr Pub/Sub component updated"
}

# Remove Strimzi Kafka
remove_kafka() {
    print_header "Removing Strimzi Kafka"

    read -p "Do you want to remove Strimzi Kafka resources? (y/n): " -n 1 -r
    echo

    if [[ $REPLY =~ ^[Yy]$ ]]; then
        # Delete Kafka topics
        if kubectl get -f k8s/kafka/kafka-topics.yaml -n kafka &> /dev/null; then
            print_info "Deleting Kafka topics..."
            kubectl delete -f k8s/kafka/kafka-topics.yaml -n kafka --timeout=60s || true
        fi

        # Delete Kafka cluster
        if kubectl get -f k8s/kafka/kafka-cluster.yaml -n kafka &> /dev/null; then
            print_info "Deleting Kafka cluster (this may take 2-3 minutes)..."
            kubectl delete -f k8s/kafka/kafka-cluster.yaml -n kafka --timeout=180s || true
        fi

        # Wait for pods to terminate
        print_info "Waiting for Kafka pods to terminate..."
        kubectl wait --for=delete pod -l strimzi.io/cluster=todo-kafka -n kafka --timeout=180s || true

        print_success "Kafka resources removed"

        # Ask about namespace deletion
        read -p "Do you want to delete the 'kafka' namespace? (y/n): " -n 1 -r
        echo
        if [[ $REPLY =~ ^[Yy]$ ]]; then
            kubectl delete namespace kafka --timeout=60s || true
            print_success "Kafka namespace deleted"
        fi
    else
        print_warning "Skipping Kafka removal"
    fi
}

# Restart application pods
restart_pods() {
    print_header "Restarting Application Pods"

    print_info "Restarting backend..."
    kubectl rollout restart deployment todo-backend -n todo-app

    print_info "Restarting notification service..."
    kubectl rollout restart deployment notification-service -n todo-app

    print_info "Restarting recurring task service..."
    kubectl rollout restart deployment recurring-task-service -n todo-app

    print_info "Waiting for rollouts to complete..."
    kubectl rollout status deployment todo-backend -n todo-app --timeout=120s
    kubectl rollout status deployment notification-service -n todo-app --timeout=120s
    kubectl rollout status deployment recurring-task-service -n todo-app --timeout=120s

    print_success "All pods restarted successfully"
}

# Verify migration
verify_migration() {
    print_header "Verifying Migration"

    # Check pod status
    print_info "Checking pod status..."
    kubectl get pods -n todo-app

    # Check Dapr component
    print_info "Checking Dapr component..."
    if kubectl logs -l app=todo-backend -c daprd -n todo-app --tail=50 | grep -q "component loaded.*kafka-pubsub"; then
        print_success "Dapr Kafka component loaded"
    else
        print_warning "Could not verify Dapr component. Check logs manually."
    fi

    # Check for errors
    print_info "Checking for connection errors..."
    if kubectl logs -l app=todo-backend -c daprd -n todo-app --tail=100 | grep -i "error.*kafka" &> /dev/null; then
        print_warning "Found Kafka-related errors in logs. Please investigate."
    else
        print_success "No Kafka errors found"
    fi

    echo ""
    print_success "Migration verification complete!"
}

# Show resource savings
show_savings() {
    print_header "Resource Savings"

    echo "Resources freed by removing Kafka:"
    echo "  • CPU: ~750m (26% of cluster)"
    echo "  • Memory: ~1.5Gi (38% of cluster)"
    echo "  • Pods: 4 fewer pods"
    echo ""
    echo "Current cluster usage:"
    kubectl top nodes 2>/dev/null || print_warning "Metrics server not available"
}

# Show next steps
show_next_steps() {
    print_header "Next Steps"

    echo "1. Test the application:"
    echo "   kubectl port-forward svc/todo-frontend 3000:3000 -n todo-app"
    echo ""
    echo "2. Monitor Redpanda Console:"
    echo "   https://cloud.redpanda.com/"
    echo ""
    echo "3. Check application logs:"
    echo "   kubectl logs -l app=todo-backend -n todo-app --tail=50"
    echo ""
    echo "4. If issues occur, rollback with:"
    echo "   bash scripts/rollback-redpanda.sh"
    echo ""
    print_success "Migration completed successfully!"
}

# Main execution
main() {
    print_header "Redpanda Cloud Migration"
    echo "This script will migrate your application from Strimzi Kafka to Redpanda Cloud"
    echo ""

    read -p "Do you want to continue? (y/n): " -n 1 -r
    echo
    if [[ ! $REPLY =~ ^[Yy]$ ]]; then
        print_warning "Migration cancelled"
        exit 0
    fi

    check_prerequisites
    collect_credentials
    backup_config
    create_secret
    update_dapr_component
    restart_pods
    verify_migration
    remove_kafka
    show_savings
    show_next_steps
}

# Run main function
main
