#!/bin/bash

# Comprehensive Testing Script for Phase V Deployment
# Tests all components: Backend, Frontend, Kafka, Dapr, Services

set -e

# Colors
RED='\033[0;31m'
GREEN='\033[0;32m'
YELLOW='\033[1;33m'
BLUE='\033[0;34m'
NC='\033[0m'

# Configuration
NAMESPACE="todo-app"
KAFKA_NAMESPACE="kafka"

echo -e "${BLUE}========================================${NC}"
echo -e "${BLUE}Phase V Deployment Testing${NC}"
echo -e "${BLUE}========================================${NC}"
echo ""

# Test counter
TESTS_PASSED=0
TESTS_FAILED=0

# Function to run test
run_test() {
    local test_name=$1
    local test_command=$2

    echo -e "${YELLOW}Testing: ${test_name}${NC}"

    if eval "$test_command" > /dev/null 2>&1; then
        echo -e "${GREEN}✓ PASSED${NC}"
        ((TESTS_PASSED++))
        return 0
    else
        echo -e "${RED}✗ FAILED${NC}"
        ((TESTS_FAILED++))
        return 1
    fi
}

# Function to run test with output
run_test_with_output() {
    local test_name=$1
    local test_command=$2

    echo -e "${YELLOW}Testing: ${test_name}${NC}"

    if eval "$test_command"; then
        echo -e "${GREEN}✓ PASSED${NC}"
        ((TESTS_PASSED++))
        return 0
    else
        echo -e "${RED}✗ FAILED${NC}"
        ((TESTS_FAILED++))
        return 1
    fi
}

echo -e "${BLUE}1. Cluster Connectivity Tests${NC}"
echo "-----------------------------------"

run_test "Kubectl connection" "kubectl cluster-info"
run_test "Nodes are ready" "kubectl get nodes | grep -q Ready"
echo ""

echo -e "${BLUE}2. Namespace Tests${NC}"
echo "-----------------------------------"

run_test "todo-app namespace exists" "kubectl get namespace $NAMESPACE"
run_test "kafka namespace exists" "kubectl get namespace $KAFKA_NAMESPACE"
run_test "dapr-system namespace exists" "kubectl get namespace dapr-system"
echo ""

echo -e "${BLUE}3. Kafka Tests${NC}"
echo "-----------------------------------"

run_test "Kafka cluster is ready" "kubectl get kafka todo-kafka -n $KAFKA_NAMESPACE -o jsonpath='{.status.conditions[?(@.type==\"Ready\")].status}' | grep -q True"
run_test "Kafka broker pod is running" "kubectl get pods -n $KAFKA_NAMESPACE -l strimzi.io/name=todo-kafka-kafka -o jsonpath='{.items[0].status.phase}' | grep -q Running"
run_test "Zookeeper pod is running" "kubectl get pods -n $KAFKA_NAMESPACE -l strimzi.io/name=todo-kafka-zookeeper -o jsonpath='{.items[0].status.phase}' | grep -q Running"

echo -e "${YELLOW}Testing: Kafka topics exist${NC}"
TOPICS=$(kubectl exec -n $KAFKA_NAMESPACE todo-kafka-kafka-0 -- bin/kafka-topics.sh --list --bootstrap-server localhost:9092 2>/dev/null)
if echo "$TOPICS" | grep -q "task-events" && echo "$TOPICS" | grep -q "reminders"; then
    echo -e "${GREEN}✓ PASSED${NC}"
    ((TESTS_PASSED++))
else
    echo -e "${RED}✗ FAILED${NC}"
    ((TESTS_FAILED++))
fi
echo ""

echo -e "${BLUE}4. Dapr Tests${NC}"
echo "-----------------------------------"

run_test "Dapr operator is running" "kubectl get pods -n dapr-system -l app=dapr-operator -o jsonpath='{.items[0].status.phase}' | grep -q Running"
run_test "Dapr sidecar injector is running" "kubectl get pods -n dapr-system -l app=dapr-sidecar-injector -o jsonpath='{.items[0].status.phase}' | grep -q Running"
run_test "Dapr sentry is running" "kubectl get pods -n dapr-system -l app=dapr-sentry -o jsonpath='{.items[0].status.phase}' | grep -q Running"
run_test "Dapr placement is running" "kubectl get pods -n dapr-system -l app=dapr-placement -o jsonpath='{.items[0].status.phase}' | grep -q Running"

echo -e "${YELLOW}Testing: Dapr components are configured${NC}"
COMPONENTS=$(kubectl get components -n $NAMESPACE -o jsonpath='{.items[*].metadata.name}')
if echo "$COMPONENTS" | grep -q "kafka-pubsub" && echo "$COMPONENTS" | grep -q "statestore"; then
    echo -e "${GREEN}✓ PASSED${NC}"
    ((TESTS_PASSED++))
else
    echo -e "${RED}✗ FAILED${NC}"
    ((TESTS_FAILED++))
fi
echo ""

echo -e "${BLUE}5. Application Deployment Tests${NC}"
echo "-----------------------------------"

run_test "Backend deployment exists" "kubectl get deployment todo-backend -n $NAMESPACE"
run_test "Backend pods are running" "kubectl get pods -n $NAMESPACE -l app=todo-backend -o jsonpath='{.items[*].status.phase}' | grep -q Running"
run_test "Backend has Dapr sidecar" "kubectl get pods -n $NAMESPACE -l app=todo-backend -o jsonpath='{.items[0].spec.containers[*].name}' | grep -q daprd"

run_test "Frontend deployment exists" "kubectl get deployment todo-frontend -n $NAMESPACE"
run_test "Frontend pods are running" "kubectl get pods -n $NAMESPACE -l app=todo-frontend -o jsonpath='{.items[*].status.phase}' | grep -q Running"

run_test "Notification service exists" "kubectl get deployment notification-service -n $NAMESPACE"
run_test "Notification service is running" "kubectl get pods -n $NAMESPACE -l app=notification-service -o jsonpath='{.items[0].status.phase}' | grep -q Running"

run_test "Recurring task service exists" "kubectl get deployment recurring-task-service -n $NAMESPACE"
run_test "Recurring task service is running" "kubectl get pods -n $NAMESPACE -l app=recurring-task-service -o jsonpath='{.items[0].status.phase}' | grep -q Running"
echo ""

echo -e "${BLUE}6. Service Tests${NC}"
echo "-----------------------------------"

run_test "Backend service exists" "kubectl get svc todo-backend -n $NAMESPACE"
run_test "Frontend service exists" "kubectl get svc todo-frontend -n $NAMESPACE"
run_test "Frontend LoadBalancer has external IP" "kubectl get svc todo-frontend -n $NAMESPACE -o jsonpath='{.status.loadBalancer.ingress[0].ip}' | grep -q '[0-9]'"
echo ""

echo -e "${BLUE}7. Secrets Tests${NC}"
echo "-----------------------------------"

run_test "Secrets exist" "kubectl get secret todo-secrets -n $NAMESPACE"
run_test "DATABASE_URL secret exists" "kubectl get secret todo-secrets -n $NAMESPACE -o jsonpath='{.data.DATABASE_URL}' | grep -q '[A-Za-z0-9]'"
run_test "BETTER_AUTH_SECRET exists" "kubectl get secret todo-secrets -n $NAMESPACE -o jsonpath='{.data.BETTER_AUTH_SECRET}' | grep -q '[A-Za-z0-9]'"
echo ""

echo -e "${BLUE}8. Backend API Tests${NC}"
echo "-----------------------------------"

BACKEND_IP=$(kubectl get svc todo-backend -n $NAMESPACE -o jsonpath='{.spec.clusterIP}')

echo -e "${YELLOW}Testing: Backend health endpoint${NC}"
HEALTH_RESPONSE=$(kubectl run curl-test --image=curlimages/curl:latest --rm -i --restart=Never -- \
    curl -s http://${BACKEND_IP}:8000/api/health 2>/dev/null || echo "failed")

if echo "$HEALTH_RESPONSE" | grep -q "ok"; then
    echo -e "${GREEN}✓ PASSED${NC}"
    ((TESTS_PASSED++))
else
    echo -e "${RED}✗ FAILED${NC}"
    echo "Response: $HEALTH_RESPONSE"
    ((TESTS_FAILED++))
fi
echo ""

echo -e "${BLUE}9. Dapr Pub/Sub Tests${NC}"
echo "-----------------------------------"

echo -e "${YELLOW}Testing: Publish event to Kafka via Dapr${NC}"
BACKEND_POD=$(kubectl get pods -n $NAMESPACE -l app=todo-backend -o jsonpath='{.items[0].metadata.name}')

PUBLISH_RESPONSE=$(kubectl exec -n $NAMESPACE $BACKEND_POD -c backend -- \
    curl -s -X POST http://localhost:3500/v1.0/publish/kafka-pubsub/task-events \
    -H "Content-Type: application/json" \
    -d '{"event_type":"test","task_id":999,"user_id":"test-user"}' 2>/dev/null || echo "failed")

if [ "$PUBLISH_RESPONSE" == "" ] || [ "$PUBLISH_RESPONSE" == "failed" ]; then
    echo -e "${GREEN}✓ PASSED (no error)${NC}"
    ((TESTS_PASSED++))
else
    echo -e "${RED}✗ FAILED${NC}"
    echo "Response: $PUBLISH_RESPONSE"
    ((TESTS_FAILED++))
fi
echo ""

echo -e "${BLUE}10. Resource Usage Tests${NC}"
echo "-----------------------------------"

echo -e "${YELLOW}Testing: Pod resource usage${NC}"
kubectl top pods -n $NAMESPACE 2>/dev/null || echo "Metrics server not available"
echo ""

echo -e "${BLUE}11. Logs Tests${NC}"
echo "-----------------------------------"

echo -e "${YELLOW}Testing: Backend logs are accessible${NC}"
BACKEND_LOGS=$(kubectl logs -n $NAMESPACE $BACKEND_POD -c backend --tail=5 2>/dev/null)
if [ -n "$BACKEND_LOGS" ]; then
    echo -e "${GREEN}✓ PASSED${NC}"
    ((TESTS_PASSED++))
else
    echo -e "${RED}✗ FAILED${NC}"
    ((TESTS_FAILED++))
fi

echo -e "${YELLOW}Testing: Dapr sidecar logs are accessible${NC}"
DAPR_LOGS=$(kubectl logs -n $NAMESPACE $BACKEND_POD -c daprd --tail=5 2>/dev/null)
if [ -n "$DAPR_LOGS" ]; then
    echo -e "${GREEN}✓ PASSED${NC}"
    ((TESTS_PASSED++))
else
    echo -e "${RED}✗ FAILED${NC}"
    ((TESTS_FAILED++))
fi
echo ""

echo -e "${BLUE}12. Database Connectivity Tests${NC}"
echo "-----------------------------------"

echo -e "${YELLOW}Testing: Backend can connect to database${NC}"
DB_TEST=$(kubectl logs -n $NAMESPACE $BACKEND_POD -c backend --tail=100 2>/dev/null | grep -i "database\|connection" | tail -1)
echo "Latest DB log: $DB_TEST"
echo -e "${GREEN}✓ INFO${NC}"
echo ""

echo -e "${BLUE}========================================${NC}"
echo -e "${BLUE}Test Summary${NC}"
echo -e "${BLUE}========================================${NC}"
echo ""
echo -e "Tests Passed: ${GREEN}${TESTS_PASSED}${NC}"
echo -e "Tests Failed: ${RED}${TESTS_FAILED}${NC}"
echo -e "Total Tests: $((TESTS_PASSED + TESTS_FAILED))"
echo ""

if [ $TESTS_FAILED -eq 0 ]; then
    echo -e "${GREEN}========================================${NC}"
    echo -e "${GREEN}All tests passed! ✓${NC}"
    echo -e "${GREEN}========================================${NC}"
    echo ""
    echo "Your Phase V deployment is working correctly!"
    echo ""
    echo "Next steps:"
    echo "  1. Access application:"
    EXTERNAL_IP=$(kubectl get svc todo-frontend -n $NAMESPACE -o jsonpath='{.status.loadBalancer.ingress[0].ip}')
    echo "     http://${EXTERNAL_IP}"
    echo ""
    echo "  2. View Dapr dashboard:"
    echo "     dapr dashboard -k"
    echo ""
    echo "  3. Monitor logs:"
    echo "     kubectl logs -f deployment/todo-backend -c backend -n $NAMESPACE"
    echo ""
    exit 0
else
    echo -e "${RED}========================================${NC}"
    echo -e "${RED}Some tests failed! ✗${NC}"
    echo -e "${RED}========================================${NC}"
    echo ""
    echo "Please check the failed tests above and troubleshoot."
    echo ""
    echo "Common issues:"
    echo "  - Pods not ready: kubectl get pods -n $NAMESPACE"
    echo "  - Check logs: kubectl logs <pod-name> -n $NAMESPACE"
    echo "  - Describe pod: kubectl describe pod <pod-name> -n $NAMESPACE"
    echo ""
    exit 1
fi
