@echo off
title Umineko - Save permission fix
echo ============================================================
echo    Fix in-game saving (access denied on save folder)
echo ============================================================
echo.
echo  A Windows UAC prompt will appear - click Yes.
echo  (This is a one-time fix. You will NOT need to run the
echo   game as administrator afterwards.)
echo.
powershell -NoProfile -ExecutionPolicy Bypass -File "%~dp0fix-saves.ps1"
