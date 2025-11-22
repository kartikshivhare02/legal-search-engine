# Test Deployment Script for Windows
# This script tests all services after deployment to ensure everything is working

param(
    [string]$BackendUrl = "http://localhost:5000",
    [string]$AiServiceUrl = "http://localhost:5001", 
    [string]$FrontendUrl = "http://localhost:3000"
)

# Colors for output
$Colors = @{
    Red = "Red"
    Green = "Green"
    Yellow = "Yellow"
    White = "White"
}

function Write-ColorOutput {
    param(
        [string]$Message,
        [string]$Color = "White"
    )
    Write-Host $Message -ForegroundColor $Colors[$Color]
}

function Test-HttpEndpoint {
    param(
        [string]$Url,
        [string]$ServiceName,
        [int]$ExpectedStatus = 200
    )
    
    Write-Host -NoNewline "Testing $ServiceName... "
    
    try {
        $response = Invoke-WebRequest -Uri $Url -UseBasicParsing -TimeoutSec 10 -ErrorAction Stop
        if ($response.StatusCode -eq $ExpectedStatus) {
            Write-ColorOutput "✓ PASS" "Green"
            return $true
        } else {
            Write-ColorOutput "✗ FAIL" "Red"
            Write-ColorOutput "  Expected status $ExpectedStatus, got $($response.StatusCode)" "Red"
            return $false
        }
    } catch {
        Write-ColorOutput "✗ FAIL" "Red"
        Write-ColorOutput "  Could not reach $Url" "Red"
        return $false
    }
}

function Test-ServiceHealth {
    param(
        [string]$Url,
        [string]$ServiceName
    )
    
    Write-Host -NoNewline "Testing $ServiceName health... "
    
    try {
        $response = Invoke-RestMethod -Uri $Url -UseBasicParsing -TimeoutSec 10 -ErrorAction Stop
        Write-ColorOutput "✓ PASS" "Green"
        Write-Host "  Response: $($response | ConvertTo-Json -Compress | Substring 0, [math]::Min(100, ($response | ConvertTo-Json -Compress).Length))..."
        return $true
    } catch {
        Write-ColorOutput "✗ FAIL" "Red"
        return $false
    }
}

function Test-MongoDB {
    Write-Host -NoNewline "Testing MongoDB connection... "
    
    try {
        $result = docker exec mongodb mongosh --eval "db.adminCommand('ping')" 2>$null
        if ($LASTEXITCODE -eq 0) {
            Write-ColorOutput "✓ PASS" "Green"
            return $true
        } else {
            Write-ColorOutput "✗ FAIL" "Red"
            Write-ColorOutput "  Could not connect to MongoDB" "Red"
            return $false
        }
    } catch {
        Write-ColorOutput "✗ FAIL" "Red"
        Write-ColorOutput "  MongoDB container not accessible" "Red"
        return $false
    }
}

function Test-AIFunctionality {
    Write-Host -NoNewline "Testing AI search functionality... "
    
    try {
        $body = @{
            query = "contract dispute"
            limit = 3
        } | ConvertTo-Json
        
        $response = Invoke-RestMethod -Uri "$AiServiceUrl/search" -Method Post -ContentType "application/json" -Body $body -UseBasicParsing -TimeoutSec 30 -ErrorAction Stop
        
        if ($response -and $response.results) {
            Write-ColorOutput "✓ PASS" "Green"
            Write-Host "  AI search returned $($response.results.Count) results"
            return $true
        } else {
            Write-ColorOutput "⚠ WARNING" "Yellow"
            Write-ColorOutput "  AI search may not be fully configured (check OpenAI API key)" "Yellow"
            return $false
        }
    } catch {
        Write-ColorOutput "⚠ WARNING" "Yellow"
        Write-ColorOutput "  AI functionality test failed (may need OpenAI API key)" "Yellow"
        return $false
    }
}

function Test-BackendAPI {
    Write-Host -NoNewline "Testing backend API endpoints... "
    
    try {
        $response = Invoke-RestMethod -Uri "$BackendUrl/api/cases" -UseBasicParsing -TimeoutSec 10 -ErrorAction Stop
        Write-ColorOutput "✓ PASS" "Green"
        Write-Host "  API returned $($response.Count) cases"
        return $true
    } catch {
        Write-ColorOutput "✗ FAIL" "Red"
        return $false
    }
}

function Test-Frontend {
    Write-Host -NoNewline "Testing frontend accessibility... "
    
    try {
        $response = Invoke-WebRequest -Uri $FrontendUrl -UseBasicParsing -TimeoutSec 10 -ErrorAction Stop
        Write-ColorOutput "✓ PASS" "Green"
        Write-Host "  Frontend is accessible"
        return $true
    } catch {
        Write-ColorOutput "✗ FAIL" "Red"
        Write-ColorOutput "  Frontend not accessible at $FrontendUrl" "Red"
        return $false
    }
}

function Test-Containers {
    Write-ColorOutput "Checking Docker containers..." "Yellow"
    
    $containers = @("mongodb", "backend", "ai-service", "frontend")
    $allRunning = $true
    
    foreach ($container in $containers) {
        $result = docker ps --format "table {{.Names}}" | Select-String "^$container$"
        if ($result) {
            Write-ColorOutput "  ✓ $container is running" "Green"
        } else {
            Write-ColorOutput "  ✗ $container is not running" "Red"
            $allRunning = $false
        }
    }
    
    return $allRunning
}

# Main execution
Write-ColorOutput "🧪 Testing Legal Search Engine Deployment" "Green"
Write-Host "=================================="

# Step 1: Check containers
Write-Host ""
Write-ColorOutput "Step 1: Checking Docker containers" "Yellow"
$containersOk = Test-Containers

# Step 2: Test connectivity
Write-Host ""
Write-ColorOutput "Step 2: Testing service connectivity" "Yellow"

# Test MongoDB
Write-Host ""
$mongodbOk = Test-MongoDB

# Test backend health
Write-Host ""
$backendHealthOk = Test-ServiceHealth "$BackendUrl/api/health" "Backend API"

# Test AI service health
Write-Host ""
$aiHealthOk = Test-ServiceHealth "$AiServiceUrl/health" "AI Service"

# Test frontend
Write-Host ""
$frontendOk = Test-Frontend

# Step 3: Test functionality
Write-Host ""
Write-ColorOutput "Step 3: Testing functionality" "Yellow"

# Test backend API
Write-Host ""
$backendApiOk = Test-BackendAPI

# Test AI functionality
Write-Host ""
$aiFunctionalityOk = Test-AIFunctionality

# Summary
Write-Host ""
Write-Host "=================================="
Write-ColorOutput "🎯 Test Results Summary" "Green"
Write-Host "=================================="

$totalTests = 7
$passedTests = 0

if ($containersOk) { $passedTests++ }
if ($mongodbOk) { $passedTests++ }
if ($backendHealthOk) { $passedTests++ }
if ($aiHealthOk) { $passedTests++ }
if ($frontendOk) { $passedTests++ }
if ($backendApiOk) { $passedTests++ }
if ($aiFunctionalityOk) { $passedTests++ }

Write-Host "Tests passed: " -NoNewline
Write-ColorOutput "$passedTests/$totalTests" "Green"

if ($passedTests -eq $totalTests) {
    Write-ColorOutput "🎉 All tests passed! Your deployment is working perfectly." "Green"
    Write-Host ""
    Write-ColorOutput "🌐 Access your application:" "White"
    Write-Host "  Frontend: $FrontendUrl"
    Write-Host "  Backend API: $BackendUrl/api"
    Write-Host "  AI Service: $AiServiceUrl"
    exit 0
} else {
    Write-ColorOutput "⚠ Some tests failed. Check the logs below:" "Yellow"
    Write-Host ""
    
    # Show container logs for failed services
    if (-not $backendHealthOk -or -not $backendApiOk) {
        Write-ColorOutput "Backend logs:" "Red"
        docker-compose logs --tail=10 backend 2>$null
        Write-Host ""
    }
    
    if (-not $aiHealthOk -or -not $aiFunctionalityOk) {
        Write-ColorOutput "AI Service logs:" "Red"
        docker-compose logs --tail=10 ai-service 2>$null
        Write-Host ""
    }
    
    if (-not $frontendOk) {
        Write-ColorOutput "Frontend logs:" "Red"
        docker-compose logs --tail=10 frontend 2>$null
        Write-Host ""
    }
    
    Write-ColorOutput "💡 Troubleshooting tips:" "Yellow"
    Write-Host "1. Check if all containers are running: docker-compose ps"
    Write-Host "2. View logs: docker-compose logs -f [service-name]"
    Write-Host "3. Restart services: docker-compose restart"
    Write-Host "4. Check environment variables in .env files"
    Write-Host "5. Verify OpenAI API key is set in ai-service/.env"
    
    exit 1
}
