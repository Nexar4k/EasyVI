# EasyVI Hub - TEXTURE SCAN (on the MONITOR page). Dot-sourced by Hub.ps1 after Extras.ps1, inside
# try/catch. Reads the runtime's own log after a session (or on demand) and sorts what went wrong:
#   - textures left empty because the graphics card was full     -> fixable here (settings)
#   - textures / effects the runtime cannot translate yet        -> runtime bugs (bug report)
#   - shaders built during play                                   -> warm-up not complete
# Read-only: it never changes the game, the runtime or their files. ASCII only.

$ScanCsv = Join-Path $LogDir 'scans.csv'
$scanSync = [hashtable]::Synchronized(@{ Busy = $false; Done = $false; Result = $null })
$script:lastScan = $null; $script:lastScanFile = ''

# ---------------------------------------------------------------- the scan itself (own thread)
$ScanWorker = {
    param($path, $sync)
    $r = @{ Path = $path; Error = ''; Lines = 0; Groups = @(); Start = ''; End = ''
            NoRoom = 0; NoHeap = 0; NoLayout = 0; Xor = 0; NotDetiled = 0; NotTiled = 0; NoHostCopy = 0
            BudgetMB = 0; PeakUseMB = 0; KnownPipelines = 0; LiveShaders = 0; NotImpl = 0; Dropped = 0; Waited = 0; Warn = 0; Err = 0
            StatSecs = 0; DrawsAvg = 0.0; DroppedAvg = 0.0; DroppedPeak = 0; FpsAvg = 0.0 }
    try {
        $groups = @{}
        $rxLine  = New-Object regex '^(\S+)\s+(WARN|ERROR)\s+([\w:]+):\s+(.*)$'
        $rxKey   = New-Object regex '\s[A-Za-z_][A-Za-z_0-9]*='
        $rxTime  = New-Object regex '^(\d{4}-\d\d-\d\dT\d\d:\d\d:\d\d)'
        $rxNoRoom = New-Object regex '([0-9]+) uploads left a held level without memory'
        $rxHost  = New-Object regex 'title textures without a host copy: ([0-9]+)'
        $rxVram  = New-Object regex "card's own: budget ([0-9]+) MB, in use ([0-9]+) MB"
        $rxKnown = New-Object regex 'title pipelines known from earlier runs pipelines=([0-9]+)'
        # the runtime's once-a-second line: "NN fps, NN ms/frame (...), NNNN draws/frame, dropped NNN without a host pipeline"
        $rxStat  = New-Object regex '([0-9.]+) fps, [0-9.]+ ms/frame.*?([0-9]+) draws/frame, dropped ([0-9]+) without a host pipeline'
        $sumDraws = 0.0; $sumDrop = 0.0; $sumFps = 0.0
        $t0 = $null
        $fs = [System.IO.File]::Open($path, 'Open', 'Read', 'ReadWrite')     # the runtime may still be writing it
        $sr = New-Object System.IO.StreamReader($fs)
        try {
            while ($null -ne ($l = $sr.ReadLine())) {
                $r.Lines++
                if ($r.Lines -eq 1 -or -not $t0) {
                    $tm = $rxTime.Match($l)
                    if ($tm.Success) { $t0 = [datetime]::ParseExact($tm.Groups[1].Value, 'yyyy-MM-ddTHH:mm:ss', $null); $r.Start = $tm.Groups[1].Value }
                }
                $isW = $l.IndexOf(' WARN ') -ge 0; $isE = $l.IndexOf(' ERROR ') -ge 0
                if ($isW -or $isE) {
                    $m = $rxLine.Match($l)
                    if ($m.Success) {
                        if ($m.Groups[2].Value -eq 'ERROR') { $r.Err++ } else { $r.Warn++ }
                        $key = $rxKey.Split($m.Groups[4].Value, 2)[0].Trim()
                        if ($key.Length -gt 180) { $key = $key.Substring(0, 180) }
                        $gk = $m.Groups[2].Value + '|' + $m.Groups[3].Value + '|' + $key
                        $g = $groups[$gk]
                        if (-not $g) {
                            $g = @{ Level = $m.Groups[2].Value; Target = $m.Groups[3].Value; Msg = $key; N = 0
                                    First = $m.Groups[1].Value; Last = ''; Sample = $(if ($l.Length -gt 600) { $l.Substring(0, 600) } else { $l }) }
                            $groups[$gk] = $g
                        }
                        $g.N++; $g.Last = $m.Groups[1].Value
                    }
                }
                # texture health phrases (the runtime's own report lines)
                if ($l.IndexOf('uploads left a held level') -ge 0) { $mm = $rxNoRoom.Match($l); if ($mm.Success) { $r.NoRoom = [math]::Max($r.NoRoom, [int64]$mm.Groups[1].Value) } }
                if ($l.IndexOf('no heap for texture levels') -ge 0) { $r.NoHeap++ }
                if ($l.IndexOf('without a console layout not uploaded') -ge 0) { $r.NoLayout++ }
                if ($l.IndexOf('in an XOR mode not uploaded') -ge 0) { $r.Xor++ }
                if ($l.IndexOf('texture not detiled') -ge 0) { $r.NotDetiled++ }
                if ($l.IndexOf('could not be tiled') -ge 0) { $r.NotTiled++ }
                if ($l.IndexOf('without a host copy:') -ge 0) { $mm = $rxHost.Match($l); if ($mm.Success) { $r.NoHostCopy = [math]::Max($r.NoHostCopy, [int64]$mm.Groups[1].Value) } }
                if ($l.IndexOf("card's own: budget") -ge 0) {
                    $mm = $rxVram.Match($l)
                    if ($mm.Success) { $r.BudgetMB = [int]$mm.Groups[1].Value; $r.PeakUseMB = [math]::Max($r.PeakUseMB, [int]$mm.Groups[2].Value) }
                }
                if ($l.IndexOf('title pipelines known from earlier runs') -ge 0) { $mm = $rxKnown.Match($l); if ($mm.Success) { $r.KnownPipelines = [int]$mm.Groups[1].Value } }
                if ($l.IndexOf('without a host pipeline') -ge 0) {
                    $mm = $rxStat.Match($l)
                    if ($mm.Success -and [int]$mm.Groups[2].Value -ge 1000) {          # in game (loading screens draw a handful)
                        $r.StatSecs++
                        $sumFps += [double]::Parse($mm.Groups[1].Value, [Globalization.CultureInfo]::InvariantCulture)
                        $sumDraws += [double]$mm.Groups[2].Value; $sumDrop += [double]$mm.Groups[3].Value
                        $r.DroppedPeak = [math]::Max($r.DroppedPeak, [int]$mm.Groups[3].Value)
                    }
                }
                if ($l.IndexOf('shader translated') -ge 0 -and $t0) {
                    # shaders translated 2+ minutes in were not in the warm-up: each is a hitch, maybe a missing surface
                    $tm = $rxTime.Match($l)
                    if ($tm.Success -and (([datetime]::ParseExact($tm.Groups[1].Value, 'yyyy-MM-ddTHH:mm:ss', $null) - $t0).TotalSeconds -gt 120)) { $r.LiveShaders++ }
                }
                $te = $rxTime.Match($l); if ($te.Success) { $r.End = $te.Groups[1].Value }
            }
        } finally { $sr.Close(); $fs.Close() }
        if ($r.StatSecs -gt 0) { $r.DrawsAvg = $sumDraws / $r.StatSecs; $r.DroppedAvg = $sumDrop / $r.StatSecs; $r.FpsAvg = $sumFps / $r.StatSecs }
        # sort the warnings into kinds, most frequent first
        $list = foreach ($g in $groups.Values) {
            $t = ("$($g.Target) $($g.Msg)").ToLower()
            $g.Cat = if ($t -match 'uploaded again') { 'Handled by the runtime' }                  # it noticed and fixed it itself
                     elseif ($t -match 'no room for more|they wait') { 'Graphics memory' }
                     elseif ($t -match 'textur|detil|tiled|tiling|texback|console layout|xor mode|levels') { 'Textures' }
                     elseif ($t -match 'pipeline|shader') { 'Shaders and effects' }
                     elseif ($t -match 'memory|budget|heap|resident|no room') { 'Graphics memory' }
                     elseif ($t -match 'dstorage|file') { 'Streaming and files' }
                     else { 'Other' }
            if ($g.Msg -match 'not implemented') { $r.NotImpl += $g.N }
            if ($g.Msg -match 'dropped') { $r.Dropped += $g.N }                                   # draws skipped = surfaces missing
            if ($g.Msg -match 'no room for more|they wait') { $r.Waited += $g.N }
            $g
        }
        $r.Groups = @($list | Sort-Object { -$_.N } | Select-Object -First 60)
    } catch { $r.Error = $_.Exception.Message }
    $sync.Result = $r; $sync.Busy = $false; $sync.Done = $true
}

# ---------------------------------------------------------------- which log
function Find-RuntimeLog {
    $p = ''
    try { $hit = [regex]::Match((Read-Shared $GameOut), 'Log:\s*(\S.*?\.log)'); if ($hit.Success) { $p = $hit.Groups[1].Value.Trim() } } catch { }
    if ($p -and (Test-Path -LiteralPath $p)) { return $p }
    # newest play log of either family (ReVIctory writes to %LOCALAPPDATA%\revictory\logs)
    $f = foreach ($d in (Join-Path $env:LOCALAPPDATA 'victory\logs'), (Join-Path $env:LOCALAPPDATA 'revictory\logs')) {
        if (Test-Path -LiteralPath $d) { Get-ChildItem -LiteralPath $d -Filter '*play*.log' -File -ErrorAction SilentlyContinue }
    }
    $f = $f | Sort-Object LastWriteTime -Descending | Select-Object -First 1
    if ($f) { return $f.FullName }
    return ''
}
function Start-Scan($path) {
    if ($scanSync.Busy) { return }
    if (-not $path) { $path = Find-RuntimeLog }
    if (-not $path -or -not (Test-Path -LiteralPath $path)) { $vScanState.Text = 'no runtime log found yet - play a session first'; return }
    $scanSync.Busy = $true; $scanSync.Done = $false
    $vScanState.Text = 'scanning ' + (Split-Path $path -Leaf) + ' ...'; $vScanState.ForeColor = $amber
    try {
        $rs = [runspacefactory]::CreateRunspace(); $rs.Open()
        $ps = [powershell]::Create(); $ps.Runspace = $rs
        [void]$ps.AddScript($ScanWorker).AddArgument($path).AddArgument($scanSync)
        $script:scanJob = @{ Ps = $ps; Rs = $rs; Handle = $ps.BeginInvoke() }
    } catch { $scanSync.Busy = $false; Log-Hub "Texture scan failed to start: $($_.Exception.Message)" }
}

# Total of the N counters of some warning groups (hashtables: .Count would be the number of keys)
function Sum-N($groups) { $t = [int64]0; foreach ($g in @($groups)) { if ($g) { $t += [int64]$g.N } }; return $t }

# Personal details out of anything meant for sharing
function Hide-Personal($text) {
    $t = "$text"
    $t = $t -replace '(?i)([A-Z]:[\\/]+Users[\\/]+)[^\\/\s"'']+', '$1<you>'          # any C:\Users\<name>
    if ($env:USERNAME) { $t = $t -replace ('(?i)\b' + [regex]::Escape($env:USERNAME) + '\b'), '<you>' }
    if ($env:COMPUTERNAME) { $t = $t -replace ('(?i)\b' + [regex]::Escape($env:COMPUTERNAME) + '\b'), '<pc>' }
    return $t
}

# The runtime writes crash-*.log (+ .dmp) next to victory.exe when the game crashes. Find the one for this session.
function Get-CrashInfo($r) {
    try {
        $exe = "$((Read-Settings).launcher['RuntimeExe'])"; if (-not $exe) { return $null }
        $dir = Split-Path -Parent $exe
        $since = [datetime]::MinValue
        if ($r.Start) { $since = [datetime]::SpecifyKind([datetime]::ParseExact($r.Start, 'yyyy-MM-ddTHH:mm:ss', $null), 'Utc').ToLocalTime().AddMinutes(-1) }
        $f = Get-ChildItem -LiteralPath $dir -Filter 'crash-*.log' -File -ErrorAction SilentlyContinue |
             Where-Object { $_.LastWriteTime -ge $since } | Sort-Object LastWriteTime -Descending | Select-Object -First 1
        if (-not $f) { return $null }
        $fs = [System.IO.File]::Open($f.FullName, 'Open', 'Read', 'ReadWrite')
        try {
            $take = [int][math]::Min($fs.Length, 262144); [void]$fs.Seek($fs.Length - $take, 'Begin')
            $buf = New-Object byte[] $take; [void]$fs.Read($buf, 0, $take)
            $tail = [System.Text.Encoding]::UTF8.GetString($buf) -replace "\x1b\[[0-9;]*m", ''
        } finally { $fs.Close() }
        $lines = $tail -split "`r?`n"
        $at = -1
        for ($i = $lines.Count - 1; $i -ge 0; $i--) { if ($lines[$i] -match 'unhandled exception|host GPU failure') { $at = $i; if ($lines[$i] -match 'unhandled exception') { break } } }
        if ($at -lt 0) { return $null }
        $block = New-Object System.Collections.Generic.List[string]
        $block.Add($lines[$at].Trim())
        for ($j = $at + 1; $j -lt [math]::Min($lines.Count, $at + 12); $j++) { if ($lines[$j] -match '^\s+(#\d|r[a-z0-9]{1,2} 0x|crash files)') { $block.Add($lines[$j].TrimEnd()) } else { break } }
        $dmp = [System.IO.Path]::ChangeExtension($f.FullName, '.dmp')
        $first = $lines[$at] -replace '^.*?(unhandled exception|host GPU failure)', '$1'
        return @{ File = $f.FullName; Dmp = $(if (Test-Path -LiteralPath $dmp) { $dmp } else { '' }); Summary = $first.Trim(); Block = $block.ToArray()
                  GpuLost = ($tail -match 'device removed') }
    } catch { return $null }
}

# Plain-language verdicts from a result
function Get-ScanVerdict($r) {
    $v = New-Object System.Collections.Generic.List[string]
    $texBugs = @($r.Groups | Where-Object { $_.Cat -eq 'Textures' })
    $texBugCount = (Sum-N $texBugs) + $r.NoLayout + $r.Xor + $r.NotDetiled + $r.NotTiled
    if ($r.NoRoom -gt 0 -or $r.NoHeap -gt 0) {
        $v.Add("FIXABLE: $($r.NoRoom + $r.NoHeap) texture uploads had no room on the graphics card, so those textures stayed blank. Try the max or steady 30 preset, close browsers / Discord / overlays, and keep the texture budget mod off.")
    } elseif ($r.Waited -gt 0) {
        $v.Add("TEXTURES LATE: $($r.Waited) times textures had to wait for room on the card, so they showed up late. The max or steady 30 preset and closing other apps help.")
    } elseif ($r.BudgetMB -gt 0 -and $r.PeakUseMB -ge [int]($r.BudgetMB * 0.95)) {
        $v.Add("CLOSE TO FULL: the game used $($r.PeakUseMB) of $($r.BudgetMB) MB of graphics memory. Missing textures here are likely memory - try the max or steady 30 preset.")
    }
    if ($texBugCount -gt 0) { $v.Add("RUNTIME BUG: $texBugCount texture problems of $(@($texBugs).Count + [int]($r.NoLayout -gt 0) + [int]($r.Xor -gt 0) + [int]($r.NotDetiled -gt 0) + [int]($r.NotTiled -gt 0)) kinds the runtime cannot translate yet. Settings cannot fix these - use Make bug report.") }
    if ($r.DroppedAvg -ge 1) {
        $pct = 100.0 * $r.DroppedAvg / [math]::Max(1.0, $r.DrawsAvg)
        $v.Add(("MISSING PIECES: about {0:N0} of every {1:N0} draws per frame ({2:N1}%) were dropped because the runtime cannot build their pipeline - surfaces, lights or effects that never appear. Runtime bug: include it in the bug report." -f $r.DroppedAvg, $r.DrawsAvg, $pct))
    }
    if ($r.Dropped -gt 0) { $v.Add("RUNTIME BUG: $($r.Dropped) draws were dropped because the runtime could not build them - those surfaces or effects are missing on screen.") }
    if ($r.NotImpl -gt 0) { $v.Add("RUNTIME BUG: $($r.NotImpl) times the game asked for an effect the runtime has not implemented yet (missing effects or surfaces).") }
    if ($r.LiveShaders -gt 50) { $v.Add("WARM-UP: $($r.LiveShaders) shaders were built during play. Leave 'Build recorded shaders' on - the next launch will include them.") }
    $cr = Get-CrashInfo $r
    if ($cr) { $v.Add("CRASH: the game stopped - $($cr.Summary)$(if ($cr.GpuLost) { ' (the graphics card then dropped out too)' }). Make bug report includes the details; attach the .dmp file from the runtime folder to the issue.") }
    if (-not $v.Count) { $v.Add('No texture problems found in this log.') }
    return $v
}

function Write-ScanReport($r) {
    $L = Resolve-Profile ((Read-Settings).launcher)
    $o = New-Object System.Collections.Generic.List[string]
    $o.Add('EasyVI texture scan'); $o.Add('===================')
    $o.Add("Scanned:   $(Get-Date -Format 'yyyy-MM-dd HH:mm')")
    $o.Add("Log:       $(Hide-Personal $r.Path)   ($($r.Lines) lines, $($r.Start) to $($r.End) UTC)")
    $o.Add("Build:     $($lblRuntime.Text -replace '^Runtime:\s*', '')")
    $o.Add("Settings:  preset $($L['Profile']), $(if ($L['SeriesS'] -eq 'yes') { 'Series S' } else { 'Series X' }), DLSS $($L['DLSS']), $($L['Resolution']), ray tracing $(if ($L['RayTracing']) { $L['RayTracing'] } else { 'off' })")
    $o.Add('')
    $o.Add('VERDICT'); foreach ($x in (Get-ScanVerdict $r)) { $o.Add(" - $x") }
    $o.Add('')
    $o.Add('TEXTURES')
    $o.Add("  uploads with no room on the card ........ $($r.NoRoom)")
    $o.Add("  texture levels with no heap ............. $($r.NoHeap)")
    $o.Add("  no console layout (not uploaded) ........ $($r.NoLayout)")
    $o.Add("  XOR mode (not uploaded) ................. $($r.Xor)")
    $o.Add("  not detiled ............................. $($r.NotDetiled)")
    $o.Add("  could not be tiled back ................. $($r.NotTiled)")
    $o.Add("  title textures without a host copy ...... $($r.NoHostCopy)")
    $o.Add("  graphics memory: peak $($r.PeakUseMB) MB of a $($r.BudgetMB) MB budget")
    $o.Add('SHADERS AND EFFECTS')
    $o.Add("  pipelines known from earlier runs ....... $($r.KnownPipelines)")
    $o.Add("  shaders built during play (after 2 min) . $($r.LiveShaders)")
    $o.Add("  effects not implemented (times asked) ... $($r.NotImpl)")
    $o.Add("  draws dropped (missing surfaces) ........ $($r.Dropped) kinds logged")
    $o.Add(("  dropped per frame, in game ............. {0:N0} average, {1} at worst, of {2:N0} draws ({3} seconds measured)" -f $r.DroppedAvg, $r.DroppedPeak, $r.DrawsAvg, $r.StatSecs))
    $o.Add("  textures that waited for room ........... $($r.Waited)")
    $o.Add("  warnings / errors in the log ............ $($r.Warn) / $($r.Err)")
    $o.Add('')
    foreach ($cat in 'Textures', 'Shaders and effects', 'Graphics memory', 'Streaming and files', 'Handled by the runtime', 'Other') {
        $gs = @($r.Groups | Where-Object { $_.Cat -eq $cat })
        if (-not $gs.Count) { continue }
        $o.Add("$($cat.ToUpper()) - what the runtime reported (count, level, where, message)")
        foreach ($g in $gs) { $o.Add(('  {0,6}x  {1,-5} {2}: {3}' -f $g.N, $g.Level, $g.Target, (Hide-Personal $g.Msg))) }
        $o.Add('')
    }
    $file = Join-Path $LogDir ('texture-scan-' + (Get-Date -Format 'yyyyMMdd-HHmmss') + '.txt')
    Set-Content -LiteralPath $file -Value @($o | ForEach-Object { Hide-Personal $_ })
    return $file
}
function Write-BugReport($r) {
    $L = Resolve-Profile ((Read-Settings).launcher)
    $sw = Get-EffectiveSwitches
    $o = New-Object System.Collections.Generic.List[string]
    $o.Add('## Translation issues found in a play session'); $o.Add('')
    $o.Add("- **Runtime build:** $($lblRuntime.Text -replace '^Runtime:\s*', '')")
    $o.Add("- **Console profile:** $(if ($L['SeriesS'] -eq 'yes') { 'Series S' } else { 'Series X' }), DLSS $($L['DLSS']), resolution $($L['Resolution']), ray tracing $(if ($L['RayTracing']) { $L['RayTracing'] } else { 'off' })")
    try { $gpuName = (Get-CimInstance Win32_VideoController | Where-Object { $_.Name -match 'NVIDIA|AMD|Radeon|Intel Arc' } | Select-Object -First 1).Name; if ($gpuName) { $o.Add("- **GPU:** $gpuName") } } catch { }
    $o.Add("- **Session:** $($r.Start) to $($r.End) UTC, $($r.Lines) log lines")
    if ($r.StatSecs) { $o.Add(("- **Dropped draws:** {0:N0} per frame on average ({1} worst) of {2:N0} draws, no host pipeline; {3:N1} FPS average in game" -f $r.DroppedAvg, $r.DroppedPeak, $r.DrawsAvg, $r.FpsAvg)) }
    $o.Add("- **Graphics memory:** peak $($r.PeakUseMB) MB of a $($r.BudgetMB) MB budget; uploads with no room: $($r.NoRoom)")
    if ($sw -and $sw.Map -and $sw.Map.Count) { $o.Add("- **Switches:** " + (($sw.Map.Keys | Sort-Object | ForEach-Object { "$_=$($sw.Map[$_])" }) -join ' ')) }
    $o.Add('')
    $o.Add('### Texture counters'); $o.Add('')
    $o.Add("no console layout: $($r.NoLayout) | XOR mode: $($r.Xor) | not detiled: $($r.NotDetiled) | not tiled back: $($r.NotTiled) | no heap for levels: $($r.NoHeap)")
    $o.Add('')
    $o.Add('### Most frequent runtime warnings (one sample line each)'); $o.Add('')
    foreach ($g in @($r.Groups | Where-Object { $_.Cat -ne 'Other' -and $_.Cat -ne 'Handled by the runtime' } | Select-Object -First 12)) {
        $o.Add("**$($g.N)x** ``$($g.Target)`` - $(Hide-Personal $g.Msg)")
        $o.Add('```'); $o.Add((Hide-Personal $g.Sample)); $o.Add('```')
    }
    $cr = Get-CrashInfo $r
    if ($cr) {
        $o.Add(''); $o.Add('### Crash'); $o.Add('')
        $o.Add("The session ended in a crash$(if ($cr.GpuLost) { '; the host GPU device was removed afterwards' }).")
        $o.Add('```'); foreach ($x in $cr.Block) { $o.Add($x) }; $o.Add('```')
        $o.Add("Crash files: ``$(Split-Path $cr.File -Leaf)``" + $(if ($cr.Dmp) { " and ``$(Split-Path $cr.Dmp -Leaf)`` (attach the .dmp)" } else { '' }))
    }
    $o.Add(''); $o.Add('_Made with EasyVI texture scan. User name and PC name removed._')
    $file = Join-Path $LogDir ('bug-report-' + (Get-Date -Format 'yyyyMMdd-HHmmss') + '.md')
    Set-Content -LiteralPath $file -Value @($o | ForEach-Object { Hide-Personal $_ })     # every line, to be safe
    return $file
}
function Add-ScanHistory($r) {
    if ($script:lastHistKey -eq "$($r.Path)|$($r.Lines)") { return }          # same log scanned again: one row is enough
    $script:lastHistKey = "$($r.Path)|$($r.Lines)"
    try {
        $head = 'Date,Build,Preset,NoRoom,NoHeap,TextureBugs,NotImplemented,LiveShaders,PeakVRAMMB,BudgetMB,DroppedPerFrame,DrawsPerFrame'
        if (-not (Test-Path -LiteralPath $ScanCsv)) { Set-Content -LiteralPath $ScanCsv -Value $head }
        else {                                                    # older file: give it the new columns' names
            $all = @(Get-Content -LiteralPath $ScanCsv)
            if ($all.Count -and $all[0] -ne $head) { $all[0] = $head; Set-Content -LiteralPath $ScanCsv -Value $all }
        }
        $L = (Read-Settings).launcher
        $texBugs = (Sum-N @($r.Groups | Where-Object { $_.Cat -eq 'Textures' })) + $r.NoLayout + $r.Xor + $r.NotDetiled + $r.NotTiled
        $cells = @((Get-Date -Format 'yyyy-MM-dd HH:mm'), ('"' + (($lblRuntime.Text -replace '^Runtime:\s*', '') -replace '"', '') + '"'), "$($L['Profile'])",
                   $r.NoRoom, $r.NoHeap, [int64]$texBugs, $r.NotImpl, $r.LiveShaders, $r.PeakUseMB, $r.BudgetMB, [int]$r.DroppedAvg, [int]$r.DrawsAvg)
        Add-Content -LiteralPath $ScanCsv -Value ($cells -join ',')
    } catch { Log-Hub "Scan history: $($_.Exception.Message)" }
}
# The scan before this one, for "since last time"
function Get-PreviousScan {
    if (-not (Test-Path -LiteralPath $ScanCsv)) { return $null }
    $rows = @(Import-Csv -LiteralPath $ScanCsv)
    if ($rows.Count -lt 2) { return $null }
    return $rows[$rows.Count - 2]
}
function Fmt-Delta($now, $before) {
    if ($null -eq $before -or "$before" -eq '') { return '' }
    $d = [int64]$now - [int64]$before
    if ($d -eq 0) { return '  (same as last scan)' } elseif ($d -lt 0) { return "  ($d since last scan - better)" } else { return "  (+$d since last scan)" }
}

# ---------------------------------------------------------------- MONITOR page card
$kvSc = New-KVTable
$hSc = New-Label 'TEXTURE SCAN' $fg $fHead; $hSc.Margin = Pad 4 0 4 8
$kvSc.Controls.Add($hSc, 0, 0); $kvSc.SetColumnSpan($hSc, 2); $kvSc.RowCount = 1
$vScanState = Add-KV $kvSc 'Last scan'
$vScRoom    = Add-KV $kvSc 'Card was full (blank textures)'
$vScTex     = Add-KV $kvSc 'Textures not translated yet'
$vScFx      = Add-KV $kvSc 'Effects not implemented'
$vScDrop    = Add-KV $kvSc 'Draws dropped per frame'
$vScLive    = Add-KV $kvSc 'Shaders built during play'
$vScVram    = Add-KV $kvSc 'Graphics memory peak'
$vScVerdict = Add-KV $kvSc 'What to do'
$vScVerdict.MaximumSize = New-Object System.Drawing.Size(760, 0)
$scBar = New-Flow
$btnScan   = New-Button 'Scan latest log' $true
$btnScRep  = New-Button 'Open report'
$btnScBug  = New-Button 'Make bug report'
$btnScHist = New-Button 'Scan history'
$scBar.Controls.AddRange(@($btnScan, $btnScRep, $btnScBug, $btnScHist))
$kvSc.Controls.Add($scBar, 0, $kvSc.RowCount); $kvSc.SetColumnSpan($scBar, 2); $kvSc.RowCount = $kvSc.RowCount + 1
$cardSc = New-Card; $cardSc.Dock = 'Top'; $cardSc.AutoSize = $true; $cardSc.AutoSizeMode = 'GrowAndShrink'
$cardSc.Controls.Add($kvSc)
# Under the RUNTIME / SESSION cards, above the note. With Dock=Top a higher child index sits higher on the page;
# the note is index 0, so the card goes in at 1 with a gap below it.
$pMon.Controls.Add($cardSc); $pMon.Controls.SetChildIndex($cardSc, 1)
$scGap = Gap 16; $pMon.Controls.Add($scGap); $pMon.Controls.SetChildIndex($scGap, 1)
$vScanState.Text = 'not scanned yet - runs by itself when a game session ends'

$btnScan.Add_Click({ Start-Scan '' })
$btnScRep.Add_Click({
    if ($script:lastScanFile -and (Test-Path -LiteralPath $script:lastScanFile)) { Start-Process notepad.exe $script:lastScanFile }
    else { [void][System.Windows.Forms.MessageBox]::Show('No scan yet. Press Scan latest log.', 'EasyVI') }
})
$btnScBug.Add_Click({
    if (-not $script:lastScan) { [void][System.Windows.Forms.MessageBox]::Show('No scan yet. Press Scan latest log first.', 'EasyVI'); return }
    $f = Write-BugReport $script:lastScan
    Start-Process notepad.exe $f
    [void][System.Windows.Forms.MessageBox]::Show("Bug report saved:`n$f`n`nYour user name and PC name are removed. Read it through, then paste it into an issue on the build's GitHub page (WATCH page > Open on GitHub).", 'EasyVI')
})
$btnScHist.Add_Click({
    if (Test-Path -LiteralPath $ScanCsv) { Start-Process notepad.exe $ScanCsv }
    else { [void][System.Windows.Forms.MessageBox]::Show('No scans saved yet.', 'EasyVI') }
})

function Show-ScanResult($r) {
    if ($r.Error) { $vScanState.Text = "scan failed: $($r.Error)"; $vScanState.ForeColor = $red; return }
    $prev = Get-PreviousScan
    $texBugs = (Sum-N @($r.Groups | Where-Object { $_.Cat -eq 'Textures' })) + $r.NoLayout + $r.Xor + $r.NotDetiled + $r.NotTiled
    $vScanState.Text = "$(Get-Date -Format 'HH:mm')  -  $(Split-Path $r.Path -Leaf)"; $vScanState.ForeColor = $fg
    $vScRoom.Text = "$($r.NoRoom + $r.NoHeap) uploads" + $(if ($prev) { Fmt-Delta ($r.NoRoom + $r.NoHeap) ([int64]$prev.NoRoom + [int64]$prev.NoHeap) } else { '' })
    $vScRoom.ForeColor = $(if ($r.NoRoom + $r.NoHeap) { $amber } else { $green })
    $vScTex.Text = "$([int64]$texBugs)" + $(if ($prev) { Fmt-Delta $texBugs $prev.TextureBugs } else { '' })
    $vScTex.ForeColor = $(if ($texBugs) { $pink } else { $green })
    $vScFx.Text = "$($r.NotImpl)" + $(if ($prev) { Fmt-Delta $r.NotImpl $prev.NotImplemented } else { '' })
    $vScDrop.Text = $(if ($r.StatSecs) { ('{0:N0} of {1:N0} ({2:N1}%)' -f $r.DroppedAvg, $r.DrawsAvg, (100.0 * $r.DroppedAvg / [math]::Max(1.0, $r.DrawsAvg))) + $(if ($prev -and $prev.PSObject.Properties['DroppedPerFrame']) { Fmt-Delta ([int]$r.DroppedAvg) $prev.DroppedPerFrame } else { '' }) } else { 'not in this log' })
    $vScDrop.ForeColor = $(if ($r.DroppedAvg -ge 1) { $pink } else { $green })
    $vScLive.Text = "$($r.LiveShaders)" + $(if ($prev) { Fmt-Delta $r.LiveShaders $prev.LiveShaders } else { '' })
    $vScVram.Text = $(if ($r.BudgetMB) { "$($r.PeakUseMB) of $($r.BudgetMB) MB" } else { 'not in this log' })
    $vScVerdict.Text = ((Get-ScanVerdict $r) -join "`r`n")
}
function Finish-Scan {
    $scanSync.Done = $false
    $r = $scanSync.Result; if (-not $r) { return }
    try { if ($script:scanJob) { $script:scanJob.Ps.Dispose(); $script:scanJob.Rs.Close(); $script:scanJob = $null } } catch { }
    if (-not $r.Error) {
        $script:lastScan = $r
        try { $script:lastScanFile = Write-ScanReport $r } catch { Log-Hub "Scan report: $($_.Exception.Message)" }
        Add-ScanHistory $r
    }
    Show-ScanResult $r
    Log-Hub ("Texture scan: " + $(if ($r.Error) { $r.Error } else { "$($r.Lines) lines, no room $($r.NoRoom), not implemented $($r.NotImpl)" }))
}
function Update-Scan { if ($scanSync.Done) { Finish-Scan } }
