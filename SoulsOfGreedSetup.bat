<# :
@echo off
title Souls of Greed - Setup
cd /d "%~dp0"
set "SOG_BAT=%~f0"
set "SOG_DIR=%~dp0"
echo Souls of Greed Setup
echo.
powershell -NoProfile -ExecutionPolicy Bypass -Command "Invoke-Expression ([IO.File]::ReadAllText($env:SOG_BAT))"
if errorlevel 1 echo Something stopped the setup. Send a photo of this window.
echo.
pause
exit /b
#>
# The only setup file: installs Souls of Greed the first time, updates it every time after.
# Never change the batch lines above. Windows may still be reading them while an update replaces this file.
# For testing before a release: a SoulsOfGreed-TEST.zip next to this file is used instead of GitHub.
$ErrorActionPreference = 'Stop'
$ProgressPreference = 'SilentlyContinue'
$repo    = 'ahab20xx/Souls-of-Greed'
$pd2Page = 'https://projectdiablo2.com/download'
$here    = $env:SOG_DIR.TrimEnd('\', '/')
$desktop = [Environment]::GetFolderPath('Desktop')
$reportFile = Join-Path $desktop 'Souls of Greed Report.txt'
$log  = New-Object System.Collections.Generic.List[string]
$work = $null
$dir  = $null
$quiet = $false            # true when there is nothing the developer needs to see

# The original 1.13c game files, checked by SHA-256 so a modded copy is never used by mistake.
$known = [ordered]@{
    'Game.exe'        = '74FE9C092A521F7710392548C82F81544E531107DB2358617E83818874DB40A2'
    'Diablo II.exe'   = '147E33CC5D2DD9520D143847B35C1C8410A432C605155E0D9678B5B9450A7938'
    'Bnclient.dll'    = '3631CA889DFA3CB149DD5B1722D3231851661B40514D4FBB4F00C529E76A56F5'
    'D2Client.dll'    = 'DD8BC6025DE921216A97C17F97CD1A50FBB85926E838EC60E13451448836D906'
    'D2CMP.dll'       = '2EE205F484161C5ED854F30AED12565A7AC3E97FD1A838E697AAEFE4DC349756'
    'D2Common.dll'    = '59FA5928522F566F2BF99675571206AD70DF889C89D3D07FA87EDF5083E06E10'
    'D2Game.dll'      = '24B293B86F95BEA0228826C502EA04737BA21B91CA9832E52AAC4B11FEF14F53'
    'D2gfx.dll'       = '50284647A28E8839028E8ACB021A6EBE48C006E431139969CCD0FE126E6E8811'
    'D2Glide.dll'     = '7CF5907E9EB19B783B73FA45A5A7AA4491CB750E0D83DF8C59B12D089310DB6A'
    'D2Lang.dll'      = '206386A81F4046C693F2ACA60B9EE19FFFD05B1157BBB60992C0D4CAAD9B67EC'
    'D2Launch.dll'    = '99CABC4751C95D035B5E77151B3605B809884FEC2C10EDF37D4C4E4E231E8479'
    'D2MCPClient.dll' = 'D40431969CAB1CF9B7335DC3DE4A51C1330527CC068D4CAF9CE2DC1BF67469BE'
    'D2Net.dll'       = '99AF2F04A87FDBD91810BE963DF9C365CEF529AE22E6A345193BA5018E9910C9'
    'D2sound.dll'     = 'B24DFB0159C76867E7F3D14602E73BCCC37D59B7C8D2DEF88213B01084B61A72'
    'D2Win.dll'       = 'A9AFB52D5116F77534F3E83EEB71E6D2D980A6B1C59BE5DD38D503C2334730FB'
    'Fog.dll'         = '96C05770AB06B71A7A2D6ABE5DC7C2F943B30AC8FE367E44BDBAD7E2643BB863'
    'Storm.dll'       = '4B5FCAF87C98676E6BE94F980B06B893C50F1505343CBBF038C5B331A2DA2D5B'
    'ijl11.dll'       = '5A0B1C4E5D91FD67A1AD23E5CE869899B79A7282CB6E5533DC5C074EB59306EC'
    'SmackW32.dll'    = '5786B7B72667B9EA1CC4BF7762A9E313C2AD1474392907A0F3B52E4E888029BF'
    'binkw32.dll'     = '3CD2C70B7245D5D358A5D7D36C8EC68195818A3197CF02D72DEBEB6F7CD4F273'
    'patch_d2.mpq'    = 'B976E7847DDA696F54198A9477819F96579C4894F54381C72AFB4937E919E0A9'
}
$helpers  = 'ijl11.dll', 'SmackW32.dll', 'binkw32.dll'      # any copy of these three will do
$modFiles = 'SoulsMod.dll', 'SoulsLauncher.exe', 'SoulsMod.ini', 'glide3x.dll', 'glide-init.exe', 'Start Souls of Greed.bat'

function Say($text, $color = 'Gray') { Write-Host $text -ForegroundColor $color; $log.Add("$text") }
function Good($text) { Say "  [ OK ]  $text" 'Green' }
function Bad($text)  { Say "  [MISSING]  $text" 'Red' }
function Has($folder, $name) { Test-Path -LiteralPath (Join-Path $folder $name) }
function Hash($file) { (Get-FileHash -LiteralPath $file -Algorithm SHA256).Hash }

function Test-SoulsFolder($d) {
    $g = Join-Path $d 'Game.exe'
    (Test-Path -LiteralPath $g) -and ((Get-Item -LiteralPath $g).Length -eq 61440) -and (Has $d 'd2data.mpq') -and (Has $d 'SoulsLauncher.exe')
}
function Test-ProgramFiles($d) {
    foreach ($p in $env:ProgramFiles, ${env:ProgramFiles(x86)}) {
        if ($p -and $d.StartsWith($p, [StringComparison]::OrdinalIgnoreCase)) { return $true }
    }
    return $false
}
# The player's own Diablo II + Lord of Destruction. It is only read, never changed.
function Find-Diablo {
    $places = @()
    foreach ($k in 'HKCU:\Software\Blizzard Entertainment\Diablo II', 'HKLM:\SOFTWARE\WOW6432Node\Blizzard Entertainment\Diablo II', 'HKLM:\SOFTWARE\Blizzard Entertainment\Diablo II') {
        $v = (Get-ItemProperty $k -Name 'InstallPath' -ErrorAction SilentlyContinue).InstallPath
        if ($v) { $places += $v.TrimEnd('\') }
    }
    $places += "${env:ProgramFiles(x86)}\Diablo II"
    foreach ($p in $places) {
        if ($p -ne $dir -and (Test-Path -LiteralPath $p) -and (Has $p 'd2data.mpq') -and (Has $p 'd2exp.mpq')) { return $p }
    }
    return $null
}
# What changed since the version this PC had (WHATS_NEW.txt, newest first, one "## v2026.12.28.0500" per version).
function Show-News($had) {
    $file = Join-Path $dir 'WHATS_NEW.txt'
    if (-not (Test-Path -LiteralPath $file)) { return }
    $shown = 0
    $on = $false
    foreach ($line in [IO.File]::ReadAllLines($file)) {
        if ($line -match '^##\s*(\S+)') {
            $v = $Matches[1]
            # a version that is not from GitHub (a test) can't be compared: then only the newest
            $on = $shown -lt 8 -and ($shown -eq 0 -or ($had -match '^v\d' -and [string]::CompareOrdinal($v, $had) -gt 0))
            if ($on) {
                if ($shown -eq 0) { Write-Host ''; Write-Host "WHAT'S NEW" -ForegroundColor Yellow }
                else { Write-Host ''; Write-Host "Also new, from $v" -ForegroundColor Yellow }
                $shown++
            }
        } elseif ($on -and $line.Trim()) { Write-Host "  $line" -ForegroundColor White }
    }
    if ($shown) { Write-Host ''; Write-Host 'You can read this again in WHATS_NEW.txt in your Souls of Greed folder.' }
}
function Save-Report {
    try {
        $out = @("Souls of Greed setup report, $(Get-Date)", "Windows $([Environment]::OSVersion.Version), PowerShell $($PSVersionTable.PSVersion)", '') + $log
        if ($dir) {
            foreach ($f in 'PlayReport.txt', 'SoulsMod.log') {
                if (Has $dir $f) { $out += ''; $out += "===== $f"; $out += @(Get-Content -LiteralPath (Join-Path $dir $f) -Tail 200) }
            }
        }
        Set-Content -LiteralPath $reportFile -Value $out -Encoding UTF8
        Write-Host ''
        Write-Host 'Send this file from your Desktop: Souls of Greed Report.txt' -ForegroundColor Yellow
    } catch { Write-Host 'Send a photo of this window.' -ForegroundColor Yellow }
}

try {
    # ---- 1. which folder ----
    foreach ($p in (Split-Path $here), (Join-Path $desktop 'Project Diablo Souls')) {
        if ($p -and (Test-Path -LiteralPath (Join-Path $p 'src\plugin'))) { $quiet = $true; throw 'This is the main PC where the mod is made. Setup is only for the other PCs, so nothing was changed.' }
    }
    if (Test-SoulsFolder $here) { $dir = $here }
    else {
        $found = @(@($here, $desktop) | Select-Object -Unique | ForEach-Object { Get-ChildItem -LiteralPath $_ -ErrorAction SilentlyContinue } |
            Where-Object { $_.PSIsContainer -and (Test-SoulsFolder $_.FullName) } | ForEach-Object { $_.FullName } | Select-Object -Unique)
        if ($found.Count -gt 1) { throw "I found more than one Souls of Greed folder:`n  $($found -join "`n  ")`nRun SoulsOfGreedSetup.bat from inside the one you play." }
        if ($found.Count -eq 1) { $dir = $found[0] }
    }
    $isNew = -not $dir
    if ($isNew) { $dir = Join-Path $desktop 'Souls of Greed' }
    if (Test-ProgramFiles $dir) { throw 'The Souls of Greed folder is inside Program Files. Move it to the Desktop first.' }
    # The version is written last, so a folder without one was never finished.
    $verFile = Join-Path $dir 'version.txt'
    $now = ''
    if (Test-Path -LiteralPath $verFile) { $now = ([IO.File]::ReadAllText($verFile)).Trim() }

    $doTest = $isNew -or -not $now

    while (Get-Process -Name 'Game' -ErrorAction SilentlyContinue) { [void](Read-Host 'Diablo is running. Save and quit the game, then press Enter') }

    # ---- 2. check everything before changing anything ----
    Say 'Checking this PC...' 'Cyan'
    $problems = 0
    $openPd2 = $false
    $diablo = Find-Diablo

    # game data (the big .mpq files)
    $copy = @()
    if ($isNew) {
        if ($diablo) {
            Good "Diablo II + Lord of Destruction: $diablo"
            $copy = @(Get-ChildItem -LiteralPath $diablo | Where-Object {
                -not $_.PSIsContainer -and @($known.Keys) -notcontains $_.Name -and
                ($_.Extension -eq '.mpq' -or $_.Name -eq 'D2.LNG') -and
                -not ((Has $dir $_.Name) -and (Get-Item -LiteralPath (Join-Path $dir $_.Name)).Length -eq $_.Length) })
        } else {
            $problems++
            Bad 'Diablo II + Lord of Destruction. Install both from your Blizzard account, start the game once, then run this again.'
        }
    } else { Good "Souls of Greed folder: $dir" }

    # 1.13c files
    $roots = @($dir, $diablo, "${env:ProgramFiles(x86)}\Diablo II") | Where-Object { $_ } | Select-Object -Unique
    $sources = @(foreach ($r in $roots) { "$r\ProjectD2"; "$r\D2SE\CORES\1.13c"; "$r\D2SE" }) | Where-Object { Test-Path -LiteralPath $_ }
    $pick = [ordered]@{}
    $missing = @()
    foreach ($name in $known.Keys) {
        $mine = Join-Path $dir $name
        if (Test-Path -LiteralPath $mine) {
            if (-not $isNew -or $helpers -contains $name -or (Hash $mine) -eq $known[$name]) { continue }
        }
        $from = $null
        foreach ($s in $sources) {
            $f = Join-Path $s $name
            if ((Test-Path -LiteralPath $f) -and (Hash $f) -eq $known[$name]) { $from = $f; break }
        }
        if (-not $from -and $helpers -contains $name) {
            foreach ($s in @($sources) + @($roots)) { if (Has $s $name) { $from = Join-Path $s $name; break } }
        }
        if ($from) { $pick[$name] = $from }
        elseif (-not $now) { $missing += $name }             # a finished install already works, so it is never blocked
    }
    if ($missing.Count -eq 0) { Good 'Original 1.13c game files' }
    elseif (-not $isNew -or $diablo) {
        $problems++
        if ($sources) {
            Bad "Some original 1.13c files: $($missing -join ', ')"
            Say "      I looked in: $($sources -join ', ')"
            Say '      Repair or reinstall Project Diablo 2, then run this again.'
        } else {
            $openPd2 = $true
            Bad 'Project Diablo 2. It has the original 1.13c files the mod needs (you do not have to play it).'
            Say '      I will open its download page. Install it into your Diablo II folder, then run this again.'
        }
    }

    # disk space
    $needMb = [math]::Ceiling((($copy | Measure-Object Length -Sum).Sum) / 1MB) + 300
    $freeMb = [math]::Floor((New-Object IO.DriveInfo ([IO.Path]::GetPathRoot($dir))).AvailableFreeSpace / 1MB)
    if ($freeMb -ge $needMb) { Good "Disk space: needs $needMb MB, $freeMb MB free" }
    else { $problems++; Bad "Disk space: needs $needMb MB, only $freeMb MB free" }

    # the mod itself
    $testZip = Join-Path $here 'SoulsOfGreed-TEST.zip'
    $asset = $null
    if (Test-Path -LiteralPath $testZip) {
        $tag = 'test-' + (Hash $testZip).Substring(0, 8)
        Good "Souls of Greed TEST version (SoulsOfGreed-TEST.zip)"
    } else {
        $testZip = $null
        try {
            [Net.ServicePointManager]::SecurityProtocol = [Net.SecurityProtocolType]::Tls12
            $web = @{ 'User-Agent' = 'SoulsOfGreed-Setup' }
            $rel = Invoke-RestMethod -UseBasicParsing -Headers $web -Uri "https://api.github.com/repos/$repo/releases/latest"
            $tag = $rel.tag_name
            $asset = $rel.assets | Where-Object { $_.name -eq 'SoulsOfGreed.zip' } | Select-Object -First 1
        } catch { $log.Add("GitHub: $($_.Exception.Message)") }
        if ($asset) { Good "Souls of Greed $tag on GitHub" }
        else { $problems++; Bad 'Could not reach the Souls of Greed download. Check the internet connection and try again.' }
    }

    if ($problems) {
        $quiet = $openPd2 -or ($isNew -and -not $diablo) -or ($freeMb -lt $needMb)
        if ($openPd2) { try { Start-Process $pd2Page } catch { Say "      $pd2Page" } }
        throw 'Nothing was changed. Fix what is marked MISSING above, then run this file again.'
    }

    $gone = @($modFiles | Where-Object { -not (Has $dir $_) })
    $needMod = ($now -ne $tag) -or ($gone.Count -gt 0)
    if ($isNew) {
        Say ''
        Say "Ready. Souls of Greed gets its own folder: $dir"
        Say 'Your normal Diablo II and Project Diablo 2 files are only copied, never changed.'
        if ((Read-Host 'Install now? [Y/N]') -notmatch '^\s*[Yy]') { $quiet = $true; throw 'Nothing was changed.' }
    }

    # ---- 3. get the mod first, so a failed download leaves nothing half done ----
    if ($needMod) {
        $work = Join-Path ([IO.Path]::GetTempPath()) ('SoulsOfGreed_' + [guid]::NewGuid().ToString('N'))
        [void](New-Item -ItemType Directory -Path $work)
        $zip = Join-Path $work 'SoulsOfGreed.zip'
        if ($testZip) { Copy-Item -LiteralPath $testZip -Destination $zip }
        else {
            Say "Downloading $tag..."
            Invoke-WebRequest -UseBasicParsing -Headers $web -Uri $asset.browser_download_url -OutFile $zip
            if ((Get-Item -LiteralPath $zip).Length -ne $asset.size) { throw 'The download was cut off. Run this again.' }
            if ("$($asset.digest)" -match '^sha256:(\w+)$' -and (Hash $zip) -ne $Matches[1]) { throw 'The download was damaged. Run this again.' }
        }
        $new = Join-Path $work 'files'
        Expand-Archive -LiteralPath $zip -DestinationPath $new
        foreach ($f in $modFiles) { if (-not (Has $new $f)) { throw "The download has no $f, so nothing was changed. Tell the developer." } }
    }

    # ---- 4. game files ----
    [void](New-Item -ItemType Directory -Force -Path $dir)
    $n = 0
    foreach ($f in $copy) {
        $n++
        Say "Copying game file $n of $($copy.Count): $($f.Name)"
        $part = Join-Path $dir "$($f.Name).part"          # renamed when complete, so a closed window never leaves a broken file
        Copy-Item -LiteralPath $f.FullName -Destination $part -Force
        Move-Item -LiteralPath $part -Destination (Join-Path $dir $f.Name) -Force
    }
    foreach ($name in $pick.Keys) {
        $to = Join-Path $dir $name
        if (Test-Path -LiteralPath $to) {
            $old = Join-Path $dir 'backup_1.14'
            [void](New-Item -ItemType Directory -Force -Path $old)
            if (-not (Has $old $name)) { Copy-Item -LiteralPath $to -Destination $old }
        }
        Copy-Item -LiteralPath $pick[$name] -Destination $to -Force
    }

    # ---- 5. mod files ----
    if ($needMod) {
        $keep = Join-Path $dir ('backup_souls\previous_' + (Get-Date -Format 'yyyy-MM-dd_HHmmss'))
        $listing = Join-Path $dir 'backup_souls\installed.txt'
        $before = @()
        if (Test-Path -LiteralPath $listing) { $before = @(Get-Content -LiteralPath $listing) }
        $names = @()
        foreach ($f in Get-ChildItem -LiteralPath $new -Recurse | Where-Object { -not $_.PSIsContainer }) {
            $name = $f.FullName.Substring($new.Length + 1)
            $names += $name
            $to = Join-Path $dir $name
            if (Test-Path -LiteralPath $to) {
                if ((Hash $to) -eq (Hash $f.FullName)) { continue }
                $b = Join-Path $keep $name                    # the old copy, in case an update must be undone
                [void](New-Item -ItemType Directory -Force -Path (Split-Path $b))
                Copy-Item -LiteralPath $to -Destination $b
            }
            [void](New-Item -ItemType Directory -Force -Path (Split-Path $to))
            Copy-Item -LiteralPath $f.FullName -Destination $to -Force
        }
        # Files from an older version that this version no longer has (old setup files too) go to the backup.
        # A folder copied from the main PC also has the mod maker's tools and maybe old data files. Update Plugin.bat
        # with a leftover SoulsMod_new.dll would put an old mod back, and old data files would not match in co-op.
        $before += 'SoulsMod_new.dll', 'Update Plugin.bat', 'Test Build.bat', 'Check Test.bat', 'Play Mod.bat', 'Fix Tables.bat', 'Extract Art.bat', 'Extract Tables.bat', 'Extract Weapons.bat'
        $data = Join-Path $dir 'data'
        if (Test-Path -LiteralPath $data) {
            $before += @(Get-ChildItem -LiteralPath $data -Recurse | Where-Object { -not $_.PSIsContainer } | ForEach-Object { $_.FullName.Substring($dir.Length + 1) })
        }
        foreach ($name in $before) {
            if (-not $name -or $names -contains $name -or @($known.Keys) -contains $name -or -not (Has $dir $name)) { continue }
            $b = Join-Path $keep $name
            [void](New-Item -ItemType Directory -Force -Path (Split-Path $b))
            Move-Item -LiteralPath (Join-Path $dir $name) -Destination $b -Force
        }
        [void](New-Item -ItemType Directory -Force -Path (Split-Path $listing))
        [IO.File]::WriteAllLines($listing, [string[]]$names)
    }

    # ---- 6. is everything really there ----
    $must = $modFiles
    if ($doTest) { $must += @($known.Keys) + 'd2data.mpq', 'd2exp.mpq', 'd2char.mpq' }
    $gone = @($must | Where-Object { -not (Has $dir $_) })
    if ($gone) { throw "These files are missing after the install: $($gone -join ', ').`nAn antivirus program may have removed them. Check its history, then run this again." }

    $start = Join-Path $dir 'Start Souls of Greed.bat'
    try {
        $sc = (New-Object -ComObject WScript.Shell).CreateShortcut((Join-Path $desktop 'Souls of Greed.lnk'))
        $sc.TargetPath = $start
        $sc.Arguments = ''
        $sc.WorkingDirectory = $dir
        if (Has $dir 'Souls of Greed.ico') { $sc.IconLocation = (Join-Path $dir 'Souls of Greed.ico') + ',0' }
        $sc.Save()
        Good 'Souls of Greed shortcut on the Desktop'
    } catch { Say "Could not make the Desktop shortcut. Use Start Souls of Greed.bat in $dir instead." 'Yellow' }

    # ---- 7. first install: start the game once and see if it works ----
    if ($doTest) {
        Say ''
        Say 'Test: starting the game. This can take a minute...' 'Cyan'
        $play = Join-Path $dir 'PlayReport.txt'
        Remove-Item -LiteralPath $play -Force -ErrorAction SilentlyContinue
        $env:SOG_SETUP = '1'                                  # the launcher then leaves the messages to this window
        Start-Process -FilePath $start -WorkingDirectory $dir
        $result = ''                                          # capitals matter below: the launcher also writes "start result: 0"
        for ($i = 0; $i -lt 60 -and -not $result; $i++) {
            Start-Sleep -Seconds 2
            $text = ''
            try { if (Test-Path -LiteralPath $play) { $text = (Get-Content -LiteralPath $play -ErrorAction Stop) -join "`n" } } catch { }
            if ($text -cmatch '(?m)^RESULT: (.+)$') { $result = $Matches[1].Trim() }
        }
        if ($result -ne 'game is running') { throw 'Everything is installed, but the game did not start.' }
        $last = ($text -split '--- Try ')[-1]
        if ($last -match 'the mod never loaded') { throw 'The game started, but the Souls of Greed mod did not load.' }
        Good 'WORKING. The game started with the mod.'
    }
    if ($needMod) {
        [IO.File]::WriteAllText($verFile, $tag)
        # The setup file someone keeps in Downloads gets the newest version too.
        $newest = Join-Path $dir 'SoulsOfGreedSetup.bat'
        try { if ((Test-Path -LiteralPath $newest) -and (Hash $newest) -ne (Hash $env:SOG_BAT)) { Copy-Item -LiteralPath $newest -Destination $env:SOG_BAT -Force } } catch { }
    }

    Say ''
    if ($isNew) { Say 'ALL DONE. Play with the Souls of Greed shortcut on the Desktop.' 'Green' }
    elseif ($needMod) { Say "ALL DONE. Updated to $tag." 'Green'; if ($now -ne $tag) { Show-News $now } }
    else { Say "You already have the newest version: $tag" 'Green' }
    Say 'For updates, run SoulsOfGreedSetup.bat again.'
    Remove-Item -LiteralPath $reportFile -Force -ErrorAction SilentlyContinue
} catch {
    Say ''
    Say "STOPPED: $($_.Exception.Message)" 'Red'
    if (-not $quiet) { $log.Add($_.ScriptStackTrace); Save-Report }
} finally {
    if ($work) { Remove-Item -LiteralPath $work -Recurse -Force -ErrorAction SilentlyContinue }
}
