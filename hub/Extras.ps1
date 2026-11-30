# EasyVI Hub - MONITOR and WATCH pages. Dot-sourced by Hub.ps1 (inside try/catch, so a problem
# here never stops the hub from opening). ASCII only.
#   MONITOR: live FPS, frame time, game RAM, VRAM, CPU, GPU, runtime status, session stats.
#   WATCH:   port watch - new releases, commits and pull requests of runtime builds on GitHub.

$inv = [System.Globalization.CultureInfo]::InvariantCulture
$fBig = if ($script:Fancy) { [EasyVI.UI.Theme]::Display(22) } else { New-Object System.Drawing.Font('Segoe UI Black', 22) }
$SessionsCsv = Join-Path $LogDir 'sessions.csv'
$WatchSeenFile = Join-Path $LogDir 'watch-seen.txt'

function Fmt-GB($bytes) { if ($null -eq $bytes) { return '-' }; return ('{0:N1} GB' -f ($bytes / 1GB)) }
function Fmt-Num($v, $fmt = '0.0') { if ($null -eq $v) { return '-' }; return ([double]$v).ToString($fmt, $inv) }
function Gap($h = 16) { $p = New-Object System.Windows.Forms.Panel; $p.Dock = 'Top'; $p.Height = $h; $p.BackColor = [System.Drawing.Color]::Transparent; return $p }
function New-KVTable {
    $t = New-Object System.Windows.Forms.TableLayoutPanel
    $t.AutoSize = $true; $t.ColumnCount = 2; $t.Dock = 'Top'; $t.BackColor = [System.Drawing.Color]::Transparent
    [void]$t.ColumnStyles.Add((New-Object System.Windows.Forms.ColumnStyle('AutoSize')))
    [void]$t.ColumnStyles.Add((New-Object System.Windows.Forms.ColumnStyle('Percent', 100)))
    return $t
}
function Add-KV($table, $key) {
    $r = $table.RowCount
    $k = New-Label $key $dim $fSmall; $k.Margin = Pad 4 4 16 4
    $v = New-Label '-' $fg $fBold 300; $v.Margin = Pad 4 4 4 4
    $table.Controls.Add($k, 0, $r); $table.Controls.Add($v, 1, $r); $table.RowCount = $r + 1
    return $v
}

# ============================================================ MONITOR
$pMon = $pages['MONITOR']
$mon = [hashtable]::Synchronized(@{ Stop = $false; Pid = 0; LogPath = ''; Data = $null })

# ---- tiles
$tiles = New-Object System.Windows.Forms.TableLayoutPanel
$tiles.Dock = 'Top'; $tiles.Height = 132; $tiles.ColumnCount = 4; $tiles.RowCount = 1; $tiles.BackColor = [System.Drawing.Color]::Transparent
for ($i = 0; $i -lt 4; $i++) { [void]$tiles.ColumnStyles.Add((New-Object System.Windows.Forms.ColumnStyle('Percent', 25))) }
function New-Tile($title, $col) {
    $c = New-Card; $c.Dock = 'Fill'; $c.Margin = $(if ($col -lt 3) { Pad 0 0 12 0 } else { Pad 0 0 0 0 })
    $f = New-Object System.Windows.Forms.FlowLayoutPanel
    $f.FlowDirection = 'TopDown'; $f.WrapContents = $false; $f.Dock = 'Fill'; $f.BackColor = [System.Drawing.Color]::Transparent
    $t = New-Label $title $dim $fSub; $t.Margin = Pad 4 0 4 2
    $v = New-Label '-' $fg $fBig; $v.Margin = Pad 2 0 4 0
    $s = New-Label '' $dim $fSmall 240; $s.Margin = Pad 4 0 4 0
    $f.Controls.AddRange(@($t, $v, $s)); $c.Controls.Add($f)
    $tiles.Controls.Add($c, $col, 0)
    return @{ Value = $v; Sub = $s }
}
$tFps  = New-Tile 'FPS' 0
$tMs   = New-Tile 'FRAME TIME' 1
$tRam  = New-Tile 'GAME MEMORY (RAM)' 2
$tVram = New-Tile 'GRAPHICS MEMORY (VRAM)' 3

# ---- graph
$graphCard = New-Card; $graphCard.Dock = 'Top'; $graphCard.Height = 250
$graphHead = New-Label 'FPS - LAST 2 MINUTES      dashed lines: 30 and 60 FPS' $dim $fSub
$graphHead.Dock = 'Top'; $graphHead.AutoSize = $false; $graphHead.Height = 22
$monGraph = New-Object System.Windows.Forms.Panel
$monGraph.Dock = 'Fill'; $monGraph.BackColor = $card
$graphCard.Controls.Add($monGraph); $graphCard.Controls.Add($graphHead)
$script:fpsHist = New-Object System.Collections.Generic.List[double]
$script:dimBrush = New-Object System.Drawing.SolidBrush($dim)
$monGraph.Add_Paint({ param($s, $e)
    $g = $e.Graphics; $g.SmoothingMode = 'AntiAlias'
    $w = [double]$s.ClientSize.Width; $h = [double]$s.ClientSize.Height
    if ($w -lt 20 -or $h -lt 20) { return }
    $vals = @($script:fpsHist | Where-Object { -not [double]::IsNaN($_) })
    $top = 70.0; if ($vals.Count) { $top = [math]::Max(70.0, (($vals | Measure-Object -Maximum).Maximum) * 1.15) }
    $dash = New-Object System.Drawing.Pen((C 90 96 112), 1); $dash.DashStyle = 'Dash'
    foreach ($lv in 30, 60) {
        $y = [float]($h - 6 - ($h - 12) * $lv / $top)
        $g.DrawLine($dash, [float]0, $y, [float]$w, $y)
        $g.DrawString("$lv", $fSmall, $script:dimBrush, [float]4, [float]($y - 16))
    }
    $dash.Dispose()
    $n = $script:fpsHist.Count
    if ($n -lt 2) {
        $g.DrawString('Waiting for the game...', $fBody, $script:dimBrush, [float]12, [float]($h / 2 - 10)); return
    }
    $pen = New-Object System.Drawing.Pen($pink, 2.5)
    $step = $w / 119.0; $prev = $null
    for ($i = 0; $i -lt $n; $i++) {
        $v = $script:fpsHist[$i]
        $x = [float]($w - ($n - 1 - $i) * $step)
        if ([double]::IsNaN($v)) { $prev = $null; continue }
        $pt = New-Object System.Drawing.PointF($x, [float]($h - 6 - ($h - 12) * [math]::Min($v, $top) / $top))
        if ($null -ne $prev) { $g.DrawLine($pen, $prev, $pt) }
        $prev = $pt
    }
    $pen.Dispose()
})

# ---- runtime + session cards
$lower = New-Object System.Windows.Forms.TableLayoutPanel
$lower.Dock = 'Top'; $lower.AutoSize = $true; $lower.ColumnCount = 2; $lower.BackColor = [System.Drawing.Color]::Transparent
[void]$lower.ColumnStyles.Add((New-Object System.Windows.Forms.ColumnStyle('Percent', 50)))
[void]$lower.ColumnStyles.Add((New-Object System.Windows.Forms.ColumnStyle('Percent', 50)))
$kvRt = New-KVTable
$hRt = New-Label 'RUNTIME' $fg $fHead; $hRt.Margin = Pad 4 0 4 8
$kvRt.Controls.Add($hRt, 0, 0); $kvRt.SetColumnSpan($hRt, 2); $kvRt.RowCount = 1
$vStatus  = Add-KV $kvRt 'Status'
$vBuild   = Add-KV $kvRt 'Build'
$vPreset  = Add-KV $kvRt 'Preset'
$vGfx     = Add-KV $kvRt 'Console / DLSS'
$vRt      = Add-KV $kvRt 'Ray tracing'
$vUp      = Add-KV $kvRt 'Running for'
$vCache   = Add-KV $kvRt 'Shader cache'
$vCpu     = Add-KV $kvRt 'Game CPU use'
$vGpu     = Add-KV $kvRt 'GPU'
$vSys     = Add-KV $kvRt 'System RAM'
$vSrc     = Add-KV $kvRt 'FPS source'
$cardRt = New-Card; $cardRt.Dock = 'Fill'; $cardRt.AutoSize = $true; $cardRt.AutoSizeMode = 'GrowAndShrink'; $cardRt.Margin = Pad 0 0 12 0
$cardRt.Controls.Add($kvRt)

$kvSe = New-KVTable
$hSe = New-Label 'THIS SESSION' $fg $fHead; $hSe.Margin = Pad 4 0 4 8
$kvSe.Controls.Add($hSe, 0, 0); $kvSe.SetColumnSpan($hSe, 2); $kvSe.RowCount = 1
$vAvg   = Add-KV $kvSe 'Average FPS'
$vMinMax = Add-KV $kvSe 'Lowest / highest'
$v30    = Add-KV $kvSe 'Time at 30+ FPS'
$v60    = Add-KV $kvSe 'Time at 60+ FPS'
$vPkRam = Add-KV $kvSe 'Peak game RAM'
$vPkVr  = Add-KV $kvSe 'Peak VRAM'
$vLast  = Add-KV $kvSe 'Last session'
$seBar = New-Flow
$btnHist = New-Button 'Session history'; $btnSeReset = New-Button 'Reset session stats'
$seBar.Controls.AddRange(@($btnHist, $btnSeReset))
$kvSe.Controls.Add($seBar, 0, $kvSe.RowCount); $kvSe.SetColumnSpan($seBar, 2); $kvSe.RowCount = $kvSe.RowCount + 1
$cardSe = New-Card; $cardSe.Dock = 'Fill'; $cardSe.AutoSize = $true; $cardSe.AutoSizeMode = 'GrowAndShrink'
$cardSe.Controls.Add($kvSe)
$lower.Controls.Add($cardRt, 0, 0); $lower.Controls.Add($cardSe, 1, 0)

$monNote = New-Label 'Live numbers from Windows and the runtime, once a second. FPS comes from the runtime itself (its window title or its log); everything is measured on this PC only and kept in logs\sessions.csv.' $dim $fSmall 900
$monNote.Dock = 'Top'; $monNote.Margin = Pad 4 8 4 0
# Dock=Top: the last one added sits on top
$pMon.Controls.Add($monNote); $pMon.Controls.Add((Gap 12)); $pMon.Controls.Add($lower); $pMon.Controls.Add((Gap 16))
$pMon.Controls.Add($graphCard); $pMon.Controls.Add((Gap 16)); $pMon.Controls.Add($tiles)

# ---- the sampler: its own thread, so the window never waits on Windows' counters or nvidia-smi
$MonSampler = {
    param($sync)
    $ErrorActionPreference = 'SilentlyContinue'
    $inv = [System.Globalization.CultureInfo]::InvariantCulture
    $cores = [Environment]::ProcessorCount
    $ramTotal = 0.0
    try { $ramTotal = [double](Get-CimInstance Win32_ComputerSystem).TotalPhysicalMemory } catch { }
    $avail = $null
    try { $avail = New-Object System.Diagnostics.PerformanceCounter('Memory', 'Available MBytes') } catch { }
    $gpuCat = $null
    try { if ([System.Diagnostics.PerformanceCounterCategory]::Exists('GPU Process Memory')) { $gpuCat = New-Object System.Diagnostics.PerformanceCounterCategory('GPU Process Memory') } } catch { }
    $smi = $null
    foreach ($c in @((Join-Path $env:WINDIR 'System32\nvidia-smi.exe'), (Join-Path $env:ProgramFiles 'NVIDIA Corporation\NVSMI\nvidia-smi.exe'))) {
        if (-not $smi -and (Test-Path -LiteralPath $c)) { $smi = $c }
    }
    $lastPid = 0; $lastCpu = 0.0; $lastT = [datetime]::MinValue
    $smiData = $null; $smiAt = [datetime]::MinValue
    $num = '([0-9]+(?:\.[0-9]+)?)'
    while (-not $sync.Stop) {
        $d = @{ Time = [datetime]::Now; Pid = 0; Fps = $null; FgFps = $null; Ms = $null; FpsSource = 'not available'
                RamWS = $null; RamPriv = $null; Cpu = $null; Vram = $null; SysUsed = $null; SysTotal = $ramTotal
                GpuUsed = $null; GpuTotal = $null; GpuUtil = $null; GpuTemp = $null; Error = '' }
        try {
            if ($avail -and $ramTotal -gt 0) { $d.SysUsed = $ramTotal - ([double]$avail.NextValue() * 1MB) }
            # nvidia-smi every 3 s, with no console window
            if ($smi -and (([datetime]::Now - $smiAt).TotalSeconds -ge 3)) {
                $smiAt = [datetime]::Now
                $psi = New-Object System.Diagnostics.ProcessStartInfo
                $psi.FileName = $smi; $psi.Arguments = '--query-gpu=memory.used,memory.total,utilization.gpu,temperature.gpu --format=csv,noheader,nounits'
                $psi.UseShellExecute = $false; $psi.CreateNoWindow = $true; $psi.RedirectStandardOutput = $true
                $pp = [System.Diagnostics.Process]::Start($psi)
                $outText = $pp.StandardOutput.ReadToEnd(); [void]$pp.WaitForExit(3000)
                $first = ($outText -split "`r?`n")[0]
                $parts = "$first" -split ','
                if ($parts.Count -ge 4) {
                    $smiData = @([double]::Parse($parts[0].Trim(), $inv), [double]::Parse($parts[1].Trim(), $inv),
                                 [double]::Parse($parts[2].Trim(), $inv), [double]::Parse($parts[3].Trim(), $inv))
                }
            }
            if ($smiData) { $d.GpuUsed = $smiData[0] * 1MB; $d.GpuTotal = $smiData[1] * 1MB; $d.GpuUtil = $smiData[2]; $d.GpuTemp = $smiData[3] }

            $gpid = [int]$sync.Pid
            $p = $null
            if ($gpid -gt 0) { try { $p = [System.Diagnostics.Process]::GetProcessById($gpid) } catch { $p = $null } }
            if ($p) {
                $d.Pid = $gpid
                $d.RamWS = [double]$p.WorkingSet64; $d.RamPriv = [double]$p.PrivateMemorySize64
                $cpu = $p.TotalProcessorTime.TotalSeconds; $now = [datetime]::Now
                if ($lastPid -eq $gpid -and $lastT -ne [datetime]::MinValue) {
                    $el = ($now - $lastT).TotalSeconds
                    if ($el -gt 0) { $d.Cpu = [math]::Max(0, [math]::Min(100, 100 * ($cpu - $lastCpu) / ($el * $cores))) }
                }
                $lastPid = $gpid; $lastCpu = $cpu; $lastT = $now
                # 1) the runtime writes "... NN.N fps ... NN ms/frame" into its window title
                $title = "$($p.MainWindowTitle)"
                $m = [regex]::Match($title, "$num\s*fps", 'IgnoreCase')
                if ($m.Success) {
                    $d.Fps = [double]::Parse($m.Groups[1].Value, $inv); $d.FpsSource = 'runtime (window title)'
                    $m2 = [regex]::Match($title, "frame gen\s*$num\s*fps", 'IgnoreCase')
                    if ($m2.Success) { $d.FgFps = [double]::Parse($m2.Groups[1].Value, $inv) }
                    $m3 = [regex]::Match($title, "$num\s*ms/frame", 'IgnoreCase')
                    if ($m3.Success) { $d.Ms = [double]::Parse($m3.Groups[1].Value, $inv) }
                } elseif ($sync.LogPath -and (Test-Path -LiteralPath $sync.LogPath)) {
                    # 2) otherwise its newest "NN fps, NN ms/frame" report in its own log
                    $fi = Get-Item -LiteralPath $sync.LogPath
                    if (([datetime]::Now - $fi.LastWriteTime).TotalSeconds -lt 15) {
                        $txt = ''
                        $fs = [System.IO.File]::Open($sync.LogPath, 'Open', 'Read', 'ReadWrite')
                        try {
                            $len = $fs.Length; $take = [int][math]::Min($len, 65536)
                            [void]$fs.Seek($len - $take, 'Begin')
                            $buf = New-Object byte[] $take; [void]$fs.Read($buf, 0, $take)
                            $txt = [System.Text.Encoding]::UTF8.GetString($buf)
                        } finally { $fs.Close() }
                        $all = [regex]::Matches($txt, "$num fps, $num ms/frame")
                        if ($all.Count) {
                            $last = $all[$all.Count - 1]
                            $d.Fps = [double]::Parse($last.Groups[1].Value, $inv); $d.Ms = [double]::Parse($last.Groups[2].Value, $inv)
                            $d.FpsSource = 'runtime (log)'
                        }
                    }
                }
                if ($null -ne $d.Fps -and $null -eq $d.Ms -and $d.Fps -gt 0) { $d.Ms = 1000.0 / $d.Fps }
                # graphics memory used by the game (Windows' own GPU counters)
                if ($gpuCat) {
                    $sum = 0.0; $found = $false
                    foreach ($inst in $gpuCat.GetInstanceNames()) {
                        if ($inst -like "pid_$($gpid)_*") {
                            try {
                                $pc = New-Object System.Diagnostics.PerformanceCounter('GPU Process Memory', 'Dedicated Usage', $inst, $true)
                                $sum += [double]$pc.RawValue; $pc.Dispose(); $found = $true
                            } catch { }
                        }
                    }
                    if ($found) { $d.Vram = $sum }
                }
            } else { $lastPid = 0 }
        } catch { $d.Error = $_.Exception.Message }
        $sync.Data = $d
        Start-Sleep -Milliseconds 1000
    }
}
$script:monRs = $null; $script:monPs = $null
try {
    $script:monRs = [runspacefactory]::CreateRunspace(); $script:monRs.Open()
    $script:monPs = [powershell]::Create(); $script:monPs.Runspace = $script:monRs
    [void]$script:monPs.AddScript($MonSampler).AddArgument($mon)
    [void]$script:monPs.BeginInvoke()
} catch { Log-Hub "Monitor sampler failed to start: $($_.Exception.Message)" }

# ---- sessions
$script:monPid = 0; $script:monLast = [datetime]::MinValue; $script:session = $null; $script:lastSummary = ''
function Start-Session($g) {
    $L = Resolve-Profile ((Read-Settings).launcher)
    $script:session = @{ Start = Get-Date; Fps = (New-Object System.Collections.Generic.List[double]); PeakRam = 0.0; PeakVram = 0.0
                         Build = ($lblRuntime.Text -replace '^Runtime:\s*', ''); Preset = "$($L['Profile'])"
                         Console = $(if ($L['SeriesS'] -eq 'yes') { 'Series S' } else { 'Series X' }); DLSS = "$($L['DLSS'])"
                         RT = $(if ($L['RayTracing']) { "$($L['RayTracing'])" } else { 'off' }) }
    $mon.LogPath = ''
    try {
        $hit = [regex]::Match((Read-Shared $GameOut), 'Log:\s*(\S.*?\.log)')
        if ($hit.Success) { $mon.LogPath = $hit.Groups[1].Value.Trim() }
    } catch { }
}
function Get-SessionStats {
    $s = $script:session
    if (-not $s -or $s.Fps.Count -lt 1) { return $null }
    $a = $s.Fps.ToArray(); $n = $a.Count
    $m = $a | Measure-Object -Average -Minimum -Maximum
    $c30 = @($a | Where-Object { $_ -ge 29.5 }).Count; $c60 = @($a | Where-Object { $_ -ge 59.5 }).Count
    return @{ Avg = $m.Average; Min = $m.Minimum; Max = $m.Maximum; P30 = 100.0 * $c30 / $n; P60 = 100.0 * $c60 / $n; N = $n }
}
function Close-Session {
    $s = $script:session; $script:session = $null
    if (-not $s) { return }
    $st = $null
    if ($s.Fps.Count -ge 10) {
        $st = @{}
        $a = $s.Fps.ToArray(); $n = $a.Count
        $m = $a | Measure-Object -Average -Minimum -Maximum
        $st.Avg = $m.Average; $st.Min = $m.Minimum; $st.Max = $m.Maximum
        $st.P30 = 100.0 * @($a | Where-Object { $_ -ge 29.5 }).Count / $n
    }
    $mins = ((Get-Date) - $s.Start).TotalMinutes
    if ($mins -lt 1) { return }
    try {
        if (-not (Test-Path -LiteralPath $SessionsCsv)) {
            Set-Content -LiteralPath $SessionsCsv -Value 'Date,Minutes,Build,Preset,Console,DLSS,RayTracing,AvgFPS,MinFPS,MaxFPS,PctAt30,PeakRAMGB,PeakVRAMGB'
        }
        $cells = @((Get-Date $s.Start).ToString('yyyy-MM-dd HH:mm'), ([math]::Round($mins)).ToString($inv),
                   ('"' + ($s.Build -replace '"', '') + '"'), $s.Preset, $s.Console, $s.DLSS, $s.RT,
                   $(if ($st) { $st.Avg.ToString('0.0', $inv) } else { '' }), $(if ($st) { $st.Min.ToString('0.0', $inv) } else { '' }),
                   $(if ($st) { $st.Max.ToString('0.0', $inv) } else { '' }), $(if ($st) { $st.P30.ToString('0', $inv) } else { '' }),
                   ($s.PeakRam / 1GB).ToString('0.0', $inv), ($s.PeakVram / 1GB).ToString('0.0', $inv))
        Add-Content -LiteralPath $SessionsCsv -Value ($cells -join ',')
    } catch { Log-Hub "Saving the session failed: $($_.Exception.Message)" }
    if ($script:ScanOk -and $mon.LogPath) { try { Start-Scan $mon.LogPath } catch { } }    # texture scan of the session just ended
    $script:lastSummary = ('{0:N0} min' -f $mins) + $(if ($st) { ('  -  avg {0} FPS, {1}% at 30+' -f $st.Avg.ToString('0.0', $inv), $st.P30.ToString('0', $inv)) } else { '  -  no FPS readings' })
}
$btnHist.Add_Click({
    if (Test-Path -LiteralPath $SessionsCsv) { Start-Process notepad.exe $SessionsCsv }
    else { [void][System.Windows.Forms.MessageBox]::Show('No sessions saved yet. Each game session of a minute or more is added when the game closes.', 'EasyVI') }
})
$btnSeReset.Add_Click({ if ($script:session) { $script:session.Fps.Clear(); $script:session.PeakRam = 0.0; $script:session.PeakVram = 0.0 } })

function Update-Monitor($g) {
    $gpid = 0; if ($g -and @($g).Count) { $gpid = [int]@($g)[0].Id }
    if ($gpid -ne $script:monPid) {
        if ($script:session) { Close-Session }
        $script:monPid = $gpid; $mon.Pid = $gpid
        if ($gpid) { Start-Session $g; $script:fpsHist.Clear() }
    }
    if ($gpid -and -not $mon.LogPath -and ((Get-Date).Second % 5 -eq 0)) {     # the log line appears a few seconds in
        $hit = [regex]::Match((Read-Shared $GameOut), 'Log:\s*(\S.*?\.log)'); if ($hit.Success) { $mon.LogPath = $hit.Groups[1].Value.Trim() }
    }
    $d = $mon.Data
    $fresh = $d -and $d.Time -ne $script:monLast
    if ($fresh) {
        $script:monLast = $d.Time
        if ($gpid -and $d.Pid -eq $gpid) {
            $v = if ($null -ne $d.Fps) { [double]$d.Fps } else { [double]::NaN }
            $script:fpsHist.Add($v); while ($script:fpsHist.Count -gt 120) { $script:fpsHist.RemoveAt(0) }
            if ($script:session) {
                if ($null -ne $d.Fps) { $script:session.Fps.Add([double]$d.Fps) }
                if ($null -ne $d.RamWS -and $d.RamWS -gt $script:session.PeakRam) { $script:session.PeakRam = $d.RamWS }
                if ($null -ne $d.Vram -and $d.Vram -gt $script:session.PeakVram) { $script:session.PeakVram = $d.Vram }
            }
        }
    }
    if ($script:currentPage -ne 'MONITOR') { return }

    $running = [bool]$gpid
    $tFps.Value.Text = $(if ($running -and $d -and $null -ne $d.Fps) { Fmt-Num $d.Fps } else { '-' })
    $tFps.Value.ForeColor = $(if ($running -and $d -and $null -ne $d.Fps) { if ($d.Fps -ge 59.5) { $green } elseif ($d.Fps -ge 29.5) { $cyan } else { $amber } } else { $fg })
    $tFps.Sub.Text = $(if ($running -and $d -and $null -ne $d.FgFps) { "with frame generation: $(Fmt-Num $d.FgFps)" } elseif ($running) { 'goal: a steady 30, then 60' } else { 'game not running' })
    $tMs.Value.Text = $(if ($running -and $d -and $null -ne $d.Ms) { (Fmt-Num $d.Ms) + ' ms' } else { '-' })
    $tMs.Sub.Text = '33.3 ms = 30 FPS, 16.7 ms = 60 FPS'
    $tRam.Value.Text = $(if ($running -and $d) { Fmt-GB $d.RamWS } else { '-' })
    $tRam.Sub.Text = $(if ($running -and $d -and $null -ne $d.RamPriv) { "private: $(Fmt-GB $d.RamPriv)" } else { '' })
    $tVram.Value.Text = $(if ($running -and $d -and $null -ne $d.Vram) { Fmt-GB $d.Vram } elseif ($d -and $null -ne $d.GpuUsed) { Fmt-GB $d.GpuUsed } else { '-' })
    $tVram.Sub.Text = $(if ($d -and $null -ne $d.GpuTotal) { "card: $(Fmt-GB $d.GpuUsed) of $(Fmt-GB $d.GpuTotal) in use" } elseif ($running) { 'used by the game' } else { '' })

    $st = Read-Status
    $vStatus.Text = $(if ($running) { 'game running' } elseif ($st -and $st.detail) { "$($st.detail)" } else { 'idle' })
    $vStatus.ForeColor = $(if ($running) { $green } else { $fg })
    $L = Resolve-Profile ((Read-Settings).launcher)
    $vBuild.Text = ($lblRuntime.Text -replace '^Runtime:\s*', '')
    $vPreset.Text = "$($L['Profile'])"
    $vGfx.Text = "$(if ($L['SeriesS'] -eq 'yes') { 'Series S' } else { 'Series X' })  /  DLSS $($L['DLSS'])  /  $($L['Resolution'])"
    $vRt.Text = $(if ($L['RayTracing'] -and $L['RayTracing'] -ne 'off') { "$($L['RayTracing']) (experimental)" } else { 'off' })
    $vUp.Text = $(if ($running) { '{0:hh\:mm\:ss}' -f ((Get-Date) - @($g)[0].StartTime) } else { '-' })
    if (-not $script:cacheAt -or ((Get-Date) - $script:cacheAt).TotalSeconds -gt 30) {
        $script:cacheAt = Get-Date
        $cf = if ($L['CacheFolder']) { $L['CacheFolder'] } else { 'cache' }
        $mb = (Get-ChildItem -LiteralPath (Join-Path $Root $cf) -Recurse -File -ErrorAction SilentlyContinue | Measure-Object Length -Sum).Sum
        $script:cacheText = "$cf  -  " + $(if ($mb) { '{0:N0} MB' -f ($mb / 1MB) } else { 'empty' })
    }
    $vCache.Text = $script:cacheText
    $vCpu.Text = $(if ($running -and $d -and $null -ne $d.Cpu) { (Fmt-Num $d.Cpu '0') + ' %' } else { '-' })
    $vGpu.Text = $(if ($d -and $null -ne $d.GpuUtil) { "$(Fmt-Num $d.GpuUtil '0') % busy,  $(Fmt-Num $d.GpuTemp '0') C" } else { 'needs an NVIDIA driver (nvidia-smi)' })
    $vSys.Text = $(if ($d -and $null -ne $d.SysUsed -and $d.SysTotal -gt 0) { "$(Fmt-GB $d.SysUsed) of $(Fmt-GB $d.SysTotal) in use" } else { '-' })
    $vSrc.Text = $(if ($running -and $d) { "$($d.FpsSource)" } else { '-' })

    $ss = Get-SessionStats
    $vAvg.Text = $(if ($ss) { Fmt-Num $ss.Avg } else { '-' })
    $vMinMax.Text = $(if ($ss) { "$(Fmt-Num $ss.Min)  /  $(Fmt-Num $ss.Max)" } else { '-' })
    $v30.Text = $(if ($ss) { (Fmt-Num $ss.P30 '0') + ' %' } else { '-' })
    $v60.Text = $(if ($ss) { (Fmt-Num $ss.P60 '0') + ' %' } else { '-' })
    $vPkRam.Text = $(if ($script:session -and $script:session.PeakRam -gt 0) { Fmt-GB $script:session.PeakRam } else { '-' })
    $vPkVr.Text = $(if ($script:session -and $script:session.PeakVram -gt 0) { Fmt-GB $script:session.PeakVram } else { '-' })
    $vLast.Text = $(if ($script:lastSummary) { $script:lastSummary } else { '-' })
    $monGraph.Invalidate()
}

# ============================================================ WATCH (port watch)
$pWatch = $pages['WATCH']
$wGrid = New-DarkGrid
$cR = Add-GridColumn $wGrid 'Repo' 'REPOSITORY' 230; $cR.DefaultCellStyle.Font = $fBold
[void](Add-GridColumn $wGrid 'Release' 'LATEST RELEASE' 190)
[void](Add-GridColumn $wGrid 'Commit' 'LATEST COMMIT' 0 $true)
[void](Add-GridColumn $wGrid 'Prs' 'OPEN PULL REQUESTS' 220)
$cS = Add-GridColumn $wGrid 'State' 'STATUS' 150; $cS.DefaultCellStyle.Font = $fNav; $cS.DefaultCellStyle.Padding = Pad 6 8 24 8
if ($script:Fancy) { $wScroll = New-Object EasyVI.UI.FloatScroll($wGrid) }
$wBar = New-Flow; $wBar.Dock = 'Bottom'; $wBar.Padding = Pad 0 12 0 0
$btnWCheck = New-Button 'Check now' $true
$btnWSeen  = New-Button 'Mark all as seen'
$btnWOpen  = New-Button 'Open on GitHub'
$btnWAdd   = New-Button 'Add repository...'
$btnWDel   = New-Button 'Remove'
$chkWAuto  = New-Check 'Check by itself every 6 hours'
$chkWAuto.Margin = Pad 8 10 4 4
$wBar.Controls.AddRange(@($btnWCheck, $btnWSeen, $btnWOpen, $btnWAdd, $btnWDel, $chkWAuto))
$wHelp = New-Object System.Windows.Forms.Label
$wHelp.Text = 'Port watch keeps an eye on runtime builds on GitHub: new releases, new commits and new pull requests show as NEW until you mark them seen. It only reads public pages from api.github.com - nothing is downloaded or installed, and nothing about you is sent beyond a normal web request. Add a new build yourself on the RUNTIMES page once you have checked it.'
$wHelp.AutoSize = $false; $wHelp.Dock = 'Top'; $wHelp.Height = 62; $wHelp.Font = $fSmall; $wHelp.ForeColor = $dim
$wHelp.BackColor = [System.Drawing.Color]::Transparent
$pWatch.Controls.Add((In-Card $wGrid)); $pWatch.Controls.Add($wBar); $pWatch.Controls.Add($wHelp)

$watchSync = [hashtable]::Synchronized(@{ Busy = $false; Done = $false; Result = $null })
$script:watchResult = @{}; $script:watchLast = [datetime]::MinValue; $script:watchNew = 0

function Get-WatchRepos {
    $S = Read-Settings
    return @($S.watch.Keys | Where-Object { "$_" -match '^[A-Za-z0-9_.-]+/[A-Za-z0-9_.-]+$' })
}
function Read-Seen {
    $h = @{}
    if (Test-Path -LiteralPath $WatchSeenFile) {
        foreach ($l in Get-Content -LiteralPath $WatchSeenFile) { $i = $l.IndexOf('='); if ($i -gt 0) { $h[$l.Substring(0, $i)] = $l.Substring($i + 1) } }
    }
    return $h
}
function Write-Seen($h) { Set-Content -LiteralPath $WatchSeenFile -Value @($h.Keys | Sort-Object | ForEach-Object { "$_=$($h[$_])" }) }
function Fmt-Date($v) { if (-not $v) { return '' }; try { return ([datetime]$v).ToString('yyyy-MM-dd') } catch { return "$v" } }

$WatchFetcher = {
    param($repos, $sync)
    $ErrorActionPreference = 'Stop'
    try { [Net.ServicePointManager]::SecurityProtocol = [Net.SecurityProtocolType]::Tls12 } catch { }
    $h = @{ 'User-Agent' = 'EasyVI-PortWatch'; 'Accept' = 'application/vnd.github+json' }
    # Windows PowerShell 5.1 hands back a JSON list as ONE object; foreach unpacks it into separate items
    function Get-List($uri) { $items = New-Object System.Collections.Generic.List[object]; foreach ($i in (Invoke-RestMethod -Uri $uri -Headers $h -TimeoutSec 20 -UseBasicParsing)) { if ($null -ne $i) { $items.Add($i) } }; return ,$items }
    $out = @{}
    foreach ($r in $repos) {
        $o = @{ Repo = $r; Error = ''; Release = ''; ReleaseDate = ''; ReleaseUrl = ''; Commit = ''; CommitMsg = ''; CommitDate = ''
                Prs = 0; PrTop = ''; PrTopNum = 0; PrUrl = ''; Url = "https://github.com/$r" }
        try {
            $info = Invoke-RestMethod -Uri "https://api.github.com/repos/$r" -Headers $h -TimeoutSec 20 -UseBasicParsing
            $branch = "$($info.default_branch)"
            try {
                $rel = Get-List "https://api.github.com/repos/$r/releases?per_page=1"
                if ($rel.Count -and $rel[0]) { $o.Release = "$($rel[0].tag_name)"; $o.ReleaseDate = "$($rel[0].published_at)"; $o.ReleaseUrl = "$($rel[0].html_url)" }
            } catch { }
            $c = Get-List "https://api.github.com/repos/$r/commits?per_page=1&sha=$branch"
            if ($c.Count -and $c[0]) {
                $o.Commit = "$($c[0].sha)"; if ($o.Commit.Length -gt 7) { $o.Commit = $o.Commit.Substring(0, 7) }
                $o.CommitMsg = (("$($c[0].commit.message)" -split "`n")[0]).Trim()
                $o.CommitDate = "$($c[0].commit.committer.date)"
            }
            $prAll = Get-List "https://api.github.com/repos/$r/pulls?state=open&per_page=50&sort=created&direction=desc"
            $pr = @($prAll | Where-Object { $_.number })                                             # a variable unrolls item by item
            $o.Prs = $pr.Count
            if ($pr.Count) {
                $top = $pr | Sort-Object { [int]$_.number } -Descending | Select-Object -First 1      # newest = highest number
                $o.PrTop = "#$($top.number) $($top.title)"; $o.PrTopNum = [int]$top.number; $o.PrUrl = "$($top.html_url)"
            }
        } catch { $o.Error = $_.Exception.Message }
        $out[$r] = $o
    }
    $sync.Result = $out; $sync.Busy = $false; $sync.Done = $true
}
function Start-WatchCheck {
    if ($watchSync.Busy) { return }
    $repos = Get-WatchRepos
    if (-not $repos.Count) { Fill-WatchGrid; return }
    $watchSync.Busy = $true; $watchSync.Done = $false
    try {
        $rs = [runspacefactory]::CreateRunspace(); $rs.Open()
        $ps = [powershell]::Create(); $ps.Runspace = $rs
        [void]$ps.AddScript($WatchFetcher).AddArgument([string[]]$repos).AddArgument($watchSync)
        $script:watchJob = @{ Ps = $ps; Rs = $rs; Handle = $ps.BeginInvoke() }
    } catch { $watchSync.Busy = $false; Log-Hub "Port watch failed to start: $($_.Exception.Message)" }
    Fill-WatchGrid
}
function Get-WatchNews($o, $seen) {
    $news = @()
    if (-not $o -or $o.Error) { return $news }
    $r = $o.Repo
    if ($o.Release -and $seen.ContainsKey("$r|release") -and $seen["$r|release"] -ne $o.Release) { $news += "release $($o.Release)" }
    if ($o.Commit -and $seen.ContainsKey("$r|commit") -and $seen["$r|commit"] -ne $o.Commit) { $news += 'commits' }
    if ($o.PrTopNum -and $seen.ContainsKey("$r|pr")) { $sp = 0; [void][int]::TryParse($seen["$r|pr"], [ref]$sp); if ($o.PrTopNum -gt $sp) { $news += "PR #$($o.PrTopNum)" } }
    return $news
}
function Finish-WatchCheck {
    $watchSync.Done = $false
    $res = $watchSync.Result; if (-not $res) { return }
    $script:watchResult = $res; $script:watchLast = Get-Date
    Set-Setting 'WatchLastCheck' ((Get-Date).ToString('s'))
    $seen = Read-Seen; $changed = $false
    foreach ($r in $res.Keys) {                                   # first look at a repo: nothing counts as NEW
        $o = $res[$r]; if ($o.Error) { continue }
        if (-not $seen.ContainsKey("$r|release")) { $seen["$r|release"] = $o.Release; $changed = $true }
        if (-not $seen.ContainsKey("$r|commit"))  { $seen["$r|commit"] = $o.Commit; $changed = $true }
        if (-not $seen.ContainsKey("$r|pr"))      { $seen["$r|pr"] = "$($o.PrTopNum)"; $changed = $true }
    }
    if ($changed) { Write-Seen $seen }
    try { if ($script:watchJob) { $script:watchJob.Ps.Dispose(); $script:watchJob.Rs.Close(); $script:watchJob = $null } } catch { }
    Fill-WatchGrid
}
function Fill-WatchGrid {
    try {
        $seen = Read-Seen; $repos = Get-WatchRepos; $newCount = 0
        $wGrid.Rows.Clear()
        foreach ($r in $repos) {
            $o = $script:watchResult[$r]
            $row = New-Object System.Windows.Forms.DataGridViewRow; $row.CreateCells($wGrid)
            $row.Cells[0].Value = $r
            if ($watchSync.Busy -and -not $o) { $row.Cells[4].Value = 'checking...'; $row.Cells[4].Style.ForeColor = $amber }
            elseif (-not $o) { $row.Cells[4].Value = 'not checked'; $row.Cells[4].Style.ForeColor = $dim }
            elseif ($o.Error) { $row.Cells[4].Value = 'error'; $row.Cells[4].Style.ForeColor = $red; $row.Cells[2].Value = $o.Error }
            else {
                $row.Cells[1].Value = $(if ($o.Release) { "$($o.Release)`r`n$(Fmt-Date $o.ReleaseDate)" } else { 'none yet' })
                $row.Cells[2].Value = "$($o.Commit)  $(Fmt-Date $o.CommitDate)`r`n$($o.CommitMsg)"
                $row.Cells[3].Value = $(if ($o.Prs) { "$($o.Prs) open`r`nnewest: $($o.PrTop)" } else { 'none' })
                $news = @(Get-WatchNews $o $seen)
                if ($news.Count) { $newCount++; $row.Cells[4].Value = "NEW`r`n" + ($news -join ', '); $row.Cells[4].Style.ForeColor = $pink }
                else { $row.Cells[4].Value = 'up to date'; $row.Cells[4].Style.ForeColor = $green }
            }
            $row.Tag = $r; [void]$wGrid.Rows.Add($row)
        }
        $wGrid.ClearSelection()
        $script:watchNew = $newCount
    } catch { Log-Hub "Fill-WatchGrid: $($_.Exception.Message)" }
}
$btnWCheck.Add_Click({ Start-WatchCheck })
$btnWSeen.Add_Click({
    $seen = Read-Seen
    foreach ($r in $script:watchResult.Keys) {
        $o = $script:watchResult[$r]; if ($o.Error) { continue }
        $seen["$r|release"] = $o.Release; $seen["$r|commit"] = $o.Commit; $seen["$r|pr"] = "$($o.PrTopNum)"
    }
    Write-Seen $seen; Fill-WatchGrid
})
$btnWOpen.Add_Click({
    if ($wGrid.SelectedRows.Count -eq 0) { [void][System.Windows.Forms.MessageBox]::Show('Select a repository in the list first.', 'EasyVI'); return }
    $r = "$($wGrid.SelectedRows[0].Tag)"; $o = $script:watchResult[$r]
    $url = "https://github.com/$r"
    if ($o -and -not $o.Error) {
        $news = @(Get-WatchNews $o (Read-Seen))
        if (($news -match '^release').Count -and $o.ReleaseUrl) { $url = $o.ReleaseUrl }
        elseif (($news -match '^PR').Count -and $o.PrUrl) { $url = $o.PrUrl }
        elseif (($news -match '^commits').Count) { $url = "https://github.com/$r/commits" }
    }
    Start-Process $url
})
$btnWAdd.Add_Click({
    $t = (Ask-Text 'GitHub repository to watch, as owner/name (or paste its github.com link):' '').Trim()
    if (-not $t) { return }
    $t = ($t -replace '^https?://(www\.)?github\.com/', '') -replace '\.git$', ''
    $t = ($t -split '[/?#]')[0..1] -join '/'
    if ($t -notmatch '^[A-Za-z0-9_.-]+/[A-Za-z0-9_.-]+$') { [void][System.Windows.Forms.MessageBox]::Show('That does not look like owner/name.', 'EasyVI'); return }
    $S = Read-Settings; $map = [ordered]@{}; foreach ($k in $S.watch.Keys) { $map[$k] = $S.watch[$k] }
    $map[$t] = 'on'
    Save-Section 'watch' $map 'Port watch: GitHub repositories (owner/name=on) checked for new releases, commits and pull requests'
    Start-WatchCheck
})
$btnWDel.Add_Click({
    if ($wGrid.SelectedRows.Count -eq 0) { [void][System.Windows.Forms.MessageBox]::Show('Select a repository in the list first.', 'EasyVI'); return }
    $r = "$($wGrid.SelectedRows[0].Tag)"
    if ([System.Windows.Forms.MessageBox]::Show("Stop watching $r ?", 'EasyVI', 'YesNo') -ne 'Yes') { return }
    $S = Read-Settings; $map = [ordered]@{}; foreach ($k in $S.watch.Keys) { if ($k -ne $r) { $map[$k] = $S.watch[$k] } }
    Save-Section 'watch' $map 'Port watch: GitHub repositories (owner/name=on) checked for new releases, commits and pull requests'
    [void]$script:watchResult.Remove($r); Fill-WatchGrid
})
$chkWAuto.Checked = ((Read-Settings).launcher['WatchAuto'] -eq 'yes')
$chkWAuto.Add_CheckedChanged({ Set-Setting 'WatchAuto' $(if ($chkWAuto.Checked) { 'yes' } else { 'no' }) })


# ============================================================ PLAY page: the MONITOR basics
$playLive = New-Object System.Windows.Forms.TableLayoutPanel
$playLive.AutoSize = $true; $playLive.ColumnCount = 4; $playLive.Dock = 'Top'; $playLive.BackColor = [System.Drawing.Color]::Transparent
for ($i = 0; $i -lt 4; $i++) { [void]$playLive.ColumnStyles.Add((New-Object System.Windows.Forms.ColumnStyle('Percent', 25))) }
$plHead = New-Label 'LIVE' $fg $fHead; $plHead.Margin = Pad 4 0 4 6
$playLive.Controls.Add($plHead, 0, 0); $playLive.SetColumnSpan($plHead, 4)
function New-MiniStat($title, $col) {
    $f = New-Object System.Windows.Forms.FlowLayoutPanel
    $f.FlowDirection = 'TopDown'; $f.AutoSize = $true; $f.WrapContents = $false; $f.BackColor = [System.Drawing.Color]::Transparent; $f.Margin = Pad 4 0 8 4
    $t = New-Label $title $dim $fSub; $t.Margin = Pad 0 0 0 0
    $v = New-Label '-' $fg $fHead; $v.Margin = Pad 0 2 0 0
    $f.Controls.AddRange(@($t, $v)); $playLive.Controls.Add($f, $col, 1)
    return $v
}
$plFps = New-MiniStat 'FPS' 0
$plMs  = New-MiniStat 'FRAME TIME' 1
$plRam = New-MiniStat 'GAME RAM' 2
$plVr  = New-MiniStat 'VRAM' 3
$plKv = New-KVTable; $plKv.Margin = Pad 0 4 0 0; $plKv.RowCount = 0
$plGpu  = Add-KV $plKv 'GPU'
$plSess = Add-KV $plKv 'This session'
$plLast = Add-KV $plKv 'Last session'
$plScan = Add-KV $plKv 'Last texture scan'
foreach ($v in $plGpu, $plSess, $plLast, $plScan) { $v.MaximumSize = New-Object System.Drawing.Size(560, 0) }    # one line each
$playLive.Controls.Add($plKv, 0, 2); $playLive.SetColumnSpan($plKv, 4)
$cardLive = New-Card; $cardLive.Dock = 'Fill'; $cardLive.AutoSize = $true; $cardLive.AutoSizeMode = 'GrowAndShrink'
$cardLive.Controls.Add($playLive)
$right.Controls.Add($cardLive, 0, 1)
$script:plScanAt = [datetime]::MinValue; $script:plScanText = '-'
function Update-PlayLive($g) {
    $running = [bool](@($g | Where-Object { $_ }).Count)    # @($null).Count is 1
    $d = $mon.Data
    $plFps.Text = $(if ($running -and $d -and $null -ne $d.Fps) { Fmt-Num $d.Fps } else { '-' })
    $plFps.ForeColor = $(if ($running -and $d -and $null -ne $d.Fps) { if ($d.Fps -ge 59.5) { $green } elseif ($d.Fps -ge 29.5) { $cyan } else { $amber } } else { $fg })
    $plMs.Text = $(if ($running -and $d -and $null -ne $d.Ms) { (Fmt-Num $d.Ms) + ' ms' } else { '-' })
    $plRam.Text = $(if ($running -and $d) { Fmt-GB $d.RamWS } else { '-' })
    $plVr.Text = $(if ($running -and $d -and $null -ne $d.Vram) { Fmt-GB $d.Vram } elseif ($d -and $null -ne $d.GpuUsed) { Fmt-GB $d.GpuUsed } else { '-' })
    $plGpu.Text = $(if ($d -and $null -ne $d.GpuUtil) { "$(Fmt-Num $d.GpuUtil '0') % busy, $(Fmt-Num $d.GpuTemp '0') C" + $(if ($null -ne $d.GpuTotal) { ",  card memory $(Fmt-GB $d.GpuUsed) of $(Fmt-GB $d.GpuTotal)" } else { '' }) } else { '-' })
    $ss = Get-SessionStats
    $plSess.Text = $(if ($running -and $ss) { "average $(Fmt-Num $ss.Avg) FPS, $(Fmt-Num $ss.P30 '0') % of the time at 30+" } elseif ($running) { 'starting...' } else { 'game not running' })
    $plLast.Text = $(if ($script:lastSummary) { $script:lastSummary } else {
        try { $rows = @(Import-Csv -LiteralPath $SessionsCsv); if ($rows.Count) { $x = $rows[$rows.Count - 1]; "$($x.Date)  -  $($x.Minutes) min, avg $($x.AvgFPS) FPS, $($x.PctAt30)% at 30+" } else { '-' } } catch { '-' } })
    if (((Get-Date) - $script:plScanAt).TotalSeconds -gt 20) {
        $script:plScanAt = Get-Date
        try {
            $csv = Join-Path $LogDir 'scans.csv'
            $rows = @(Import-Csv -LiteralPath $csv)
            if ($rows.Count) {
                $x = $rows[$rows.Count - 1]
                $script:plScanText = "$($x.Date)  -  " + $(if ($x.PSObject.Properties['DroppedPerFrame'] -and "$($x.DroppedPerFrame)" -ne '') { "$($x.DroppedPerFrame) draws dropped per frame, " } else { '' }) + "$($x.LiveShaders) shaders built during play"
            }
        } catch { }
    }
    $plScan.Text = $script:plScanText
}

# ============================================================ hooks called by Hub.ps1
function Update-Extras($g) {
    Update-Monitor $g
    if ($script:currentPage -eq 'PLAY') { try { Update-PlayLive $g } catch { } }
    if ($script:ScanOk) { Update-Scan }
    if ($watchSync.Done) { Finish-WatchCheck }
    # auto-check: at start, then every 6 hours (only while the game is not running)
    if ($chkWAuto.Checked -and -not $watchSync.Busy -and -not @($g).Count -and ($script:tick % 30 -eq 5)) {
        $last = [datetime]::MinValue
        try { $lc = (Read-Settings).launcher['WatchLastCheck']; if ($lc) { $last = [datetime]::Parse($lc, $inv) } } catch { }
        if (((Get-Date) - $last).TotalHours -ge 6) { Start-WatchCheck }
    }
    if ($script:watchNew -gt 0 -and -not @($g).Count -and $lblStatus.Text -like 'READY*') {
        $lblStatus.Text = $lblStatus.Text + "      |      PORT WATCH: $($script:watchNew) build update$(if ($script:watchNew -gt 1) { 's' })"
    }
    if ($script:BenchOk) { Update-Bench $g }
}
function Show-Extras($name) {
    if ($name -eq 'WATCH') { Fill-WatchGrid }
    if ($name -eq 'MONITOR') { Update-Monitor (Get-GameProcess) }
    if ($name -eq 'PLAY') { Update-PlayLive (Get-GameProcess) }
    if ($name -eq 'BENCHMARK' -and $script:BenchOk) { Set-BenchHelp; Fill-BenchGrid }
}
function Stop-Extras {
    $mon.Stop = $true
    try { if ($script:monPs) { $script:monPs.Stop(); $script:monPs.Dispose() } } catch { }
    try { if ($script:monRs) { $script:monRs.Close() } } catch { }
    try { if ($script:session) { Close-Session } } catch { }
}
Fill-WatchGrid
