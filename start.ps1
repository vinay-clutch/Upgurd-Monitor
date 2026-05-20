# UpGuard - Quick Start Script (No Docker needed!)
$rootPath = $PSScriptRoot

Write-Host "🧹 Cleaning up existing processes on port 8080..." -ForegroundColor Gray
try {
    $portProcess = Get-NetTCPConnection -LocalPort 8080 -ErrorAction SilentlyContinue
    if ($portProcess) {
        $portProcess | Foreach-Object { Stop-Process -Id $_.OwningProcess -Force -ErrorAction SilentlyContinue }
        Write-Host "✅ Port 8080 released." -ForegroundColor Green
    }
} catch {}

Stop-Process -Name node -ErrorAction SilentlyContinue

Write-Host ""
Write-Host "==============================" -ForegroundColor Cyan
Write-Host "   UpGuard Monitoring Tool    " -ForegroundColor Cyan  
Write-Host "==============================" -ForegroundColor Cyan
Write-Host ""

# Start Backend
Write-Host "Starting Backend..." -ForegroundColor Yellow
Start-Process powershell -ArgumentList "-NoExit", "-Command", 
  "Set-Location '$rootPath\Backend'; Write-Host 'BACKEND RUNNING' -ForegroundColor Green; npm run dev"

Start-Sleep -Seconds 5

# Start Worker 1 (Mumbai)
Write-Host "Starting Mumbai Worker (ap-south-1)..." -ForegroundColor Magenta
Start-Process powershell -ArgumentList "-NoExit", "-Command", "Set-Location '$rootPath\Backend'; `$env:REGION_ID='ap-south-1'; `$env:WORKER_ID='worker-mumbai'; Write-Host 'WORKER (MUMBAI) RUNNING' -ForegroundColor Magenta; npm run worker"
Start-Sleep -Seconds 2

# Start Worker 2 (Singapore)
Write-Host "Starting Singapore Worker (ap-southeast-1)..." -ForegroundColor Yellow
Start-Process powershell -ArgumentList "-NoExit", "-Command", "Set-Location '$rootPath\Backend'; `$env:REGION_ID='ap-southeast-1'; `$env:WORKER_ID='worker-singapore'; Write-Host 'WORKER (SINGAPORE) RUNNING' -ForegroundColor Yellow; npm run worker"
Start-Sleep -Seconds 2

# Start Worker 3 (US East)
Write-Host "Starting US East Worker (us-east-1)..." -ForegroundColor Blue
Start-Process powershell -ArgumentList "-NoExit", "-Command", "Set-Location '$rootPath\Backend'; `$env:REGION_ID='us-east-1'; `$env:WORKER_ID='worker-us'; Write-Host 'WORKER (US EAST) RUNNING' -ForegroundColor Blue; npm run worker"
Start-Sleep -Seconds 2
Start-Sleep -Seconds 2

# Start Pusher
Write-Host "Starting Pusher..." -ForegroundColor Yellow
Start-Process powershell -ArgumentList "-NoExit", "-Command",
  "Set-Location '$rootPath\Backend'; Write-Host 'PUSHER RUNNING' -ForegroundColor Blue; npm run pusher"

Start-Sleep -Seconds 2

# Start AI/ML Analytics Worker
Write-Host "Starting AI/ML Analytics Worker..." -ForegroundColor Cyan
Start-Process powershell -ArgumentList "-NoExit", "-Command",
  "Set-Location '$rootPath\Backend'; Write-Host 'AI/ML ANALYTICS WORKER RUNNING' -ForegroundColor Cyan; npm run analytics"

Start-Sleep -Seconds 2

# Start Frontend
Write-Host "Starting Frontend..." -ForegroundColor Yellow
Start-Process powershell -ArgumentList "-NoExit", "-Command",
  "Set-Location '$rootPath\Frontend'; Write-Host 'FRONTEND RUNNING' -ForegroundColor Cyan; npm run dev"

Start-Sleep -Seconds 3

Write-Host ""
Write-Host "✅ ALL SERVICES STARTED!" -ForegroundColor Green
Write-Host ""
Write-Host "🌐 Open this in browser:" -ForegroundColor White
Write-Host "   http://localhost:5173" -ForegroundColor Cyan
Write-Host ""
Write-Host "📊 Backend API:" -ForegroundColor White
Write-Host "   http://localhost:8080" -ForegroundColor Cyan
Write-Host ""
Write-Host "🗄️  Database Studio:" -ForegroundColor White
Write-Host "   cd Backend && npm run studio" -ForegroundColor Cyan
Write-Host ""
Read-Host "Press Enter to exit this window (services keep running)"
