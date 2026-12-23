# Souls of Greed - install, update and uninstall.
# Started by "Install or Update Souls of Greed.bat" and "Uninstall Souls of Greed.bat".
# It works on the folder it sits in, which must be a copy of a Diablo II + LoD folder.
# -ZipPath/-Tag install a local SoulsOfGreed.zip instead of the GitHub release (developer testing).
param([switch]$Uninstall, [string]$ZipPath, [string]$Tag = 'local-test')

$ErrorActionPreference = 'Stop'
$Repo     = 'ahab20xx/Souls-of-Greed'
$AssetName = 'SoulsOfGreed.zip'
$Dir      = Split-Path -Parent $MyInvocation.MyCommand.Path
$Backup   = Join-Path $Dir 'backup_souls'
$Original = Join-Path $Backup 'original'
$Listing  = Join-Path $Backup 'installed.txt'
$RegFile  = Join-Path $Backup 'registry.txt'
$D2Key    = 'HKCU:\Software\Blizzard Entertainment\Diablo II'
$VideoKey = "$D2Key\VideoConfig"
$GlideKey = 'HKCU:\Software\GLIDE3toOpenGL'

function Say($text, $color = 'Gray') { Write-Host $text -ForegroundColor $color }
function Stop-Setup($text) {
    Write-Host ''
    Write-Host $text -ForegroundColor Red
    Write-Host ''
    Read-Host 'Press Enter to close'
    exit 1
}
function Ask($question) {
    $a = Read-Host "$question [Y/N]"
    return $a -match '^[Yy]'
}

# The 1.13c Game.exe is a small 61,440-byte loader with version 1.0.13.60.
# The 1.14 Game.exe is about 3.5 MB with the whole game built in, and the mod cannot hook it.
function Test-Game113c {
    $exe = Join-Path $Dir 'Game.exe'
    if (-not (Test-Path $exe)) { return $false }
    $i = Get-Item $exe
    if ($i.Length -ne 61440 -or $i.VersionInfo.FileVersion -ne '1, 0, 13, 60') { return $false }
    foreach ($f in 'D2Client.dll', 'D2Game.dll', 'D2Common.dll', 'D2Win.dll', 'D2Glide.dll', 'Storm.dll', 'Fog.dll') {
        if (-not (Test-Path (Join-Path $Dir $f))) { return $false }
    }
    return $true
}

# Where the player's own Diablo II is installed: the game's registry entry, else the default folder.
function Get-D2Install {
    $paths = @()
    foreach ($k in $D2Key, 'HKLM:\SOFTWARE\WOW6432Node\Blizzard Entertainment\Diablo II', 'HKLM:\SOFTWARE\Blizzard Entertainment\Diablo II') {
        $v = (Get-ItemProperty $k -Name 'InstallPath' -ErrorAction SilentlyContinue).InstallPath
        if ($v) { $paths += $v.TrimEnd('\') }
    }
    $paths += "${env:ProgramFiles(x86)}\Diablo II"
    foreach ($p in $paths) {
        if ($p -and ($p.TrimEnd('\') -ne $Dir.TrimEnd('\')) -and (Test-Path (Join-Path $p 'd2data.mpq')) -and (Test-Path (Join-Path $p 'd2exp.mpq'))) { return $p }
    }
    return $null
}
$D2Install = Get-D2Install

function Find-First($paths) {
    foreach ($p in $paths) { if ($p -and (Test-Path $p)) { return $p } }
    return $null
}

# The original 1.13c game files, checked by SHA-256 so no modded copy (for example a
# Project Diablo 2 file) is ever used by mistake.
$Known113c = [ordered]@{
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
# Extra 1.13c files that are only copied if found (not needed with Glide).
$Optional113c = 'D2Multi.dll', 'D2DDraw.dll', 'D2Direct3D.dll', 'D2Gdi.dll'

# Turns a 1.14 copy into 1.13c. The 1.13c files come from Project Diablo 2 (its ProjectD2
# folder has them) or from D2SE, whichever the player has - in this folder or in their install.
function Convert-To113c {
    $pf = "${env:ProgramFiles(x86)}\Diablo II"
    $sources = @("$Dir\ProjectD2", "$D2Install\ProjectD2", "$pf\ProjectD2",
                 "$Dir\D2SE\CORES\1.13c", "$D2Install\D2SE\CORES\1.13c", "$pf\D2SE\CORES\1.13c") |
               Where-Object { $_ -and (Test-Path $_) } | Select-Object -Unique
    $pick = @{}
    $missing = @()
    foreach ($name in $Known113c.Keys) {
        $found = $null
        foreach ($src in $sources) {
            $f = Join-Path $src $name
            if ((Test-Path $f) -and (Get-FileHash $f -Algorithm SHA256).Hash -eq $Known113c[$name]) { $found = $f; break }
        }
        if ($found) { $pick[$name] = $found } else { $missing += $name }
    }
    if ($missing.Count -gt 0) {
        Stop-Setup ("This folder is not Diablo II 1.13c yet, and I could not find the original 1.13c files to fix it.`n" +
            "I looked in: " + $(if ($sources) { ($sources -join ', ') } else { 'no ProjectD2 or D2SE folder was found' }) + "`n" +
            "Missing or different: " + ($missing -join ', ') + "`n" +
            'Install Project Diablo 2 (or D2SE 2.2.0) into your Diablo II folder, then run this again. See README.')
    }
    Say ''
    Say 'This folder is still Diablo II 1.14. I can switch it to 1.13c using the original 1.13c files from:' 'Yellow'
    ($pick.Values | ForEach-Object { Split-Path $_ } | Select-Object -Unique) | ForEach-Object { Say "  $_" }
    Say 'The 1.14 files are moved to the folder backup_1.14 first. Your normal Diablo II is not touched.'
    if (-not (Ask 'Switch this folder to 1.13c now?')) { Stop-Setup 'Nothing was changed.' }

    $old = Join-Path $Dir 'backup_1.14'
    New-Item -ItemType Directory -Force $old | Out-Null
    foreach ($f in 'Game.exe', 'Diablo II.exe', 'patch_d2.mpq') {
        $src = Join-Path $Dir $f
        if ((Test-Path $src) -and -not (Test-Path (Join-Path $old $f))) { Move-Item $src $old }
    }
    foreach ($name in $pick.Keys) { Copy-Item $pick[$name] (Join-Path $Dir $name) -Force }
    foreach ($name in $Optional113c) {
        if (Test-Path (Join-Path $Dir $name)) { continue }
        foreach ($src in $sources) {
            $f = Join-Path $src $name
            if (Test-Path $f) { Copy-Item $f $Dir; break }
        }
    }
    if (-not (Test-Game113c)) { Stop-Setup 'The switch to 1.13c did not work. Send a screenshot of this window to the developer.' }
    Say 'This folder is now Diablo II 1.13c.' 'Green'
}

# 1.13c also needs three helper files that Diablo II 1.14 no longer has (1.14 built them into its Game.exe).
# Without them the game stops at start ("ijl11.dll was not found"; D2Win.dll needs ijl11, D2Glide.dll the other two). They come from the player's own
# installs: Project Diablo 2, D2SE, or an older Diablo II copy. Never put them in the mod's zip.
function Repair-HelperDlls {
    $pf = "${env:ProgramFiles(x86)}\Diablo II"
    $places = @("$Dir\ProjectD2", "$D2Install\ProjectD2", "$pf\ProjectD2", "$Dir\D2SE", "$D2Install\D2SE", "$pf\D2SE",
                "$Dir\D2SE\CORES\1.13c", "$D2Install\D2SE\CORES\1.13c", "$pf\D2SE\CORES\1.13c", $D2Install, $pf,
                "$Dir\backup_1.14")
    $missing = @()
    foreach ($f in 'ijl11.dll', 'binkw32.dll', 'SmackW32.dll') {
        if (Test-Path (Join-Path $Dir $f)) { continue }
        $src = Find-First ($places | Where-Object { $_ } | ForEach-Object { Join-Path $_ $f })
        if ($src) { Copy-Item $src $Dir -Force; Say "  Added $f (from $(Split-Path $src))" 'Green' }
        else { $missing += $f }
    }
    if ($missing) {
        Stop-Setup ("The game cannot start without $($missing -join ', '), and I could not find it on this PC.`n" +
            "  Project Diablo 2 or D2SE should have it (see README). Install that, then run this again.")
    }
}

function Save-RegistryValue($key, $name) {
    $line = "$key|$name|"
    if ((Test-Path $key) -and ($null -ne (Get-ItemProperty $key -Name $name -ErrorAction SilentlyContinue))) {
        $line += 'value|' + (Get-ItemProperty $key -Name $name).$name
    } else { $line += 'none|' }
    if (Test-Path $RegFile) {
        if (Select-String -Path $RegFile -SimpleMatch "$key|$name|" -Quiet) { return }   # keep the first, true original
    }
    Add-Content -Path $RegFile -Value $line
}
function Set-RegistryValue($key, $name, $value, $type) {
    Save-RegistryValue $key $name
    if (-not (Test-Path $key)) { New-Item -Path $key -Force | Out-Null }
    New-ItemProperty -Path $key -Name $name -Value $value -PropertyType $type -Force | Out-Null
}

function Install-Settings {
    # Glide renderer (Sven's wrapper from D2SE), fullscreen at desktop resolution with vsync,
    # The game is started in Glide mode by Play Souls of Greed.bat (-3dfx), so the normal
    # Diablo II video setting is left alone.
    Set-RegistryValue $GlideKey 'windowed' 0 'DWord'
    Set-RegistryValue $GlideKey 'desktopresolution' 1 'DWord'
    Set-RegistryValue $GlideKey 'vsync' 1 'DWord'
    # Keep aspect ratio off: the 800x600 picture fills a widescreen monitor (the developer's setup).
    Set-RegistryValue $GlideKey 'aspectratio' 0 'DWord'
    # Characters go in this folder's Save. Play Souls of Greed.bat points the game there while
    # Souls of Greed runs and puts the normal setting back afterwards.
    New-Item -ItemType Directory -Force (Join-Path $Dir 'Save') | Out-Null
}

function Restore-Settings {
    if (-not (Test-Path $RegFile)) { return }
    foreach ($line in Get-Content $RegFile) {
        $p = $line.Split('|', 4)
        if ($p.Count -lt 4) { continue }
        if ($p[2] -eq 'value') {
            $type = if ($p[1] -eq 'Save Path') { 'String' } else { 'DWord' }
            if (-not (Test-Path $p[0])) { New-Item -Path $p[0] -Force | Out-Null }
            New-ItemProperty -Path $p[0] -Name $p[1] -Value $p[3] -PropertyType $type -Force | Out-Null
        } elseif (Test-Path $p[0]) {
            Remove-ItemProperty -Path $p[0] -Name $p[1] -ErrorAction SilentlyContinue
        }
    }
    Remove-Item $RegFile
}

function Assert-GameClosed {
    while (Get-Process -Name 'Game' -ErrorAction SilentlyContinue) {
        Say 'Diablo II is running. Save and quit the game first.' 'Yellow'
        Read-Host 'Press Enter when it is closed'
    }
}

function Assert-GameFolder {
    $pf = @($env:ProgramFiles, ${env:ProgramFiles(x86)}) | Where-Object { $_ }
    foreach ($p in $pf) {
        if ($Dir.StartsWith($p, [StringComparison]::OrdinalIgnoreCase)) {
            Stop-Setup ("This folder is inside Program Files. Unzip Souls of Greed into a new folder on your Desktop`n" +
                        "and run this from there. See README.")
        }
    }
    if ((Test-Path (Join-Path $Dir 'd2data.mpq')) -and (Test-Path (Join-Path $Dir 'd2exp.mpq'))) { return }
    # First run in an empty folder: copy the player's own game files here (the files in the
    # Diablo II folder itself, about 2 GB; its subfolders such as Save are left where they are).
    if (-not $D2Install) {
        Stop-Setup ("I could not find your Diablo II + Lord of Destruction install. Install both from your Blizzard`n" +
                    "account first (see README), then run this again.")
    }
    $files = Get-ChildItem $D2Install -File
    $mb = [math]::Round(($files | Measure-Object Length -Sum).Sum / 1MB)
    Say ''
    Say "Found your Diablo II in $D2Install" 'Yellow'
    Say "I'll copy its game files ($mb MB) into this folder, so Souls of Greed runs from its own copy"
    Say 'and your normal Diablo II stays as it is.'
    if (-not (Ask 'Copy the game files here now?')) { Stop-Setup 'Nothing was changed.' }
    $free = (Get-PSDrive -Name $Dir.Substring(0, 1)).Free
    if ($free -lt ($mb + 200) * 1MB) { Stop-Setup "Not enough free disk space: this needs about $($mb + 200) MB, and the drive has $([math]::Round($free / 1MB)) MB free." }
    $n = 0
    foreach ($f in $files) {
        $n++
        Write-Progress -Activity 'Copying Diablo II files' -Status $f.Name -PercentComplete ($n * 100 / $files.Count)
        if (-not (Test-Path (Join-Path $Dir $f.Name))) { Copy-Item $f.FullName $Dir }
    }
    Write-Progress -Activity 'Copying Diablo II files' -Completed
    Say 'Game files copied.' 'Green'
}

function New-DesktopShortcut {
    $launcher = Join-Path $Dir 'Play Souls of Greed.bat'
    if (-not (Test-Path $launcher)) { return }
    $link = Join-Path ([Environment]::GetFolderPath('Desktop')) 'Souls of Greed.lnk'
    if (Test-Path $link) { return }
    $sh = New-Object -ComObject WScript.Shell
    $sc = $sh.CreateShortcut($link)
    $sc.TargetPath = $launcher
    $sc.WorkingDirectory = $Dir
    $game = Join-Path $Dir 'Game.exe'
    if (Test-Path $game) { $sc.IconLocation = "$game,0" }
    $sc.Save()
    Say 'Made a "Souls of Greed" shortcut on your Desktop.' 'Green'
}

# ---------------------------------------------------------------- uninstall
if ($Uninstall) {
    Say 'Souls of Greed - uninstall' 'Cyan'
    Assert-GameClosed
    if (-not (Test-Path $Listing)) { Stop-Setup 'Souls of Greed is not installed in this folder.' }
    if (-not (Ask 'Remove Souls of Greed from this folder? Your characters in Save are kept.')) { exit 0 }
    foreach ($rel in Get-Content $Listing) {
        $f = Join-Path $Dir $rel
        if (Test-Path $f) { Remove-Item $f -Force }
    }
    if (Test-Path $Original) {
        Get-ChildItem $Original -Recurse -File | ForEach-Object {
            $rel = $_.FullName.Substring($Original.Length + 1)
            $to = Join-Path $Dir $rel
            New-Item -ItemType Directory -Force (Split-Path $to) | Out-Null
            Copy-Item $_.FullName $to -Force
        }
    }
    Restore-Settings
    $link = Join-Path ([Environment]::GetFolderPath('Desktop')) 'Souls of Greed.lnk'
    if (Test-Path $link) {
        $target = (New-Object -ComObject WScript.Shell).CreateShortcut($link).TargetPath
        if ($target -like "$Dir\*") { Remove-Item $link }
    }
    $old = Join-Path $Dir 'backup_1.14'
    if ((Test-Path $old) -and (Ask 'Also put the 1.14 game files back (undo the switch to 1.13c)?')) {
        Get-ChildItem $old -File | ForEach-Object { Copy-Item $_.FullName $Dir -Force }
    }
    Remove-Item $Listing, (Join-Path $Dir 'version.txt') -ErrorAction SilentlyContinue
    Say ''
    Say 'Souls of Greed was removed. You can also just delete this whole folder.' 'Green'
    Read-Host 'Press Enter to close'
    exit 0
}

# ---------------------------------------------------------------- install or update
Say 'Souls of Greed - install or update' 'Cyan'
Assert-GameClosed
Assert-GameFolder
if (-not (Test-Game113c)) { Convert-To113c }
Repair-HelperDlls
Say 'Game version: 1.13c (OK)' 'Green'

[Net.ServicePointManager]::SecurityProtocol = [Net.SecurityProtocolType]::Tls12
if ($ZipPath) {
    $release = [pscustomobject]@{ tag_name = $Tag }
    $asset = [pscustomobject]@{ size = (Get-Item $ZipPath).Length; browser_download_url = '' }
} else {
Say 'Checking GitHub for the newest version...'
try {
    $release = Invoke-RestMethod -UseBasicParsing -Headers @{ 'User-Agent' = 'SoulsOfGreed-Setup' } `
               -Uri "https://api.github.com/repos/$Repo/releases/latest"
} catch {
    if ($_.Exception.Response -and [int]$_.Exception.Response.StatusCode -eq 404) {
        Stop-Setup "No Souls of Greed release has been published yet. Ask the developer."
    }
    Stop-Setup "Could not reach GitHub. Check your internet connection and try again.`n($($_.Exception.Message))"
}
$asset = $release.assets | Where-Object { $_.name -eq $AssetName } | Select-Object -First 1
if (-not $asset) { Stop-Setup "The newest release ($($release.tag_name)) has no $AssetName. Tell the developer." }
}

$versionFile = Join-Path $Dir 'version.txt'
$current = if (Test-Path $versionFile) { (Get-Content $versionFile -TotalCount 1).Trim() } else { '' }
$firstInstall = -not (Test-Path $Listing)
if ($current -eq $release.tag_name -and (Test-Path (Join-Path $Dir 'SoulsMod.dll'))) {
    Install-Settings
    Say ''
    Say "You already have the newest version: $current" 'Green'
    Read-Host 'Press Enter to close'
    exit 0
}

$work = Join-Path $env:TEMP ('SoulsOfGreed_' + [guid]::NewGuid().ToString('N'))
New-Item -ItemType Directory -Force $work | Out-Null
try {
    $zip = Join-Path $work $AssetName
    Say "Downloading $($release.tag_name) ($([math]::Round($asset.size / 1MB, 1)) MB)..."
    if ($ZipPath) { Copy-Item $ZipPath $zip }
    else {
        Invoke-WebRequest -UseBasicParsing -Uri $asset.browser_download_url -OutFile $zip `
            -Headers @{ 'User-Agent' = 'SoulsOfGreed-Setup' }
    }
    $files = Join-Path $work 'files'
    Expand-Archive -Path $zip -DestinationPath $files -Force

    New-Item -ItemType Directory -Force $Backup | Out-Null
    $previous = Join-Path $Backup ('previous_' + (Get-Date -Format 'yyyy-MM-dd_HHmmss'))
    $installed = New-Object System.Collections.Generic.List[string]
    if (Test-Path $Listing) { $installed.AddRange([string[]](Get-Content $Listing)) }

    Get-ChildItem $files -Recurse -File | ForEach-Object {
        $rel = $_.FullName.Substring($files.Length + 1)
        $to = Join-Path $Dir $rel
        if (Test-Path $to) {
            $same = (Get-FileHash $to).Hash -eq (Get-FileHash $_.FullName).Hash
            if ($same) {
                # Already this exact file (for example unzipped here by hand): nothing to back up.
            } elseif (-not $installed.Contains($rel)) {
                # A file the mod did not put here: keep the original for uninstall.
                $keep = Join-Path $Original $rel
                if (-not (Test-Path $keep)) {
                    New-Item -ItemType Directory -Force (Split-Path $keep) | Out-Null
                    Copy-Item $to $keep
                }
            } elseif ($rel -in 'SoulsMod.dll', 'SoulsMod.ini') {
                # Keep the last build and settings, in case an update needs to be undone.
                New-Item -ItemType Directory -Force $previous | Out-Null
                Copy-Item $to (Join-Path $previous $rel)
            }
        }
        New-Item -ItemType Directory -Force (Split-Path $to) | Out-Null
        Copy-Item $_.FullName $to -Force
        if (-not $installed.Contains($rel)) { $installed.Add($rel) }
    }
    Set-Content -Path $Listing -Value $installed
    Set-Content -Path $versionFile -Value $release.tag_name
} finally {
    Remove-Item $work -Recurse -Force -ErrorAction SilentlyContinue
}

Install-Settings
New-DesktopShortcut
if (-not (Test-Path (Join-Path $Dir 'glide3x.dll'))) {
    Say 'Note: glide3x.dll (the Glide wrapper) is missing from this folder. Run this file again, or tell the developer.' 'Yellow'
}
Say ''
if ($firstInstall) { Say "Souls of Greed $($release.tag_name) is installed." 'Green' }
else { Say "Updated from $current to $($release.tag_name)." 'Green' }
Say 'Start the game with the Souls of Greed shortcut (or Play Souls of Greed.bat). Run this file again whenever there is an update.'
Read-Host 'Press Enter to close'
