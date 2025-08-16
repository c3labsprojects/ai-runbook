#!/bin/bash

# Load Testing Script for Monitoring Demo
# This script generates traffic to test monitoring and alerting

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

# Default values
REQUESTS=1000
CONCURRENT=10
DELAY=0.01

# Function to show usage
show_usage() {
    echo -e "${BLUE}Load Testing Script${NC}"
    echo "===================="
    echo ""
    echo "Usage: $0 [OPTIONS]"
    echo ""
    echo "Options:"
    echo "  -n, --requests NUM    Number of requests (default: 1000)"
    echo "  -c, --concurrent NUM  Number of concurrent requests (default: 10)"
    echo "  -d, --delay SEC       Delay between requests in seconds (default: 0.01)"
    echo "  -h, --help            Show this help message"
    echo ""
    echo "Examples:"
    echo "  $0                     # Run with defaults"
    echo "  $0 -n 500 -c 5        # 500 requests, 5 concurrent"
    echo "  $0 -n 2000 -d 0.001   # 2000 requests, very fast"
    echo ""
}

# Function to parse command line arguments
parse_args() {
    while [[ $# -gt 0 ]]; do
        case $1 in
            -n|--requests)
                REQUESTS="$2"
                shift 2
                ;;
            -c|--concurrent)
                CONCURRENT="$2"
                shift 2
                ;;
            -d|--delay)
                DELAY="$2"
                shift 2
                ;;
            -h|--help)
                show_usage
                exit 0
                ;;
            *)
                echo -e "${RED}Unknown option: $1${NC}"
                show_usage
                exit 1
                ;;
        esac
    done
}

# Function to check if app is running
check_app() {
    if ! curl -s "$APP_URL/health" > /dev/null 2>&1; then
        echo -e "${RED}❌ FastAPI app is not running at $APP_URL${NC}"
        echo "Start the app with: docker-compose up -d"
        exit 1
    fi
    echo -e "${GREEN}✅ FastAPI app is running${NC}"
}

# Function to get baseline metrics
get_baseline() {
    echo -e "${BLUE}📊 Baseline Metrics${NC}"
    echo "-------------------"
    
    # Error rate
    local error_rate=$(curl -s "$PROMETHEUS_URL/api/v1/query" --data-urlencode 'query=rate(http_requests_total{status=~"5.."}[5m]) / rate(http_requests_total[5m])' | jq -r '.data.result[0].value[1]' 2>/dev/null || echo "0")
    
    # P95 latency
    local p95_latency=$(curl -s "$PROMETHEUS_URL/api/v1/query" --data-urlencode 'query=histogram_quantile(0.95, rate(http_request_duration_seconds_bucket[5m]))' | jq -r '.data.result[0].value[1]' 2>/dev/null || echo "0")
    
    # Request rate
    local request_rate=$(curl -s "$PROMETHEUS_URL/api/v1/query" --data-urlencode 'query=rate(http_requests_total[5m])' | jq -r '.data.result[0].value[1]' 2>/dev/null || echo "0")
    
    echo -e "Error Rate: ${YELLOW}$error_rate${NC}"
    echo -e "P95 Latency: ${YELLOW}$p95_latency${NC}"
    echo -e "Request Rate: ${YELLOW}$request_rate${NC}"
    echo ""
}

# Function to run load test
run_load_test() {
    echo -e "${BLUE}🚀 Starting Load Test${NC}"
    echo "====================="
    echo -e "Requests: ${YELLOW}$REQUESTS${NC}"
    echo -e "Concurrent: ${YELLOW}$CONCURRENT${NC}"
    echo -e "Delay: ${YELLOW}${DELAY}s${NC}"
    echo ""
    
    local start_time=$(date +%s)
    
    # Generate requests using curl in parallel
    for i in $(seq 1 $REQUESTS); do
        # Make request in background
        curl -s "$APP_URL/api/test" > /dev/null 2>&1 &
        
        # Control concurrency
        if (( i % CONCURRENT == 0 )); then
            wait
            sleep "$DELAY"
        fi
    done
    
    # Wait for remaining requests
    wait
    
    local end_time=$(date +%s)
    local duration=$((end_time - start_time))
    
    echo -e "${GREEN}✅ Load test complete!${NC}"
    echo -e "Duration: ${YELLOW}${duration}s${NC}"
    echo -e "Average RPS: ${YELLOW}$(echo "scale=2; $REQUESTS / $duration" | bc)${NC}"
    echo ""
}

# Function to get post-test metrics
get_post_test_metrics() {
    echo -e "${BLUE}📊 Post-Test Metrics${NC}"
    echo "---------------------"
    
    # Wait a bit for metrics to settle
    sleep 5
    
    # Error rate
    local error_rate=$(curl -s "$PROMETHEUS_URL/api/v1/query" --data-urlencode 'query=rate(http_requests_total{status=~"5.."}[5m]) / rate(http_requests_total[5m])' | jq -r '.data.result[0].value[1]' 2>/dev/null || echo "0")
    
    # P95 latency
    local p95_latency=$(curl -s "$PROMETHEUS_URL/api/v1/query" --data-urlencode 'query=histogram_quantile(0.95, rate(http_request_duration_seconds_bucket[5m]))' | jq -r '.data.result[0].value[1]' 2>/dev/null || echo "0")
    
    # Request rate
    local request_rate=$(curl -s "$PROMETHEUS_URL/api/v1/query" --data-urlencode 'query=rate(http_requests_total[5m])' | jq -r '.data.result[0].value[1]' 2>/dev/null || echo "0")
    
    echo -e "Error Rate: ${YELLOW}$error_rate${NC}"
    echo -e "P95 Latency: ${YELLOW}$p95_latency${NC}"
    echo -e "Request Rate: ${YELLOW}$request_rate${NC}"
    echo ""
}

# Function to check for alerts
check_alerts() {
    echo -e "${BLUE}🚨 Checking for Alerts${NC}"
    echo "----------------------"
    
    # Check if any alerts are firing
    local alerts=$(curl -s "$PROMETHEUS_URL/api/v1/alerts" | jq -r '.data.result[0].value[1]' 2>/dev/null || echo "")
    
    if [ -n "$alerts" ]; then
        echo -e "${RED}Active alerts detected:${NC}"
        echo "$alerts"
        echo ""
        echo -e "${YELLOW}Check Prometheus Alerts tab: $PROMETHEUS_URL/alerts${NC}"
    else
        echo -e "${GREEN}No active alerts${NC}"
    fi
}

# Function to provide next steps
next_steps() {
    echo -e "${BLUE}📋 Next Steps${NC}"
    echo "============="
    echo "1. Monitor metrics in Prometheus: $PROMETHEUS_URL"
    echo "2. Check for alerts: $PROMETHEUS_URL/alerts"
    echo "3. View dashboards in Grafana: http://localhost:3000 (admin/admin)"
    echo "4. Run incident simulation: ./scripts/simulate_incident.sh"
    echo "5. Check system health: ./scripts/health_check.sh"
    echo ""
}

# Main function
main() {
    parse_args "$@"
    
    echo -e "${BLUE}🔍 Pre-Test Checks${NC}"
    echo "===================="
    
    check_app
    get_baseline
    
    echo -e "${YELLOW}Press Enter to start load test...${NC}"
    read -r
    
    run_load_test
    get_post_test_metrics
    check_alerts
    next_steps
}

# Check if required tools are available
if ! command -v jq &> /dev/null; then
    echo -e "${RED}❌ jq is required but not installed${NC}"
    echo "Install with: brew install jq (macOS) or apt-get install jq (Ubuntu)"
    exit 1
fi

if ! command -v bc &> /dev/null; then
    echo -e "${RED}❌ bc is required but not installed${NC}"
    echo "Install with: brew install bc (macOS) or apt-get install bc (Ubuntu)"
    exit 1
fi

# Run main function
main "$@"
