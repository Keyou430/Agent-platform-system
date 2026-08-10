@echo off
cd /d "%~dp0"
echo ============================================
echo   HR Frontend - Dev Server
echo ============================================
echo.
echo Starting Vite dev server...
echo URL: http://localhost:5173
echo Press Ctrl+C to stop
echo ============================================
echo.
call npm run dev
pause
