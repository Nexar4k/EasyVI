# EasyVI Hub - shared functions (used by Hub.ps1 and Launch.ps1). ASCII only.

$Root     = Split-Path -Parent $PSScriptRoot          # the EasyVI folder
$Settings = Join-Path $Root 'settings.ini'
$ModsDir  = Join-Path $Root 'mods'
$LogDir   = Join-Path $Root 'logs'
$StatusFile = Join-Path $LogDir 'status.json'
$GameOut  = Join-Path $LogDir 'game.log'
$GameErr  = Join-Path $LogDir 'game-errors.log'
$LaunchLog = Join-Path $LogDir 'launcher.log'
$RuntimeHome = Join-Path $env:LOCALAPPDATA 'victory'
$SavedMenu = Join-Path $RuntimeHome 'victory-settings.txt'
New-Item -ItemType Directory -Force -Path $LogDir, $ModsDir | Out-Null

# ------------------------------------------------------------ settings.ini
function Read-Settings {
    $s = @{ launcher = @{}; extra = [ordered]@{}; runtimes = [ordered]@{}; presets = [ordered]@{}; watch = [ordered]@{} }
    $section = 'launcher'
    if (-not (Test-Path -LiteralPath $Settings)) { return $s }
    foreach ($raw in Get-Content -LiteralPath $Settings) {
        $line = $raw.Trim()
        if ($line -eq '' -or $line.StartsWith('#')) { continue }
        if ($line -match '^\[(.+)\]$') { $section = $Matches[1].ToLower(); continue }
        $i = $line.IndexOf('=')
        if ($i -lt 1) { continue }
        $k = $line.Substring(0, $i).Trim()
        $v = ($line.Substring($i + 1) -replace '\s+#.*$', '').Trim()
        if ($section -eq 'launcher') { $s.launcher[$k] = $v }
        elseif ($section -eq 'runtimes') { $s.runtimes[$k] = $v }
        elseif ($section -eq 'presets') { $s.presets[$k] = $v }
        elseif ($section -eq 'watch') { $s.watch[$k] = $v }
        elseif ($section -eq 'extra') { $s.extra[$k] = $v }     # only [extra] is sent to the runtime
    }
    return $s
}

# Rewrite one whole [section] (e.g. presets, watch) at the end of settings.ini, keeping everything else.
function Save-Section($name, $map, $comment) {
    $out = New-Object System.Collections.Generic.List[string]
    $skip = $false
    if (Test-Path -LiteralPath $Settings) {
        foreach ($l in @(Get-Content -LiteralPath $Settings)) {
            $t = $l.Trim()
            if ($t -match '^\[(.+)\]$') { $skip = ($Matches[1].ToLower() -eq $name); if ($skip) { continue } }
            if (-not $skip) { $out.Add($l) }
        }
    }
    while ($out.Count -and $out[$out.Count - 1].Trim() -eq '') { $out.RemoveAt($out.Count - 1) }
    $out.Add(''); $out.Add("[$name]")
    if ($comment) { $out.Add("# $comment") }
    foreach ($k in $map.Keys) { $out.Add("$k=$($map[$k])") }
    Set-Content -LiteralPath $Settings -Value $out
}

# Change one Key=value line in the [launcher] section, keeping every comment.
function Set-Setting($key, $value) {
    $lines = @(Get-Content -LiteralPath $Settings)
    $out = New-Object System.Collections.Generic.List[string]
    $section = ''; $done = $false
    foreach ($line in $lines) {
        $t = $line.Trim()
        if ($t -match '^\[(.+)\]$') {
            if ($section -eq 'launcher' -and -not $done) { $out.Add("$key=$value"); $done = $true }
            $section = $Matches[1].ToLower()
        }
        if (-not $done -and $section -eq 'launcher' -and $t -match ('^' + [regex]::Escape($key) + '\s*=')) {
            $out.Add("$key=$value"); $done = $true; continue
        }
        $out.Add($line)
    }
    if (-not $done) { $out.Add("$key=$value") }
    Set-Content -LiteralPath $Settings -Value $out
}

# ------------------------------------------------------------ runtimes
# [runtimes] in settings.ini, one per line:  Name=C:\path\victory.exe|cache-folder
function Get-Runtimes {
    $S = Read-Settings; $list = @()
    foreach ($k in $S.runtimes.Keys) {
        $parts = "$($S.runtimes[$k])" -split '\|', 2
        $cache = if ($parts.Count -gt 1 -and $parts[1].Trim()) { $parts[1].Trim() } else { 'cache' }
        $list += [pscustomobject]@{ Name = $k; Exe = $parts[0].Trim(); Cache = $cache }
    }
    if (-not $list.Count -and $S.launcher['RuntimeExe']) {
        $cache = if ($S.launcher['CacheFolder']) { $S.launcher['CacheFolder'] } else { 'cache' }
        $list += [pscustomobject]@{ Name = 'Current runtime'; Exe = $S.launcher['RuntimeExe']; Cache = $cache }
    }
    return ,$list
}
function Save-Runtimes($list) {
    $out = New-Object System.Collections.Generic.List[string]
    $skip = $false
    foreach ($l in @(Get-Content -LiteralPath $Settings)) {
        $t = $l.Trim()
        if ($t -match '^\[(.+)\]$') { $skip = ($Matches[1].ToLower() -eq 'runtimes'); if ($skip) { continue } }
        if (-not $skip) { $out.Add($l) }
    }
    while ($out.Count -and $out[$out.Count - 1].Trim() -eq '') { $out.RemoveAt($out.Count - 1) }
    $out.Add(''); $out.Add('[runtimes]')
    $out.Add('# Name=path to victory.exe|its shader cache folder. Managed by the hub''s RUNTIMES page.')
    foreach ($r in $list) { $out.Add("$($r.Name)=$($r.Exe)|$($r.Cache)") }
    Set-Content -LiteralPath $Settings -Value $out
}

# ------------------------------------------------------------ graphics presets
# Built-in presets set a few launcher keys at once. Saved presets live in [presets] as
#   Name=DLSS:quality;SeriesS:no;Resolution:1440;RayTracing:off;HDR:no;FPSCap:0
# 'custom' means: use DLSS / SeriesS / Resolution exactly as they are in [launcher].
$BuiltinPresets = [ordered]@{
    'ultra'       = [ordered]@{ DLSS = 'dlaa';        SeriesS = 'no';  Resolution = '1440' }
    'quality'     = [ordered]@{ DLSS = 'quality';     SeriesS = 'no';  Resolution = '1440' }
    'balanced'    = [ordered]@{ DLSS = 'balanced';    SeriesS = 'no';  Resolution = '1440' }
    'performance' = [ordered]@{ DLSS = 'performance'; SeriesS = 'no';  Resolution = '1080to1440' }
    'max'         = [ordered]@{ DLSS = 'performance'; SeriesS = 'yes'; Resolution = '1080to1440'; NoWide = 'yes' }
    'steady 30'   = [ordered]@{ DLSS = 'performance'; SeriesS = 'yes'; Resolution = '1080to1440'; NoWide = 'yes'; FPSCap = '30' }
}
$PresetKeys = @('DLSS', 'SeriesS', 'Resolution', 'RayTracing', 'HDR', 'FPSCap')

function ConvertFrom-PresetText($text) {
    $m = [ordered]@{}
    foreach ($pair in ("$text" -split ';')) {
        $i = $pair.IndexOf(':'); if ($i -lt 1) { continue }
        $k = $pair.Substring(0, $i).Trim(); $v = $pair.Substring($i + 1).Trim()
        if ($PresetKeys -contains $k) { $m[$k] = $v }
    }
    return $m
}
function ConvertTo-PresetText($map) { return (($map.Keys | ForEach-Object { "${_}:$($map[$_])" }) -join ';') }

# The keys a preset name stands for (built-in or saved), or $null for 'custom' / unknown.
function Get-PresetValues($name, $S) {
    $n = "$name".Trim()
    if ($BuiltinPresets.Contains($n.ToLower())) { return $BuiltinPresets[$n.ToLower()] }
    if (-not $S) { $S = Read-Settings }
    if ($S.presets.Contains($n)) { return (ConvertFrom-PresetText $S.presets[$n]) }
    return $null
}

# Applied at launch. Built-in presets win over the individual keys (as before); a saved preset's
# keys were already written into [launcher] when it was picked, and 'custom' changes nothing.
function Resolve-Profile($L) {
    $n = "$($L['Profile'])".Trim().ToLower()
    if ($BuiltinPresets.Contains($n)) {
        $p = $BuiltinPresets[$n]
        foreach ($k in 'DLSS', 'SeriesS', 'Resolution', 'NoWide') { if ($p.Contains($k)) { $L[$k] = $p[$k] } }
    }
    return $L
}

# ------------------------------------------------------------ mods
# A mod is one .ini file in the mods folder:
#   name=, description=, enabled=yes|no
#   set=NAME=VALUE        (repeat) switches sent to the runtime when the mod is ON
#   off_set=NAME=VALUE    (repeat) switches sent when the mod is OFF (to force a thing off)
#   args=...              extra command-line arguments when ON (e.g. --res 1440)
#   wide=yes              this mod is an ultrawide mod (skipped by the 'max' profile)
#   check_module=x.dll    checker: this DLL must be loaded inside the game
#   check_log=text        checker: this text (regex) must appear in the game's log
#   install=file.dll      copy mods\files\file.dll next to victory.exe when ON (renamed away when OFF)
#   options_file=x.ini    a config file next to victory.exe that this mod writes...
#   option=key = value    ...with these lines (repeat); {FOV} is replaced by the FOV from settings.ini
#   check_module_here=yes checker: the DLL must be loaded from victory.exe's folder (not Windows' own)
function Get-Mods {
    $mods = @()
    foreach ($f in (Get-ChildItem -LiteralPath $ModsDir -Filter '*.ini' -File -ErrorAction SilentlyContinue | Sort-Object Name)) {
        $m = [ordered]@{ File = $f.FullName; Name = $f.BaseName; Description = ''; Enabled = $false
                         Set = @(); OffSet = @(); Args = ''; Wide = $false; CheckModule = ''; CheckLog = ''
                         Install = ''; OptionsFile = ''; Options = @(); CheckModuleHere = $false }
        foreach ($raw in Get-Content -LiteralPath $f.FullName) {
            $line = $raw.Trim()
            if ($line -eq '' -or $line.StartsWith('#') -or $line.StartsWith('[')) { continue }
            $i = $line.IndexOf('='); if ($i -lt 1) { continue }
            $k = $line.Substring(0, $i).Trim().ToLower(); $v = $line.Substring($i + 1).Trim()
            switch ($k) {
                'name'         { $m.Name = $v }
                'description'  { $m.Description = $v }
                'enabled'      { $m.Enabled = ($v -eq 'yes') }
                'set'          { if ($v -match '^[A-Z0-9_]+=') { $m.Set += $v } }
                'off_set'      { if ($v -match '^[A-Z0-9_]+=') { $m.OffSet += $v } }
                'args'         { $m.Args = $v }
                'wide'         { $m.Wide = ($v -eq 'yes') }
                'check_module' { $m.CheckModule = $v }
                'check_log'    { $m.CheckLog = $v }
                'install'      { $m.Install = $v }
                'options_file' { $m.OptionsFile = $v }
                'option'       { $m.Options += $v }
                'check_module_here' { $m.CheckModuleHere = ($v -eq 'yes') }
            }
        }
        $mods += [pscustomobject]$m
    }
    return ,$mods
}

function Set-ModEnabled($mod, [bool]$on) {
    $val = if ($on) { 'yes' } else { 'no' }
    $lines = @(Get-Content -LiteralPath $mod.File)
    $found = $false
    $new = foreach ($l in $lines) {
        if (-not $found -and $l.Trim() -match '^enabled\s*=') { $found = $true; "enabled=$val" } else { $l }
    }
    if (-not $found) { $new = @("enabled=$val") + $new }
    Set-Content -LiteralPath $mod.File -Value $new
}

# ------------------------------------------------------------ status file
function Write-Status($phase, $detail = '', $progress = -1, $gamePid = 0) {
    $o = [ordered]@{ phase = $phase; detail = $detail; progress = $progress; pid = $gamePid
                     time = (Get-Date).ToString('s') }
    try { ($o | ConvertTo-Json -Compress) | Set-Content -LiteralPath $StatusFile -ErrorAction Stop } catch { }
}

function Read-Status {
    try { return (Get-Content -LiteralPath $StatusFile -Raw -ErrorAction Stop | ConvertFrom-Json) } catch { return $null }
}

# Only the game itself ("victory.exe play ..."), not the warm-up's shader-building processes.
# Which family a runtime build belongs to. 'victory' builds take EasyVI's command line
# (play <game> --series-s --res ... --set ...). 'revictory' builds (ReVIctory and its forks)
# use their own launcher and settings files, so EasyVI only preloads, pins and opens it.
# 'larp' builds (larp.exe) take run <game> --execute [--console series-s] and LARP_* switches.
# [launcher] RuntimeKind = auto | victory | revictory | larp  (auto reads the build's folder)
function Get-RuntimeKind($exe, $override) {
    $o = "$override".Trim().ToLower()
    if ($o -in 'victory', 'revictory', 'larp') { return $o }
    if (-not $exe) { return 'victory' }
    if ((Split-Path -Leaf $exe) -like 'larp*.exe') { return 'larp' }
    $dir = Split-Path -Parent $exe
    foreach ($n in 'victory.toml', 'victory.example.toml', 'victory-settings.cmd', 'victory-play.cmd') {
        if (Test-Path -LiteralPath (Join-Path $dir $n)) { return 'revictory' }
    }
    $readme = Join-Path $dir 'README.md'
    if (Test-Path -LiteralPath $readme) {
        try { if ((Get-Content -LiteralPath $readme -TotalCount 40 -ErrorAction Stop) -match 'ReVIctory') { return 'revictory' } } catch { }
    }
    return 'victory'
}
$ReRuntimeHome = Join-Path $env:LOCALAPPDATA 'revictory'

function Get-GameProcess {
    $procs = @(Get-Process -Name 'victory', 'victory-win10', 'larp' -ErrorAction SilentlyContinue)
    if (-not $procs.Count) { return @() }
    try {
        $cim = Get-CimInstance Win32_Process -Filter "Name='victory.exe' OR Name='victory-win10.exe' OR Name='larp.exe'" -ErrorAction Stop
        # 'play' = VIctory builds; 'run' = ReVIctory builds (their launcher itself has no command)
        $ids = @($cim | Where-Object { $_.CommandLine -match '\s(play|run)(\s|$)' } | ForEach-Object { [int]$_.ProcessId })
    } catch { return $procs }
    return @($procs | Where-Object { $ids -contains $_.Id })
}

# Read a file even while the game is still writing to it.
function Read-Shared($path) {
    if (-not (Test-Path -LiteralPath $path)) { return '' }
    try {
        $fs = [System.IO.File]::Open($path, 'Open', 'Read', 'ReadWrite')
        try { $sr = New-Object System.IO.StreamReader($fs); return $sr.ReadToEnd() } finally { $fs.Close() }
    } catch { return '' }
}

# ------------------------------------------------------------ checker
# The runtime prints one line with every switch it really uses:
#   "... switches: VICTORY_A=1 VICTORY_B=x ..."
# We look for it in our game log, then in the runtime's own newest log.
function Get-EffectiveSwitches([datetime]$since) {
    $sources = @($GameOut, $GameErr)
    $rlogs = Join-Path $RuntimeHome 'logs'
    if (Test-Path -LiteralPath $rlogs) {
        $sources += @(Get-ChildItem -LiteralPath $rlogs -File -ErrorAction SilentlyContinue |
                      Where-Object { $_.LastWriteTime -ge $since } |
                      Sort-Object LastWriteTime -Descending | Select-Object -First 3 | ForEach-Object FullName)
    }
    foreach ($src in $sources) {
        $hit = [regex]::Match((Read-Shared $src), 'switches:[ \t]*([^\r\n]*)')
        if ($hit.Success) {
            $text = $hit.Groups[1].Value
            $map = @{}
            $ms = [regex]::Matches($text, '(VICTORY_[A-Z0-9_]+)=')
            for ($i = 0; $i -lt $ms.Count; $i++) {
                $start = $ms[$i].Index + $ms[$i].Length
                $end = if ($i + 1 -lt $ms.Count) { $ms[$i + 1].Index } else { $text.Length }
                $map[$ms[$i].Groups[1].Value] = $text.Substring($start, $end - $start).Trim()
            }
            return @{ Map = $map; Source = $src }
        }
    }
    return $null
}

# Returns one result per mod: Status (ACTIVE / NOT ACTIVE / SENT / OFF / GAME NOT RUNNING) and why.
function Test-Mods($mods, [datetime]$since) {
    $procs = Get-GameProcess
    $eff = if ($procs.Count) { Get-EffectiveSwitches $since } else { $null }
    $modules = @(); $modPaths = @()
    if ($procs.Count) {
        foreach ($p in $procs) {
            try {
                foreach ($mm in $p.Modules) { $modules += $mm.ModuleName.ToLower(); $modPaths += $mm.FileName.ToLower() }
                $script:runtimeDirSeen = (Split-Path $p.Path).ToLower()
            } catch { }
        }
    }
    $logText = ''
    foreach ($f in $GameOut, $GameErr) { $logText += (Read-Shared $f) }

    foreach ($m in $mods) {
        if (-not $m.Enabled)   { [pscustomobject]@{ Mod = $m; Status = 'OFF'; Why = 'switched off' }; continue }
        if (-not $procs.Count) { [pscustomobject]@{ Mod = $m; Status = 'GAME NOT RUNNING'; Why = 'start the game to check' }; continue }
        $bad = @(); $ok = @(); $unknown = @()
        foreach ($s in $m.Set) {
            $k = $s.Substring(0, $s.IndexOf('=')); $v = $s.Substring($s.IndexOf('=') + 1)
            if ($null -eq $eff) { $unknown += $k }
            elseif ($eff.Map.ContainsKey($k) -and $eff.Map[$k] -eq $v) { $ok += $k }
            else {
                $got = if ($eff.Map.ContainsKey($k)) { $eff.Map[$k] } else { 'not set' }
                $bad += "$k is '$got' (wanted '$v')"
            }
        }
        if ($m.CheckModule) {
            if ($m.CheckModuleHere -and $script:runtimeDirSeen) {
                $want = (Join-Path $script:runtimeDirSeen $m.CheckModule).ToLower()
                if ($modPaths -contains $want) { $ok += $m.CheckModule } else { $bad += "$($m.CheckModule) from the game folder is not loaded" }
            } elseif ($modules -contains $m.CheckModule.ToLower()) { $ok += $m.CheckModule } else { $bad += "$($m.CheckModule) is not loaded" }
        }
        if ($m.CheckLog) {
            if ($logText -match $m.CheckLog) { $ok += 'log' } else { $unknown += 'log line not seen yet' }
        }
        if ($bad.Count)        { [pscustomobject]@{ Mod = $m; Status = 'NOT ACTIVE'; Why = ($bad -join '; ') } }
        elseif ($unknown.Count) { [pscustomobject]@{ Mod = $m; Status = 'SENT'; Why = 'sent to the game, runtime has not confirmed yet' } }
        else                   { [pscustomobject]@{ Mod = $m; Status = 'ACTIVE'; Why = 'confirmed by the runtime' } }
    }
}
