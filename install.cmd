@echo off
rem Double-click to build Driftwall from source and install it for this Windows user.
rem No admin rights needed. Uninstall any time from Settings > Apps > Driftwall.
cd /d "%~dp0"
call build.cmd || (pause & exit /b 1)
powershell -NoProfile -ExecutionPolicy Bypass -File "%~dp0install.ps1"
if errorlevel 1 pause
