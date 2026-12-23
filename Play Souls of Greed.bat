@echo off
title Souls of Greed
cd /d "%~dp0"
if not exist "d2data.mpq" (
  echo The Diablo II game files are missing from this folder.
  echo Copy the 10 .mpq files from your Diablo II folder in here first. See READ ME FIRST.txt
  pause
  exit /b
)
if not exist "Save" mkdir "Save"

rem Glide fullscreen settings (only used by the Glide wrapper)
reg add "HKCU\Software\GLIDE3toOpenGL" /v windowed /t REG_DWORD /d 0 /f >nul
reg add "HKCU\Software\GLIDE3toOpenGL" /v desktopresolution /t REG_DWORD /d 1 /f >nul
reg add "HKCU\Software\GLIDE3toOpenGL" /v vsync /t REG_DWORD /d 1 /f >nul
reg add "HKCU\Software\GLIDE3toOpenGL" /v aspectratio /t REG_DWORD /d 0 /f >nul

rem Point saves at this folder while playing, then put the normal setting back
set "D2KEY=HKCU\Software\Blizzard Entertainment\Diablo II"
set "OLDSAVE="
for /f "tokens=3*" %%a in ('reg query "%D2KEY%" /v "Save Path" 2^>nul ^| find "Save Path"') do set "OLDSAVE=%%b"
if defined OLDSAVE if "%OLDSAVE:~-1%"=="\" set "OLDSAVE=%OLDSAVE%\"
reg add "%D2KEY%" /v "Save Path" /t REG_SZ /d "%~dp0Save\\" /f >nul

start "" SoulsLauncher.exe -3dfx
echo Souls of Greed is running. Leave this window open; it closes by itself when you quit the game.
timeout /t 15 /nobreak >nul
:wait
tasklist /FI "IMAGENAME eq Game.exe" 2>nul | find /I "Game.exe" >nul
if not errorlevel 1 (
  timeout /t 5 /nobreak >nul
  goto wait
)
if defined OLDSAVE (
  reg add "%D2KEY%" /v "Save Path" /t REG_SZ /d "%OLDSAVE%" /f >nul
) else (
  reg delete "%D2KEY%" /v "Save Path" /f >nul 2>nul
)
