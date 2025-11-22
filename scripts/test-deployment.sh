#!/bin/bash

# Test Deployment Script
# This script tests all services after deployment to ensure everything is working

set -e

# Colors for output
RED='\033[0;31m'
GREEN='\033[0;32m'
YELLOW='\033[1;33m'
NC='\033[0m' # No Color

# Service URLs
BACKEND_URL="http://localhost:5000"
AI_SERVICE_URL="http://localhost:5001"
FRONTEND_URL="http://localhost:3000"
MONGODB_URL="mongodb://localhost:27017"

echo -e "${GREEN}🧪 Testing Legal Search Engine Deployment${NC}"
echo "=================================="

# Function to test HTTP endpoint
test_endpoint() {
    local url=$1
    local service_name=$2
    local expected_status=${3:-200}
    
    echo -n "Testing $service_name... "
    
    if curl -s -f -o /dev/null -w "%{http_code}" "$url" | grep -q "$expected_status"; then
        echo -e "${GREEN}✓ PASS${NC}"
        return 0
    else
        echo -e "${RED}✗ FAIL${NC}"
        echo -e "${RED}  Could not reach $url${NC}"
        return 1
    fi
}

# Function to test service health
test_service_health() {
    local url=$1
    local service_name=$2
    
    echo -n "Testing $service_name health... "
    
    response=$(curl -s "$url" 2>/dev/null || echo "")
    
    if [[ $? -eq 0 && -n "$response" ]]; then
        echo -e "${GREEN}✓ PASS${NC}"
        echo "  Response: $(echo "$response" | head -c 100)..."
        return 0
    else
        echo -e "${RED}✗ FAIL${NC}"
        return 1
    fi
}

# Function to test MongoDB connection
test_mongodb() {
    echo -n "Testing MongoDB connection... "
    
    if docker exec mongodb mongosh --eval "db.adminCommand('ping')" >/dev/null 2>&1; then
        echo -e "${GREEN}✓ PASS${NC}"
        return 0
    else
        echo -e "${RED}✗ FAIL${NC}"
        echo "  Could not connect to MongoDB"
        return 1
    fi
}

# Function to test AI service with actual request
test_ai_functionality() {
    echo -n "Testing AI search functionality... "
    
    # Test semantic search
    response=$(curl -s -X POST "$AI_SERVICE_URL/search" \
        -H "Content-Type: application/json" \
        -d '{"query": "contract dispute", "limit": 3}' 2>/dev/null || echo "")
    
    if [[ $? -eq 0 && -n "$response" && "$response" != *"error"* ]]; then
        echo -e "${GREEN}✓ PASS${NC}"
        echo "  AI search returned results"
        return 0
    else
        echo -e "${YELLOW}⚠ WARNING${NC}"
        echo "  AI search may not be fully configured (check OpenAI API key)"
        return 1
    fi
}

# Function to test backend API
test_backend_api() {
    echo -n "Testing backend API endpoints... "
    
    # Test cases endpoint
    response=$(curl -s "$BACKEND_URL/api/cases" 2>/dev/null || echo "")
    
    if [[ $? -eq 0 && -n "$response" ]]; then
        echo -e "${GREEN}✓ PASS${NC}"
        echo "  API returned case data"
        return 0
    else
        echo -e "${RED}✗ FAIL${NC}"
        return 1
    fi
}

# Function to test frontend
test_frontend() {
    echo -n "Testing frontend accessibility... "
    
    if curl -s -f "$FRONTEND_URL" >/dev/null 2>&1; then
        echo -e "${GREEN}✓ PASS${NC}"
        echo "  Frontend is accessible"
        return 0
    else
        echo -e "${RED}✗ FAIL${NC}"
        echo "  Frontend not accessible at $FRONTEND_URL"
        return 1
    fi
}

# Function to check Docker containers
check_containers() {
    echo -e "${YELLOW}Checking Docker containers...${NC}"
    
    containers=("mongodb" "backend" "ai-service" "frontend")
    all_running=true
    
    for container in "${containers[@]}"; do
        if docker ps --format "table {{.Names}}" | grep -q "^${container}$"; then
            echo -e "  ${GREEN}✓ $container is running${NC}"
        else
            echo -e "  ${RED}✗ $container is not running${NC}"
            all_running=false
        fi
    done
    
    if [ "$all_running" = true ]; then
        return 0
    else
        return 1
    fi
}

# Run all tests
echo -e "${YELLOW}Step 1: Checking Docker containers${NC}"
check_containers
containers_ok=$?

echo ""
echo -e "${YELLOW}Step 2: Testing service connectivity${NC}"

# Test MongoDB
echo ""
test_mongodb
mongodb_ok=$?

# Test backend health
echo ""
test_service_health "$BACKEND_URL/api/health" "Backend API"
backend_health_ok=$?

# Test AI service health
echo ""
test_service_health "$AI_SERVICE_URL/health" "AI Service"
ai_health_ok=$?

# Test frontend
echo ""
test_frontend
frontend_ok=$?

echo ""
echo -e "${YELLOW}Step 3: Testing functionality${NC}"

# Test backend API
echo ""
test_backend_api
backend_api_ok=$?

# Test AI functionality
echo ""
test_ai_functionality
ai_functionality_ok=$?

echo ""
echo "=================================="
echo -e "${GREEN}🎯 Test Results Summary${NC}"
echo "=================================="

# Summary
total_tests=7
passed_tests=0

[ $containers_ok -eq 0 ] && ((passed_tests++))
[ $mongodb_ok -eq 0 ] && ((passed_tests++))
[ $backend_health_ok -eq 0 ] && ((passed_tests++))
[ $ai_health_ok -eq 0 ] && ((passed_tests++))
[ $frontend_ok -eq 0 ] && ((passed_tests++))
[ $backend_api_ok -eq 0 ] && ((passed_tests++))
[ $ai_functionality_ok -eq 0 ] && ((passed_tests++))

echo -e "Tests passed: ${GREEN}$passed_tests${NC}/$total_tests"

if [ $passed_tests -eq $total_tests ]; then
    echo -e "${GREEN}🎉 All tests passed! Your deployment is working perfectly.${NC}"
    echo ""
    echo "🌐 Access your application:"
    echo "  Frontend: $FRONTEND_URL"
    echo "  Backend API: $BACKEND_URL/api"
    echo "  AI Service: $AI_SERVICE_URL"
    exit 0
else
    echo -e "${YELLOW}⚠ Some tests failed. Check the logs below:${NC}"
    echo ""
    
    # Show container logs for failed services
    if [ $backend_health_ok -ne 0 ] || [ $backend_api_ok -ne 0 ]; then
        echo -e "${RED}Backend logs:${NC}"
        docker-compose logs --tail=10 backend 2>/dev/null || echo "Could not get backend logs"
        echo ""
    fi
    
    if [ $ai_health_ok -ne 0 ] || [ $ai_functionality_ok -ne 0 ]; then
        echo -e "${RED}AI Service logs:${NC}"
        docker-compose logs --tail=10 ai-service 2>/dev/null || echo "Could not get AI service logs"
        echo ""
    fi
    
    if [ $frontend_ok -ne 0 ]; then
        echo -e "${RED}Frontend logs:${NC}"
        docker-compose logs --tail=10 frontend 2>/dev/null || echo "Could not get frontend logs"
        echo ""
    fi
    
    echo -e "${YELLOW}💡 Troubleshooting tips:${NC}"
    echo "1. Check if all containers are running: docker-compose ps"
    echo "2. View logs: docker-compose logs -f [service-name]"
    echo "3. Restart services: docker-compose restart"
    echo "4. Check environment variables in .env files"
    echo "5. Verify OpenAI API key is set in ai-service/.env"
    
    exit 1
fi
