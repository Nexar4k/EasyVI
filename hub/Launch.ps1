# EasyVI Hub - launcher. Warms shaders, preloads files into RAM, starts the game with the
# enabled mods, and writes progress to logs\status.json for the hub window. ASCII only.
#   -Hidden   started by the hub: never asks questions, writes everything to logs
#   -Rebuild  clear the shader cache first
param([switch]$Hidden, [switch]$Rebuild)

$ErrorActionPreference = 'Continue'
. (Join-Path $PSScriptRoot 'Common.ps1')
Set-Content -LiteralPath $LaunchLog -Value "EasyVI launch $(Get-Date)"

function Say($msg, $color = 'Gray') {
    Add-Content -LiteralPath $LaunchLog -Value $msg
    if (-not $Hidden) { Write-Host $msg -ForegroundColor $color }
}
function Fail($msg) { Say "PROBLEM: $msg" 'Red'; Write-Status 'error' $msg; exit 1 }

if (Get-GameProcess) { Fail 'The game is already running.' }

$S = Read-Settings
$L = Resolve-Profile $S.launcher
$Exe = $L['RuntimeExe']; $GameExe = $L['GameExe']; $GameDir = $L['GameDir']
if (-not $Exe -or -not (Test-Path -LiteralPath $Exe))         { Fail "Runtime not found: $Exe (Settings tab)" }
if (-not $GameExe -or -not (Test-Path -LiteralPath $GameExe)) { Fail "Game not found: $GameExe (Settings tab)" }
if (-not $GameDir -or -not (Test-Path -LiteralPath $GameDir)) { Fail "Game folder not found: $GameDir (Settings tab)" }

$cf = if ($L['CacheFolder']) { $L['CacheFolder'] } else { 'cache' }
$CacheDir = Join-Path $Root $cf
New-Item -ItemType Directory -Force -Path $CacheDir | Out-Null
$env:VICTORY_CACHE_DIR = $CacheDir      # same cache for warm-up and play
$RtDir = Split-Path $Exe

function Invoke-Preload($L) {
    $gb = 0; [void][int]::TryParse("$($L['PreloadToRAMGB'])", [ref]$gb)
    if ($gb -gt 0) {
        Write-Status 'preload' "Loading up to $gb GB into RAM" 0
        $budget = [int64]$gb * 1GB; $used = [int64]0
        $files = Get-ChildItem -LiteralPath $GameDir -Recurse -File -ErrorAction SilentlyContinue |
                 Where-Object { $_.Extension -notin '.exe', '.dll', '.log', '.txt' } | Sort-Object Length -Descending
        $buf = New-Object byte[] (8MB)
        foreach ($f in $files) {
            if ($used + $f.Length -gt $budget) { continue }
            try {
                $fs = [System.IO.File]::Open($f.FullName, 'Open', 'Read', 'ReadWrite')
                try { while ($fs.Read($buf, 0, $buf.Length) -gt 0) { } } finally { $fs.Close() }
                $used += $f.Length
                Write-Status 'preload' ("Loading into RAM: {0:N1} of {1} GB" -f ($used / 1GB), $gb) ([int](100 * $used / $budget))
            } catch { }
        }
        Say ("Preloaded {0:N1} GB into RAM." -f ($used / 1GB)) 'Green'
    }
}

$Kind = Get-RuntimeKind $Exe $L['RuntimeKind']
# Universal saves: one shared copy for every runtime (CONFIG > LAUNCH; on unless set to no)
$UseSharedSaves = ("$($S.launcher['UniversalSaves'])".Trim() -ne 'no')
$RtLabel = Split-Path -Leaf (Split-Path -Parent $Exe)
try { foreach ($rt0 in (Get-Runtimes)) { if ($rt0.Exe -eq $Exe -and $rt0.Name) { $RtLabel = $rt0.Name; break } } } catch { }   # (Get-Runtimes returns one list: loop it, don't pipe it)
$DataDir = Get-RuntimeDataDir $Kind $Exe $S
function Invoke-SaveSync($when) {
    if (-not $UseSharedSaves) { return }
    try { foreach ($m in (Sync-Saves $DataDir $when $RtLabel $S)) { Say $m 'DarkGray' } }
    catch { Say "Saves: sharing skipped: $($_.Exception.Message) (line $($_.InvocationInfo.ScriptLineNumber))" 'Yellow' }
}

if ($Kind -eq 'larp') {
    # larp builds: the same start as the package's own series-x.cmd / series-s.cmd (bin\launch.ps1),
    # with EasyVI's console, frame rate, HDR and display mode. Upscaler, DLSS, frame generation and
    # Reflex are chosen in the game's F10 menu and kept in the package's data folder.
    $LarpHome = Get-LarpHome $Exe
    $bf = Join-Path $LarpHome 'BUILD.txt'
    if (Test-Path -LiteralPath $bf) { Say ("Build: " + (Get-Content -LiteralPath $bf -TotalCount 1)) 'Cyan' }
    Say 'larp build: EasyVI sets console, frame rate, HDR and display mode. Upscaler, DLSS, frame generation and Reflex are in the game''s F10 menu.' 'Cyan'
    Invoke-Preload $L
    $budget = 'default'                       # kept in the package's options.ini
    $ini = Join-Path $LarpHome 'options.ini'
    if (Test-Path -LiteralPath $ini) {
        foreach ($line in Get-Content -LiteralPath $ini) {
            $t = ($line -replace '[;#].*$', '').Trim()
            if ($t -match '^stream_budget\s*=\s*([0-9]+|default)$') { $budget = $Matches[1].ToLower() }
        }
    }
    # Console: the CONFIG page's own choice (presets are for VIctory builds and do not touch it here)
    $seriesS = ("$($S.launcher['SeriesS'])".Trim() -eq 'yes')
    # Frame rate: the in-game setting (F10 / larp's settings.ini) when it is set, else options.ini
    $fps = "$((Read-LarpOptions $Exe)['frame_rate'])"
    if ($fps -notin '30', '40', '60') { Say "options.ini frame_rate '$fps' is not 30, 40 or 60 - using 60." 'Yellow'; $fps = '60' }
    $gameFps = ''
    foreach ($o in (Read-LarpSettings (Get-LarpSettingsFile $Exe))) { if ($o.Section -eq 'picture' -and $o.Key -eq 'frame_rate') { $gameFps = $o.Value } }
    if ($gameFps -and $gameFps -ne 'default') { $fps = "$gameFps (in-game setting)" }

    Get-ChildItem env:LARP_* -ErrorAction SilentlyContinue | ForEach-Object { Remove-Item "env:$($_.Name)" }
    $env:LARP_CACHE_DIR = Join-Path $LarpHome 'cache'
    $env:LARP_DATA_DIR = Join-Path $LarpHome 'data'
    if (-not ($gameFps -and $gameFps -ne 'default')) { $env:LARP_FRAME_RATE = $fps }   # else the in-game value is left to win
    foreach ($pair in @(@('LARP_DLSS_PATH', 'dlss'), @('LARP_FSR_PATH', 'fsr'), @('LARP_STREAMLINE_DIR', 'streamline'))) {
        foreach ($base in @($RtDir, $LarpHome)) { $p0 = Join-Path $base $pair[1]; if (Test-Path -LiteralPath $p0) { Set-Item -Path "env:$($pair[0])" -Value $p0; break } }
    }
    # Vodka: its built-in MFG-Unlocker gives RTX 20/30 cards NVIDIA's own frame generation (only when that is chosen)
    $fgen = ''
    foreach ($o in (Read-LarpSettings (Get-LarpSettingsFile $Exe))) { if ($o.Section -eq 'picture' -and $o.Key -eq 'frame_generator') { $fgen = $o.Value } }
    $mfg = Join-Path $LarpHome 'mfg\MFGUnlocker.dll'
    if ($fgen -eq 'dlss' -and (Test-Path -LiteralPath $mfg)) { $env:LARP_MFG_UNLOCKER = $mfg; Say 'DLSS frame generation through MFG-Unlocker (RTX 20/30).' 'DarkGray' }
    if ("$($S.launcher['Ultrawide'])" -eq 'yes') { $env:LARP_ULTRAWIDE = '1' }   # Vodka: the monitor's own shape
    $env:LARP_DS_TRIGGERS = '1'
    $env:LARP_PROMPTS = 'auto'
    $env:LARP_TRAINER = '1'
    if ($S.launcher['HDR'] -eq 'yes') { $env:LARP_HDR = '1' }
    if ($S.launcher['Fullscreen'] -eq 'yes') { $env:LARP_DISPLAY_MODE = 'borderless' } elseif ($S.launcher['Fullscreen'] -eq 'no') { $env:LARP_DISPLAY_MODE = 'windowed' }
    foreach ($k in $S.extra.Keys) { if ($k -like 'LARP_*') { Set-Item -Path "env:$k" -Value "$($S.extra[$k])" } }   # [extra] LARP_ lines

    # File mods marked larp=yes (the FOV changer): installed next to larp.exe with EasyVI's FOV,
    # moved aside again when switched off. Other mods are VIctory-only and are left out.
    $fov = "$($L['FOV'])".Trim(); if (-not $fov) { $fov = '1.0' }
    $allMods = Get-Mods                       # an array: go through it item by item
    foreach ($m in $allMods) {
        if (-not ($m.Install -and $m.Larp)) { continue }
        $src = Join-Path (Join-Path $ModsDir 'files') $m.Install
        $dst = Join-Path $RtDir $m.Install
        $parked = "$dst.off-easyvi"
        if ($m.Enabled) {
            if (-not (Test-Path -LiteralPath $src)) { Say "Mod $($m.Name): $($m.Install) is missing from mods\files - skipped." 'Yellow'; continue }
            try {
                Copy-Item -LiteralPath $src -Destination $dst -Force -ErrorAction Stop
                if (Test-Path -LiteralPath $parked) { Remove-Item -LiteralPath $parked -Force -ErrorAction SilentlyContinue }
                Say "Mod $($m.Name): installed $($m.Install) next to larp.exe (FOV $fov)." 'DarkGray'
            } catch { Say "Mod $($m.Name): could not install $($m.Install): $($_.Exception.Message)" 'Yellow'; continue }
            if ($m.OptionsFile) {
                $of = Join-Path $RtDir $m.OptionsFile
                $lines = New-Object System.Collections.Generic.List[string]
                if (Test-Path -LiteralPath $of) { $lines.AddRange([string[]]@(Get-Content -LiteralPath $of)) }
                foreach ($opt in $m.Options) {
                    $line = $opt.Replace('{FOV}', $fov)
                    $key = ($line -split '=', 2)[0].Trim()
                    $idx = -1
                    for ($i = 0; $i -lt $lines.Count; $i++) { if ($lines[$i] -match ('^\s*' + [regex]::Escape($key) + '\s*=')) { $idx = $i; break } }
                    if ($idx -ge 0) { $lines[$idx] = $line } else { $lines.Add($line) }
                }
                Set-Content -LiteralPath $of -Value $lines
            }
        } elseif ((Test-Path -LiteralPath $dst) -and (Test-Path -LiteralPath $src) -and
                  ((Get-Item -LiteralPath $dst).Length -eq (Get-Item -LiteralPath $src).Length)) {
            Move-Item -LiteralPath $dst -Destination $parked -Force -ErrorAction SilentlyContinue
            Say "Mod $($m.Name): off - moved $($m.Install) aside." 'DarkGray'
        }
    }

    $logs = Join-Path $LarpHome 'logs'
    New-Item -ItemType Directory -Force $env:LARP_CACHE_DIR, $env:LARP_DATA_DIR, $logs | Out-Null
    $plog = Join-Path $logs 'play.log'
    $gq = ConvertTo-CmdArg $GameExe
    if ($null -eq $gq) { Fail "The game's path has a quote or % in it, which cannot be passed to the runtime safely: $GameExe" }
    $a = @('run', $gq, '--execute')
    if ($seriesS) { $a += @('--console', 'series-s') }
    if ($budget -ne 'default') { $a += @('--stream-budget', $budget) }
    $a += @('--', '-skipToIIS')
    $argLine = $a -join ' '
    Set-Content -LiteralPath (Join-Path $LogDir 'last-launch.txt') -Value "`"$Exe`" $argLine"
    Set-Content -LiteralPath $GameOut -Value "Log: $plog"     # the texture scan reads its log from here
    Say ("Console: {0}  Frame rate: {1}  Stream budget: {2}" -f $(if ($seriesS) { 'Series S' } else { 'Series X' }), $fps, $budget) 'DarkGray'

    $startOpts = '/HIGH'
    if ($L['VCacheCores'] -eq 'yes') { $startOpts += ' /AFFINITY FFFF' }
    $cmdLine = "/c start `"EasyVI game`" /D `"$LarpHome`" $startOpts /WAIT /B `"$Exe`" $argLine"
    Invoke-SaveSync 'before'
    $started = Get-Date
    Write-Status 'starting' 'Starting the game'
    Say 'Starting the game ...' 'Cyan'
    $p = Start-Process -FilePath $env:ComSpec -ArgumentList $cmdLine -WindowStyle Hidden -PassThru `
           -RedirectStandardOutput $plog -RedirectStandardError "$plog.err"
    $null = $p.Handle
    $gamePid = 0
    for ($i = 0; $i -lt 30 -and -not $gamePid; $i++) {
        Start-Sleep -Seconds 1
        $g = Get-GameProcess | Where-Object { $_.StartTime -ge $started.AddSeconds(-2) } | Select-Object -First 1
        if ($g) { $gamePid = $g.Id }
        if ($p.HasExited) { break }
    }
    Write-Status 'running' 'Game running' -1 $gamePid
    Say "Game running (PID $gamePid)." 'Green'
    $p.WaitForExit()
    $code = $p.ExitCode
    if (Test-Path -LiteralPath "$plog.err") {
        Get-Content -LiteralPath "$plog.err" | Add-Content -LiteralPath $plog
        Copy-Item -LiteralPath "$plog.err" -Destination $GameErr -Force -ErrorAction SilentlyContinue
        Remove-Item -LiteralPath "$plog.err" -ErrorAction SilentlyContinue
    }
    Invoke-SaveSync 'after'
    if ($code -eq 0) { Write-Status 'idle' 'Game closed normally' }
    else { Write-Status 'idle' "Game closed (code $code) - see $(Split-Path -Leaf $LarpHome)\logs\play.log"; Say "Log: $plog" 'Yellow' }
    Say "Finished (code $code)."
    exit 0
}
if ($Kind -eq 'revictory') {
    # ReVIctory builds: own launcher, own settings (%LOCALAPPDATA%\revictory) and their own
    # switches. None of EasyVI's game options or mods apply, so they are not passed.
    Say 'ReVIctory build: EasyVI preloads the game files, pins the V-Cache cores and opens the build''s own launcher.' 'Cyan'
    Say 'Console, upscaler, FPS cap, frame generation, ray tracing and switches are set in that launcher and its F1 menu.' 'DarkGray'
    Invoke-Preload $L
    Set-Content -LiteralPath (Join-Path $LogDir 'last-launch.txt') -Value "`"$Exe`"   (its own launcher)"
    $startOpts = '/HIGH'
    if ($L['VCacheCores'] -eq 'yes') { $startOpts += ' /AFFINITY FFFF' }   # the game it starts inherits this
    $cmdLine = "/c start `"EasyVI launcher`" /D `"$GameDir`" $startOpts /WAIT /B `"$Exe`""
    Invoke-SaveSync 'before'
    $started = Get-Date
    Write-Status 'starting' 'Opening the build''s own launcher - press Play there'
    Say 'Opening the build''s own launcher. Press Play there; close it when you are done.' 'Cyan'
    $p = Start-Process -FilePath $env:ComSpec -ArgumentList $cmdLine -WindowStyle Hidden -PassThru `
           -RedirectStandardOutput $GameOut -RedirectStandardError $GameErr
    $null = $p.Handle
    $seen = 0
    while (-not $p.HasExited) {
        Start-Sleep -Seconds 2
        $g = Get-GameProcess | Where-Object { $_.StartTime -ge $started.AddSeconds(-2) } | Select-Object -First 1
        if ($g -and $g.Id -ne $seen) { $seen = $g.Id; Write-Status 'running' 'Game running' -1 $seen; Say "Game running (PID $seen)." 'Green' }
    }
    $crash = Get-ChildItem -Path (Join-Path $ReRuntimeHome 'data\*\crashes.log') -File -ErrorAction SilentlyContinue |
             Where-Object { $_.LastWriteTime -ge $started } | Select-Object -First 1
    Invoke-SaveSync 'after'
    if ($crash) { Write-Status 'crashed' "The game crashed. Record: $($crash.FullName)"; Say "Crash record: $($crash.FullName)" 'Red' }
    else { Write-Status 'idle' 'Launcher closed' }
    Say "Finished (code $($p.ExitCode))."
    exit 0
}

$consoleName = if ($L['SeriesS'] -eq 'yes') { 'Series S' } else { 'Series X' }
$rt = "$($L['RayTracing'])".Trim().ToLower(); if (-not $rt) { $rt = 'off' }
Say "Preset: $($L['Profile'])  Console: $consoleName  DLSS: $($L['DLSS'])  Resolution: $($L['Resolution'])  Ray tracing: $rt" 'DarkGray'

# ------------------------------------------------------------ 1. shaders
# Mod DLLs (e.g. dxgi.dll) left next to victory.exe from last time would load into the
# warm-up's worker processes too. Park them now; the file-mods step puts them back.
$FilesDir = Join-Path $ModsDir 'files'
foreach ($m in (Get-Mods)) {
    if (-not $m.Install) { continue }
    $src = Join-Path $FilesDir $m.Install; $dst = Join-Path $RtDir $m.Install
    if ((Test-Path -LiteralPath $dst) -and (Test-Path -LiteralPath $src) -and
        ((Get-Item -LiteralPath $dst).Length -eq (Get-Item -LiteralPath $src).Length)) {
        Move-Item -LiteralPath $dst -Destination "$dst.off-easyvi" -Force -ErrorAction SilentlyContinue
    }
}
if ($Rebuild) {
    if (Test-InsideRoot $CacheDir) {
        Write-Status 'cache' 'Clearing the shader cache'
        Get-ChildItem -LiteralPath $CacheDir -Force | Remove-Item -Recurse -Force -ErrorAction SilentlyContinue
        Say 'Shader cache cleared.' 'Green'
    } else { Say "Not clearing '$CacheDir': the cache folder must be inside the EasyVI folder." 'Yellow' }
}
$cacheMB = [math]::Round(((Get-ChildItem -LiteralPath $CacheDir -Recurse -File -ErrorAction SilentlyContinue |
                           Measure-Object Length -Sum).Sum / 1MB), 0)
if ($L['WarmUp'] -eq 'no') {
    Say 'Shader warm-up switched off.' 'DarkGray'
} elseif ($cacheMB -eq 0) {
    Say 'No shaders recorded yet: this session records them, the next launch builds them first.' 'Yellow'
} else {
    # Documented by the runtime ("Warming up"): build every recorded pipeline before the game starts.
    Write-Status 'warm' 'Building recorded shaders' 0
    Say "Building recorded shaders ($cacheMB MB cache) ..." 'Cyan'
    $env:VICTORY_HOST_WAVE = '32'
    $wlog = Join-Path $LogDir 'warm.log'
    Set-Content -LiteralPath $wlog -Value ''
    Push-Location $RtDir
    & $Exe warm 2>&1 | ForEach-Object {
        $line = ("$_" -replace ([string][char]27 + '\[[0-9;]*m'), '')
        Add-Content -LiteralPath $wlog -Value $line
        if ($line -match '^(\d+) of (\d+)') {
            Write-Status 'warm' "Building shaders: $($Matches[1]) of $($Matches[2])" ([int](100 * [int64]$Matches[1] / [int64]$Matches[2]))
        } elseif ($line -match 'pipelines known, (\d+) made before.*?(\d+) to make') {
            Say "  $($Matches[2]) to build ($($Matches[1]) already built)"
        }
    }
    $code = $LASTEXITCODE
    Pop-Location
    Remove-Item Env:\VICTORY_HOST_WAVE -ErrorAction SilentlyContinue
    if ($code -eq 0) { Say 'Shaders ready.' 'Green' } else { Say "Warm-up ended with code $code - starting anyway (logs\warm.log)." 'Yellow' }
}

# ------------------------------------------------------------ 2. preload
$gb = 0; [void][int]::TryParse("$($L['PreloadToRAMGB'])", [ref]$gb)
if ($gb -gt 0) {
    Write-Status 'preload' "Loading up to $gb GB into RAM" 0
    $budget = [int64]$gb * 1GB; $used = [int64]0
    $files = Get-ChildItem -LiteralPath $GameDir -Recurse -File -ErrorAction SilentlyContinue |
             Where-Object { $_.Extension -notin '.exe', '.dll', '.log', '.txt' } | Sort-Object Length -Descending
    $buf = New-Object byte[] (8MB)
    foreach ($f in $files) {
        if ($used + $f.Length -gt $budget) { continue }
        try {
            $fs = [System.IO.File]::Open($f.FullName, 'Open', 'Read', 'ReadWrite')
            try { while ($fs.Read($buf, 0, $buf.Length) -gt 0) { } } finally { $fs.Close() }
            $used += $f.Length
            Write-Status 'preload' ("Loading into RAM: {0:N1} of {1} GB" -f ($used / 1GB), $gb) ([int](100 * $used / $budget))
        } catch { }
    }
    Say ("Preloaded {0:N1} GB into RAM." -f ($used / 1GB)) 'Green'
}

# ------------------------------------------------------------ 3. build the command
$mods = Get-Mods
$a = New-Object System.Collections.Generic.List[string]
$a.Add('play'); $a.Add($GameExe)
$wideOn = $false
foreach ($m in $mods) { if ($m.Enabled -and $m.Wide -and $L['NoWide'] -ne 'yes') { $wideOn = $true } }
if ($L['SeriesS'] -eq 'yes') { $a.Add('--series-s') }
if (-not $wideOn -and $L['Resolution']) { $a.Add('--res'); $a.Add($L['Resolution']) }
if ($L['DLSS']) { $a.Add('--dlss'); $a.Add($L['DLSS']) }
$fps = 0; [void][int]::TryParse("$($L['FPSCap'])", [ref]$fps)
if ($fps -ge 30) { $a.Add('--fps'); $a.Add("$fps") }

$fg = "$($L['FrameGen'])".Trim()
if ($fg -match '^[2-6]$') {
    if (Test-Path -LiteralPath (Join-Path $CacheDir 'fsr-ready.txt')) { $a.Add('--framegen'); $a.Add($fg); $a.Add('--fg-type'); $a.Add('fsr') }
    else { Say "Frame generation skipped: AMD's files not downloaded yet (Settings tab, 'Get FSR files')." 'Yellow' }
}

# Frame generation kept loaded at every start costs graphics memory; FrameGenReady=no unloads it.
if ($fg -notmatch '^[2-6]$' -and $L['FrameGenReady'] -eq 'no') { $a.Add('--no-framegen-ready') }

$sets = New-Object System.Collections.Generic.List[string]
$sets.Add('VICTORY_PIPELINE_BOOK=1')                      # record shaders for the next warm-up
if ($L['Fullscreen'] -eq 'yes') { $sets.Add('VICTORY_FULLSCREEN=1') } elseif ($L['Fullscreen'] -eq 'no') { $sets.Add('VICTORY_FULLSCREEN=0') }
# HDR10 and ray tracing: the switches the runtime's own launcher (PLAY.cmd) and F1 menu use.
if ($L['HDR'] -eq 'yes') { $sets.Add('VICTORY_HDR=1') } elseif ($L['HDR'] -eq 'no') { $sets.Add('VICTORY_HDR=0') }
if ($rt -eq 'native' -or $rt -eq 'native-rr') {
    $sets.Add('VICTORY_RT_NATIVE=1')
    Say 'Ray tracing: native (experimental - expect a big FPS drop).' 'Yellow'
    if ($rt -eq 'native-rr') {
        if ("$($L['DLSS'])" -eq 'off') { Say 'Ray Reconstruction needs DLSS on - skipped.' 'Yellow' }
        else { $sets.Add('VICTORY_DLSS_RR=1') }
    }
}
$managed = New-Object System.Collections.Generic.List[string]  # keys whose saved F1 value we drop
foreach ($m in $mods) {
    $on = $m.Enabled -and -not ($m.Wide -and $L['NoWide'] -eq 'yes')
    $list = if ($on) { $m.Set } else { $m.OffSet }
    foreach ($s in $list) { $sets.Add($s) }
    foreach ($s in @($m.Set + $m.OffSet)) { $managed.Add($s.Substring(0, $s.IndexOf('='))) }
    if ($on -and $m.Args) { foreach ($x in ($m.Args -split '\s+')) { if ($x) { $a.Add($x) } } }
    Say ("Mod {0}: {1}" -f $m.Name, $(if ($on) { 'ON' } else { 'off' })) 'DarkGray'
}
foreach ($k in $S.extra.Keys) { $sets.Add("$k=$($S.extra[$k])") }
foreach ($s in $sets) { $a.Add('--set'); $a.Add($s) }

# Choices saved in the game's F1 menu would override the hub; drop just the ones the hub controls.
# (Frame generation stays under F1's control unless the hub's Frame generation is set to 2.)
if ($L['SettingsIniWins'] -eq 'yes' -and (Test-Path -LiteralPath $SavedMenu)) {
    $managed.AddRange([string[]]@('VICTORY_MENU_RES', 'VICTORY_MENU_DLSS', 'VICTORY_MENU_FPS',
                                  'VICTORY_MENU_CONSOLE', 'VICTORY_DISPLAY_WIDE', 'VICTORY_UI_LETTERBOX', 'VICTORY_FULLSCREEN'))
    if ($L['HDR']) { $managed.Add('VICTORY_HDR') }
    if ($L['RayTracing']) { $managed.Add('VICTORY_RT_NATIVE'); $managed.Add('VICTORY_DLSS_RR') }
    $keep = @(Get-Content -LiteralPath $SavedMenu | Where-Object {
        $i = $_.IndexOf('='); -not ($i -gt 0 -and $managed.Contains($_.Substring(0, $i).Trim())) })
    Set-Content -LiteralPath $SavedMenu -Value $keep
}

$safeArgs = New-Object System.Collections.Generic.List[string]
foreach ($x in $a) {
    $q = ConvertTo-CmdArg $x
    if ($null -eq $q) { Say "Skipped an argument that cannot be passed safely (it has a quote, % or line break): $x" 'Yellow' } else { $safeArgs.Add($q) }
}
$argLine = $safeArgs -join ' '
Set-Content -LiteralPath (Join-Path $LogDir 'last-launch.txt') -Value "`"$Exe`" $argLine"

# ------------------------------------------------------------ file mods (DLLs + their config)
$FilesDir = Join-Path $ModsDir 'files'
$fov = "$($L['FOV'])".Trim(); if (-not $fov) { $fov = '1.0' }
# Files wanted by at least one switched-on mod (several mods can share one DLL)
$wanted = @{}
foreach ($m in $mods) {
    if ($m.Install -and $m.Enabled -and -not ($m.Wide -and $L['NoWide'] -eq 'yes')) { $wanted[$m.Install.ToLower()] = $true }
}
foreach ($m in $mods) {
    if (-not $m.Install) { continue }
    $src = Join-Path $FilesDir $m.Install
    $dst = Join-Path $RtDir $m.Install
    $parked = "$dst.off-easyvi"
    $on = $m.Enabled -and -not ($m.Wide -and $L['NoWide'] -eq 'yes')
    if ($on) {
        if (-not (Test-Path -LiteralPath $src)) { Say "Mod $($m.Name): $($m.Install) is missing from mods\files - skipped." 'Yellow'; continue }
        try {
            Copy-Item -LiteralPath $src -Destination $dst -Force -ErrorAction Stop
            if (Test-Path -LiteralPath $parked) { Remove-Item -LiteralPath $parked -Force -ErrorAction SilentlyContinue }
            Say "Mod $($m.Name): installed $($m.Install) next to victory.exe." 'DarkGray'
        } catch { Say "Mod $($m.Name): could not install $($m.Install): $($_.Exception.Message)" 'Yellow' }
        if ($m.OptionsFile) {
            $of = Join-Path $RtDir $m.OptionsFile
            $lines = New-Object System.Collections.Generic.List[string]
            if (Test-Path -LiteralPath $of) { $lines.AddRange([string[]]@(Get-Content -LiteralPath $of)) }
            foreach ($opt in $m.Options) {
                $line = $opt.Replace('{FOV}', $fov)
                $key = ($line -split '=', 2)[0].Trim()
                $idx = -1
                for ($i = 0; $i -lt $lines.Count; $i++) { if ($lines[$i] -match ('^\s*' + [regex]::Escape($key) + '\s*=')) { $idx = $i; break } }
                if ($idx -ge 0) { $lines[$idx] = $line } else { $lines.Add($line) }
            }
            Set-Content -LiteralPath $of -Value $lines
        }
    } elseif (-not $wanted.ContainsKey($m.Install.ToLower()) -and
              (Test-Path -LiteralPath $dst) -and (Test-Path -LiteralPath $src) -and
              ((Get-Item -LiteralPath $dst).Length -eq (Get-Item -LiteralPath $src).Length)) {
        # only park the copy EasyVI put there, never someone else's file
        Move-Item -LiteralPath $dst -Destination $parked -Force -ErrorAction SilentlyContinue
        Say "Mod $($m.Name): off - moved $($m.Install) aside." 'DarkGray'
    }
}

# ------------------------------------------------------------ 4. start
# Questions the runtime asks (downloads) get "n" automatically, so nothing is downloaded behind your back.
$answers = Join-Path $LogDir 'answers.txt'
Set-Content -LiteralPath $answers -Value (@('n') * 20)
$startOpts = '/HIGH'
if ($L['VCacheCores'] -eq 'yes') { $startOpts += ' /AFFINITY FFFF' }    # dual-CCD X3D CPUs: the 3D V-Cache half
$cmdLine = "/c start `"EasyVI game`" /D `"$RtDir`" $startOpts /WAIT /B `"$Exe`" $argLine"
Invoke-SaveSync 'before'
$started = Get-Date
Write-Status 'starting' 'Starting the game'
Say 'Starting the game ...' 'Cyan'
$p = Start-Process -FilePath $env:ComSpec -ArgumentList $cmdLine -WindowStyle Hidden -PassThru `
       -RedirectStandardInput $answers -RedirectStandardOutput $GameOut -RedirectStandardError $GameErr
$null = $p.Handle    # keep the handle so the exit code can be read later

$gamePid = 0
for ($i = 0; $i -lt 30 -and -not $gamePid; $i++) {
    Start-Sleep -Seconds 1
    $g = Get-GameProcess | Where-Object { $_.StartTime -ge $started.AddSeconds(-2) } | Select-Object -First 1
    if ($g) { $gamePid = $g.Id }
    if ($p.HasExited) { break }
}
Write-Status 'running' 'Game running' -1 $gamePid
Say "Game running (PID $gamePid)." 'Green'
$p.WaitForExit()
Invoke-SaveSync 'after'

$code = $p.ExitCode
$outText = (Read-Shared $GameOut) + "`n" + (Read-Shared $GameErr)
$askedLine = ($outText -split "`n" | Where-Object { $_ -match '\[Y/n\]|\[y/N\]' } | Select-Object -First 1)
if ($askedLine) { Say "The runtime asked a question and was answered 'no': $($askedLine.Trim())" 'Yellow' }
# crash-*.log from the runtime, or *.crash.dmp from an add-on's crash handler (e.g. MFG Unlocker)
$crash = Get-ChildItem -LiteralPath $RtDir -File -ErrorAction SilentlyContinue |
         Where-Object { ($_.Name -like 'crash-*.log' -or $_.Name -like '*.crash.dmp') -and $_.LastWriteTime -ge $started } |
         Sort-Object LastWriteTime -Descending | Select-Object -First 1
if ($crash) { Write-Status 'crashed' "The game crashed. Report: $($crash.Name)"; Say "Crash report: $($crash.FullName)" 'Red' }
elseif ($code -eq 0) { Write-Status 'idle' 'Game closed normally' }
else { Write-Status 'idle' "Game closed (code $code)" }
Say "Finished (code $code)."
