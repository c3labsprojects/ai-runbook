#!/bin/bash

# Enterprise AI Support System Setup Script

set -e

# Colors for output
GREEN='\033[0;32m'
YELLOW='\033[1;33m'
BLUE='\033[0;34m'
NC='\033[0m' # No Color

echo -e "${BLUE}🏢 Enterprise AI Support System Setup${NC}"
echo "=========================================="
echo ""

# Make scripts executable
echo -e "${YELLOW}Making scripts executable...${NC}"
chmod +x scripts/*.sh
chmod +x setup.sh

echo -e "${GREEN}✅ Scripts are now executable${NC}"
echo ""

# Check prerequisites
echo -e "${YELLOW}Checking prerequisites...${NC}"

# Check Docker
if command -v docker &> /dev/null; then
    echo -e "${GREEN}✅ Docker is installed${NC}"
else
    echo -e "${YELLOW}⚠️  Docker is not installed. Please install Docker first.${NC}"
    echo "   Visit: https://docs.docker.com/get-docker/"
fi

# Check Docker Compose
if command -v docker-compose &> /dev/null; then
    echo -e "${GREEN}✅ Docker Compose is installed${NC}"
else
    echo -e "${YELLOW}⚠️  Docker Compose is not installed. Please install Docker Compose first.${NC}"
    echo "   Visit: https://docs.docker.com/compose/install/"
fi

# Check jq
if command -v jq &> /dev/null; then
    echo -e "${GREEN}✅ jq is installed${NC}"
else
    echo -e "${YELLOW}⚠️  jq is not installed. Please install jq:${NC}"
    echo "   macOS: brew install jq"
    echo "   Ubuntu: sudo apt-get install jq"
    echo "   CentOS: sudo yum install jq"
fi

# Check curl
if command -v curl &> /dev/null; then
    echo -e "${GREEN}✅ curl is installed${NC}"
else
    echo -e "${YELLOW}⚠️  curl is not installed. Please install curl.${NC}"
fi

echo ""

# Provide next steps
echo -e "${BLUE}🚀 Next Steps:${NC}"
echo "================"
echo ""
echo "1. Start the system:"
echo "   docker-compose up -d"
echo ""
echo "2. Run the enterprise incident simulation:"
echo "   ./scripts/simulate_enterprise_incident.sh"
echo ""
echo "3. Check system health:"
echo "   ./scripts/health_check.sh"
echo ""
echo "4. View the enterprise support playbook:"
echo "   docs/enterprise_support_playbook.md"
echo ""
echo "5. Explore the API documentation:"
echo "   http://localhost:8000/docs"
echo ""

echo -e "${GREEN}🎉 Setup complete! You're ready to demonstrate enterprise support capabilities.${NC}"
echo ""
echo -e "${BLUE}This system demonstrates:${NC}"
echo "• Enterprise case management and SLA tracking"
echo "• Professional customer communication workflows"
echo "• Systematic incident response and escalation"
echo "• Support quality metrics and reporting"
echo "• Enterprise-level support best practices"
echo ""
echo -e "${GREEN}Perfect for showcasing OpenAI Senior Support Engineer skills!${NC}"
