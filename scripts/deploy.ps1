# Legal Search Engine Deployment Script (PowerShell)
# This script helps deploy the application using Docker Compose

param(
    [Parameter(Mandatory=$false)]
    [ValidateSet("development", "production")]
    [string]$Environment = "development",
    
    [Parameter(Mandatory=$false)]
    [switch]$Help
)

# Color functions for output
function Write-Status {
    param([string]$Message)
    Write-Host "[INFO] $Message" -ForegroundColor Green
}

function Write-Warning {
    param([string]$Message)
    Write-Host "[WARNING] $Message" -ForegroundColor Yellow
}

function Write-Error {
    param([string]$Message)
    Write-Host "[ERROR] $Message" -ForegroundColor Red
}

# Show help
if ($Help) {
    Write-Host "Legal Search Engine Deployment Script"
    Write-Host ""
    Write-Host "Usage: .\deploy.ps1 [-Environment <development|production>] [-Help]"
    Write-Host ""
    Write-Host "Parameters:"
    Write-Host "  -Environment  Deployment environment (default: development)"
    Write-Host "  -Help         Show this help message"
    Write-Host ""
    Write-Host "Examples:"
    Write-Host "  .\deploy.ps1                    # Deploy in development mode"
    Write-Host "  .\deploy.ps1 -Environment dev   # Deploy in development mode"
    Write-Host "  .\deploy.ps1 -Environment prod  # Deploy in production mode"
    Write-Host ""
    Write-Host "Requirements:"
    Write-Host "  - Docker Desktop installed and running"
    Write-Host "  - Docker Compose available"
    Write-Host "  - .env files configured with API keys"
    exit 0
}

# Check if Docker is installed and running
function Test-DockerInstallation {
    try {
        $null = Get-Command docker -ErrorAction Stop
        $null = Get-Command docker-compose -ErrorAction Stop
        
        # Check if Docker is running
        $dockerInfo = docker info 2>$null
        if ($LASTEXITCODE -ne 0) {
            throw "Docker is not running"
        }
        
        Write-Status "Docker and Docker Compose are installed and running"
        return $true
    }
    catch {
        Write-Error "Docker is not installed or not running. Please install Docker Desktop and start it."
        return $false
    }
}

# Check environment files
function Test-EnvironmentFiles {
    if (-not (Test-Path ".env")) {
        Write-Warning ".env file not found. Creating from template..."
        Copy-Item ".env.example" ".env"
        Write-Warning "Please edit .env file with your configuration before proceeding."
        Write-Warning "Make sure to set OPENAI_API_KEY for AI functionality."
        $continue = Read-Host "Press Enter to continue after editing .env file..."
    }
    
    if (-not (Test-Path "ai-service\.env")) {
        Write-Warning "AI service .env file not found. Creating from template..."
        Copy-Item "ai-service\.env.example" "ai-service\.env"
        Write-Warning "Please edit ai-service\.env file with your OpenAI API key."
        $continue = Read-Host "Press Enter to continue after editing ai-service\.env file..."
    }
    
    # Check for OpenAI API key
    $envContent = Get-Content "ai-service\.env" -Raw
    if ($envContent -notmatch "OPENAI_API_KEY=sk-") {
        Write-Error "OpenAI API key not found in ai-service\.env"
        Write-Error "Please set OPENAI_API_KEY=your_actual_api_key_here"
        return $false
    }
    
    Write-Status "Environment files are configured"
    return $true
}

# Create necessary directories
function Initialize-Directories {
    Write-Status "Creating necessary directories..."
    
    $directories = @(
        "backend\uploads",
        "nginx\ssl",
        "logs"
    )
    
    foreach ($dir in $directories) {
        if (-not (Test-Path $dir)) {
            New-Item -ItemType Directory -Path $dir -Force | Out-Null
        }
    }
    
    Write-Status "Directories created"
}

# Build and start services
function Deploy-Services {
    param([string]$Env)
    
    Write-Status "Deploying services in $Env mode..."
    
    if ($Env -eq "production") {
        # Build and start production services
        docker-compose --profile production up -d --build
    }
    else {
        # Build and start development services
        docker-compose up -d --build
    }
    
    if ($LASTEXITCODE -eq 0) {
        Write-Status "Services deployed successfully"
        return $true
    }
    else {
        Write-Error "Service deployment failed"
        return $false
    }
}

# Wait for services to be healthy
function Wait-ServicesReady {
    param([string]$Env)
    
    Write-Status "Waiting for services to be ready..."
    
    # Wait for MongoDB
    Write-Status "Waiting for MongoDB..."
    $mongoReady = $false
    $attempts = 0
    $maxAttempts = 30
    
    while (-not $mongoReady -and $attempts -lt $maxAttempts) {
        try {
            $result = docker-compose exec -T mongodb mongosh --eval "db.adminCommand('ping')" 2>$null
            if ($LASTEXITCODE -eq 0) {
                $mongoReady = $true
            }
        }
        catch {
            # MongoDB not ready yet
        }
        
        if (-not $mongoReady) {
            Start-Sleep -Seconds 2
            $attempts++
        }
    }
    
    if ($mongoReady) {
        Write-Status "MongoDB is ready"
    } else {
        Write-Warning "MongoDB may not be fully ready"
    }
    
    # Wait for Backend
    Write-Status "Waiting for Backend API..."
    $backendReady = $false
    $attempts = 0
    $maxAttempts = 30
    
    while (-not $backendReady -and $attempts -lt $maxAttempts) {
        try {
            $response = Invoke-WebRequest -Uri "http://localhost:5000/api/health" -TimeoutSec 5 -ErrorAction Stop
            if ($response.StatusCode -eq 200) {
                $backendReady = $true
            }
        }
        catch {
            # Backend not ready yet
        }
        
        if (-not $backendReady) {
            Start-Sleep -Seconds 2
            $attempts++
        }
    }
    
    if ($backendReady) {
        Write-Status "Backend API is ready"
    } else {
        Write-Warning "Backend API may not be fully ready"
    }
    
    # Wait for AI Service
    Write-Status "Waiting for AI Service..."
    $aiReady = $false
    $attempts = 0
    $maxAttempts = 30
    
    while (-not $aiReady -and $attempts -lt $maxAttempts) {
        try {
            $response = Invoke-WebRequest -Uri "http://localhost:5001/health" -TimeoutSec 5 -ErrorAction Stop
            if ($response.StatusCode -eq 200) {
                $aiReady = $true
            }
        }
        catch {
            # AI service not ready yet
        }
        
        if (-not $aiReady) {
            Start-Sleep -Seconds 2
            $attempts++
        }
    }
    
    if ($aiReady) {
        Write-Status "AI Service is ready"
    } else {
        Write-Warning "AI Service may not be fully ready"
    }
    
    # Wait for Frontend (in development)
    if ($Env -ne "production") {
        Write-Status "Waiting for Frontend..."
        $frontendReady = $false
        $attempts = 0
        $maxAttempts = 30
        
        while (-not $frontendReady -and $attempts -lt $maxAttempts) {
            try {
                $response = Invoke-WebRequest -Uri "http://localhost:3000" -TimeoutSec 5 -ErrorAction Stop
                if ($response.StatusCode -eq 200) {
                    $frontendReady = $true
                }
            }
            catch {
                # Frontend not ready yet
            }
            
            if (-not $frontendReady) {
                Start-Sleep -Seconds 2
                $attempts++
            }
        }
        
        if ($frontendReady) {
            Write-Status "Frontend is ready"
        } else {
            Write-Warning "Frontend may not be fully ready"
        }
    }
}

# Seed initial data
function Initialize-Database {
    Write-Status "Seeding initial data..."
    
    try {
        $result = docker-compose exec -T backend npm run seed
        if ($LASTEXITCODE -eq 0) {
            Write-Status "Database seeded successfully"
        } else {
            Write-Warning "Database seeding failed or not available"
        }
    }
    catch {
        Write-Warning "Database seeding failed or not available"
    }
}

# Show deployment status
function Show-DeploymentStatus {
    Write-Status "Deployment Status:"
    Write-Host ""
    docker-compose ps
    Write-Host ""
    Write-Status "Application URLs:"
    Write-Host "  Frontend: http://localhost:3000"
    Write-Host "  Backend API: http://localhost:5000/api"
    Write-Host "  AI Service: http://localhost:5001"
    Write-Host "  MongoDB: mongodb://localhost:27017"
    Write-Host ""
    Write-Status "Useful Commands:"
    Write-Host "  View logs: docker-compose logs -f [service-name]"
    Write-Host "  Stop all: docker-compose down"
    Write-Host "  Restart: docker-compose restart [service-name]"
    Write-Host "  View status: docker-compose ps"
}

# Main deployment function
function Start-Deployment {
    Write-Status "Starting Legal Search Engine deployment..."
    Write-Status "Environment: $Environment"
    Write-Host ""
    
    if (-not (Test-DockerInstallation)) {
        exit 1
    }
    
    if (-not (Test-EnvironmentFiles)) {
        exit 1
    }
    
    Initialize-Directories
    
    if (-not (Deploy-Services -Env $Environment)) {
        exit 1
    }
    
    Wait-ServicesReady -Env $Environment
    Initialize-Database
    Show-DeploymentStatus
    
    Write-Status "Deployment completed successfully! 🎉"
}

# Start deployment
try {
    Start-Deployment
}
catch {
    Write-Error "Deployment failed: $($_.Exception.Message)"
    exit 1
}
