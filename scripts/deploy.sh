#!/bin/bash

# Legal Search Engine Deployment Script
# This script helps deploy the application using Docker Compose

set -e  # Exit on any error

# Colors for output
RED='\033[0;31m'
GREEN='\033[0;32m'
YELLOW='\033[1;33m'
NC='\033[0m' # No Color

# Function to print colored output
print_status() {
    echo -e "${GREEN}[INFO]${NC} $1"
}

print_warning() {
    echo -e "${YELLOW}[WARNING]${NC} $1"
}

print_error() {
    echo -e "${RED}[ERROR]${NC} $1"
}

# Check if Docker is installed
check_docker() {
    if ! command -v docker &> /dev/null; then
        print_error "Docker is not installed. Please install Docker first."
        exit 1
    fi
    
    if ! command -v docker-compose &> /dev/null; then
        print_error "Docker Compose is not installed. Please install Docker Compose first."
        exit 1
    fi
    
    print_status "Docker and Docker Compose are installed"
}

# Check environment variables
check_env() {
    if [ ! -f ".env" ]; then
        print_warning ".env file not found. Creating from template..."
        cp .env.example .env
        print_warning "Please edit .env file with your configuration before proceeding."
        print_warning "Make sure to set OPENAI_API_KEY for AI functionality."
        read -p "Press Enter to continue after editing .env file..."
    fi
    
    if [ ! -f "ai-service/.env" ]; then
        print_warning "AI service .env file not found. Creating from template..."
        cp ai-service/.env.example ai-service/.env
        print_warning "Please edit ai-service/.env file with your OpenAI API key."
        read -p "Press Enter to continue after editing ai-service/.env file..."
    fi
    
    # Check for OpenAI API key
    if ! grep -q "OPENAI_API_KEY=sk-" ai-service/.env; then
        print_error "OpenAI API key not found in ai-service/.env"
        print_error "Please set OPENAI_API_KEY=your_actual_api_key_here"
        exit 1
    fi
    
    print_status "Environment files are configured"
}

# Create necessary directories
create_directories() {
    print_status "Creating necessary directories..."
    
    mkdir -p backend/uploads
    mkdir -p nginx/ssl
    mkdir -p logs
    
    print_status "Directories created"
}

# Build and start services
deploy_services() {
    local environment=${1:-development}
    
    print_status "Deploying services in $environment mode..."
    
    if [ "$environment" = "production" ]; then
        # Build and start production services
        docker-compose --profile production up -d --build
    else
        # Build and start development services
        docker-compose up -d --build
    fi
    
    print_status "Services deployed successfully"
}

# Wait for services to be healthy
wait_for_services() {
    print_status "Waiting for services to be ready..."
    
    # Wait for MongoDB
    print_status "Waiting for MongoDB..."
    while ! docker-compose exec mongodb mongosh --eval "db.adminCommand('ping')" &> /dev/null; do
        sleep 2
    done
    print_status "MongoDB is ready"
    
    # Wait for Backend
    print_status "Waiting for Backend API..."
    while ! curl -f http://localhost:5000/api/health &> /dev/null; do
        sleep 2
    done
    print_status "Backend API is ready"
    
    # Wait for AI Service
    print_status "Waiting for AI Service..."
    while ! curl -f http://localhost:5001/health &> /dev/null; do
        sleep 2
    done
    print_status "AI Service is ready"
    
    # Wait for Frontend (in development)
    if [ "$1" != "production" ]; then
        print_status "Waiting for Frontend..."
        while ! curl -f http://localhost:3000 &> /dev/null; do
            sleep 2
        done
        print_status "Frontend is ready"
    fi
}

# Seed initial data
seed_data() {
    print_status "Seeding initial data..."
    
    # Seed MongoDB with sample data
    if docker-compose exec backend npm run seed &> /dev/null; then
        print_status "Database seeded successfully"
    else
        print_warning "Database seeding failed or not available"
    fi
}

# Show deployment status
show_status() {
    print_status "Deployment Status:"
    echo ""
    docker-compose ps
    echo ""
    print_status "Application URLs:"
    echo "  Frontend: http://localhost:3000"
    echo "  Backend API: http://localhost:5000/api"
    echo "  AI Service: http://localhost:5001"
    echo "  MongoDB: mongodb://localhost:27017"
    echo ""
    print_status "To view logs: docker-compose logs -f [service-name]"
    print_status "To stop: docker-compose down"
    print_status "To restart: docker-compose restart [service-name]"
}

# Main deployment function
main() {
    local environment=${1:-development}
    
    print_status "Starting Legal Search Engine deployment..."
    print_status "Environment: $environment"
    echo ""
    
    check_docker
    check_env
    create_directories
    deploy_services $environment
    wait_for_services $environment
    seed_data
    show_status
    
    print_status "Deployment completed successfully! 🎉"
}

# Help function
show_help() {
    echo "Legal Search Engine Deployment Script"
    echo ""
    echo "Usage: $0 [ENVIRONMENT]"
    echo ""
    echo "Environments:"
    echo "  development (default) - Deploy with development frontend"
    echo "  production           - Deploy with nginx reverse proxy"
    echo ""
    echo "Examples:"
    echo "  $0                    # Deploy in development mode"
    echo "  $0 development        # Deploy in development mode"
    echo "  $0 production         # Deploy in production mode"
    echo ""
    echo "Requirements:"
    echo "  - Docker and Docker Compose installed"
    echo "  - .env files configured with API keys"
    echo ""
}

# Script entry point
case "${1:-}" in
    "help"|"-h"|"--help")
        show_help
        ;;
    *)
        main "${1:-development}"
        ;;
esac
