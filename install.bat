@echo off
echo =========================================
echo Dispute Tracker Installer for Windows
echo =========================================
echo.

REM Check for Docker
where docker >nul 2>nul
if %errorlevel% equ 0 (
    echo Docker found - using Docker installation
    mkdir %USERPROFILE%\dispute-tracker-data
    docker pull disputetracker/dispute-tracker:latest
    docker run -d --name dispute-tracker -p 3001:3001 -p 8080:8080 -v %USERPROFILE%\dispute-tracker-data:/app/database disputetracker/dispute-tracker:latest
    echo Installation complete!
) else (
    echo Docker not found. Please install Docker Desktop first.
    echo Download from: https://www.docker.com/products/docker-desktop
    pause
    exit 1
)

echo.
echo Access at: http://localhost:8080
pause
