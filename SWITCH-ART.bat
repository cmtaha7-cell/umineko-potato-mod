@echo off
title Umineko Potato Mod - Switch art mode
echo ============================================================
echo    SWITCH ART - toggle Ryukishi / PS3 sprites
echo ============================================================
echo.
powershell -NoProfile -ExecutionPolicy Bypass -File "%~dp0switch-art.ps1" %*
echo.
pause
