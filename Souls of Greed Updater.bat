<# :
@echo off
title Souls of Greed - Updater
cd /d "%~dp0"
set "SOG_BAT=%~f0"
set "SOG_DIR=%~dp0"
echo Souls of Greed Updater
echo.
powershell -NoProfile -ExecutionPolicy Bypass -Command "Invoke-Expression ([IO.File]::ReadAllText($env:SOG_BAT))"
if errorlevel 1 echo Something stopped the updater. Send a photo of this window.
echo.
pause
exit /b
#>
# Finds the Souls of Greed folder, installs the newest GitHub release into it and makes a Desktop shortcut.
$ErrorActionPreference = 'Stop'
$ProgressPreference = 'SilentlyContinue'
$repo = 'ahab20xx/Souls-of-Greed'
$ok = $false
$work = $null
$launcher = @'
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
'@

# A usable folder has the 1.13c Game.exe (a small 61,440-byte file) and the game data.
function Test-Folder($d) {
    $g = Join-Path $d 'Game.exe'
    (Test-Path -LiteralPath $g) -and ((Get-Item -LiteralPath $g).Length -eq 61440) -and (Test-Path -LiteralPath (Join-Path $d 'd2data.mpq'))
}

try {
    $desktop = [Environment]::GetFolderPath('Desktop')
    $here = $env:SOG_DIR.TrimEnd('\', '/')
    if (Test-Folder $here) { $dir = $here }
    else {
        $found = @(@($here, $desktop) | Select-Object -Unique | ForEach-Object { Get-ChildItem -LiteralPath $_ -ErrorAction SilentlyContinue } |
            Where-Object { $_.PSIsContainer -and (Test-Folder $_.FullName) -and (Test-Path -LiteralPath (Join-Path $_.FullName 'SoulsLauncher.exe')) } |
            ForEach-Object { $_.FullName } | Select-Object -Unique)
        if ($found.Count -eq 0) { throw 'I could not find the Souls of Greed game folder. Put this file inside it, next to Game.exe, and run it again.' }
        if ($found.Count -gt 1) { throw "I found more than one game folder: $($found -join ', '). Put this file inside the right one and run it again." }
        $dir = $found[0]
    }
    if (Test-Path -LiteralPath (Join-Path (Split-Path $dir) 'src')) { throw 'This is the main PC where the mod is made. The updater is only for the other PCs, so nothing was changed.' }
    foreach ($p in $env:ProgramFiles, ${env:ProgramFiles(x86)}) {
        if ($p -and $dir.StartsWith($p, [StringComparison]::OrdinalIgnoreCase)) { throw 'The game folder is inside Program Files. Move it to the Desktop first.' }
    }
    Write-Host "Game folder: $dir"
    while (Get-Process -Name 'Game' -ErrorAction SilentlyContinue) { [void](Read-Host 'Diablo is running. Save and quit the game, then press Enter') }

    # The launcher comes with each release. This copy is only for a folder that has none yet.
    $start = Join-Path $dir 'Start Souls of Greed.bat'
    if (-not (Test-Path -LiteralPath $start)) { [IO.File]::WriteAllText($start, (($launcher -replace "`r", '') -replace "`n", "`r`n") + "`r`n", [Text.Encoding]::ASCII) }

    # ---- update ----
    Write-Host 'Checking GitHub for the newest version...'
    [Net.ServicePointManager]::SecurityProtocol = [Net.SecurityProtocolType]::Tls12
    $web = @{ 'User-Agent' = 'SoulsOfGreed-Updater' }
    $rel = Invoke-RestMethod -UseBasicParsing -Headers $web -Uri "https://api.github.com/repos/$repo/releases/latest"
    $asset = $rel.assets | Where-Object { $_.name -eq 'SoulsOfGreed.zip' } | Select-Object -First 1
    if (-not $asset) { throw "The newest release ($($rel.tag_name)) has no SoulsOfGreed.zip." }
    $verFile = Join-Path $dir 'version.txt'
    $now = ''
    if (Test-Path -LiteralPath $verFile) { $now = ([IO.File]::ReadAllText($verFile)).Trim() }

    if ($now -eq $rel.tag_name -and (Test-Path -LiteralPath (Join-Path $dir 'SoulsMod.dll'))) {
        Write-Host "You already have the newest version: $now" -ForegroundColor Green
    } else {
        Write-Host "Downloading $($rel.tag_name)..."
        $work = Join-Path ([IO.Path]::GetTempPath()) ('SoulsOfGreed_' + [guid]::NewGuid().ToString('N'))
        [void](New-Item -ItemType Directory -Path $work)
        $zip = Join-Path $work 'SoulsOfGreed.zip'
        Invoke-WebRequest -UseBasicParsing -Headers $web -Uri $asset.browser_download_url -OutFile $zip
        if ((Get-Item -LiteralPath $zip).Length -ne $asset.size) { throw 'The download was cut off. Run this again.' }
        if ("$($asset.digest)" -match '^sha256:(\w+)$' -and (Get-FileHash -LiteralPath $zip -Algorithm SHA256).Hash -ne $Matches[1]) { throw 'The download was damaged. Run this again.' }
        $new = Join-Path $work 'files'
        Expand-Archive -LiteralPath $zip -DestinationPath $new
        foreach ($f in 'SoulsMod.dll', 'SoulsLauncher.exe') { if (-not (Test-Path -LiteralPath (Join-Path $new $f))) { throw "The download has no $f, so nothing was updated." } }

        $keep = Join-Path $dir ('backup_souls\previous_' + (Get-Date -Format 'yyyy-MM-dd_HHmmss'))
        $listing = Join-Path $dir 'backup_souls\installed.txt'
        $names = @()
        if (Test-Path -LiteralPath $listing) { $names = @(Get-Content -LiteralPath $listing) }
        $changed = 0
        foreach ($f in Get-ChildItem -LiteralPath $new -Recurse | Where-Object { -not $_.PSIsContainer }) {
            $name = $f.FullName.Substring($new.Length + 1)
            if ($names -notcontains $name) { $names += $name }
            $to = Join-Path $dir $name
            if (Test-Path -LiteralPath $to) {
                if ((Get-FileHash -LiteralPath $to).Hash -eq (Get-FileHash -LiteralPath $f.FullName).Hash) { continue }
                $b = Join-Path $keep $name                       # keep the old copy, in case an update must be undone
                [void](New-Item -ItemType Directory -Force -Path (Split-Path $b))
                Copy-Item -LiteralPath $to -Destination $b
            }
            [void](New-Item -ItemType Directory -Force -Path (Split-Path $to))
            Copy-Item -LiteralPath $f.FullName -Destination $to -Force
            $changed++
        }
        [void](New-Item -ItemType Directory -Force -Path (Split-Path $listing))
        [IO.File]::WriteAllLines($listing, [string[]]$names)
        [IO.File]::WriteAllText($verFile, $rel.tag_name)
        Write-Host "Updated to $($rel.tag_name). $changed files changed." -ForegroundColor Green
    }
    $ok = $true
} catch {
    Write-Host ''
    Write-Host "STOPPED: $($_.Exception.Message)" -ForegroundColor Red
} finally {
    if ($work) { Remove-Item -LiteralPath $work -Recurse -Force -ErrorAction SilentlyContinue }
}

# ---- shortcut: after the update, so it can use the newest icon, and also when the download failed ----
if ($start) {
    try {
        $link = Join-Path $desktop 'Souls of Greed.lnk'
        $ico = Join-Path $dir 'Souls of Greed.ico'
        $sc = (New-Object -ComObject WScript.Shell).CreateShortcut($link)
        $sc.TargetPath = $start
        $sc.Arguments = ''
        $sc.WorkingDirectory = $dir
        if (Test-Path -LiteralPath $ico) { $sc.IconLocation = $ico + ',0' }
        $sc.WindowStyle = 1
        $sc.Save()
        if (-not (Test-Path -LiteralPath $link)) { throw 'Windows did not save it.' }
        Write-Host "Shortcut ready: $link" -ForegroundColor Green
    } catch {
        Write-Host "Could not make the Desktop shortcut: $($_.Exception.Message)" -ForegroundColor Yellow
        Write-Host 'Start the game with Start Souls of Greed.bat in the game folder instead.' -ForegroundColor Yellow
    }
    # Keep this file itself up to date when it is used from outside the game folder.
    # Never change the batch lines at the very top: Windows is still reading them while the file is replaced.
    try {
        $mine = Join-Path $dir 'Souls of Greed Updater.bat'
        if ((Test-Path -LiteralPath $mine) -and $here -ne $dir -and (Test-Path -LiteralPath $env:SOG_BAT) -and (Get-FileHash -LiteralPath $mine).Hash -ne (Get-FileHash -LiteralPath $env:SOG_BAT).Hash) { Copy-Item -LiteralPath $mine -Destination $env:SOG_BAT -Force }
    } catch { }
}
Write-Host ''
if ($ok) { Write-Host 'ALL DONE. Play with the Souls of Greed shortcut on the Desktop. Run this file again for updates.' -ForegroundColor Green }
