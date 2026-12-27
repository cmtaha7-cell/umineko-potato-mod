@echo off
title Umineko Potato Mod - Verify install
echo ============================================================
echo    VERIFY - audit your installed sprites
echo ============================================================
echo.
powershell -NoProfile -ExecutionPolicy Bypass -File "%~dp0verify.ps1"
echo.
pause
