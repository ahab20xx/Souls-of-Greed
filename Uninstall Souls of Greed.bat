@echo off
title Souls of Greed - Uninstall
powershell -NoProfile -ExecutionPolicy Bypass -File "%~dp0SoulsOfGreed-Setup.ps1" -Uninstall
