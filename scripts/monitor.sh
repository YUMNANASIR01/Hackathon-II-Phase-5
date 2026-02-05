#!/bin/bash

# Monitoring Helper Script
# Provides quick access to logs, metrics, and dashboards

# Colors
GREEN='\033[0;32m'
YELLOW='\033[1;33m'
BLUE='\033[0;34m'
NC='\033[0m'

NAMESPACE="todo-app"

show_menu() {
    echo -e "${BLUE}========================================${NC}"
    echo -e "${BLUE}Phase V Monitoring Menu${NC}"
    echo -e "${BLUE}========================================${NC}"
    echo ""
    echo "1. View all pods status"
    echo "2. View backend logs"
    echo "3. View frontend logs"
    echo "4. View notification service logs"
    echo "5. View Dapr sidecar logs"
    echo "6. View Kafka logs"
    echo "7. View resource usage"
    echo "8. Open Dapr dashboard"
    echo "9. Open Grafana (if installed)"
    echo "10. View events"
    echo "11. Test backend API"
    echo "12. Get application URL"
    echo "13. Stream all logs"
    echo "0. Exit"
    echo ""
    read -p "Select option: " choice
    echo ""
}

view_pods() {
    echo -e "${YELLOW}Pod Status:${NC}"
    kubectl get pods -n $NAMESPACE -o wide
    echo ""
    read -p "Press Enter to continue..."
}

view_backend_logs() {
    echo -e "${YELLOW}Backend Logs (Ctrl+C to exit):${NC}"
    BACKEND_POD=$(kubectl get pods -n $NAMESPACE -l app=todo-backend -o jsonpath='{.items[0].metadata.name}')
    kubectl logs -f $BACKEND_POD -c backend -n $NAMESPACE
}

view_frontend_logs() {
    echo -e "${YELLOW}Frontend Logs (Ctrl+C to exit):${NC}"
    FRONTEND_POD=$(kubectl get pods -n $NAMESPACE -l app=todo-frontend -o jsonpath='{.items[0].metadata.name}')
    kubectl logs -f $FRONTEND_POD -c frontend -n $NAMESPACE
}

view_notification_logs() {
    echo -e "${YELLOW}Notification Service Logs (Ctrl+C to exit):${NC}"
    NOTIF_POD=$(kubectl get pods -n $NAMESPACE -l app=notification-service -o jsonpath='{.items[0].metadata.name}')
    kubectl logs -f $NOTIF_POD -c notification-service -n $NAMESPACE
}

view_dapr_logs() {
    echo -e "${YELLOW}Dapr Sidecar Logs (Ctrl+C to exit):${NC}"
    BACKEND_POD=$(kubectl get pods -n $NAMESPACE -l app=todo-backend -o jsonpath='{.items[0].metadata.name}')
    kubectl logs -f $BACKEND_POD -c daprd -n $NAMESPACE
}

view_kafka_logs() {
    echo -e "${YELLOW}Kafka Logs (Ctrl+C to exit):${NC}"
    kubectl logs -f todo-kafka-kafka-0 -n kafka
}

view_resource_usage() {
    echo -e "${YELLOW}Node Resource Usage:${NC}"
    kubectl top nodes
    echo ""
    echo -e "${YELLOW}Pod Resource Usage:${NC}"
    kubectl top pods -n $NAMESPACE
    echo ""
    read -p "Press Enter to continue..."
}

open_dapr_dashboard() {
    echo -e "${YELLOW}Opening Dapr dashboard...${NC}"
    echo "Dashboard will be available at: http://localhost:8080"
    echo "Press Ctrl+C to stop"
    dapr dashboard -k
}

open_grafana() {
    echo -e "${YELLOW}Opening Grafana...${NC}"
    echo "Grafana will be available at: http://localhost:3000"
    echo "Default credentials: admin / prom-operator"
    echo "Press Ctrl+C to stop"
    kubectl port-forward svc/prometheus-grafana 3000:80 -n monitoring
}

view_events() {
    echo -e "${YELLOW}Recent Events:${NC}"
    kubectl get events -n $NAMESPACE --sort-by='.lastTimestamp' | tail -20
    echo ""
    read -p "Press Enter to continue..."
}

test_backend_api() {
    echo -e "${YELLOW}Testing Backend API:${NC}"
    BACKEND_IP=$(kubectl get svc todo-backend -n $NAMESPACE -o jsonpath='{.spec.clusterIP}')
    echo "Backend IP: $BACKEND_IP"
    echo ""

    echo "Health check:"
    kubectl run curl-test --image=curlimages/curl:latest --rm -i --restart=Never -- \
        curl -s http://${BACKEND_IP}:8000/api/health
    echo ""
    echo ""
    read -p "Press Enter to continue..."
}

get_app_url() {
    echo -e "${YELLOW}Application URL:${NC}"
    EXTERNAL_IP=$(kubectl get svc todo-frontend -n $NAMESPACE -o jsonpath='{.status.loadBalancer.ingress[0].ip}')

    if [ -n "$EXTERNAL_IP" ]; then
        echo -e "${GREEN}http://${EXTERNAL_IP}${NC}"
    else
        echo "LoadBalancer IP not assigned yet. Waiting..."
        kubectl get svc todo-frontend -n $NAMESPACE -w
    fi
    echo ""
    read -p "Press Enter to continue..."
}

stream_all_logs() {
    echo -e "${YELLOW}Streaming all application logs (Ctrl+C to exit):${NC}"
    kubectl logs -f -l app=todo-backend -c backend -n $NAMESPACE --prefix=true --all-containers=false &
    kubectl logs -f -l app=todo-frontend -c frontend -n $NAMESPACE --prefix=true --all-containers=false &
    kubectl logs -f -l app=notification-service -n $NAMESPACE --prefix=true --all-containers=false &
    wait
}

# Main loop
while true; do
    show_menu

    case $choice in
        1) view_pods ;;
        2) view_backend_logs ;;
        3) view_frontend_logs ;;
        4) view_notification_logs ;;
        5) view_dapr_logs ;;
        6) view_kafka_logs ;;
        7) view_resource_usage ;;
        8) open_dapr_dashboard ;;
        9) open_grafana ;;
        10) view_events ;;
        11) test_backend_api ;;
        12) get_app_url ;;
        13) stream_all_logs ;;
        0) echo "Goodbye!"; exit 0 ;;
        *) echo "Invalid option" ;;
    esac
done
