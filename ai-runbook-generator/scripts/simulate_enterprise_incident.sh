#!/bin/bash

# Enterprise Incident Simulation Script
# This script demonstrates enterprise-level customer support workflows for AI/ML services

set -e

# Colors for output
RED='\033[0;31m'
GREEN='\033[0;32m'
YELLOW='\033[1;33m'
BLUE='\033[0;34m'
PURPLE='\033[0;35m'
CYAN='\033[0;36m'
NC='\033[0m' # No Color

# Configuration
API_URL="http://localhost:8000"
PROMETHEUS_URL="http://localhost:9090"
ALERTMANAGER_URL="http://localhost:9093"
GRAFANA_URL="http://localhost:3000"

# Case tracking
CASE_ID=""
CUSTOMER_NAME="Major Bank X"

echo -e "${BLUE}🏢 Enterprise AI Support Incident Simulation${NC}"
echo "================================================"
echo ""
echo -e "${CYAN}This simulation demonstrates:${NC}"
echo "• Enterprise case intake and triage"
echo "• SLA management and compliance tracking"
echo "• Professional customer communication"
echo "• Escalation workflows and resolution"
echo "• Support quality metrics and reporting"
echo ""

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

# Function to create enterprise case
create_enterprise_case() {
    echo -e "${BLUE}📋 Step 1: Creating Enterprise Support Case${NC}"
    echo "================================================"
    
    local case_data='{
        "customer_name": "'$CUSTOMER_NAME'",
        "customer_tier": "enterprise",
        "severity": "P1",
        "issue_type": "api_errors",
        "business_impact": "Trading application experiencing 50% API error rate, $10M daily trading volume at risk",
        "reported_by": "CTO",
        "contact_email": "cto@bankx.com"
    }'
    
    echo -e "${YELLOW}Creating P1 case for $CUSTOMER_NAME...${NC}"
    
    local response=$(curl -s -X POST "$API_URL/api/cases" \
        -H "Content-Type: application/json" \
        -d "$case_data")
    
    CASE_ID=$(echo "$response" | jq -r '.case_id')
    
    if [ "$CASE_ID" != "null" ] && [ -n "$CASE_ID" ]; then
        echo -e "${GREEN}✅ Case created successfully!${NC}"
        echo -e "Case ID: ${YELLOW}$CASE_ID${NC}"
        echo -e "SLA Deadline: ${YELLOW}$(echo "$response" | jq -r '.sla_deadline')${NC}"
        echo -e "Message: ${YELLOW}$(echo "$response" | jq -r '.message')${NC}"
    else
        echo -e "${RED}❌ Failed to create case${NC}"
        echo "Response: $response"
        exit 1
    fi
    
    echo ""
}

# Function to send initial acknowledgment
send_initial_acknowledgment() {
    echo -e "${BLUE}📧 Step 2: Sending Initial Acknowledgment${NC}"
    echo "============================================="
    
    local response_data='{
        "message": "We acknowledge your P1 incident report. Our team is actively investigating the API error spike. We will provide updates every 15 minutes until resolution.",
        "response_type": "acknowledgment",
        "sla_commitment": "15-minute response, 1-hour resolution"
    }'
    
    echo -e "${YELLOW}Sending initial acknowledgment to customer...${NC}"
    
    local response=$(curl -s -X POST "$API_URL/api/cases/$CASE_ID/responses" \
        -H "Content-Type: application/json" \
        -d "$response_data")
    
    if echo "$response" | jq -e '.message' > /dev/null 2>&1; then
        echo -e "${GREEN}✅ Acknowledgment sent successfully!${NC}"
        echo -e "Response ID: ${YELLOW}$(echo "$response" | jq -r '.response_id')${NC}"
        echo -e "Timestamp: ${YELLOW}$(echo "$response" | jq -r '.timestamp')${NC}"
    else
        echo -e "${RED}❌ Failed to send acknowledgment${NC}"
        echo "Response: $response"
    fi
    
    echo ""
}

# Function to escalate case
escalate_case() {
    echo -e "${BLUE}🚨 Step 3: Escalating Case to Engineering${NC}"
    echo "============================================="
    
    local escalation_data='{
        "escalation_reason": "Reproducible API errors affecting multiple enterprise customers, requires immediate engineering attention",
        "escalation_level": "engineering_oncall",
        "estimated_resolution": "30 minutes"
    }'
    
    echo -e "${YELLOW}Escalating case to engineering team...${NC}"
    
    local response=$(curl -s -X POST "$API_URL/api/cases/$CASE_ID/escalate" \
        -H "Content-Type: application/json" \
        -d "$escalation_data")
    
    if echo "$response" | jq -e '.message' > /dev/null 2>&1; then
        echo -e "${GREEN}✅ Case escalated successfully!${NC}"
        echo -e "Escalation Level: ${YELLOW}$(echo "$response" | jq -r '.escalation_level')${NC}"
        echo -e "Estimated Resolution: ${YELLOW}$(echo "$response" | jq -r '.estimated_resolution')${NC}"
    else
        echo -e "${RED}❌ Failed to escalate case${NC}"
        echo "Response: $response"
    fi
    
    echo ""
}

# Function to send progress update
send_progress_update() {
    echo -e "${BLUE}📊 Step 4: Sending Progress Update${NC}"
    echo "====================================="
    
    local progress_data='{
        "message": "Update: We have identified the root cause and are implementing a fix. Expected resolution within 30 minutes. We have implemented temporary rate limiting to minimize impact.",
        "response_type": "progress_update"
    }'
    
    echo -e "${YELLOW}Sending progress update to customer...${NC}"
    
    local response=$(curl -s -X POST "$API_URL/api/cases/$CASE_ID/responses" \
        -H "Content-Type: application/json" \
        -d "$progress_data")
    
    if echo "$response" | jq -e '.message' > /dev/null 2>&1; then
        echo -e "${GREEN}✅ Progress update sent successfully!${NC}"
        echo -e "Response ID: ${YELLOW}$(echo "$response" | jq -r '.response_id')${NC}"
    else
        echo -e "${RED}❌ Failed to send progress update${NC}"
        echo "Response: $response"
    fi
    
    echo ""
}

# Function to generate customer communication
generate_customer_communication() {
    echo -e "${BLUE}✉️  Step 5: Generating Customer Communication${NC}"
    echo "============================================="
    
    echo -e "${YELLOW}Generating business stakeholder update...${NC}"
    
    local business_update=$(curl -s -X POST "$API_URL/api/cases/$CASE_ID/generate_update" \
        -H "Content-Type: application/json" \
        -d '{
            "update_type": "progress_update",
            "audience": "business_stakeholders",
            "include_technical_details": false
        }')
    
    if echo "$business_update" | jq -e '.update_text' > /dev/null 2>&1; then
        echo -e "${GREEN}✅ Business update generated successfully!${NC}"
        echo ""
        echo -e "${CYAN}Business Stakeholder Update:${NC}"
        echo "----------------------------------------"
        echo "$(echo "$business_update" | jq -r '.update_text')"
        echo ""
    else
        echo -e "${RED}❌ Failed to generate business update${NC}"
    fi
    
    echo -e "${YELLOW}Generating technical team update...${NC}"
    
    local technical_update=$(curl -s -X POST "$API_URL/api/cases/$CASE_ID/generate_update" \
        -H "Content-Type: application/json" \
        -d '{
            "update_type": "progress_update",
            "audience": "technical_team",
            "include_technical_details": true
        }')
    
    if echo "$technical_update" | jq -e '.update_text' > /dev/null 2>&1; then
        echo -e "${GREEN}✅ Technical update generated successfully!${NC}"
        echo ""
        echo -e "${CYAN}Technical Team Update:${NC}"
        echo "--------------------------------"
        echo "$(echo "$technical_update" | jq -r '.update_text')"
        echo ""
    else
        echo -e "${RED}❌ Failed to generate technical update${NC}"
    fi
    
    echo ""
}

# Function to check SLA compliance
check_sla_compliance() {
    echo -e "${BLUE}⏰ Step 6: Checking SLA Compliance${NC}"
    echo "====================================="
    
    echo -e "${YELLOW}Checking SLA status for all cases...${NC}"
    
    local sla_status=$(curl -s "$API_URL/api/cases/sla-status")
    
    if echo "$sla_status" | jq -e '.total_cases' > /dev/null 2>&1; then
        echo -e "${GREEN}✅ SLA status retrieved successfully!${NC}"
        echo ""
        echo -e "${CYAN}SLA Compliance Summary:${NC}"
        echo "---------------------------"
        echo -e "Total Cases: ${YELLOW}$(echo "$sla_status" | jq -r '.total_cases')${NC}"
        echo -e "Within SLA: ${GREEN}$(echo "$sla_status" | jq -r '.within_sla')${NC}"
        echo -e "Violating SLA: ${RED}$(echo "$sla_status" | jq -r '.violating_sla')${NC}"
        echo ""
        
        # Show cases by severity
        echo -e "${CYAN}Cases by Severity:${NC}"
        echo "-------------------"
        echo "$sla_status" | jq -r '.cases_by_severity | to_entries[] | "\(.key): \(.value.total) total, \(.value.violating) violating"'
        echo ""
        
        # Show cases by tier
        echo -e "${CYAN}Cases by Customer Tier:${NC}"
        echo "---------------------------"
        echo "$sla_status" | jq -r '.cases_by_tier | to_entries[] | "\(.key): \(.value.total) total, \(.value.violating) violating"'
    else
        echo -e "${RED}❌ Failed to retrieve SLA status${NC}"
        echo "Response: $sla_status"
    fi
    
    echo ""
}

# Function to check support quality metrics
check_support_metrics() {
    echo -e "${BLUE}📈 Step 7: Checking Support Quality Metrics${NC}"
    echo "========================================="
    
    echo -e "${YELLOW}Retrieving support quality metrics...${NC}"
    
    local metrics=$(curl -s "$API_URL/api/metrics/support-quality")
    
    if echo "$metrics" | jq -e '.total_cases' > /dev/null 2>&1; then
        echo -e "${GREEN}✅ Support metrics retrieved successfully!${NC}"
        echo ""
        echo -e "${CYAN}Support Quality Metrics:${NC}"
        echo "---------------------------"
        echo -e "Total Cases: ${YELLOW}$(echo "$metrics" | jq -r '.total_cases')${NC}"
        echo -e "Resolved Cases: ${GREEN}$(echo "$metrics" | jq -r '.resolved_cases')${NC}"
        echo -e "Active Cases: ${BLUE}$(echo "$metrics" | jq -r '.active_cases')${NC}"
        echo -e "Average Response Time: ${YELLOW}$(echo "$metrics" | jq -r '.average_response_time_seconds')s${NC}"
        echo -e "SLA Compliance Rate: ${GREEN}$(echo "$metrics" | jq -r '.sla_compliance_rate_percent')%${NC}"
        echo -e "SLA Violations: ${RED}$(echo "$metrics" | jq -r '.sla_violations')${NC}"
    else
        echo -e "${RED}❌ Failed to retrieve support metrics${NC}"
        echo "Response: $metrics"
    fi
    
    echo ""
}

# Function to resolve case
resolve_case() {
    echo -e "${BLUE}✅ Step 8: Resolving Case${NC}"
    echo "========================="
    
    echo -e "${YELLOW}Resolving the support case...${NC}"
    
    local response=$(curl -s -X POST "$API_URL/api/cases/$CASE_ID/resolve" \
        -H "Content-Type: application/json" \
        -d '{"resolution_notes": "API errors resolved through infrastructure scaling and rate limiting optimization. Customer validated recovery."}')
    
    if echo "$response" | jq -e '.message' > /dev/null 2>&1; then
        echo -e "${GREEN}✅ Case resolved successfully!${NC}"
        echo -e "Resolution Time: ${YELLOW}$(echo "$response" | jq -r '.resolution_time')${NC}"
        echo -e "Total Duration: ${YELLOW}$(echo "$response" | jq -r '.total_duration')${NC}"
    else
        echo -e "${RED}❌ Failed to resolve case${NC}"
        echo "Response: $response"
    fi
    
    echo ""
}

# Function to show final summary
show_final_summary() {
    echo -e "${BLUE}🎯 Simulation Complete - Final Summary${NC}"
    echo "============================================="
    echo ""
    echo -e "${CYAN}What We Demonstrated:${NC}"
    echo "• Enterprise case intake with proper severity classification"
    echo "• SLA management and compliance tracking"
    echo "• Professional customer communication workflows"
    echo "• Case escalation to engineering teams"
    echo "• Progress updates and stakeholder management"
    echo "• Support quality metrics and reporting"
    echo "• Case resolution and documentation"
    echo ""
    
    echo -e "${CYAN}Key Enterprise Support Skills:${NC}"
    echo "• Understanding of customer tiers and SLA commitments"
    echo "• Professional communication with business stakeholders"
    echo "• Systematic case management and escalation"
    echo "• Metrics-driven support quality assessment"
    echo "• Structured incident response workflows"
    echo ""
    
    echo -e "${CYAN}Next Steps for Practice:${NC}"
    echo "1. Create additional cases with different severities and customer tiers"
    echo "2. Practice escalation workflows and customer updates"
    echo "3. Explore support playbooks and workflow automation"
    echo "4. Analyze support metrics and identify improvement opportunities"
    echo "5. Test SLA compliance under various scenarios"
    echo ""
    
    echo -e "${GREEN}🎉 This demonstrates the enterprise support capabilities expected at OpenAI!${NC}"
    echo ""
}

# Function to provide next steps
next_steps() {
    echo -e "${BLUE}📋 Next Steps for Further Practice${NC}"
    echo "========================================="
    echo ""
    echo -e "${CYAN}1. Explore the API Documentation:${NC}"
    echo "   Open: $API_URL/docs"
    echo ""
    echo -e "${CYAN}2. Check Support Dashboard:${NC}"
    echo "   Grafana: $GRAFANA_URL (admin/admin)"
    echo ""
    echo -e "${CYAN}3. Monitor Support Metrics:${NC}"
    echo "   Prometheus: $PROMETHEUS_URL"
    echo ""
    echo -e "${CYAN}4. Create Additional Test Cases:${NC}"
    echo "   Try different customer tiers, severities, and issue types"
    echo ""
    echo -e "${CYAN}5. Practice Customer Communication:${NC}"
    echo "   Generate updates for different audiences and scenarios"
    echo ""
}

# Main simulation flow
main() {
    echo -e "${BLUE}🔍 Pre-Simulation Checks${NC}"
    echo "============================="
    
    check_service "Enterprise Support API" "$API_URL/health"
    check_service "Prometheus" "$PROMETHEUS_URL"
    check_service "Alertmanager" "$ALERTMANAGER_URL"
    check_service "Grafana" "$GRAFANA_URL"
    
    echo ""
    echo -e "${YELLOW}All services are running. Ready to begin enterprise incident simulation.${NC}"
    echo ""
    
    wait_for_user
    
    create_enterprise_case
    wait_for_user
    
    send_initial_acknowledgment
    wait_for_user
    
    escalate_case
    wait_for_user
    
    send_progress_update
    wait_for_user
    
    generate_customer_communication
    wait_for_user
    
    check_sla_compliance
    wait_for_user
    
    check_support_metrics
    wait_for_user
    
    resolve_case
    wait_for_user
    
    show_final_summary
    wait_for_user
    
    next_steps
}

# Check if required tools are available
if ! command -v jq &> /dev/null; then
    echo -e "${RED}❌ jq is required but not installed${NC}"
    echo "Install with: brew install jq (macOS) or apt-get install jq (Ubuntu)"
    exit 1
fi

if ! command -v curl &> /dev/null; then
    echo -e "${RED}❌ curl is required but not installed${NC}"
    exit 1
fi

# Run main function
main "$@"
