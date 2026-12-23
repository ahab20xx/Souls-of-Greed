@echo off
setlocal
title Souls of Greed
cd /d "%~dp0"
set "REP=%~dp0PlayReport.txt"
set "D2KEY=HKCU\Software\Blizzard Entertainment\Diablo II"
set "GLKEY=HKCU\Software\GLIDE3toOpenGL"
>"%REP%" echo Souls of Greed play report %DATE% %TIME%
>>"%REP%" echo Folder: %~dp0

for %%F in (SoulsLauncher.exe SoulsMod.dll Game.exe D2Glide.dll glide3x.dll d2data.mpq) do if not exist "%%F" (
  echo %%F is missing. Put this file inside the d2 folder and run it again.
  >>"%REP%" echo MISSING %%F
  pause
  exit /b 1
)
if not exist "Save" mkdir "Save"

rem Once: give the Desktop shortcut its icon, and replace an older updater on the Desktop
if exist "icon_done.txt" goto icondone
if not exist "Souls of Greed.ico" goto icondone
powershell -NoProfile -ExecutionPolicy Bypass -Command "$d=[Environment]::GetFolderPath('Desktop'); $l=Join-Path $d 'Souls of Greed.lnk'; if(Test-Path $l){ $s=(New-Object -ComObject WScript.Shell).CreateShortcut($l); if($s.TargetPath -like '*Start Souls of Greed.bat'){ $s.IconLocation=(Join-Path (Get-Location) 'Souls of Greed.ico')+',0'; $s.Save() } }; $n='Souls of Greed Updater.bat'; $u=Join-Path $d $n; if((Test-Path $u) -and (Test-Path $n)){ Copy-Item $n $u -Force }" >nul 2>&1
>"icon_done.txt" echo The Desktop shortcut icon was set.
:icondone

rem Close leftovers from earlier tries, so they cannot block this one
taskkill /f /im Game.exe >nul 2>&1
taskkill /f /im glide-init.exe >nul 2>&1

rem Same Glide settings as Play Souls of Greed.bat
reg add "%GLKEY%" /v windowed /t REG_DWORD /d 0 /f >nul
reg add "%GLKEY%" /v desktopresolution /t REG_DWORD /d 1 /f >nul
reg add "%GLKEY%" /v vsync /t REG_DWORD /d 1 /f >nul
reg add "%GLKEY%" /v aspectratio /t REG_DWORD /d 0 /f >nul

rem Point saves at this folder while playing. The old setting goes back when the game closes.
set "OLDSAVE="
for /f "tokens=3*" %%a in ('reg query "%D2KEY%" /v "Save Path" 2^>nul ^| find "Save Path"') do set "OLDSAVE=%%b"
if not defined OLDSAVE goto setsave
if "%OLDSAVE:~-1%"=="\" set "OLDSAVE=%OLDSAVE%\"
:setsave
reg add "%D2KEY%" /v "Save Path" /t REG_SZ /d "%~dp0Save\\" /f >nul

rem compat_mode.txt is made below when only compatibility mode worked on this PC
if not exist "compat_mode.txt" goto normal
set "__COMPAT_LAYER=VISTASP2"
echo Starting Souls of Greed...
call :try compatibility-mode
if not errorlevel 1 goto running
set "__COMPAT_LAYER="
del /q "compat_mode.txt" >nul 2>&1
:normal
echo Starting Souls of Greed, try 1 of 2...
call :try 1
if not errorlevel 1 goto running

echo That did not stay open. Starting again in Windows compatibility mode, try 2 of 2...
set "__COMPAT_LAYER=VISTASP2"
call :try 2
if not errorlevel 1 (
  >"compat_mode.txt" echo Start Souls of Greed uses Windows compatibility mode on this PC.
  goto running
)
set "__COMPAT_LAYER="

call :restore
>>"%REP%" echo --- Windows blocks and errors, last 10 minutes
powershell -NoProfile -Command "$t=(Get-Date).AddMinutes(-10); foreach($l in 'Microsoft-Windows-CodeIntegrity/Operational','Application','Microsoft-Windows-Windows Defender/Operational'){ Get-WinEvent -FilterHashtable @{LogName=$l;StartTime=$t} -ErrorAction SilentlyContinue | Where-Object { $_.Message -match 'Souls|Game\.exe|glide' } | Select-Object -First 5 | ForEach-Object { '{0} {1} {2}' -f $_.TimeCreated,$_.Id,($_.Message -replace '\s+',' ') } }" >>"%REP%" 2>&1
echo.
echo It still did not start. Send the file PlayReport.txt from this folder.
echo If any message popped up, write down what it said too.
pause
exit /b 1

:running
>>"%REP%" echo RESULT: game is running
echo.
echo Souls of Greed is running. Leave this window open. It closes by itself when you quit.
:wait
timeout /t 5 /nobreak >nul
tasklist /FI "IMAGENAME eq Game.exe" 2>nul | find /I "Game.exe" >nul
if not errorlevel 1 goto wait
call :restore
exit /b 0

:try
del /q "SoulsMod.log" >nul 2>&1
>>"%REP%" echo --- Try %1 at %TIME%
start "" "%~dp0SoulsLauncher.exe" -3dfx
>>"%REP%" echo start result: %ERRORLEVEL%
timeout /t 15 /nobreak >nul
tasklist /FI "IMAGENAME eq SoulsLauncher.exe" 2>nul | find /I "SoulsLauncher.exe" >nul && >>"%REP%" echo the launcher is still open, probably showing a message
reg query "%D2KEY%" /v CmdLine >>"%REP%" 2>&1
if exist "SoulsMod.log" (type "SoulsMod.log" >>"%REP%") else (>>"%REP%" echo no SoulsMod.log was made: the mod never loaded)
if exist "gl32ogl.err" type "gl32ogl.err" >>"%REP%"
tasklist /FI "IMAGENAME eq Game.exe" 2>nul | find /I "Game.exe" >nul
if errorlevel 1 (>>"%REP%" echo Game.exe is not running
  exit /b 1)
exit /b 0

:restore
if defined OLDSAVE (
  reg add "%D2KEY%" /v "Save Path" /t REG_SZ /d "%OLDSAVE%" /f >nul
) else (
  reg delete "%D2KEY%" /v "Save Path" /f >nul 2>nul
)
exit /b 0
