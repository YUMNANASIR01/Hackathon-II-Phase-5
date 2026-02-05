#!/bin/bash

###############################################################################
# Redpanda Monitoring Script
# Monitor Redpanda Cloud integration and application health
###############################################################################

# Colors
RED='\033[0;31m'
GREEN='\033[0;32m'
YELLOW='\033[1;33m'
BLUE='\033[0;34m'
CYAN='\033[0;36m'
NC='\033[0m'

print_header() {
    echo -e "\n${CYAN}========================================${NC}"
    echo -e "${CYAN}$1${NC}"
    echo -e "${CYAN}========================================${NC}\n"
}

print_info() {
    echo -e "${BLUE}$1${NC}"
}

print_success() {
    echo -e "${GREEN}✓ $1${NC}"
}

print_warning() {
    echo -e "${YELLOW}⚠ $1${NC}"
}

# Show menu
show_menu() {
    clear
    print_header "Redpanda Monitoring Dashboard"
    echo "1. Show Pod Status"
    echo "2. Show Dapr Component Status"
    echo "3. Show Backend Logs"
    echo "4. Show Notification Service Logs"
    echo "5. Show Recurring Task Service Logs"
    echo "6. Show Dapr Sidecar Logs (Backend)"
    echo "7. Test Backend API"
    echo "8. Show Resource Usage"
    echo "9. Show Redpanda Connection Info"
    echo "10. Stream All Logs (Live)"
    echo "11. Check for Errors"
    echo "12. Run Integration Tests"
    echo "0. Exit"
    echo ""
    read -p "Select option: " choice
}

# Option 1: Pod status
show_pod_status() {
    print_header "Pod Status"
    kubectl get pods -n todo-app -o wide
    echo ""
    read -p "Press Enter to continue..."
}

# Option 2: Dapr component status
show_dapr_status() {
    print_header "Dapr Component Status"

    echo "Dapr Components:"
    kubectl get components -n todo-app
    echo ""

    echo "Checking if Kafka component is loaded..."
    if kubectl logs -l app=todo-backend -c daprd -n todo-app --tail=50 | grep -q "component loaded.*kafka-pubsub"; then
        print_success "Kafka Pub/Sub component loaded"
    else
        print_warning "Kafka Pub/Sub component not found in logs"
    fi
    echo ""

    read -p "Press Enter to continue..."
}

# Option 3: Backend logs
show_backend_logs() {
    print_header "Backend Logs (Last 50 lines)"
    kubectl logs -l app=todo-backend -n todo-app --tail=50
    echo ""
    read -p "Press Enter to continue..."
}

# Option 4: Notification service logs
show_notification_logs() {
    print_header "Notification Service Logs (Last 50 lines)"
    kubectl logs -l app=notification-service -n todo-app --tail=50
    echo ""
    read -p "Press Enter to continue..."
}

# Option 5: Recurring task service logs
show_recurring_logs() {
    print_header "Recurring Task Service Logs (Last 50 lines)"
    kubectl logs -l app=recurring-task-service -n todo-app --tail=50
    echo ""
    read -p "Press Enter to continue..."
}

# Option 6: Dapr sidecar logs
show_dapr_logs() {
    print_header "Dapr Sidecar Logs (Backend, Last 50 lines)"
    kubectl logs -l app=todo-backend -c daprd -n todo-app --tail=50
    echo ""
    read -p "Press Enter to continue..."
}

# Option 7: Test backend API
test_backend_api() {
    print_header "Testing Backend API"

    print_info "Starting port-forward..."
    kubectl port-forward svc/todo-backend 8000:8000 -n todo-app &> /dev/null &
    PF_PID=$!
    sleep 3

    print_info "Testing health endpoint..."
    RESPONSE=$(curl -s http://localhost:8000/api/health)

    if echo "$RESPONSE" | grep -q "healthy"; then
        print_success "Backend API is healthy"
        echo "Response: $RESPONSE"
    else
        print_warning "Backend API health check failed"
        echo "Response: $RESPONSE"
    fi

    kill $PF_PID 2>/dev/null || true
    echo ""
    read -p "Press Enter to continue..."
}

# Option 8: Resource usage
show_resource_usage() {
    print_header "Resource Usage"

    echo "Node Resources:"
    kubectl top nodes 2>/dev/null || print_warning "Metrics server not available"
    echo ""

    echo "Pod Resources (todo-app namespace):"
    kubectl top pods -n todo-app 2>/dev/null || print_warning "Metrics server not available"
    echo ""

    read -p "Press Enter to continue..."
}

# Option 9: Redpanda connection info
show_connection_info() {
    print_header "Redpanda Connection Info"

    if kubectl get secret redpanda-credentials -n todo-app &> /dev/null; then
        BOOTSTRAP=$(kubectl get secret redpanda-credentials -n todo-app -o jsonpath='{.data.bootstrap-servers}' | base64 -d)
        USERNAME=$(kubectl get secret redpanda-credentials -n todo-app -o jsonpath='{.data.sasl-username}' | base64 -d)

        echo "Bootstrap Servers: $BOOTSTRAP"
        echo "SASL Username: $USERNAME"
        echo "SASL Password: ********"
        echo ""
        print_info "To view in Redpanda Console: https://cloud.redpanda.com/"
    else
        print_warning "Redpanda credentials not found"
    fi
    echo ""
    read -p "Press Enter to continue..."
}

# Option 10: Stream logs
stream_logs() {
    print_header "Streaming All Logs (Ctrl+C to stop)"
    echo ""

    kubectl logs -f -l app=todo-backend -n todo-app --all-containers=true --prefix=true &
    kubectl logs -f -l app=notification-service -n todo-app --all-containers=true --prefix=true &
    kubectl logs -f -l app=recurring-task-service -n todo-app --all-containers=true --prefix=true &

    wait
}

# Option 11: Check for errors
check_errors() {
    print_header "Checking for Errors"

    echo "Checking backend logs..."
    ERROR_COUNT=$(kubectl logs -l app=todo-backend -n todo-app --tail=200 | grep -i "error" | wc -l)
    if [ "$ERROR_COUNT" -gt 0 ]; then
        print_warning "Found $ERROR_COUNT error(s) in backend logs"
        kubectl logs -l app=todo-backend -n todo-app --tail=200 | grep -i "error" | tail -5
    else
        print_success "No errors in backend logs"
    fi
    echo ""

    echo "Checking notification service logs..."
    ERROR_COUNT=$(kubectl logs -l app=notification-service -n todo-app --tail=200 | grep -i "error" | wc -l)
    if [ "$ERROR_COUNT" -gt 0 ]; then
        print_warning "Found $ERROR_COUNT error(s) in notification service logs"
        kubectl logs -l app=notification-service -n todo-app --tail=200 | grep -i "error" | tail -5
    else
        print_success "No errors in notification service logs"
    fi
    echo ""

    echo "Checking Dapr sidecar logs..."
    ERROR_COUNT=$(kubectl logs -l app=todo-backend -c daprd -n todo-app --tail=200 | grep -i "error.*kafka" | wc -l)
    if [ "$ERROR_COUNT" -gt 0 ]; then
        print_warning "Found $ERROR_COUNT Kafka error(s) in Dapr logs"
        kubectl logs -l app=todo-backend -c daprd -n todo-app --tail=200 | grep -i "error.*kafka" | tail -5
    else
        print_success "No Kafka errors in Dapr logs"
    fi
    echo ""

    read -p "Press Enter to continue..."
}

# Option 12: Run integration tests
run_tests() {
    print_header "Running Integration Tests"
    bash scripts/test-redpanda.sh
    echo ""
    read -p "Press Enter to continue..."
}

# Main loop
main() {
    while true; do
        show_menu

        case $choice in
            1) show_pod_status ;;
            2) show_dapr_status ;;
            3) show_backend_logs ;;
            4) show_notification_logs ;;
            5) show_recurring_logs ;;
            6) show_dapr_logs ;;
            7) test_backend_api ;;
            8) show_resource_usage ;;
            9) show_connection_info ;;
            10) stream_logs ;;
            11) check_errors ;;
            12) run_tests ;;
            0)
                echo "Exiting..."
                exit 0
                ;;
            *)
                print_warning "Invalid option"
                sleep 2
                ;;
        esac
    done
}

main
