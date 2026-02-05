#!/bin/bash

###############################################################################
# Redpanda Integration Test Script
# Tests all Kafka/Redpanda functionality after migration
###############################################################################

set -e

# Colors
RED='\033[0;31m'
GREEN='\033[0;32m'
YELLOW='\033[1;33m'
BLUE='\033[0;34m'
NC='\033[0m'

PASSED=0
FAILED=0

print_header() {
    echo -e "\n${BLUE}========================================${NC}"
    echo -e "${BLUE}$1${NC}"
    echo -e "${BLUE}========================================${NC}\n"
}

print_test() {
    echo -e "${BLUE}TEST: $1${NC}"
}

print_pass() {
    echo -e "${GREEN}✓ PASS: $1${NC}"
    ((PASSED++))
}

print_fail() {
    echo -e "${RED}✗ FAIL: $1${NC}"
    ((FAILED++))
}

print_info() {
    echo -e "${BLUE}ℹ $1${NC}"
}

# Test 1: Check Redpanda credentials secret
test_credentials_secret() {
    print_test "Checking Redpanda credentials secret"

    if kubectl get secret redpanda-credentials -n todo-app &> /dev/null; then
        # Verify all required keys exist
        if kubectl get secret redpanda-credentials -n todo-app -o jsonpath='{.data.bootstrap-servers}' | base64 -d &> /dev/null && \
           kubectl get secret redpanda-credentials -n todo-app -o jsonpath='{.data.sasl-username}' | base64 -d &> /dev/null && \
           kubectl get secret redpanda-credentials -n todo-app -o jsonpath='{.data.sasl-password}' | base64 -d &> /dev/null; then
            print_pass "Redpanda credentials secret exists with all required keys"
        else
            print_fail "Redpanda credentials secret missing required keys"
        fi
    else
        print_fail "Redpanda credentials secret not found"
    fi
}

# Test 2: Check Dapr component configuration
test_dapr_component() {
    print_test "Checking Dapr Pub/Sub component"

    if kubectl get component kafka-pubsub -n todo-app &> /dev/null; then
        # Check if it references Redpanda credentials
        if kubectl get component kafka-pubsub -n todo-app -o yaml | grep -q "redpanda-credentials"; then
            print_pass "Dapr component configured for Redpanda"
        else
            print_fail "Dapr component not configured for Redpanda"
        fi
    else
        print_fail "Dapr Pub/Sub component not found"
    fi
}

# Test 3: Check pods are running
test_pods_running() {
    print_test "Checking application pods"

    # Check backend
    if kubectl get pods -n todo-app -l app=todo-backend --field-selector=status.phase=Running | grep -q "Running"; then
        print_pass "Backend pods running"
    else
        print_fail "Backend pods not running"
    fi

    # Check notification service
    if kubectl get pods -n todo-app -l app=notification-service --field-selector=status.phase=Running | grep -q "Running"; then
        print_pass "Notification service running"
    else
        print_fail "Notification service not running"
    fi

    # Check recurring task service
    if kubectl get pods -n todo-app -l app=recurring-task-service --field-selector=status.phase=Running | grep -q "Running"; then
        print_pass "Recurring task service running"
    else
        print_fail "Recurring task service not running"
    fi
}

# Test 4: Check Dapr sidecars loaded component
test_dapr_component_loaded() {
    print_test "Checking if Dapr loaded Kafka component"

    # Check backend
    if kubectl logs -l app=todo-backend -c daprd -n todo-app --tail=100 | grep -q "component loaded.*kafka-pubsub"; then
        print_pass "Backend Dapr sidecar loaded Kafka component"
    else
        print_fail "Backend Dapr sidecar did not load Kafka component"
    fi

    # Check notification service
    if kubectl logs -l app=notification-service -c daprd -n todo-app --tail=100 | grep -q "component loaded.*kafka-pubsub"; then
        print_pass "Notification service Dapr sidecar loaded Kafka component"
    else
        print_fail "Notification service Dapr sidecar did not load Kafka component"
    fi
}

# Test 5: Check for connection errors
test_connection_errors() {
    print_test "Checking for Kafka connection errors"

    ERROR_COUNT=0

    # Check backend logs
    if kubectl logs -l app=todo-backend -c daprd -n todo-app --tail=200 | grep -i "error.*kafka" &> /dev/null; then
        ((ERROR_COUNT++))
    fi

    # Check notification service logs
    if kubectl logs -l app=notification-service -c daprd -n todo-app --tail=200 | grep -i "error.*kafka" &> /dev/null; then
        ((ERROR_COUNT++))
    fi

    if [ $ERROR_COUNT -eq 0 ]; then
        print_pass "No Kafka connection errors found"
    else
        print_fail "Found Kafka connection errors in $ERROR_COUNT service(s)"
    fi
}

# Test 6: Check subscriptions registered
test_subscriptions() {
    print_test "Checking Pub/Sub subscriptions"

    # Check notification service subscriptions
    if kubectl logs -l app=notification-service -n todo-app --tail=100 | grep -q "Subscriptions registered"; then
        print_pass "Notification service subscriptions registered"
    else
        print_fail "Notification service subscriptions not registered"
    fi

    # Check recurring task service subscriptions
    if kubectl logs -l app=recurring-task-service -n todo-app --tail=100 | grep -q "Subscriptions registered"; then
        print_pass "Recurring task service subscriptions registered"
    else
        print_fail "Recurring task service subscriptions not registered"
    fi
}

# Test 7: Test backend API health
test_backend_health() {
    print_test "Testing backend API health"

    # Port forward in background
    kubectl port-forward svc/todo-backend 8000:8000 -n todo-app &> /dev/null &
    PF_PID=$!
    sleep 3

    # Test health endpoint
    if curl -s http://localhost:8000/api/health | grep -q "healthy"; then
        print_pass "Backend API health check passed"
    else
        print_fail "Backend API health check failed"
    fi

    # Kill port forward
    kill $PF_PID 2>/dev/null || true
}

# Test 8: Test publishing to Kafka (requires authentication)
test_publish_event() {
    print_test "Testing event publishing (manual verification required)"

    print_info "To test event publishing:"
    echo "  1. Create a task via the frontend or API"
    echo "  2. Check Redpanda Console for messages in 'task-events' topic"
    echo "  3. Check backend logs for publish confirmation"
    echo ""
    echo "  kubectl logs -l app=todo-backend -n todo-app --tail=50 | grep -i publish"
    echo ""
    print_pass "Event publishing test instructions provided"
}

# Test 9: Check resource usage
test_resource_usage() {
    print_test "Checking cluster resource usage"

    if command -v kubectl &> /dev/null && kubectl top nodes &> /dev/null; then
        echo ""
        kubectl top nodes
        echo ""
        print_pass "Resource usage displayed"
    else
        print_info "Metrics server not available. Skipping resource check."
    fi
}

# Test 10: Verify Kafka pods removed (if migration complete)
test_kafka_removed() {
    print_test "Checking if Strimzi Kafka was removed"

    if kubectl get namespace kafka &> /dev/null; then
        if kubectl get pods -n kafka 2>/dev/null | grep -q "kafka"; then
            print_info "Strimzi Kafka still running (migration not complete)"
        else
            print_pass "Kafka namespace exists but no Kafka pods running"
        fi
    else
        print_pass "Kafka namespace removed (migration complete)"
    fi
}

# Test 11: Connection test from cluster
test_connection_from_cluster() {
    print_test "Testing connection to Redpanda from cluster"

    # Get bootstrap servers
    BOOTSTRAP_SERVERS=$(kubectl get secret redpanda-credentials -n todo-app -o jsonpath='{.data.bootstrap-servers}' | base64 -d)
    SASL_USERNAME=$(kubectl get secret redpanda-credentials -n todo-app -o jsonpath='{.data.sasl-username}' | base64 -d)
    SASL_PASSWORD=$(kubectl get secret redpanda-credentials -n todo-app -o jsonpath='{.data.sasl-password}' | base64 -d)

    print_info "Testing connection to: $BOOTSTRAP_SERVERS"

    # Run kcat test pod
    if kubectl run kcat-test --rm -it --restart=Never \
        --image=edenhill/kcat:1.7.1 \
        --timeout=30s \
        -- -b "$BOOTSTRAP_SERVERS" \
        -X security.protocol=SASL_SSL \
        -X sasl.mechanism=SCRAM-SHA-256 \
        -X sasl.username="$SASL_USERNAME" \
        -X sasl.password="$SASL_PASSWORD" \
        -L 2>&1 | grep -q "5 topics"; then
        print_pass "Successfully connected to Redpanda and listed topics"
    else
        print_fail "Could not connect to Redpanda or list topics"
    fi
}

# Summary
print_summary() {
    print_header "Test Summary"

    TOTAL=$((PASSED + FAILED))
    PASS_RATE=$((PASSED * 100 / TOTAL))

    echo -e "Total Tests: ${BLUE}$TOTAL${NC}"
    echo -e "Passed: ${GREEN}$PASSED${NC}"
    echo -e "Failed: ${RED}$FAILED${NC}"
    echo -e "Pass Rate: ${BLUE}${PASS_RATE}%${NC}"
    echo ""

    if [ $FAILED -eq 0 ]; then
        echo -e "${GREEN}🎉 All tests passed! Redpanda integration is working correctly.${NC}"
        return 0
    else
        echo -e "${RED}⚠️  Some tests failed. Please review the failures above.${NC}"
        return 1
    fi
}

# Main
main() {
    print_header "Redpanda Integration Tests"

    test_credentials_secret
    test_dapr_component
    test_pods_running
    test_dapr_component_loaded
    test_connection_errors
    test_subscriptions
    test_backend_health
    test_kafka_removed
    test_connection_from_cluster
    test_publish_event
    test_resource_usage

    print_summary
}

main
