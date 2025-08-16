#!/bin/bash

# Incident Simulation Script for Monitoring Demo
# This script demonstrates how to simulate and resolve incidents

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

echo -e "${BLUE}🚨 Incident Simulation Script${NC}"
echo "=================================="

# Function to check if service is running
check_service() {
    local service_name=$1
    local url=$2
    
    if curl -s "$url" > /dev/null 2>&1; then
        echo -e "${GREEN}✅ $service_name is running${NC}"
        return 0
    else
        echo -e "${RED}❌ $service_name is not running${NC}"
        return 1
    fi
}

# Function to wait for user input
wait_for_user() {
    echo -e "${YELLOW}Press Enter to continue...${NC}"
    read -r
}

# Function to generate traffic
generate_traffic() {
    local count=${1:-50}
    local delay=${2:-0.1}
    
    echo -e "${BLUE}Generating $count requests with ${delay}s delay...${NC}"
    
    for i in $(seq 1 "$count"); do
        curl -s "$APP_URL/api/test" > /dev/null 2>&1 &
        sleep "$delay"
    done
    
    wait
    echo -e "${GREEN}Traffic generation complete${NC}"
}

# Function to check alerts
check_alerts() {
    echo -e "${BLUE}Checking Prometheus alerts...${NC}"
    
    # Check if any alerts are firing
    local alerts=$(curl -s "$PROMETHEUS_URL/api/v1/alerts" | jq -r '.data.alerts[] | select(.state == "active") | .labels.alertname' 2>/dev/null || echo "")
    
    if [ -n "$alerts" ]; then
        echo -e "${RED}🚨 Active alerts:${NC}"
        echo "$alerts"
    else
        echo -e "${GREEN}✅ No active alerts${NC}"
    fi
}

# Function to check metrics
check_metrics() {
    echo -e "${BLUE}Checking current metrics...${NC}"
    
    # Error rate
    local error_rate=$(curl -s "$PROMETHEUS_URL/api/v1/query" --data-urlencode 'query=rate(http_requests_total{status=~"5.."}[5m]) / rate(http_requests_total[5m])' | jq -r '.data.result[0].value[1]' 2>/dev/null || echo "N/A")
    
    # P95 latency
    local p95_latency=$(curl -s "$PROMETHEUS_URL/api/v1/query" --data-urlencode 'query=histogram_quantile(0.95, rate(http_request_duration_seconds_bucket[5m]))' | jq -r '.data.result[0].value[1]' 2>/dev/null || echo "N/A")
    
    echo -e "Error Rate: ${YELLOW}$error_rate${NC}"
    echo -e "P95 Latency: ${YELLOW}$p95_latency${NC}"
}

# Main simulation flow
main() {
    echo -e "${BLUE}Step 1: Checking system health${NC}"
    echo "----------------------------------------"
    
    check_service "FastAPI App" "$APP_URL/health"
    check_service "Prometheus" "$PROMETHEUS_URL"
    check_service "Alertmanager" "$ALERTMANAGER_URL"
    check_service "Grafana" "$GRAFANA_URL"
    
    wait_for_user
    
    echo -e "${BLUE}Step 2: Baseline metrics check${NC}"
    echo "----------------------------------------"
    check_metrics
    check_alerts
    
    wait_for_user
    
    echo -e "${BLUE}Step 3: Simulating high error rate incident${NC}"
    echo "------------------------------------------------"
    
    echo -e "${YELLOW}Stopping current app container...${NC}"
    docker-compose stop app
    
    echo -e "${YELLOW}Starting app with 15% error rate...${NC}"
    docker-compose run -d -e ERROR_RATE=0.15 -e SLEEP_MS=100 app
    
    echo -e "${YELLOW}Waiting for app to start...${NC}"
    sleep 10
    
    echo -e "${YELLOW}Generating traffic to trigger alerts...${NC}"
    generate_traffic 100 0.05
    
    wait_for_user
    
    echo -e "${BLUE}Step 4: Verifying incident detection${NC}"
    echo "-------------------------------------------"
    
    check_metrics
    check_alerts
    
    echo -e "${YELLOW}Check these URLs for incident details:${NC}"
    echo -e "Prometheus Alerts: $PROMETHEUS_URL/alerts"
    echo -e "Alertmanager: $ALERTMANAGER_URL"
    echo -e "Grafana: $GRAFANA_URL (admin/admin)"
    
    wait_for_user
    
    echo -e "${BLUE}Step 5: Simulating high latency incident${NC}"
    echo "-----------------------------------------------"
    
    echo -e "${YELLOW}Stopping current app container...${NC}"
    docker-compose stop app
    
    echo -e "${YELLOW}Starting app with 800ms latency...${NC}"
    docker-compose run -d -e ERROR_RATE=0.01 -e SLEEP_MS=800 app
    
    echo -e "${YELLOW}Waiting for app to start...${NC}"
    sleep 10
    
    echo -e "${YELLOW}Generating traffic to trigger latency alerts...${NC}"
    generate_traffic 50 0.1
    
    wait_for_user
    
    echo -e "${BLUE}Step 6: Verifying latency incident${NC}"
    echo "------------------------------------------"
    
    check_metrics
    check_alerts
    
    wait_for_user
    
    echo -e "${BLUE}Step 7: Incident resolution${NC}"
    echo "--------------------------------"
    
    echo -e "${YELLOW}Stopping problematic container...${NC}"
    docker-compose stop app
    
    echo -e "${YELLOW}Starting app with healthy defaults...${NC}"
    docker-compose run -d -e ERROR_RATE=0.01 -e SLEEP_MS=50 app
    
    echo -e "${YELLOW}Waiting for recovery...${NC}"
    sleep 15
    
    echo -e "${BLUE}Step 8: Verifying recovery${NC}"
    echo "--------------------------------"
    
    check_metrics
    check_alerts
    
    echo -e "${GREEN}🎉 Incident simulation complete!${NC}"
    echo ""
    echo -e "${BLUE}Next steps:${NC}"
    echo "1. Review the incident timeline in Grafana"
    echo "2. Check alert history in Alertmanager"
    echo "3. Analyze metrics patterns in Prometheus"
    echo "4. Practice adding new alert rules or dashboard panels"
}

# Check if jq is installed
if ! command -v jq &> /dev/null; then
    echo -e "${RED}❌ jq is required but not installed${NC}"
    echo "Install with: brew install jq (macOS) or apt-get install jq (Ubuntu)"
    exit 1
fi

# Check if docker-compose is available
if ! command -v docker-compose &> /dev/null; then
    echo -e "${RED}❌ docker-compose is required but not installed${NC}"
    exit 1
fi

# Run main function
main "$@"
