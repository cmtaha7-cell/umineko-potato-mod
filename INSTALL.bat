@echo off
title Umineko Potato Mod - Install
echo ============================================================
echo    Umineko Potato Mod - INSTALL
echo ============================================================
echo.
echo  This will:
echo    1. Download Ryukishi sprite packs from 07th-mod (~1 GB)
echo    2. Back up your original PS3 sprites
echo    3. Convert and install Ryukishi sprites into your game
echo.
echo  Keep this window open until it says COMPLETE.
echo ============================================================
echo.
powershell -NoProfile -ExecutionPolicy Bypass -File "%~dp0install.ps1"
