REM Downloads the newest LiteLLM image and restarts the router with it
cd /d "%~dp0"
docker compose pull
docker compose down
docker compose up -d
echo.
echo Router updated and restarted at http://localhost:4000
pause
 