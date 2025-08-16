#!/bin/bash

# Quick Health Check Script for Monitoring Demo
# This script provides a fast overview of system health

set -e

# Colors for output
RED='\033[0;31m'
GREEN='\033[0;32m'
YELLOW='\033[1;33m'
BLUE='\033[0;34m'
NC='\033[0m' # No Color

# Configuration
APP_URL="http://localhost:8000"
PROMETHEUS_URL="http://localhost:9090"
ALERTMANAGER_URL="http://localhost:9093"
GRAFANA_URL="http://localhost:3000"

echo -e "${BLUE}🏥 System Health Check${NC}"
echo "=========================="

# Function to check service health
check_service() {
    local service_name=$1
    local url=$2
    local endpoint=${3:-""}
    
    local full_url="${url}${endpoint}"
    
    if curl -s -f "$full_url" > /dev/null 2>&1; then
        echo -e "${GREEN}✅ $service_name${NC}"
        return 0
    else
        echo -e "${RED}❌ $service_name${NC}"
        return 1
    fi
}

# Function to check container status
check_container() {
    local service_name=$1
    
    if docker-compose ps "$service_name" | grep -q "Up"; then
        echo -e "${GREEN}✅ $service_name container${NC}"
        return 0
    else
        echo -e "${RED}❌ $service_name container${NC}"
        return 1
    fi
}

# Function to get basic metrics
get_metrics() {
    echo -e "\n${BLUE}📊 Current Metrics${NC}"
    echo "-----------------"
    
    # Error rate
    local error_rate=$(curl -s "$PROMETHEUS_URL/api/v1/query" --data-urlencode 'query=rate(http_requests_total{status=~"5.."}[5m]) / rate(http_requests_total[5m])' | jq -r '.data.result[0].value[1]' 2>/dev/null || echo "N/A")
    
    # P95 latency
    local p95_latency=$(curl -s "$PROMETHEUS_URL/api/v1/query" --data-urlencode 'query=histogram_quantile(0.95, rate(http_request_duration_seconds_bucket[5m]))' | jq -r '.data.result[0].value[1]' 2>/dev/null || echo "N/A")
    
    # Request rate
    local request_rate=$(curl -s "$PROMETHEUS_URL/api/v1/query" --data-urlencode 'query=rate(http_requests_total[5m])' | jq -r '.data.result[0].value[1]' 2>/dev/null || echo "N/A")
    
    echo -e "Error Rate: ${YELLOW}$error_rate${NC}"
    echo -e "P95 Latency: ${YELLOW}$p95_latency${NC}"
    echo -e "Request Rate: ${YELLOW}$request_rate${NC}"
}

# Function to check alerts
check_alerts() {
    echo -e "\n${BLUE}🚨 Alert Status${NC}"
    echo "-------------"
    
    # Check if any alerts are firing
    local alerts=$(curl -s "$PROMETHEUS_URL/api/v1/alerts" | jq -r '.data.alerts[] | select(.state == "active") | .labels.alertname' 2>/dev/null || echo "")
    
    if [ -n "$alerts" ]; then
        echo -e "${RED}Active alerts:${NC}"
        echo "$alerts"
    else
        echo -e "${GREEN}No active alerts${NC}"
    fi
}

# Function to check ports
check_ports() {
    echo -e "\n${BLUE}🔌 Port Status${NC}"
    echo "-------------"
    
    local ports=("8000" "9090" "9093" "3000")
    local services=("FastAPI" "Prometheus" "Alertmanager" "Grafana")
    
    for i in "${!ports[@]}"; do
        if netstat -an | grep -q ":$ports[$i] "; then
            echo -e "${GREEN}✅ Port ${ports[$i]} (${services[$i]})${NC}"
        else
            echo -e "${RED}❌ Port ${ports[$i]} (${services[$i]})${NC}"
        fi
    done
}

# Main health check
main() {
    echo -e "${BLUE}Container Status${NC}"
    echo "-----------------"
    
    check_container "app"
    check_container "prometheus"
    check_container "alertmanager"
    check_container "grafana"
    
    echo -e "\n${BLUE}Service Health${NC}"
    echo "---------------"
    
    check_service "FastAPI App" "$APP_URL" "/health"
    check_service "Prometheus" "$PROMETHEUS_URL"
    check_service "Alertmanager" "$ALERTMANAGER_URL"
    check_service "Grafana" "$GRAFANA_URL"
    
    check_ports
    get_metrics
    check_alerts
    
    echo -e "\n${BLUE}🔗 Quick Access URLs${NC}"
    echo "---------------------"
    echo -e "FastAPI: ${YELLOW}$APP_URL${NC}"
    echo -e "Prometheus: ${YELLOW}$PROMETHEUS_URL${NC}"
    echo -e "Alertmanager: ${YELLOW}$ALERTMANAGER_URL${NC}"
    echo -e "Grafana: ${YELLOW}$GRAFANA_URL${NC} (admin/admin)"
    
    echo -e "\n${GREEN}Health check complete!${NC}"
}

# Check if required tools are available
if ! command -v jq &> /dev/null; then
    echo -e "${RED}❌ jq is required but not installed${NC}"
    echo "Install with: brew install jq (macOS) or apt-get install jq (Ubuntu)"
    exit 1
fi

if ! command -v docker-compose &> /dev/null; then
    echo -e "${RED}❌ docker-compose is required but not installed${NC}"
    exit 1
fi

# Run main function
main "$@"
