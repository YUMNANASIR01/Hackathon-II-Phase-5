#!/bin/bash

###############################################################################
# Redpanda Rollback Script
# Rolls back from Redpanda Cloud to Strimzi Kafka
###############################################################################

set -e

# Colors
RED='\033[0;31m'
GREEN='\033[0;32m'
YELLOW='\033[1;33m'
BLUE='\033[0;34m'
NC='\033[0m'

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

# Find backup
find_backup() {
    print_header "Finding Backup"

    if [ -f ".last-backup" ]; then
        BACKUP_DIR=$(cat .last-backup)
        if [ -d "$BACKUP_DIR" ]; then
            print_success "Found backup: $BACKUP_DIR"
            return 0
        fi
    fi

    # Look for most recent backup
    BACKUP_DIR=$(ls -td backups/kafka-* 2>/dev/null | head -1)
    if [ -n "$BACKUP_DIR" ]; then
        print_success "Found backup: $BACKUP_DIR"
        return 0
    fi

    print_error "No backup found. Cannot rollback."
    exit 1
}

# Restore Dapr component
restore_dapr_component() {
    print_header "Restoring Dapr Pub/Sub Component"

    if [ -f "$BACKUP_DIR/pubsub.yaml.backup" ]; then
        cp "$BACKUP_DIR/pubsub.yaml.backup" k8s/dapr/pubsub.yaml
        kubectl apply -f k8s/dapr/pubsub.yaml
        print_success "Dapr component restored"
    else
        print_error "Backup file not found: $BACKUP_DIR/pubsub.yaml.backup"
        exit 1
    fi
}

# Reinstall Kafka
reinstall_kafka() {
    print_header "Reinstalling Strimzi Kafka"

    # Create kafka namespace
    kubectl create namespace kafka --dry-run=client -o yaml | kubectl apply -f -

    # Install Strimzi operator
    print_info "Installing Strimzi operator..."
    kubectl create -f 'https://strimzi.io/install/latest?namespace=kafka' -n kafka || true

    # Wait for operator
    print_info "Waiting for Strimzi operator..."
    kubectl wait --for=condition=ready pod -l name=strimzi-cluster-operator -n kafka --timeout=120s

    # Deploy Kafka cluster
    if [ -f "$BACKUP_DIR/kafka/kafka-cluster.yaml" ]; then
        print_info "Deploying Kafka cluster..."
        kubectl apply -f "$BACKUP_DIR/kafka/kafka-cluster.yaml" -n kafka
    else
        print_info "Using default Kafka cluster configuration..."
        kubectl apply -f k8s/kafka/kafka-cluster.yaml -n kafka
    fi

    # Wait for Kafka
    print_info "Waiting for Kafka cluster (this may take 3-5 minutes)..."
    kubectl wait --for=condition=ready kafka/todo-kafka -n kafka --timeout=300s

    # Deploy topics
    if [ -f "$BACKUP_DIR/kafka/kafka-topics.yaml" ]; then
        print_info "Creating Kafka topics..."
        kubectl apply -f "$BACKUP_DIR/kafka/kafka-topics.yaml" -n kafka
    else
        kubectl apply -f k8s/kafka/kafka-topics.yaml -n kafka
    fi

    print_success "Kafka reinstalled successfully"
}

# Restart pods
restart_pods() {
    print_header "Restarting Application Pods"

    kubectl rollout restart deployment todo-backend -n todo-app
    kubectl rollout restart deployment notification-service -n todo-app
    kubectl rollout restart deployment recurring-task-service -n todo-app

    print_info "Waiting for rollouts..."
    kubectl rollout status deployment todo-backend -n todo-app --timeout=120s
    kubectl rollout status deployment notification-service -n todo-app --timeout=120s
    kubectl rollout status deployment recurring-task-service -n todo-app --timeout=120s

    print_success "Pods restarted"
}

# Verify rollback
verify_rollback() {
    print_header "Verifying Rollback"

    # Check Kafka pods
    print_info "Checking Kafka pods..."
    kubectl get pods -n kafka

    # Check app pods
    print_info "Checking application pods..."
    kubectl get pods -n todo-app

    # Check Dapr component
    if kubectl logs -l app=todo-backend -c daprd -n todo-app --tail=50 | grep -q "component loaded.*kafka-pubsub"; then
        print_success "Dapr component loaded"
    else
        print_warning "Could not verify Dapr component"
    fi

    print_success "Rollback verification complete"
}

# Cleanup Redpanda resources
cleanup_redpanda() {
    print_header "Cleaning Up Redpanda Resources"

    read -p "Do you want to delete Redpanda credentials secret? (y/n): " -n 1 -r
    echo
    if [[ $REPLY =~ ^[Yy]$ ]]; then
        kubectl delete secret redpanda-credentials -n todo-app || true
        print_success "Redpanda credentials deleted"
    fi
}

# Main
main() {
    print_header "Redpanda Rollback"
    echo "This script will rollback from Redpanda Cloud to Strimzi Kafka"
    echo ""

    read -p "Do you want to continue? (y/n): " -n 1 -r
    echo
    if [[ ! $REPLY =~ ^[Yy]$ ]]; then
        print_warning "Rollback cancelled"
        exit 0
    fi

    find_backup
    restore_dapr_component
    reinstall_kafka
    restart_pods
    verify_rollback
    cleanup_redpanda

    print_header "Rollback Complete"
    print_success "Successfully rolled back to Strimzi Kafka"
}

main
