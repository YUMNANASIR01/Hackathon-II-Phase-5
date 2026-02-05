#!/bin/bash

# Cleanup Script for Phase V Deployment
# Safely removes all deployed resources

set -e

# Colors
RED='\033[0;31m'
GREEN='\033[0;32m'
YELLOW='\033[1;33m'
NC='\033[0m'

echo -e "${YELLOW}========================================${NC}"
echo -e "${YELLOW}Phase V Deployment Cleanup${NC}"
echo -e "${YELLOW}========================================${NC}"
echo ""

# Confirmation
read -p "This will delete all deployed resources. Are you sure? (yes/no): " CONFIRM

if [ "$CONFIRM" != "yes" ]; then
    echo "Cleanup cancelled."
    exit 0
fi

echo ""
echo -e "${YELLOW}Starting cleanup...${NC}"
echo ""

# Step 1: Delete application
echo -e "${YELLOW}1. Deleting application namespace...${NC}"
if kubectl get namespace todo-app > /dev/null 2>&1; then
    kubectl delete namespace todo-app --timeout=60s
    echo -e "${GREEN}✓ Application namespace deleted${NC}"
else
    echo -e "${GREEN}✓ Application namespace not found${NC}"
fi
echo ""

# Step 2: Delete Kafka
echo -e "${YELLOW}2. Deleting Kafka namespace...${NC}"
if kubectl get namespace kafka > /dev/null 2>&1; then
    kubectl delete namespace kafka --timeout=60s
    echo -e "${GREEN}✓ Kafka namespace deleted${NC}"
else
    echo -e "${GREEN}✓ Kafka namespace not found${NC}"
fi
echo ""

# Step 3: Uninstall Dapr
echo -e "${YELLOW}3. Uninstalling Dapr...${NC}"
if kubectl get namespace dapr-system > /dev/null 2>&1; then
    dapr uninstall -k
    echo -e "${GREEN}✓ Dapr uninstalled${NC}"
else
    echo -e "${GREEN}✓ Dapr not installed${NC}"
fi
echo ""

# Step 4: Delete monitoring (optional)
read -p "Delete monitoring namespace? (yes/no): " DELETE_MONITORING
if [ "$DELETE_MONITORING" == "yes" ]; then
    echo -e "${YELLOW}4. Deleting monitoring namespace...${NC}"
    if kubectl get namespace monitoring > /dev/null 2>&1; then
        kubectl delete namespace monitoring --timeout=60s
        echo -e "${GREEN}✓ Monitoring namespace deleted${NC}"
    else
        echo -e "${GREEN}✓ Monitoring namespace not found${NC}"
    fi
fi
echo ""

# Step 5: Verify cleanup
echo -e "${YELLOW}5. Verifying cleanup...${NC}"
echo ""

echo "Remaining namespaces:"
kubectl get namespaces | grep -E "todo-app|kafka|dapr-system|monitoring" || echo "None found"
echo ""

echo "Remaining pods:"
kubectl get pods --all-namespaces | grep -E "todo|kafka|dapr" || echo "None found"
echo ""

echo -e "${GREEN}========================================${NC}"
echo -e "${GREEN}Cleanup completed!${NC}"
echo -e "${GREEN}========================================${NC}"
echo ""

echo "Note: The OKE cluster itself is still running."
echo "To delete the cluster:"
echo "  1. Via Console: Developer Services > Kubernetes Clusters > Delete"
echo "  2. Via CLI: oci ce cluster delete --cluster-id <cluster-ocid>"
echo ""
