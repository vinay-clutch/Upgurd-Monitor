# Stop all UpGuard services
Write-Host "Stopping all UpGuard services..." -ForegroundColor Red

Get-Process -Name "node" -ErrorAction SilentlyContinue | Stop-Process -Force
Get-Process -Name "nodemon" -ErrorAction SilentlyContinue | Stop-Process -Force

Write-Host "✅ All services stopped!" -ForegroundColor Green
Read-Host "Press Enter to exit"
