@echo off
REM Stops the AI router container
cd /d "%~dp0"
docker compose down
pause
