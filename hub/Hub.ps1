# EasyVI Hub - the window. Start it with EasyVI.exe (it rebuilds itself from EasyVI.cs when that changes). ASCII only.
Add-Type -AssemblyName System.Windows.Forms
Add-Type -AssemblyName System.Drawing
if (-not ('EasyVI.Native' -as [type])) {
    Add-Type -TypeDefinition @'
using System;
using System.Runtime.InteropServices;
namespace EasyVI {
    public static class Native {
        [DllImport("user32.dll")] public static extern bool ReleaseCapture();
        [DllImport("user32.dll")] public static extern IntPtr SendMessage(IntPtr h, int msg, int w, int l);
        [DllImport("user32.dll")] public static extern bool SetProcessDPIAware();
        [DllImport("dwmapi.dll")] public static extern int DwmSetWindowAttribute(IntPtr h, int attr, ref int val, int size);
        [DllImport("shell32.dll", CharSet = CharSet.Unicode)] public static extern int SetCurrentProcessExplicitAppUserModelID(string id);
    }
}
'@
}
[void][EasyVI.Native]::SetProcessDPIAware()          # sharp text on high-DPI screens
$HostName = [System.Diagnostics.Process]::GetCurrentProcess().ProcessName
# Give the window its own taskbar identity, whichever way the hub was started.
# Windows keeps one saved taskbar icon per identity; a fresh identity makes it use the window's
# current icon. Change the name here if the taskbar ever sticks to an old icon again.
$AppId = 'EasyVI.Hub.Icon2'
[void][EasyVI.Native]::SetCurrentProcessExplicitAppUserModelID($AppId)
[System.Windows.Forms.Application]::EnableVisualStyles()
. (Join-Path $PSScriptRoot 'Common.ps1')
$HubLog = Join-Path $LogDir 'hub.log'
Set-Content -LiteralPath $HubLog -Value "EasyVI Hub started $(Get-Date)"
function Log-Hub($msg) { try { Add-Content -LiteralPath $HubLog -Value ("{0:HH:mm:ss}  {1}" -f (Get-Date), $msg) } catch { } }
trap { Log-Hub ("ERROR: " + $_.Exception.Message + " | " + ($_.InvocationInfo.PositionMessage -replace "`r?`n", ' ')); continue }

# Custom rounded/3D controls (hub\UI.cs), compiled once into hub\EasyVI.UI.dll. If that ever fails,
# the hub falls back to standard Windows controls and logs why.
$script:Fancy = $false
try {
    $uiCs = Join-Path $PSScriptRoot 'UI.cs'; $uiDll = Join-Path $PSScriptRoot 'EasyVI.UI.dll'
    if (-not ('EasyVI.UI.GlowButton' -as [type])) {
        if ((Test-Path -LiteralPath $uiCs) -and (-not (Test-Path -LiteralPath $uiDll) -or
            (Get-Item -LiteralPath $uiDll).LastWriteTime -lt (Get-Item -LiteralPath $uiCs).LastWriteTime)) {
            $atErr = $null
            Add-Type -Path $uiCs -ReferencedAssemblies System.Windows.Forms, System.Drawing -OutputAssembly $uiDll -OutputType Library -ErrorAction Stop -ErrorVariable atErr
        }
        if ((Test-Path -LiteralPath $uiDll) -and -not ('EasyVI.UI.GlowButton' -as [type])) { Add-Type -Path $uiDll -ErrorAction Stop }
    }
    $script:Fancy = [bool]('EasyVI.UI.GlowButton' -as [type])
    Log-Hub ("Custom controls: " + $(if ($script:Fancy) { 'on' } else { 'off (UI.cs missing)' }))
    if ($script:Fancy) { $fHead = [EasyVI.UI.Theme]::Display(11.5); $fPlay = [EasyVI.UI.Theme]::Display(19) }
} catch {
    Log-Hub ("Custom controls failed, using standard ones: " + $_.Exception.Message + " " + ($atErr | Out-String))
    $script:Fancy = $false
}

# ------------------------------------------------------------ look (dark palette; title bar keeps the EasyVI sunset)
function C($r, $g, $b) { [System.Drawing.Color]::FromArgb($r, $g, $b) }
$bg      = C 24 25 30        # --bg-canvas
$panel   = C 32 34 41        # --bg-sidebar
$panel2  = C 48 51 63        # --bg-elev
$line    = C 52 55 66        # --border-subtle on the cards
$fg      = C 242 245 250     # --text-main
$dim     = C 180 188 203     # --text-muted
$pink    = C 232 93 153      # accent 1
$cyan    = C 62 230 255
$orange  = C 255 158 61
$card    = C 38 40 49        # --bg-card (tables sit on this)
$green   = C 74 222 128
$red     = C 248 113 113
$amber   = C 251 191 36
$white   = [System.Drawing.Color]::White
$fBody   = New-Object System.Drawing.Font('Segoe UI', 10)
$fBold   = New-Object System.Drawing.Font('Segoe UI Semibold', 10)
$fSmall  = New-Object System.Drawing.Font('Segoe UI', 9)
$fNav    = New-Object System.Drawing.Font('Segoe UI Black', 10.5)
$fTitle  = New-Object System.Drawing.Font('Segoe UI Black', 20)
$fSub    = New-Object System.Drawing.Font('Segoe UI Semibold', 8.5)
$fPlay   = New-Object System.Drawing.Font('Segoe UI Black', 22)
$fMono   = New-Object System.Drawing.Font('Consolas', 9.5)
$fIcons  = New-Object System.Drawing.Font('Segoe MDL2 Assets', 9)
$fHead   = $fNav                                  # section headings; the display font once the controls load

function Pad($l, $t, $r, $b) { New-Object System.Windows.Forms.Padding($l, $t, $r, $b) }
function New-Label($text, $color = $fg, $font = $fBody, $wrapWidth = 0) {
    $l = New-Object System.Windows.Forms.Label
    $l.Text = $text; $l.ForeColor = $color; $l.Font = $font; $l.AutoSize = $true
    $l.BackColor = [System.Drawing.Color]::Transparent
    if ($wrapWidth -gt 0) { $l.MaximumSize = New-Object System.Drawing.Size($wrapWidth, 0) }
    $l.Anchor = 'Left'; $l.Margin = Pad 4 8 12 8
    return $l
}
function New-Button($text, $accent = $false) {
    if ($script:Fancy) {
        $g = New-Object EasyVI.UI.GlowButton
        $g.Text = $text; $g.Accent = [bool]$accent; $g.AutoSize = $true; $g.Margin = Pad 0 4 12 6
        return $g
    }
    $b = New-Object System.Windows.Forms.Button
    $b.Text = $text; $b.AutoSize = $true; $b.AutoSizeMode = 'GrowAndShrink'
    $b.Padding = Pad 14 6 14 6; $b.Margin = Pad 0 4 10 4
    $b.FlatStyle = 'Flat'; $b.Font = $fBold; $b.Cursor = 'Hand'
    if ($accent) { $b.BackColor = $pink; $b.ForeColor = $white; $b.FlatAppearance.BorderColor = $pink }
    else { $b.BackColor = $panel2; $b.ForeColor = $fg; $b.FlatAppearance.BorderColor = $line }
    $b.FlatAppearance.MouseOverBackColor = $(if ($accent) { C 255 99 184 } else { $line })
    return $b
}
function New-Combo($items, $width = 210) {
    if ($script:Fancy) {
        $p = New-Object EasyVI.UI.PillSelect
        $p.Width = $width + 30; $p.SetItems([object[]]$items); $p.Anchor = 'Left'; $p.Margin = Pad 4 4 14 4
        return $p
    }
    $c = New-Object System.Windows.Forms.ComboBox
    $c.DropDownStyle = 'DropDownList'; $c.FlatStyle = 'Flat'; $c.Width = $width
    $c.BackColor = $panel2; $c.ForeColor = $fg; $c.Font = $fBody; $c.Anchor = 'Left'; $c.Margin = Pad 4 6 12 6
    [void]$c.Items.AddRange([object[]]$items); return $c
}
function New-Num($min, $max, $decimals = 0, $step = 1) {
    if ($script:Fancy) {
        $st = New-Object EasyVI.UI.Stepper
        $st.Maximum = [decimal]$max; $st.Minimum = [decimal]$min; $st.DecimalPlaces = $decimals; $st.Increment = [decimal]$step
        $st.Anchor = 'Left'; $st.Margin = Pad 4 4 14 4
        return $st
    }
    $n = New-Object System.Windows.Forms.NumericUpDown
    $n.Minimum = [decimal]$min; $n.Maximum = [decimal]$max; $n.DecimalPlaces = $decimals; $n.Increment = [decimal]$step
    $n.Width = 90; $n.BackColor = $panel2; $n.ForeColor = $fg; $n.Font = $fBody; $n.BorderStyle = 'FixedSingle'
    $n.Anchor = 'Left'; $n.Margin = Pad 4 6 12 6; return $n
}
function New-Check($text) {
    if ($script:Fancy) {
        $t = New-Object EasyVI.UI.ToggleSwitch
        $t.Text = $text; $t.Margin = Pad 4 6 4 6
        return $t
    }
    $c = New-Object System.Windows.Forms.CheckBox
    $c.Text = $text; $c.AutoSize = $true; $c.ForeColor = $fg; $c.Font = $fBody; $c.Margin = Pad 4 6 4 6
    $c.FlatStyle = 'Flat'; $c.FlatAppearance.BorderColor = $pink; $c.FlatAppearance.CheckedBackColor = $pink
    return $c
}
function New-Card {
    if ($script:Fancy) { $c = New-Object EasyVI.UI.Card }
    else { $c = New-Object System.Windows.Forms.Panel; $c.BackColor = $panel; $c.Padding = Pad 18 14 18 16 }
    return $c
}
function New-Field {
    if ($script:Fancy) { $f = New-Object EasyVI.UI.RoundTextBox; $f.Font = $fBody }
    else { $f = New-Object System.Windows.Forms.TextBox; $f.Font = $fBody; $f.BackColor = $panel2; $f.ForeColor = $fg; $f.BorderStyle = 'FixedSingle' }
    $f.Dock = 'Fill'; $f.Margin = Pad 4 4 4 4
    return $f
}
# Put a docked control inside a card (used for the tables and the log)
function In-Card($control, $padding = 12) {
    $c = New-Card; $c.Dock = 'Fill'
    if ($script:Fancy) { $c.Padding = Pad $padding $padding $padding ($padding + 4) }
    $control.Dock = 'Fill'; $c.Controls.Add($control)
    return $c
}
function New-Flow {
    $f = New-Object System.Windows.Forms.FlowLayoutPanel
    $f.AutoSize = $true; $f.WrapContents = $true; $f.BackColor = [System.Drawing.Color]::Transparent
    return $f
}

# ------------------------------------------------------------ window
$form = New-Object System.Windows.Forms.Form
$form.AutoScaleDimensions = New-Object System.Drawing.SizeF(96, 96)
$form.AutoScaleMode = 'Dpi'
$form.Text = 'EasyVI Hub'; $form.FormBorderStyle = 'None'; $form.StartPosition = 'CenterScreen'
$form.Size = New-Object System.Drawing.Size(1160, 760); $form.MinimumSize = New-Object System.Drawing.Size(1040, 700)
$form.BackColor = $bg; $form.ForeColor = $fg; $form.Font = $fBody
$IconFile = Join-Path $PSScriptRoot 'EasyVI.ico'
if (Test-Path -LiteralPath $IconFile) { try { $form.Icon = New-Object System.Drawing.Icon($IconFile, 256, 256) } catch { Log-Hub "Icon failed: $($_.Exception.Message)" } }
$form.Padding = Pad 1 1 1 1                                    # thin border, painted below
$form.Add_Paint({ param($s, $e)
    $p = New-Object System.Drawing.Pen($line, 1)
    $e.Graphics.DrawRectangle($p, 0, 0, $form.ClientSize.Width - 1, $form.ClientSize.Height - 1); $p.Dispose() })
$script:sizing = $false
$form.Add_ResizeBegin({ $script:sizing = $true; $script:sizeAtStart = $form.Size })
$form.Add_Resize({
    $form.Invalidate()
    if ($script:sizing -and $form.Size -ne $script:sizeAtStart -and $script:currentPage -and $pages[$script:currentPage].Visible) {
        $pages[$script:currentPage].Visible = $false          # only the frame redraws while dragging
    }
})
$form.Add_ResizeEnd({
    $script:sizing = $false
    if ($script:currentPage -and -not $pages[$script:currentPage].Visible) { $pages[$script:currentPage].Visible = $true }
})

# ---- title bar: sunset gradient, drag to move, double-click to maximise
$header = New-Object System.Windows.Forms.Panel
$header.Dock = 'Top'; $header.Height = 72
$header.Add_Paint({ param($s, $e)
    $g = $e.Graphics; $g.SmoothingMode = 'AntiAlias'; $g.TextRenderingHint = 'ClearTypeGridFit'
    $r = $header.ClientRectangle
    if ($r.Width -lt 2) { return }
    $br = New-Object System.Drawing.Drawing2D.LinearGradientBrush($r, (C 42 15 61), (C 255 140 60), 0.0)
    $blend = New-Object System.Drawing.Drawing2D.ColorBlend(3)
    $blend.Colors = @((C 30 12 48), (C 196 30 130), (C 255 140 60)); $blend.Positions = @(0.0, 0.62, 1.0)
    $br.InterpolationColors = $blend
    $g.FillRectangle($br, $r); $br.Dispose()
    $k = $g.DpiX / 96.0                                   # scale drawing with the screen's DPI
    # retro sun stripes on the right
    $sx = $r.Width - 330 * $k
    for ($i = 0; $i -lt 6; $i++) {
        $y = (18 + $i * 9) * $k; $h = (3 + $i) * $k
        $sb = New-Object System.Drawing.SolidBrush([System.Drawing.Color]::FromArgb(40 + $i * 12, 255, 220, 120))
        $g.FillRectangle($sb, [float]$sx, [float]$y, [float](150 * $k), [float]$h); $sb.Dispose()
    }
    $cp = New-Object System.Drawing.Pen($cyan, [float](2 * $k)); $g.DrawLine($cp, 0, $r.Height - 1, $r.Width, $r.Height - 1); $cp.Dispose()
    $sh = New-Object System.Drawing.SolidBrush([System.Drawing.Color]::FromArgb(110, 0, 0, 0))
    $wb = New-Object System.Drawing.SolidBrush($white); $cb = New-Object System.Drawing.SolidBrush($cyan)
    $sub = New-Object System.Drawing.SolidBrush((C 255 214 236))
    $x0 = 20 * $k; $y0 = 6 * $k; $o = 2 * $k
    $sz = $g.MeasureString('EASY', $fTitle)
    $g.DrawString('EASY', $fTitle, $sh, [float]($x0 + $o), [float]($y0 + $o)); $g.DrawString('EASY', $fTitle, $wb, [float]$x0, [float]$y0)
    $x1 = $x0 + $sz.Width - 10 * $k
    $g.DrawString('VI', $fTitle, $sh, [float]($x1 + $o), [float]($y0 + $o)); $g.DrawString('VI', $fTitle, $cb, [float]$x1, [float]$y0)
    $g.DrawString('L A U N C H E R   H U B', $fSub, $sub, [float]($x0 + 4 * $k), [float]($y0 + $sz.Height - 8 * $k))
    $wb.Dispose(); $cb.Dispose(); $sub.Dispose()
    $sh.Dispose()
})
$header.Add_Resize({ $header.Invalidate() })
$dragHandler = {
    param($s, $e)
    if ($e.Button -ne 'Left') { return }
    if ($e.Clicks -eq 2) { Toggle-Max; return }
    if ($script:isMax -and $script:normalBounds) {
        # dragging a maximised window: back to its normal size, under the mouse, then move it
        $cur = [System.Windows.Forms.Cursor]::Position
        $w = $script:normalBounds.Width; $ratio = ($cur.X - $form.Left) / [double][math]::Max(1, $form.Width)
        $script:isMax = $false; Set-Glyph $btnMax 0xE922
        $form.Bounds = New-Object System.Drawing.Rectangle(([int]($cur.X - $w * $ratio)), ($cur.Y - 20), $w, $script:normalBounds.Height)
    }
    [void][EasyVI.Native]::ReleaseCapture()
    [void][EasyVI.Native]::SendMessage($form.Handle, 0xA1, 2, 0)      # move the window
}
$header.Add_MouseDown($dragHandler)

# ---- custom window buttons: round, drawn smooth over the gradient
$fIconSm = New-Object System.Drawing.Font('Segoe MDL2 Assets', 7.5)
function New-WinButton($glyph, $hover) {
    $b = New-Object System.Windows.Forms.Label
    $b.Size = New-Object System.Drawing.Size(30, 30); $b.Margin = Pad 5 0 5 0
    $b.BackColor = [System.Drawing.Color]::Transparent; $b.Cursor = 'Hand'
    $b.Tag = @{ Glyph = [string][char]$glyph; Hover = $hover; Over = $false; Down = $false }
    $b.Add_Paint({ param($s, $e)
        $t = $s.Tag; $g = $e.Graphics
        $g.SmoothingMode = 'AntiAlias'; $g.TextRenderingHint = 'AntiAliasGridFit'
        $rc = New-Object System.Drawing.RectangleF(1, 1, ($s.Width - 3), ($s.Height - 3))
        $fill = if ($t.Down) { [System.Drawing.Color]::FromArgb(255, $t.Hover) }
                elseif ($t.Over) { [System.Drawing.Color]::FromArgb(230, $t.Hover) }
                else { [System.Drawing.Color]::FromArgb(60, 255, 255, 255) }
        $fb = New-Object System.Drawing.SolidBrush($fill); $g.FillEllipse($fb, $rc); $fb.Dispose()
        $ring = New-Object System.Drawing.Pen([System.Drawing.Color]::FromArgb(140, 255, 255, 255), 1)
        $g.DrawEllipse($ring, $rc); $ring.Dispose()
        $sf = New-Object System.Drawing.StringFormat; $sf.Alignment = 'Center'; $sf.LineAlignment = 'Center'
        $tb = New-Object System.Drawing.SolidBrush([System.Drawing.Color]::White)
        $g.DrawString($t.Glyph, $fIconSm, $tb, $rc, $sf); $tb.Dispose(); $sf.Dispose()
    })
    $b.Add_MouseEnter({ param($s, $e) $s.Tag.Over = $true; $s.Invalidate() })
    $b.Add_MouseLeave({ param($s, $e) $s.Tag.Over = $false; $s.Tag.Down = $false; $s.Invalidate() })
    $b.Add_MouseDown({ param($s, $e) $s.Tag.Down = $true; $s.Invalidate() })
    $b.Add_MouseUp({ param($s, $e) $s.Tag.Down = $false; $s.Invalidate() })
    return $b
}
$btnMin   = New-WinButton 0xE921 $pink
$btnMax   = New-WinButton 0xE922 $cyan
$btnClose = New-WinButton 0xE8BB (C 232 17 35)
$winBar = New-Object System.Windows.Forms.FlowLayoutPanel
$winBar.FlowDirection = 'RightToLeft'; $winBar.AutoSize = $true; $winBar.WrapContents = $false
$winBar.BackColor = [System.Drawing.Color]::Transparent; $winBar.Margin = Pad 0 0 0 0; $winBar.Padding = Pad 0 12 12 0
$winBar.Controls.AddRange(@($btnClose, $btnMax, $btnMin))
$header.Controls.Add($winBar)
$header.Add_Layout({ $winBar.Location = New-Object System.Drawing.Point(($header.ClientSize.Width - $winBar.Width), 0) })
function Set-Glyph($btn, $glyph) { $btn.Tag.Glyph = [string][char]$glyph; $btn.Invalidate() }
# Maximise by hand: fill the screen's working area (so the taskbar stays visible) and remember the old size.
# (Form.MaximizedBounds can't be set from PowerShell, and a borderless window maximised by Windows covers the taskbar.)
$script:isMax = $false; $script:normalBounds = $null
function Toggle-Max {
    if ($script:isMax) {
        if ($script:normalBounds) { $form.Bounds = $script:normalBounds }
        $script:isMax = $false; Set-Glyph $btnMax 0xE922
    } else {
        $script:normalBounds = $form.Bounds
        $form.Bounds = [System.Windows.Forms.Screen]::FromHandle($form.Handle).WorkingArea
        $script:isMax = $true; Set-Glyph $btnMax 0xE923
    }
}
$btnMin.Add_Click({ $form.WindowState = 'Minimized' })
$btnMax.Add_Click({ Toggle-Max })
$btnClose.Add_Click({ $form.Close() })

# ---- navigation
$nav = New-Object System.Windows.Forms.FlowLayoutPanel
$nav.Dock = 'Top'; $nav.Height = 50; $nav.BackColor = $panel; $nav.Padding = Pad 14 8 0 0; $nav.WrapContents = $false
$pages = [ordered]@{}
$navButtons = @{}
$nav.Height = 58; $nav.Padding = Pad 14 9 0 0
foreach ($name in 'PLAY', 'MODS', 'RUNTIMES', 'MONITOR', 'WATCH', 'CONFIG', 'LOG', 'SETTINGS') {
  if ($script:Fancy) {
    $b = New-Object EasyVI.UI.TabPill
    $b.Text = $name; $b.AutoSize = $true; $b.Margin = Pad 0 0 8 0; $b.Tag = $name
  } else {
    $b = New-Object System.Windows.Forms.Button
    $b.Text = $name; $b.Font = $fNav; $b.AutoSize = $true; $b.AutoSizeMode = 'GrowAndShrink'
    $b.Padding = Pad 16 4 16 4; $b.Margin = Pad 0 0 6 0; $b.FlatStyle = 'Flat'; $b.FlatAppearance.BorderSize = 0
    $b.BackColor = $panel; $b.ForeColor = $dim; $b.Cursor = 'Hand'; $b.Tag = $name
    $b.FlatAppearance.MouseOverBackColor = $panel2
    $b.Add_Paint({ param($s, $e)
        if ($script:currentPage -eq $s.Tag) {
            $pb = New-Object System.Drawing.SolidBrush($pink)
            $e.Graphics.FillRectangle($pb, 10, $s.Height - 4, $s.Width - 20, 4); $pb.Dispose()
        } })
  }
    $nav.Controls.Add($b); $navButtons[$name] = $b
    $p = New-Object System.Windows.Forms.Panel
    $p.Dock = 'Fill'; $p.BackColor = $bg; $p.Padding = Pad 22 18 22 12; $p.Visible = $false; $p.AutoScroll = $true
    $pages[$name] = $p
}
$script:currentPage = ''
function Show-Page($name) {
    $script:currentPage = $name
    if ($name -eq 'MODS' -and (Get-Command Fill-Mods -ErrorAction SilentlyContinue)) { Fill-Mods; if (Get-GameProcess) { Check-Mods } }
    if ($name -eq 'RUNTIMES' -and (Get-Command Fill-Runtimes -ErrorAction SilentlyContinue)) { Fill-Runtimes }
    if ($script:ExtrasOk) { try { Show-Extras $name } catch { Log-Hub "Show-Extras: $($_.Exception.Message)" } }
    if ($name -eq 'CONFIG' -and $script:ConfigOk) { try { Show-Config } catch { Log-Hub "Show-Config: $($_.Exception.Message)" } }
    foreach ($k in $pages.Keys) { $pages[$k].Visible = ($k -eq $name) }
    foreach ($k in $navButtons.Keys) {
        if ($script:Fancy) { $navButtons[$k].Active = ($k -eq $name) }
        else { $navButtons[$k].ForeColor = $(if ($k -eq $name) { $white } else { $dim }); $navButtons[$k].Invalidate() }
    }
}
foreach ($k in $navButtons.Keys) { $navButtons[$k].Add_Click({ param($s, $e) Show-Page $s.Tag }) }

# ---- footer: status + progress + resize grip
$footer = New-Object System.Windows.Forms.Panel
$footer.Dock = 'Bottom'; $footer.Height = 38; $footer.BackColor = $panel
$footer.Add_Paint({ param($s, $e) $lp = New-Object System.Drawing.Pen($line); $e.Graphics.DrawLine($lp, 0, 0, $footer.Width, 0); $lp.Dispose() })
$lblStatus = New-Object System.Windows.Forms.Label
$lblStatus.AutoSize = $false; $lblStatus.AutoEllipsis = $true; $lblStatus.Font = $fBold; $lblStatus.ForeColor = $dim
$lblStatus.TextAlign = 'MiddleLeft'; $lblStatus.Location = New-Object System.Drawing.Point(18, 0)
$lblStatus.Anchor = 'Top,Bottom,Left,Right'
$bar = New-Object System.Windows.Forms.ProgressBar
$bar.Size = New-Object System.Drawing.Size(220, 12); $bar.Anchor = 'Right'; $bar.Visible = $false
$grip = New-Object System.Windows.Forms.Label
$grip.Size = New-Object System.Drawing.Size(18, 18); $grip.Anchor = 'Bottom,Right'; $grip.Cursor = 'SizeNWSE'
$grip.Text = [string][char]0xE7FD; $grip.Font = $fIcons; $grip.ForeColor = $dim
$grip.Add_MouseDown({ param($s, $e)
    if ($e.Button -ne 'Left' -or $script:isMax) { return }
    [void][EasyVI.Native]::ReleaseCapture(); [void][EasyVI.Native]::SendMessage($form.Handle, 0xA1, 17, 0) })  # resize
$footer.Controls.AddRange(@($lblStatus, $bar, $grip))
$footer.Add_Layout({
    $grip.Location = New-Object System.Drawing.Point(($footer.ClientSize.Width - 20), ($footer.ClientSize.Height - 20))
    $bar.Location = New-Object System.Drawing.Point(($footer.ClientSize.Width - 250), [int](($footer.ClientSize.Height - 12) / 2))
    $lblStatus.Size = New-Object System.Drawing.Size(($footer.ClientSize.Width - 290), $footer.ClientSize.Height)
})

# Fill first, then the docked edges (WinForms docks in reverse order of adding)
foreach ($k in $pages.Keys) { $form.Controls.Add($pages[$k]) }
$form.Controls.Add($footer); $form.Controls.Add($nav); $form.Controls.Add($header)

# ------------------------------------------------------------ PLAY page
$pPlay = $pages['PLAY']
$playGrid = New-Object System.Windows.Forms.TableLayoutPanel
$playGrid.Dock = 'Top'; $playGrid.AutoSize = $true; $playGrid.ColumnCount = 2; $playGrid.BackColor = [System.Drawing.Color]::Transparent
[void]$playGrid.ColumnStyles.Add((New-Object System.Windows.Forms.ColumnStyle('Absolute', 330)))
[void]$playGrid.ColumnStyles.Add((New-Object System.Windows.Forms.ColumnStyle('Percent', 100)))
$pPlay.Controls.Add($playGrid)

$left = New-Object System.Windows.Forms.FlowLayoutPanel
$left.FlowDirection = 'TopDown'; $left.AutoSize = $true; $left.WrapContents = $false; $left.Dock = 'Top'
$left.BackColor = [System.Drawing.Color]::Transparent
if ($script:Fancy) {
    $btnPlay = New-Object EasyVI.UI.GlowButton
    $btnPlay.Kind = 'Play'
} else {
    $btnPlay = New-Object System.Windows.Forms.Button
    $btnPlay.FlatStyle = 'Flat'; $btnPlay.FlatAppearance.BorderSize = 0; $btnPlay.BackColor = $pink; $btnPlay.ForeColor = $white
    $btnPlay.FlatAppearance.MouseOverBackColor = C 255 99 184; $btnPlay.Cursor = 'Hand'
}
$btnPlay.Text = 'PLAY'; $btnPlay.Font = $fPlay; $btnPlay.Size = New-Object System.Drawing.Size(266, 72); $btnPlay.Margin = Pad 0 0 0 10
$btnStop = New-Button 'Stop game'
if ($script:Fancy) { $btnStop.Kind = 'Stop' }
$btnStop.AutoSize = $false; $btnStop.Size = New-Object System.Drawing.Size(266, 48); $btnStop.Margin = Pad 0 0 0 4
$playHelp = New-Label ("PLAY builds your shaders, preloads the game files and starts the game with your mods. Progress shows at the bottom.`r`n`r`n" +
                       "In game: F3 shows FPS, F1 opens the runtime's menu.") $dim $fSmall 260
$playHelp.Margin = Pad 0 16 0 0
$lblRuntime = New-Label 'Runtime: ...' $cyan $fBold 260
$lblRuntime.Margin = Pad 0 14 0 0
$left.Controls.AddRange(@($btnPlay, $btnStop, $lblRuntime, $playHelp))
$cardLeft = New-Card; $cardLeft.Dock = 'Fill'; $cardLeft.AutoSize = $true; $cardLeft.AutoSizeMode = 'GrowAndShrink'
$cardLeft.Margin = Pad 0 0 18 0; $cardLeft.Controls.Add($left)
$playGrid.Controls.Add($cardLeft, 0, 0)

# Right side: quick start (build + current setup) and, from Extras.ps1, a live card with the MONITOR basics.
# Every setting itself lives on the CONFIG page - nothing here doubles it.
$right = New-Object System.Windows.Forms.TableLayoutPanel
$right.Dock = 'Fill'; $right.AutoSize = $true; $right.ColumnCount = 1; $right.BackColor = [System.Drawing.Color]::Transparent
[void]$right.ColumnStyles.Add((New-Object System.Windows.Forms.ColumnStyle('Percent', 100)))
$opts = New-Object System.Windows.Forms.TableLayoutPanel
$opts.AutoSize = $true; $opts.ColumnCount = 2; $opts.Dock = 'Top'; $opts.BackColor = [System.Drawing.Color]::Transparent
[void]$opts.ColumnStyles.Add((New-Object System.Windows.Forms.ColumnStyle('Percent', 100)))
[void]$opts.ColumnStyles.Add((New-Object System.Windows.Forms.ColumnStyle('AutoSize')))
$cardOpts = New-Card; $cardOpts.Dock = 'Fill'; $cardOpts.AutoSize = $true; $cardOpts.AutoSizeMode = 'GrowAndShrink'; $cardOpts.Margin = Pad 0 0 0 12
$cardOpts.Controls.Add($opts)
$right.Controls.Add($cardOpts, 0, 0)
$playGrid.Controls.Add($right, 1, 0)

$secHead = New-Label 'QUICK START' $fg $fHead; $secHead.Margin = Pad 4 0 4 6
$opts.Controls.Add($secHead, 0, 0); $opts.SetColumnSpan($secHead, 2)
$script:optRows = 1
function Add-Opt($text, $control, $hint) {
    $r = $script:optRows
    $stack = New-Object System.Windows.Forms.FlowLayoutPanel
    $stack.FlowDirection = 'TopDown'; $stack.AutoSize = $true; $stack.WrapContents = $false
    $stack.BackColor = [System.Drawing.Color]::Transparent; $stack.Margin = Pad 0 2 16 4; $stack.Anchor = 'Left'
    $l1 = New-Label $text $fg $fBold; $l1.Margin = Pad 4 0 4 2
    $l2 = New-Label $hint $dim $fSmall 440; $l2.Margin = Pad 4 0 4 0
    $stack.Controls.AddRange(@($l1, $l2))
    $opts.Controls.Add($stack, 0, $r)
    $control.Anchor = 'Right'
    $opts.Controls.Add($control, 1, $r)
    $script:optRows = $r + 1
    return $l2
}
# Replace a dropdown's items (works for the custom and the standard control)
function Set-ComboItems($c, $items) {
    if ($script:Fancy) { $c.SelectedIndex = -1; $c.SetItems([object[]]$items) }
    else { $c.Items.Clear(); [void]$c.Items.AddRange([object[]]$items) }
}
$cbBuild = New-Combo @('...') 240
[void](Add-Opt 'Runtime build' $cbBuild 'Add builds, or update one from its zip, on the RUNTIMES page.')
$btnGoCfg = New-Button 'Change settings'
$lblSetup = Add-Opt 'Current setup' $btnGoCfg '...'
$btnGoCfg.Add_Click({ Show-Page 'CONFIG' })

# ------------------------------------------------------------ MODS page
$pMods = $pages['MODS']
$grid = New-Object System.Windows.Forms.DataGridView
$grid.Dock = 'Fill'; $grid.BackgroundColor = $card; $grid.BorderStyle = 'None'; $grid.GridColor = $line
$grid.AllowUserToAddRows = $false; $grid.AllowUserToDeleteRows = $false; $grid.AllowUserToResizeRows = $false
$grid.RowHeadersVisible = $false; $grid.SelectionMode = 'FullRowSelect'; $grid.MultiSelect = $false
$grid.EnableHeadersVisualStyles = $false; $grid.ColumnHeadersBorderStyle = 'None'
$grid.ColumnHeadersHeightSizeMode = 'AutoSize'; $grid.AutoSizeRowsMode = 'AllCells'
$grid.CellBorderStyle = 'SingleHorizontal'
$grid.ColumnHeadersDefaultCellStyle.BackColor = $panel2; $grid.ColumnHeadersDefaultCellStyle.ForeColor = $dim
$grid.ColumnHeadersDefaultCellStyle.Font = $fHead; $grid.ColumnHeadersDefaultCellStyle.Padding = Pad 6 8 6 8
$grid.DefaultCellStyle.BackColor = $card; $grid.DefaultCellStyle.ForeColor = $fg; $grid.DefaultCellStyle.Font = $fBody
$grid.DefaultCellStyle.SelectionBackColor = $panel2; $grid.DefaultCellStyle.SelectionForeColor = $fg
$grid.DefaultCellStyle.WrapMode = 'True'; $grid.DefaultCellStyle.Padding = Pad 6 8 6 8
$colOn = New-Object System.Windows.Forms.DataGridViewCheckBoxColumn
$colOn.Name = 'On'; $colOn.HeaderText = 'ON'; $colOn.Width = 56; $colOn.AutoSizeMode = 'None'
$colName = New-Object System.Windows.Forms.DataGridViewTextBoxColumn
$colName.Name = 'ModName'; $colName.HeaderText = 'MOD'; $colName.ReadOnly = $true; $colName.Width = 250; $colName.AutoSizeMode = 'None'
$colName.DefaultCellStyle.Font = $fBold
$colStat = New-Object System.Windows.Forms.DataGridViewTextBoxColumn
$colStat.Name = 'Status'; $colStat.HeaderText = 'STATUS'; $colStat.ReadOnly = $true; $colStat.Width = 150; $colStat.AutoSizeMode = 'None'
$colStat.DefaultCellStyle.Font = $fBold
$colInfo = New-Object System.Windows.Forms.DataGridViewTextBoxColumn
$colInfo.Name = 'Info'; $colInfo.HeaderText = 'DETAILS'; $colInfo.ReadOnly = $true; $colInfo.AutoSizeMode = 'Fill'
$colInfo.DefaultCellStyle.ForeColor = $dim; $colInfo.DefaultCellStyle.Padding = Pad 6 8 24 8   # room for the floating scroll bar
foreach ($col in $colOn, $colName, $colStat, $colInfo) { [void]$grid.Columns.Add($col) }
$colOn.Width = 76
if ($script:Fancy) {
    [EasyVI.UI.GridLook]::ToggleColumn($grid, 0)             # ON column drawn as toggle switches
    $modScroll = New-Object EasyVI.UI.FloatScroll($grid)    # floating scroll bar
}

$modBar = New-Flow; $modBar.Dock = 'Bottom'; $modBar.Padding = Pad 0 12 0 0
$btnCheck  = New-Button 'Check mods now' $true
$btnReload = New-Button 'Reload list'
$btnModDir = New-Button 'Open mods folder'
$btnNewMod = New-Button 'New mod...'
$modBar.Controls.AddRange(@($btnCheck, $btnReload, $btnModDir, $btnNewMod))
$modHelp = New-Object System.Windows.Forms.Label
$modHelp.Text = 'Tick a mod to switch it on - it takes effect on the next PLAY. While the game runs, STATUS is checked every 10 seconds against what the game itself reports: ACTIVE = confirmed, SENT = not confirmed yet, NOT ACTIVE = something overrode it.'
$modHelp.AutoSize = $false; $modHelp.Dock = 'Top'; $modHelp.Height = 58; $modHelp.Font = $fSmall; $modHelp.ForeColor = $dim
$modHelp.BackColor = [System.Drawing.Color]::Transparent
$pMods.Controls.Add((In-Card $grid)); $pMods.Controls.Add($modBar); $pMods.Controls.Add($modHelp)

# ------------------------------------------------------------ RUNTIMES page
function New-DarkGrid {
    $g = New-Object System.Windows.Forms.DataGridView
    $g.Dock = 'Fill'; $g.BackgroundColor = $card; $g.BorderStyle = 'None'; $g.GridColor = $line
    $g.AllowUserToAddRows = $false; $g.AllowUserToDeleteRows = $false; $g.AllowUserToResizeRows = $false
    $g.RowHeadersVisible = $false; $g.SelectionMode = 'FullRowSelect'; $g.MultiSelect = $false; $g.ReadOnly = $true
    $g.EnableHeadersVisualStyles = $false; $g.ColumnHeadersBorderStyle = 'None'
    $g.ColumnHeadersHeightSizeMode = 'AutoSize'; $g.AutoSizeRowsMode = 'AllCells'; $g.CellBorderStyle = 'SingleHorizontal'
    $g.ColumnHeadersDefaultCellStyle.BackColor = $panel2; $g.ColumnHeadersDefaultCellStyle.ForeColor = $dim
    $g.ColumnHeadersDefaultCellStyle.Font = $fHead; $g.ColumnHeadersDefaultCellStyle.Padding = Pad 6 8 6 8
    $g.DefaultCellStyle.BackColor = $card; $g.DefaultCellStyle.ForeColor = $fg; $g.DefaultCellStyle.Font = $fBody
    $g.DefaultCellStyle.SelectionBackColor = $panel2; $g.DefaultCellStyle.SelectionForeColor = $fg
    $g.DefaultCellStyle.WrapMode = 'True'; $g.DefaultCellStyle.Padding = Pad 6 8 6 8
    return $g
}
function Add-GridColumn($g, $name, $header, $width, $fill = $false) {
    $c = New-Object System.Windows.Forms.DataGridViewTextBoxColumn
    $c.Name = $name; $c.HeaderText = $header
    if ($fill) { $c.AutoSizeMode = 'Fill' } else { $c.AutoSizeMode = 'None'; $c.Width = $width }
    [void]$g.Columns.Add($c); return $c
}
$pRt = $pages['RUNTIMES']
$rtGrid = New-DarkGrid
$cA = Add-GridColumn $rtGrid 'Active' 'ACTIVE' 90;   $cA.DefaultCellStyle.Font = $fNav; $cA.DefaultCellStyle.ForeColor = $green
$cN = Add-GridColumn $rtGrid 'RtName' 'RUNTIME' 260; $cN.DefaultCellStyle.Font = $fBold
[void](Add-GridColumn $rtGrid 'Built' 'BUILT' 150)
[void](Add-GridColumn $rtGrid 'Cache' 'SHADER CACHE' 160)
$cP = Add-GridColumn $rtGrid 'Path' 'LOCATION' 0 $true; $cP.DefaultCellStyle.ForeColor = $dim; $cP.DefaultCellStyle.Padding = Pad 6 8 24 8
if ($script:Fancy) { $rtScroll = New-Object EasyVI.UI.FloatScroll($rtGrid) }
$rtBar = New-Flow; $rtBar.Dock = 'Bottom'; $rtBar.Padding = Pad 0 12 0 0
$btnRtUse    = New-Button 'Use selected' $true
$btnRtAdd    = New-Button 'Add runtime...'
$btnRtRename = New-Button 'Rename...'
$btnRtRemove = New-Button 'Remove from list'
$btnRtOpen   = New-Button 'Open its folder'
$btnRtUpd    = New-Button 'Update from zip...'
$rtBar.Controls.AddRange(@($btnRtUse, $btnRtAdd, $btnRtUpd, $btnRtRename, $btnRtRemove, $btnRtOpen))
$rtHelp = New-Object System.Windows.Forms.Label
$rtHelp.Text = 'Update from zip: pick the zip a build''s makers publish and EasyVI updates the selected build (or the one in use) in place, keeping your settings, saves, cache and mods. Keep several runtime builds side by side and switch with one click. Each runtime has its own shader cache, so switching never wipes another one. After adding a new build, its first launch builds all shaders once (about 12 minutes). Keep each build''s program where it is once it has been used.'
$rtHelp.AutoSize = $false; $rtHelp.Dock = 'Top'; $rtHelp.Height = 78; $rtHelp.Font = $fSmall; $rtHelp.ForeColor = $dim
$rtHelp.BackColor = [System.Drawing.Color]::Transparent
$pRt.Controls.Add((In-Card $rtGrid)); $pRt.Controls.Add($rtBar); $pRt.Controls.Add($rtHelp)

# ------------------------------------------------------------ LOG page
$pLog = $pages['LOG']
$logBar = New-Flow; $logBar.Dock = 'Top'; $logBar.Padding = Pad 0 0 0 10
$cbLog = New-Combo @('Launcher', 'Game output', 'Game errors', 'Shader warm-up') 220
$btnLogDir = New-Button 'Open logs folder'
$logBar.Controls.AddRange(@($cbLog, $btnLogDir))
$txtLog = New-Object System.Windows.Forms.TextBox
$txtLog.Multiline = $true; $txtLog.ReadOnly = $true; $txtLog.ScrollBars = 'Both'; $txtLog.WordWrap = $false
$txtLog.Dock = 'Fill'; $txtLog.BackColor = C 10 6 16; $txtLog.ForeColor = $fg; $txtLog.Font = $fMono; $txtLog.BorderStyle = 'None'
$pLog.Controls.Add((In-Card $txtLog 14)); $pLog.Controls.Add($logBar)

# ------------------------------------------------------------ SETTINGS page
$pSet = $pages['SETTINGS']
$setGrid = New-Object System.Windows.Forms.TableLayoutPanel
$setGrid.Dock = 'Top'; $setGrid.AutoSize = $true; $setGrid.ColumnCount = 2; $setGrid.BackColor = [System.Drawing.Color]::Transparent
[void]$setGrid.ColumnStyles.Add((New-Object System.Windows.Forms.ColumnStyle('AutoSize')))
[void]$setGrid.ColumnStyles.Add((New-Object System.Windows.Forms.ColumnStyle('Percent', 100)))
$h1 = New-Label 'FILES' $fg $fHead; $h1.Margin = Pad 4 0 4 6
$setGrid.Controls.Add($h1, 0, 0); $setGrid.SetColumnSpan($h1, 2)
$pathBoxes = [ordered]@{}; $row = 1
$pathNames = [ordered]@{ RuntimeExe = 'Runtime (victory.exe)'; GameExe = 'Game program'; GameDir = 'Game folder'; CacheFolder = 'Shader cache folder' }
foreach ($key in $pathNames.Keys) {
    $setGrid.Controls.Add((New-Label $pathNames[$key] $fg $fBold), 0, $row)
    $t = New-Field
    $setGrid.Controls.Add($t, 1, $row); $pathBoxes[$key] = $t; $row++
}
$setBar1 = New-Flow; $btnSaveSet = New-Button 'Save paths' $true; $setBar1.Controls.Add($btnSaveSet)
$setGrid.Controls.Add($setBar1, 1, $row); $row++
$note = New-Label "Keep victory.exe where it is once shaders are built: the graphics driver stores them per program location, so moving it means one full rebuild (about 12 minutes)." $dim $fSmall 640
$setGrid.Controls.Add($note, 1, $row); $row++
$toolsBox = New-Object System.Windows.Forms.FlowLayoutPanel
$toolsBox.FlowDirection = 'TopDown'; $toolsBox.AutoSize = $true; $toolsBox.WrapContents = $false; $toolsBox.Dock = 'Top'
$toolsBox.BackColor = [System.Drawing.Color]::Transparent
$h2 = New-Label 'TOOLS' $fg $fHead; $h2.Margin = Pad 4 0 4 8
$setBar2 = New-Flow
$btnClear = New-Button 'Clear shader cache'; $btnFsr = New-Button 'Get FSR files (AMD)'
$btnIni = New-Button 'Edit settings.ini as text'; $btnRoot = New-Button 'Open EasyVI folder'
$btnShortcut = New-Button 'Desktop shortcut'
$setBar2.Controls.AddRange(@($btnClear, $btnFsr, $btnIni, $btnRoot, $btnShortcut))
$toolsBox.Controls.AddRange(@($h2, $setBar2))
$cardFiles = New-Card; $cardFiles.Dock = 'Top'; $cardFiles.AutoSize = $true; $cardFiles.AutoSizeMode = 'GrowAndShrink'; $cardFiles.Controls.Add($setGrid)
$cardTools = New-Card; $cardTools.Dock = 'Top'; $cardTools.AutoSize = $true; $cardTools.AutoSizeMode = 'GrowAndShrink'; $cardTools.Controls.Add($toolsBox)
$gap = New-Object System.Windows.Forms.Panel; $gap.Dock = 'Top'; $gap.Height = 16; $gap.BackColor = [System.Drawing.Color]::Transparent
# Privacy, in plain words
$privBox = New-Object System.Windows.Forms.FlowLayoutPanel
$privBox.FlowDirection = 'TopDown'; $privBox.AutoSize = $true; $privBox.WrapContents = $false; $privBox.Dock = 'Top'
$privBox.BackColor = [System.Drawing.Color]::Transparent
$h3 = New-Label 'PRIVACY' $fg $fHead; $h3.Margin = Pad 4 0 4 8
$privText = New-Label ("EasyVI has no accounts, ads, analytics or tracking, and it never sends anything about you or your PC anywhere.`r`n`r`n" +
    "Port watch (WATCH page) is the only part that goes online: it reads public information from api.github.com, like opening the page in a browser. Turn its automatic check off there if you prefer.`r`n`r`n" +
    "The MONITOR page measures this PC only and keeps its history in logs\sessions.csv. Logs include your Windows user name and folder paths - check them before you share them.`r`n`r`n" +
    "The runtime and the game are separate programs with their own behaviour. EasyVI answers 'no' to the runtime's download questions, so it never downloads anything behind your back.") $dim $fSmall 860
$privBox.Controls.AddRange(@($h3, $privText))
$cardPriv = New-Card; $cardPriv.Dock = 'Top'; $cardPriv.AutoSize = $true; $cardPriv.AutoSizeMode = 'GrowAndShrink'; $cardPriv.Controls.Add($privBox)
$gap2 = New-Object System.Windows.Forms.Panel; $gap2.Dock = 'Top'; $gap2.Height = 16; $gap2.BackColor = [System.Drawing.Color]::Transparent
# Dock=Top stacks the last-added control at the top
$pSet.Controls.Add($cardPriv); $pSet.Controls.Add($gap2)
$pSet.Controls.Add($cardTools); $pSet.Controls.Add($gap); $pSet.Controls.Add($cardFiles)

# ------------------------------------------------------------ load / save settings
$script:loading = $false
# One line that says how the game will start, from settings.ini
function Update-SetupSummary {
    try {
        $L = Resolve-Profile ((Read-Settings).launcher)
        $kind = Get-RuntimeKind $L['RuntimeExe'] $L['RuntimeKind']
        if ($kind -eq 'larp') {
            $raw = (Read-Settings).launcher
            $f = "$((Read-LarpOptions $L['RuntimeExe'])['frame_rate'])"
            foreach ($o in (Read-LarpSettings (Get-LarpSettingsFile $L['RuntimeExe']))) { if ($o.Section -eq 'picture' -and $o.Key -eq 'frame_rate' -and $o.Value -ne 'default') { $f = $o.Value } }
            $ver = 'larp build'
            try {
                $bf = Join-Path (Split-Path -Parent (Split-Path -Parent $L['RuntimeExe'])) 'BUILD.txt'
                if (Test-Path -LiteralPath $bf) { $ver = ((Get-Content -LiteralPath $bf -TotalCount 1) -replace '\s+-\s+.*$', '').Trim() }
                else {                                    # no BUILD.txt (Vodka): the program's name and version
                    $vi = (Get-Item -LiteralPath $L['RuntimeExe']).VersionInfo
                    $ver = (((Get-Culture).TextInfo.ToTitleCase(([IO.Path]::GetFileNameWithoutExtension($L['RuntimeExe']))) + ' ' + "$($vi.ProductVersion)").Trim())
                }
            } catch { }
            $lblSetup.Text = "$ver  |  $(if ($raw['SeriesS'] -eq 'yes') { 'Series S' } else { 'Series X' })  |  $f FPS  |  HDR $(if ($raw['HDR'] -eq 'yes') { 'on' } else { 'off' })  |  all larp settings: CONFIG page or F10 in game"
            return
        }
        if ($kind -eq 'revictory') {
            $lblSetup.Text = "ReVIctory build: PLAY opens its own launcher - set console, upscaler, FPS cap and frame generation there.  EasyVI still preloads $($L['PreloadToRAMGB']) GB" + $(if ($L['VCacheCores'] -eq 'yes') { ' and pins the V-Cache cores.' } else { '.' })
            return
        }
        $parts = @(
            "preset $($L['Profile'])"
            $(if ($L['SeriesS'] -eq 'yes') { 'Series S' } else { 'Series X' })
            "DLSS $($L['DLSS'])"
            $(switch ("$($L['Resolution'])") { '1080to1440' { '1080p to 1440p' } '4k' { '4K' } '1440' { '1440p' } default { "$($L['Resolution'])" } })
            "ray tracing $(if ($L['RayTracing'] -and $L['RayTracing'] -ne 'off') { $L['RayTracing'] } else { 'off' })"
            $(if ($L['FPSCap'] -and $L['FPSCap'] -ne '0') { "FPS cap $($L['FPSCap'])" } else { 'no FPS cap' })
            $(if ($L['FrameGen'] -eq '2') { 'frame gen x2' } else { 'frame gen off' })
            $(if ($L['HDR'] -eq 'yes') { 'HDR on' } else { $null })
        ) | Where-Object { $_ }
        $lblSetup.Text = ($parts -join '  |  ')
    } catch { Log-Hub "Update-SetupSummary: $($_.Exception.Message)" }
}
function Load-Ui {
    $script:loading = $true
    try {
        $L = (Read-Settings).launcher
        foreach ($k in $pathBoxes.Keys) { $pathBoxes[$k].Text = "$($L[$k])" }
        Update-SetupSummary
    } catch { Log-Hub "Load-Ui: $($_.Exception.Message)" }
    $script:loading = $false
}
function Save-Play { }      # the settings now live on the CONFIG page; kept so older calls still work
$btnSaveSet.Add_Click({
    foreach ($k in $pathBoxes.Keys) { Set-Setting $k $pathBoxes[$k].Text.Trim() }
    [void][System.Windows.Forms.MessageBox]::Show('Saved.', 'EasyVI')
})

# ------------------------------------------------------------ mods table
$script:mods = @()
$script:filling = $false
function Fill-Mods {
    $script:filling = $true
    try {
        $list = Get-Mods                       # Get-Mods already returns the array as one item
        $script:mods = @($list)
        $grid.Rows.Clear()
        foreach ($m in $script:mods) {
            try {
                $row = New-Object System.Windows.Forms.DataGridViewRow
                $row.CreateCells($grid)
                $row.Cells[0].Value = [bool]$m.Enabled
                $row.Cells[1].Value = [string]$m.Name
                $row.Cells[2].Value = $(if ($m.Enabled) { 'ON' } else { 'OFF' })
                $row.Cells[3].Value = [string]$m.Description
                $row.Cells[2].Style.ForeColor = $dim
                $row.Tag = $m
                [void]$grid.Rows.Add($row)
            } catch { Log-Hub ("Mod row failed for " + $m.File + ": " + $_.Exception.Message) }
        }
        $grid.ClearSelection()
        Log-Hub ("Mods folder: $ModsDir - found " + $script:mods.Count + ", shown " + $grid.Rows.Count)
    } catch { Log-Hub ("Fill-Mods failed: " + $_.Exception.Message) }
    $script:filling = $false
}
function Check-Mods {
    if (-not $script:mods.Count) { return }
    $st = Read-Status
    $since = if ($st -and $st.time) { [datetime]$st.time } else { (Get-Date).AddHours(-12) }
    $results = @(Test-Mods $script:mods $since)
    for ($i = 0; $i -lt $results.Count -and $i -lt $grid.Rows.Count; $i++) {
        $r = $results[$i]; $row = $grid.Rows[$i]
        $row.Cells[2].Value = $r.Status
        $row.Cells[2].Style.ForeColor = switch ($r.Status) { 'ACTIVE' { $green } 'NOT ACTIVE' { $red } 'SENT' { $amber } default { $dim } }
        $row.Cells[3].Value = $(if ($r.Status -eq 'OFF') { $r.Mod.Description } else { $r.Why })
    }
}
$grid.Add_CurrentCellDirtyStateChanged({ if ($grid.IsCurrentCellDirty) { [void]$grid.CommitEdit('CurrentCellChange') } })
$grid.Add_CellValueChanged({ param($s, $e)
    if ($script:filling -or $e.RowIndex -lt 0 -or $e.ColumnIndex -ne 0) { return }
    $row = $grid.Rows[$e.RowIndex]; $m = $row.Tag; $on = [bool]$row.Cells[0].Value
    Set-ModEnabled $m $on; $m.Enabled = $on
    $row.Cells[2].Value = $(if ($on) { 'ON (next PLAY)' } else { 'OFF (next PLAY)' })
    $row.Cells[2].Style.ForeColor = $dim
})
$btnCheck.Add_Click({ Check-Mods })
$btnReload.Add_Click({ Fill-Mods; Check-Mods })
$btnModDir.Add_Click({ Start-Process explorer.exe $ModsDir })
$btnNewMod.Add_Click({
    $n = 1; while (Test-Path (Join-Path $ModsDir ("my-mod-$n.ini"))) { $n++ }
    $f = Join-Path $ModsDir ("my-mod-$n.ini")
    Set-Content -LiteralPath $f -Value @(
        'name=My mod', 'description=What this mod does', 'enabled=no',
        '# Switches sent to the runtime when ON (one per line):', '#set=VICTORY_SOMETHING=1',
        '# Switches sent when OFF (to force something off):', '#off_set=VICTORY_SOMETHING=',
        '# Extra command-line arguments when ON:', '#args=',
        '# A DLL from mods\files copied next to victory.exe when ON:', '#install=',
        '# Checker: a DLL that must be loaded in the game, or text that must appear in its log:', '#check_module=', '#check_log=')
    Start-Process notepad.exe $f
    Fill-Mods
})

# ------------------------------------------------------------ runtimes
Add-Type -AssemblyName Microsoft.VisualBasic
function Ask-Text($prompt, $default) { return [Microsoft.VisualBasic.Interaction]::InputBox($prompt, 'EasyVI', $default) }
function Clean-Name($n) { return (($n -replace '[=\|\[\]#]', '') -replace '\s+', ' ').Trim() }
function Get-ActiveExe { return "$((Read-Settings).launcher['RuntimeExe'])" }
$script:runtimes = @()
function Fill-Runtimes {
    try {
        $list = Get-Runtimes; $script:runtimes = @($list)
        $active = Get-ActiveExe
        if ($active -and -not ($script:runtimes | Where-Object { $_.Exe -eq $active })) {   # active one not listed yet
            $L = (Read-Settings).launcher
            $script:runtimes += [pscustomobject]@{ Name = 'Current runtime'; Exe = $active; Cache = $(if ($L['CacheFolder']) { $L['CacheFolder'] } else { 'cache' }) }
        }
        if (-not (Read-Settings).runtimes.Count) { Save-Runtimes $script:runtimes }       # first time: write the list down
        $rtGrid.Rows.Clear()
        foreach ($r in $script:runtimes) {
            $built = 'missing'
            if (Test-Path -LiteralPath $r.Exe) { $fi = Get-Item -LiteralPath $r.Exe; $built = $fi.LastWriteTime.ToString('yyyy-MM-dd HH:mm') }
            $row = New-Object System.Windows.Forms.DataGridViewRow; $row.CreateCells($rtGrid)
            $row.Cells[0].Value = $(if ($r.Exe -eq $active) { 'ACTIVE' } else { '' })
            $row.Cells[1].Value = $r.Name; $row.Cells[2].Value = $built; $row.Cells[3].Value = $r.Cache; $row.Cells[4].Value = $r.Exe
            if ($built -eq 'missing') { $row.Cells[2].Style.ForeColor = $red }
            $row.Tag = $r; [void]$rtGrid.Rows.Add($row)
        }
        $rtGrid.ClearSelection()
        Update-RuntimeLabel
    } catch { Log-Hub "Fill-Runtimes failed: $($_.Exception.Message)" }
}
function Update-RuntimeLabel {
    $active = Get-ActiveExe
    $r = $script:runtimes | Where-Object { $_.Exe -eq $active } | Select-Object -First 1
    $lblRuntime.Text = 'Runtime: ' + $(if ($r) { $r.Name } else { Split-Path $active -Leaf })
    Fill-BuildCombo
}
# The PLAY page's build dropdown mirrors the RUNTIMES list
function Fill-BuildCombo {
    $was = $script:loading; $script:loading = $true
    try {
        $names = @($script:runtimes | ForEach-Object { $_.Name })
        if (-not $names.Count) { $names = @('(none - add one on RUNTIMES)') }
        Set-ComboItems $cbBuild $names
        $active = Get-ActiveExe
        $i = 0; $sel = -1
        foreach ($r in $script:runtimes) { if ($r.Exe -eq $active) { $sel = $i }; $i++ }
        $cbBuild.SelectedIndex = $sel
    } catch { Log-Hub "Fill-BuildCombo: $($_.Exception.Message)" }
    $script:loading = $was
}
$cbBuild.Add_SelectedIndexChanged({
    if ($script:loading) { return }
    $i = $cbBuild.SelectedIndex
    if ($i -lt 0 -or $i -ge @($script:runtimes).Count) { return }
    $r = @($script:runtimes)[$i]
    if ($r.Exe -eq (Get-ActiveExe)) { return }
    if (Get-GameProcess) { [void][System.Windows.Forms.MessageBox]::Show('Close the game first.', 'EasyVI'); Fill-BuildCombo; return }
    if (-not (Test-Path -LiteralPath $r.Exe)) { [void][System.Windows.Forms.MessageBox]::Show("The runtime's program is missing:`n$($r.Exe)", 'EasyVI'); Fill-BuildCombo; return }
    Set-Setting 'RuntimeExe' $r.Exe; Set-Setting 'CacheFolder' $r.Cache
    $pathBoxes['RuntimeExe'].Text = $r.Exe; $pathBoxes['CacheFolder'].Text = $r.Cache
    Fill-Runtimes
    if (-not (Test-Path -LiteralPath (Join-Path $Root $r.Cache))) {
        [void][System.Windows.Forms.MessageBox]::Show("Now using: $($r.Name)`n`nThis build has no shader cache yet. Its first PLAY records shaders; the launch after that builds them all before the game starts (about 12 minutes once).", 'EasyVI')
    }
})
function Selected-Runtime {
    if ($rtGrid.SelectedRows.Count -eq 0) { [void][System.Windows.Forms.MessageBox]::Show('Select a runtime in the list first.', 'EasyVI'); return $null }
    return $rtGrid.SelectedRows[0].Tag
}
$btnRtUse.Add_Click({
    $r = Selected-Runtime; if (-not $r) { return }
    if (Get-GameProcess) { [void][System.Windows.Forms.MessageBox]::Show('Close the game first.', 'EasyVI'); return }
    if (-not (Test-Path -LiteralPath $r.Exe)) { [void][System.Windows.Forms.MessageBox]::Show("The runtime's program is missing:`n$($r.Exe)", 'EasyVI'); return }
    Set-Setting 'RuntimeExe' $r.Exe; Set-Setting 'CacheFolder' $r.Cache
    Load-Ui; Fill-Runtimes
    $first = -not (Test-Path -LiteralPath (Join-Path $Root $r.Cache))
    $msg = "Now using: $($r.Name)"
    if ($first) { $msg += "`n`nThis runtime has no shader cache yet. Its first PLAY records shaders; the launch after that builds them all before the game starts (about 12 minutes once)." }
    [void][System.Windows.Forms.MessageBox]::Show($msg, 'EasyVI')
})
$btnRtAdd.Add_Click({
    $dlg = New-Object System.Windows.Forms.OpenFileDialog
    $dlg.Title = 'Pick the new build''s program (victory.exe, larp.exe or vodka.exe)'
    $dlg.Filter = 'Runtimes (victory, larp, vodka)|victory*.exe;larp*.exe;vodka*.exe|Programs (*.exe)|*.exe'
    if ($dlg.ShowDialog() -ne 'OK') { return }
    $src = $dlg.FileName; $srcDir = Split-Path $src
    $name = Clean-Name (Ask-Text 'Name for this runtime (e.g. "My build v2"):' (Split-Path $srcDir -Leaf))
    if (-not $name) { return }
    while ($script:runtimes | Where-Object { $_.Name -eq $name }) { $name = "$name (2)" }
    $folder = ($name -replace '[^A-Za-z0-9 ._()-]', '').Trim()
    $exe = $src
    if ((Get-RuntimeKind $src '') -eq 'larp') { $ans = 'No' }    # larp / Vodka: a whole folder tree (bin, dlss, fsr...) - used where it is
    else {
        $ans = [System.Windows.Forms.MessageBox]::Show("Copy this build into EasyVI\runtimes\$folder ?`n`nYes = copy it (recommended, keeps everything in one place; the original stays where it is)`nNo = use it where it is", 'EasyVI', 'YesNoCancel', 'Question')
        if ($ans -eq 'Cancel') { return }
    }
    if ($ans -eq 'Yes') {
        $dest = Join-Path (Join-Path $Root 'runtimes') $folder
        if ($srcDir -ne $dest) {
            New-Item -ItemType Directory -Force -Path $dest | Out-Null
            Get-ChildItem -LiteralPath $srcDir -File | Where-Object {
                $_.Extension -in '.exe', '.dll', '.ini', '.json', '.toml', '.txt', '.md', '.cmd' -and
                $_.Name -notlike 'crash-*' -and $_.Name -notlike '*.log' -and $_.Name -notlike '*.dmp' -and
                $_.Name -notlike 'RTXMFG*' -and $_.Name -ne 'uw-options.ini' -and $_.Name -ne 'dxgi.dll' -and $_.Length -lt 300MB
            } | Copy-Item -Destination $dest -Force
            $exe = Join-Path $dest (Split-Path $src -Leaf)
        }
    }
    $cache = 'cache-' + (($folder.ToLower() -replace '[^a-z0-9]+', '-').Trim('-'))
    $script:runtimes += [pscustomobject]@{ Name = $name; Exe = $exe; Cache = $cache }
    Save-Runtimes $script:runtimes; Fill-Runtimes
    [void][System.Windows.Forms.MessageBox]::Show("Added: $name`n`nSelect it and press 'Use selected' to switch to it.", 'EasyVI')
})
$btnRtRename.Add_Click({
    $r = Selected-Runtime; if (-not $r) { return }
    $n = Clean-Name (Ask-Text 'New name:' $r.Name); if (-not $n -or $n -eq $r.Name) { return }
    $r.Name = $n; Save-Runtimes $script:runtimes; Fill-Runtimes
})
$btnRtRemove.Add_Click({
    $r = Selected-Runtime; if (-not $r) { return }
    if ($r.Exe -eq (Get-ActiveExe)) { [void][System.Windows.Forms.MessageBox]::Show('This is the runtime in use. Switch to another one first.', 'EasyVI'); return }
    $a = [System.Windows.Forms.MessageBox]::Show("Remove '$($r.Name)' from the list?`n`nNo files are deleted - its folder and shader cache stay on disk.", 'EasyVI', 'YesNo')
    if ($a -ne 'Yes') { return }
    $script:runtimes = @($script:runtimes | Where-Object { $_ -ne $r }); Save-Runtimes $script:runtimes; Fill-Runtimes
})
$btnRtOpen.Add_Click({
    $r = Selected-Runtime; if (-not $r) { return }
    if (Test-Path -LiteralPath $r.Exe) { Start-Process explorer.exe "/select,`"$($r.Exe)`"" } else { [void][System.Windows.Forms.MessageBox]::Show('That file is missing.', 'EasyVI') }
})

# ---- Update a runtime from the zip its makers publish: pick the zip, EasyVI does the rest.
# Copies the new program files over the build's folder; keeps your own settings, saves, shader
# cache, logs and mods; backs up every file it replaces to EasyVI\backups\<build>-<time>\.
function Update-RuntimeFromZip($r) {
    if (-not $r) { return }
    if (Get-GameProcess) { [void][System.Windows.Forms.MessageBox]::Show('Close the game first.', 'EasyVI'); return }
    if (-not (Test-Path -LiteralPath $r.Exe)) { [void][System.Windows.Forms.MessageBox]::Show("This build's program is missing:`n$($r.Exe)", 'EasyVI'); return }
    $dlg = New-Object System.Windows.Forms.OpenFileDialog
    $dlg.Title = "Pick the update zip for $($r.Name)"; $dlg.Filter = 'Zip files (*.zip)|*.zip'
    $dl = Join-Path $env:USERPROFILE 'Downloads'; if (Test-Path -LiteralPath $dl) { $dlg.InitialDirectory = $dl }
    if ($dlg.ShowDialog() -ne 'OK') { return }
    $zip = $dlg.FileName
    $exeName = Split-Path -Leaf $r.Exe; $exeDir = Split-Path -Parent $r.Exe
    $tmp = Join-Path $env:TEMP ('EasyVI-update-' + (Get-Date -Format 'yyyyMMdd-HHmmss'))
    $form.Cursor = 'WaitCursor'
    try {
        try {
            Add-Type -AssemblyName System.IO.Compression.FileSystem
            # refuse zips with entries that would land outside the folder ("zip slip")
            $za = [System.IO.Compression.ZipFile]::OpenRead($zip)
            try {
                $base = [System.IO.Path]::GetFullPath($tmp).TrimEnd('\') + '\'
                foreach ($en in $za.Entries) {
                    $full = [System.IO.Path]::GetFullPath((Join-Path $tmp $en.FullName))
                    if (-not $full.StartsWith($base, [System.StringComparison]::OrdinalIgnoreCase)) { throw "the zip has an entry that points outside its folder ($($en.FullName))" }
                }
            } finally { $za.Dispose() }
            [System.IO.Compression.ZipFile]::ExtractToDirectory($zip, $tmp)
        } catch { [void][System.Windows.Forms.MessageBox]::Show("Could not open that zip:`n$($_.Exception.Message)`n`n(Only .zip files are supported - extract .7z or .rar ones first.)", 'EasyVI'); return }
        # the build's program inside the zip (the shallowest one, if there are several)
        $new = Get-ChildItem -LiteralPath $tmp -Recurse -File -Filter $exeName -ErrorAction SilentlyContinue |
               Sort-Object { $_.FullName.Length } | Select-Object -First 1
        if (-not $new) { [void][System.Windows.Forms.MessageBox]::Show("That zip has no $exeName in it, so it is not an update for '$($r.Name)'.", 'EasyVI'); return }
        # package folder in the zip and the matching folder on disk (larp keeps its program in bin\)
        $newDir = Split-Path -Parent $new.FullName
        if ((Split-Path -Leaf $newDir) -ieq 'bin' -and (Split-Path -Leaf $exeDir) -ieq 'bin') { $srcRoot = Split-Path -Parent $newDir; $dstRoot = Split-Path -Parent $exeDir }
        else { $srcRoot = $newDir; $dstRoot = $exeDir }
        # version and checksum from the package's BUILD.txt, when it has one
        $ver = ''; $sum = 'no checksum in the package to check against'
        $bt = Join-Path $srcRoot 'BUILD.txt'
        if (Test-Path -LiteralPath $bt) {
            $ver = "$(Get-Content -LiteralPath $bt -TotalCount 1)".Trim()
            $btxt = [System.IO.File]::ReadAllText($bt)
            if ($btxt -match 'SHA-256\s+([0-9A-Fa-f]{64})') {
                $want = $Matches[1]; $got = (Get-FileHash -LiteralPath $new.FullName -Algorithm SHA256).Hash
                if ($got -ine $want) {
                    [void][System.Windows.Forms.MessageBox]::Show("$exeName in that zip does not match the checksum in its own BUILD.txt.`n`nBUILD.txt: $want`nThe file:  $got`n`nThe download may be damaged or changed. Nothing was updated.", 'EasyVI', 'OK', 'Warning')
                    return
                }
                $sum = "$exeName matches the checksum in its BUILD.txt"
            }
        }
        # what to copy: everything except your own settings, saves, caches, logs and mods
        $keepNames = @('options.ini', 'controls.ini', 'game-dir.txt', 'settings.ini', 'victory.toml', 'uw-options.ini', 'launcher.txt')
        $skipTop = @('data', 'cache', 'logs', 'mods', 'crashes')
        $plan = New-Object System.Collections.Generic.List[object]; $kept = 0
        foreach ($f in (Get-ChildItem -LiteralPath $srcRoot -Recurse -File -ErrorAction SilentlyContinue)) {
            $rel = $f.FullName.Substring($srcRoot.Length).TrimStart('\')
            if ($skipTop -contains (($rel -split '\\')[0]).ToLower()) { continue }
            $dst = Join-Path $dstRoot $rel
            if ($keepNames -contains $f.Name.ToLower() -and (Test-Path -LiteralPath $dst)) { $kept++; continue }
            $plan.Add([pscustomobject]@{ Src = $f.FullName; Dst = $dst; Rel = $rel; Exists = (Test-Path -LiteralPath $dst) })
        }
        $repl = @($plan | Where-Object { $_.Exists }).Count; $add = $plan.Count - $repl
        $msg = "Update '$($r.Name)' from $(Split-Path -Leaf $zip)?`n`n" +
               $(if ($ver) { "New version: $ver`n" } else { '' }) + "Check: $sum`nInto: $dstRoot`n`n" +
               "$repl file(s) replaced, $add new.`nKept as they are: your settings ($kept file(s)), saves, shader cache, logs and mods.`n" +
               "Replaced files are backed up to EasyVI\backups first."
        if ([System.Windows.Forms.MessageBox]::Show($msg, 'EasyVI', 'YesNo', 'Question') -ne 'Yes') { return }
        $safe = (($r.Name -replace '[^A-Za-z0-9 ._()-]', '').Trim()); if (-not $safe) { $safe = 'runtime' }
        $bak = Join-Path (Join-Path $Root 'backups') ("$safe-" + (Get-Date -Format 'yyyyMMdd-HHmmss'))
        $done = New-Object System.Collections.Generic.List[object]
        try {
            foreach ($p in $plan) {
                if ($p.Exists) {
                    $b = Join-Path $bak $p.Rel
                    New-Item -ItemType Directory -Force -Path (Split-Path -Parent $b) | Out-Null
                    Copy-Item -LiteralPath $p.Dst -Destination $b -Force -ErrorAction Stop
                }
                New-Item -ItemType Directory -Force -Path (Split-Path -Parent $p.Dst) | Out-Null
                Copy-Item -LiteralPath $p.Src -Destination $p.Dst -Force -ErrorAction Stop
                $done.Add($p)
            }
        } catch {
            $err = $_.Exception.Message
            foreach ($p in $done) {                         # put back what was already replaced
                $b = Join-Path $bak $p.Rel
                if ($p.Exists -and (Test-Path -LiteralPath $b)) { Copy-Item -LiteralPath $b -Destination $p.Dst -Force -ErrorAction SilentlyContinue }
                elseif (-not $p.Exists) { Remove-Item -LiteralPath $p.Dst -Force -ErrorAction SilentlyContinue }
            }
            Log-Hub "Update from zip failed and was undone: $err"
            [void][System.Windows.Forms.MessageBox]::Show("The update stopped and was undone:`n$err`n`nIs a file in that folder open in another program?", 'EasyVI', 'OK', 'Warning')
            return
        }
        Log-Hub "Updated '$($r.Name)' from $zip ($($plan.Count) files, backup $bak)"
        # offer to rename the build to the new version
        $newName = ''
        if ($ver) { $newName = Clean-Name (($ver -replace '\s+-\s+.*$', '').Trim()) }
        $note = "Updated '$($r.Name)'." + $(if ($ver) { "`nNow: $ver" } else { '' }) + "`n`nBackup of the replaced files: $bak`nA new version may build its shaders again on its first start."
        if ($newName -and $newName -ne $r.Name -and -not ($script:runtimes | Where-Object { $_.Name -eq $newName })) {
            if ([System.Windows.Forms.MessageBox]::Show("$note`n`nRename the build in EasyVI to '$newName'?", 'EasyVI', 'YesNo') -eq 'Yes') { $r.Name = $newName; Save-Runtimes $script:runtimes }
        } else { [void][System.Windows.Forms.MessageBox]::Show($note, 'EasyVI') }
        Fill-Runtimes
        try { Update-SetupSummary } catch { }
    } finally {
        $form.Cursor = 'Default'
        if (Test-Path -LiteralPath $tmp) { Remove-Item -LiteralPath $tmp -Recurse -Force -ErrorAction SilentlyContinue }
    }
}
$btnRtUpd.Add_Click({
    # the selected build, or the one in use when none is selected
    $r = $null
    if ($rtGrid.SelectedRows.Count) { $r = $rtGrid.SelectedRows[0].Tag }
    else { $a = Get-ActiveExe; $r = $script:runtimes | Where-Object { $_.Exe -eq $a } | Select-Object -First 1 }
    if (-not $r) { [void][System.Windows.Forms.MessageBox]::Show('Select a runtime in the list first.', 'EasyVI'); return }
    Update-RuntimeFromZip $r
})

# ------------------------------------------------------------ play / stop
$script:launcher = $null
$btnPlay.Add_Click({
    if (Get-GameProcess) { [void][System.Windows.Forms.MessageBox]::Show('The game is already running.', 'EasyVI'); return }
    Save-Play
    Write-Status 'launching' 'Starting the launcher'
    $ps = Join-Path $PSScriptRoot 'Launch.ps1'
    $script:launcher = Start-Process powershell.exe -WindowStyle Hidden -PassThru -ArgumentList @(
        '-NoProfile', '-ExecutionPolicy', 'Bypass', '-File', "`"$ps`"", '-Hidden')
})
$btnStop.Add_Click({
    $g = Get-GameProcess
    if (-not $g) { [void][System.Windows.Forms.MessageBox]::Show('The game is not running.', 'EasyVI'); return }
    $r = [System.Windows.Forms.MessageBox]::Show('Close the game now? Anything not saved in the game is lost.', 'EasyVI', 'YesNo', 'Warning')
    if ($r -eq 'Yes') { foreach ($p in @($g)) { & taskkill.exe /PID $p.Id /T /F | Out-Null } }   # the game and anything it started
})

# ------------------------------------------------------------ settings buttons
$btnClear.Add_Click({
    if (Get-GameProcess) { [void][System.Windows.Forms.MessageBox]::Show('Close the game first.', 'EasyVI'); return }
    $L = (Read-Settings).launcher
    $cf = if ($L['CacheFolder']) { $L['CacheFolder'] } else { 'cache' }
    $dir = Join-Path $Root $cf
    $r = [System.Windows.Forms.MessageBox]::Show("Delete the shader cache in '$cf'? The next session stutters while it records shaders again.", 'EasyVI', 'YesNo', 'Warning')
    if ($r -ne 'Yes') { return }
    if (-not (Test-InsideRoot $dir)) { [void][System.Windows.Forms.MessageBox]::Show("Not deleting '$dir': the cache folder must be inside the EasyVI folder.", 'EasyVI'); return }
    Get-ChildItem -LiteralPath $dir -Force -ErrorAction SilentlyContinue | Remove-Item -Recurse -Force -ErrorAction SilentlyContinue
})
$btnFsr.Add_Click({
    $L = (Read-Settings).launcher
    $r = [System.Windows.Forms.MessageBox]::Show("Download AMD's FidelityFX files for FSR 3 frame generation? The runtime gets them from AMD (once).", 'EasyVI', 'YesNo')
    if ($r -ne 'Yes') { return }
    $cf = if ($L['CacheFolder']) { $L['CacheFolder'] } else { 'cache' }
    $mark = Join-Path (Join-Path $Root $cf) 'fsr-ready.txt'
    $exe = $L['RuntimeExe']
    $q = { param($t) "'" + ("$t" -replace "'", "''") + "'" }      # PowerShell single-quoted, quotes doubled
    $cmd = "Set-Location -LiteralPath $(& $q (Split-Path $exe)); & $(& $q $exe) get-fsr; if (`$LASTEXITCODE -eq 0) { Set-Content -LiteralPath $(& $q $mark) -Value (Get-Date); Write-Host 'Done.' } else { Write-Host 'Download failed.' }; Read-Host 'Press Enter to close'"
    Start-Process powershell.exe -ArgumentList @('-NoProfile', '-ExecutionPolicy', 'Bypass', '-Command', $cmd)
})
# ------------------------------------------------------------ settings.ini editor (inside the hub)
function Paint-Ini($rtb) {
    # colour once: [sections] pink, # comments dim, keys bright, values light grey
    $rtb.SuspendLayout()
    $pos = $rtb.SelectionStart
    $rtb.SelectAll(); $rtb.SelectionColor = $dim
    $start = 0
    foreach ($line in ($rtb.Text -split "`n")) {
        $len = $line.Length
        $t = $line.Trim()
        if ($t.StartsWith('[')) { $rtb.Select($start, $len); $rtb.SelectionColor = $pink }
        elseif ($t -and -not $t.StartsWith('#')) {
            $i = $line.IndexOf('=')
            if ($i -gt 0) { $rtb.Select($start, $i); $rtb.SelectionColor = $fg; $rtb.Select($start + $i + 1, $len - $i - 1); $rtb.SelectionColor = (C 205 212 226) }
            else { $rtb.Select($start, $len); $rtb.SelectionColor = $amber }        # not key=value: flag it
        }
        $start += $len + 1
    }
    $rtb.Select([math]::Min($pos, $rtb.TextLength), 0); $rtb.SelectionColor = $fg
    $rtb.ResumeLayout()
}
function Ini-Load {
    $script:iniState.Loading = $true
    $txt = if (Test-Path -LiteralPath $Settings) { [System.IO.File]::ReadAllText($Settings) } else { '' }
    $script:iniRtb.Text = ($txt -replace "`r`n", "`n")
    Paint-Ini $script:iniRtb
    $script:iniState.Dirty = $false
    $script:iniLbl.Text = 'Loaded ' + (Get-Date -Format 'HH:mm:ss'); $script:iniLbl.ForeColor = $dim
    $script:iniState.Loading = $false
}
function Ini-Save {
    $lines = $script:iniRtb.Text -split "`n"
    $bad = @(); $n = 0
    foreach ($l in $lines) { $n++; $t = $l.Trim(); if ($t -and -not $t.StartsWith('#') -and -not ($t -match '^\[.+\]$') -and $t.IndexOf('=') -lt 1) { $bad += $n } }
    if ($bad.Count) {
        $msg = "These lines are not 'key=value' and will be ignored: " + (($bad | Select-Object -First 10) -join ', ') + "`n`nSave anyway?"
        if ([System.Windows.Forms.MessageBox]::Show($msg, 'EasyVI', 'YesNo') -ne 'Yes') { return $false }
    }
    try { [System.IO.File]::WriteAllText($Settings, (($lines | ForEach-Object { $_.TrimEnd("`r") }) -join "`r`n")) }
    catch { [void][System.Windows.Forms.MessageBox]::Show("Could not save: $($_.Exception.Message)", 'EasyVI'); return $false }
    $script:iniState.Dirty = $false
    $script:iniLbl.Text = 'Saved ' + (Get-Date -Format 'HH:mm:ss') + ' - the hub has picked up the changes'; $script:iniLbl.ForeColor = $green
    $script:iniState.Loading = $true; Paint-Ini $script:iniRtb; $script:iniState.Loading = $false
    # the rest of the hub shows the new values straight away
    try { Load-Ui; Fill-Runtimes; Fill-Mods } catch { Log-Hub "After settings edit: $($_.Exception.Message)" }
    if ($script:ExtrasOk) { try { $chkWAuto.Checked = ((Read-Settings).launcher['WatchAuto'] -eq 'yes'); Fill-WatchGrid } catch { } }
    Log-Hub 'settings.ini edited in the hub'
    return $true
}
function Show-SettingsEditor {
    $dlg = New-Object System.Windows.Forms.Form
    $dlg.Text = 'EasyVI - settings.ini'; $dlg.StartPosition = 'CenterParent'
    $dlg.Size = New-Object System.Drawing.Size(900, 680); $dlg.MinimumSize = New-Object System.Drawing.Size(640, 420)
    $dlg.BackColor = $bg; $dlg.ForeColor = $fg; $dlg.Font = $fBody; $dlg.ShowInTaskbar = $false; $dlg.KeyPreview = $true
    try { $dlg.Icon = $form.Icon } catch { }
    try { $dark = 1; [void][EasyVI.Native]::DwmSetWindowAttribute($dlg.Handle, 20, [ref]$dark, 4) } catch { }   # dark title bar
    $dlg.Padding = Pad 16 12 16 12

    $head = New-Label 'SETTINGS.INI' $fg $fHead; $head.Dock = 'Top'
    $help = New-Label ('Every setting EasyVI uses, in one place. Lines starting with # are notes. [launcher] holds the main settings; ' +
                       '[extra] sends raw runtime switches; [presets], [watch] and [runtimes] are managed by their pages but can be edited here too. ' +
                       'Lines in amber are not "key=value" and are ignored. Ctrl+S saves.') $dim $fSmall 840
    $help.Dock = 'Top'; $help.Padding = Pad 0 4 0 10

    $rtb = New-Object System.Windows.Forms.RichTextBox
    $rtb.Dock = 'Fill'; $rtb.BorderStyle = 'None'; $rtb.BackColor = $panel; $rtb.ForeColor = $fg
    $rtb.Font = New-Object System.Drawing.Font('Consolas', 10.5); $rtb.WordWrap = $false; $rtb.DetectUrls = $false
    $rtb.AcceptsTab = $true; $rtb.ScrollBars = 'Both'
    $box = New-Card; $box.Dock = 'Fill'
    if ($script:Fancy) { $box.Padding = Pad 12 10 6 10 }
    $box.Controls.Add($rtb)

    $bar = New-Flow; $bar.Dock = 'Bottom'; $bar.Padding = Pad 0 10 0 0
    $bSave = New-Button 'Save' $true; $bReload = New-Button 'Reload'; $bNote = New-Button 'Open in Notepad'; $bClose = New-Button 'Close'
    $lblState = New-Label '' $dim $fSmall; $lblState.Margin = Pad 12 14 4 4
    $bar.Controls.AddRange(@($bSave, $bReload, $bNote, $bClose, $lblState))
    $dlg.Controls.Add($box); $dlg.Controls.Add($bar); $dlg.Controls.Add($help); $dlg.Controls.Add($head)

    $script:iniDlg = $dlg; $script:iniRtb = $rtb; $script:iniLbl = $lblState; $script:iniState = @{ Dirty = $false; Loading = $false }
    $rtb.Add_TextChanged({
        if (-not $script:iniState.Loading -and -not $script:iniState.Dirty) {
            $script:iniState.Dirty = $true; $script:iniLbl.Text = 'Unsaved changes'; $script:iniLbl.ForeColor = $amber
        }
    })
    $bSave.Add_Click({ [void](Ini-Save) })
    $bReload.Add_Click({
        if ($script:iniState.Dirty -and [System.Windows.Forms.MessageBox]::Show('Throw away your unsaved changes?', 'EasyVI', 'YesNo') -ne 'Yes') { return }
        Ini-Load
    })
    $bNote.Add_Click({ Start-Process notepad.exe $Settings })
    $bClose.Add_Click({ $script:iniDlg.Close() })
    $dlg.Add_KeyDown({ param($s, $e) if ($e.Control -and $e.KeyCode -eq 'S') { $e.SuppressKeyPress = $true; [void](Ini-Save) } })
    $dlg.Add_FormClosing({ param($s, $e)
        if ($script:iniState.Dirty) {
            $a = [System.Windows.Forms.MessageBox]::Show('Save your changes to settings.ini?', 'EasyVI', 'YesNoCancel')
            if ("$a" -eq 'Cancel') { $e.Cancel = $true } elseif ("$a" -eq 'Yes') { if (-not (Ini-Save)) { $e.Cancel = $true } }
        }
    })
    Ini-Load
    if ($script:Fancy) { try { [EasyVI.UI.GridLook]::Buffer($dlg) } catch { } }
    [void]$dlg.ShowDialog($form)
    $dlg.Dispose()
}
$btnIni.Add_Click({ Show-SettingsEditor })
# Desktop shortcut with the EasyVI icon (create, or fix up the one the move script made)
function Set-HubShortcut([bool]$create) {
    try {
        $lnkPath = Join-Path ([Environment]::GetFolderPath('Desktop')) 'EasyVI Hub.lnk'
        if (-not $create -and -not (Test-Path -LiteralPath $lnkPath)) { return }
        $sh = New-Object -ComObject WScript.Shell
        $lnk = $sh.CreateShortcut($lnkPath)
        $want = "$IconFile,0"
        $exeNow = Join-Path $Root 'EasyVI.exe'
        if ($create -or $lnk.IconLocation -ne $want -or ((Test-Path -LiteralPath $exeNow) -and $lnk.TargetPath -ne $exeNow)) {
            $exe = Join-Path $Root 'EasyVI.exe'
            if (-not (Test-Path -LiteralPath $exe)) { try { Build-HubExe } catch { } }    # the shortcut always points at EasyVI.exe
            if (-not (Test-Path -LiteralPath $exe)) { Log-Hub 'Shortcut not made: EasyVI.exe is missing (see logs\build-exe.log)'; return }
            $lnk.TargetPath = $exe; $lnk.Arguments = ''
            $lnk.WorkingDirectory = $Root
            $lnk.IconLocation = $want
            $lnk.Description = 'EasyVI Hub'
            $lnk.Save()
            Log-Hub "Desktop shortcut updated"
        }
    } catch { Log-Hub "Shortcut failed: $($_.Exception.Message)" }
}
$btnShortcut.Add_Click({ Set-HubShortcut $true; [void][System.Windows.Forms.MessageBox]::Show('Desktop shortcut "EasyVI Hub" is ready.', 'EasyVI') })
$btnRoot.Add_Click({ Start-Process explorer.exe $Root })
$btnLogDir.Add_Click({ Start-Process explorer.exe $LogDir })

# ------------------------------------------------------------ MONITOR + WATCH pages (hub\Extras.ps1)
# Loaded separately: if anything in there fails, the rest of the hub still opens and the reason is logged.
$script:ExtrasOk = $false
try {
    . (Join-Path $PSScriptRoot 'Extras.ps1')
    $script:ExtrasOk = $true
    Log-Hub 'Monitor and port watch: on'
} catch {
    Log-Hub ("Monitor / port watch failed to load: " + $_.Exception.Message + " " + ($_.InvocationInfo.PositionMessage -replace "`r?`n", ' '))
}
# Texture scan (hub\Scan.ps1) - part of the MONITOR page, loaded the same careful way
$script:ScanOk = $false
if ($script:ExtrasOk) {
    try {
        . (Join-Path $PSScriptRoot 'Scan.ps1')
        $script:ScanOk = $true
        Log-Hub 'Texture scan: on'
    } catch {
        Log-Hub ("Texture scan failed to load: " + $_.Exception.Message + " " + ($_.InvocationInfo.PositionMessage -replace "`r?`n", ' '))
    }
}
# CONFIG page (hub\Config.ps1): settings.ini as a form - loaded the same careful way
$script:ConfigOk = $false
if ($script:ExtrasOk) {
    try {
        . (Join-Path $PSScriptRoot 'Config.ps1')
        $script:ConfigOk = $true
        Log-Hub 'Config page: on'
    } catch {
        Log-Hub ("Config page failed to load: " + $_.Exception.Message + " " + ($_.InvocationInfo.PositionMessage -replace "`r?`n", ' '))
    }
}
$form.Add_FormClosing({ if ($script:ExtrasOk) { try { Stop-Extras } catch { } } })

# ------------------------------------------------------------ live updates
function Tail($path, $n = 300) {
    $t = Read-Shared $path
    if (-not $t) { return '(empty)' }
    $lines = $t -split "`r?`n" | Select-Object -Last $n | ForEach-Object { $_ -replace ([string][char]27 + '\[[0-9;]*m'), '' }
    return ($lines -join "`r`n")
}
$script:tick = 0
$timer = New-Object System.Windows.Forms.Timer
$timer.Interval = 1000
$timer.Add_Tick({
    $script:tick++
    $st = Read-Status
    $g = Get-GameProcess
    $busy = $script:launcher -and -not $script:launcher.HasExited
    if (-not $busy -and $st -and $st.phase -in 'launching', 'cache', 'warm', 'preload', 'starting') {
        try { $busy = (((Get-Date) - [datetime]$st.time).TotalSeconds -lt 120) } catch { }
    }
    if ($g.Count) {
        $up = (Get-Date) - $g[0].StartTime
        $lblStatus.Text = "GAME RUNNING   {0:hh\:mm\:ss}" -f $up; $lblStatus.ForeColor = $green; $bar.Visible = $false
    } elseif ($st -and $busy) {
        $lblStatus.Text = $st.detail; $lblStatus.ForeColor = $amber
        if ($st.progress -ge 0) { $bar.Visible = $true; $bar.Value = [math]::Min(100, [math]::Max(0, [int]$st.progress)) } else { $bar.Visible = $false }
    } elseif ($st -and $st.phase -in 'crashed', 'error') {
        $lblStatus.Text = $st.detail; $lblStatus.ForeColor = $red; $bar.Visible = $false
    } else {
        $lblStatus.Text = $(if ($st -and $st.detail) { "READY   -   last: $($st.detail)" } else { 'READY' }); $lblStatus.ForeColor = $dim
        $bar.Visible = $false
    }
    $btnPlay.Enabled = -not ($g.Count -or $busy)
    if (-not $script:Fancy) { $btnPlay.BackColor = $(if ($btnPlay.Enabled) { $pink } else { $line }) }
    $btnStop.Enabled = [bool]$g.Count          # only the game, never the shader warm-up

    if ($script:currentPage -eq 'LOG' -and ($script:tick % 2 -eq 0)) {
        $path = switch ($cbLog.SelectedIndex) { 1 { $GameOut } 2 { $GameErr } 3 { Join-Path $LogDir 'warm.log' } default { $LaunchLog } }
        $txt = Tail $path
        if ($txtLog.Text -ne $txt) { $txtLog.Text = $txt; $txtLog.SelectionStart = $txtLog.Text.Length; $txtLog.ScrollToCaret() }
    }
    if ($g.Count -and ($script:tick % 10 -eq 0)) { Check-Mods }
    if ($script:ExtrasOk) { try { Update-Extras $g } catch { Log-Hub "Update-Extras: $($_.Exception.Message)" } }
})
$cbLog.Add_SelectedIndexChanged({ $txtLog.Text = '' })

# ------------------------------------------------------------ go
$form.Add_Shown({
    try { $pref = 2; [void][EasyVI.Native]::DwmSetWindowAttribute($form.Handle, 33, [ref]$pref, 4) } catch { }   # rounded corners (Windows 11)
})
# Build EasyVI.exe with Windows' own C# compiler: once, and again when EasyVI.cs or the icon changes.
# A running program's file can be renamed, so this works even while the hub runs inside EasyVI.exe:
# the new build is swapped in and used from the next start.
function Build-HubExe {
    $cs = Join-Path $PSScriptRoot 'EasyVI.cs'; $exe = Join-Path $Root 'EasyVI.exe'
    $new = Join-Path $Root 'EasyVI.new.exe'; $old = Join-Path $Root 'EasyVI.old.exe'
    if (Test-Path -LiteralPath $old) { Remove-Item -LiteralPath $old -Force -ErrorAction SilentlyContinue }   # left from last swap
    if (-not (Test-Path -LiteralPath $cs)) { return }
    if (Test-Path -LiteralPath $exe) {
        $built = (Get-Item -LiteralPath $exe).LastWriteTime
        $newest = @((Get-Item -LiteralPath $cs).LastWriteTime, (Get-Item -LiteralPath $IconFile).LastWriteTime) | Sort-Object -Descending | Select-Object -First 1
        if ($built -ge $newest) { return }
    }
    $csc = Join-Path $env:WINDIR 'Microsoft.NET\Framework64\v4.0.30319\csc.exe'
    if (-not (Test-Path -LiteralPath $csc)) { $csc = Join-Path $env:WINDIR 'Microsoft.NET\Framework\v4.0.30319\csc.exe' }
    if (-not (Test-Path -LiteralPath $csc)) { Log-Hub 'No C# compiler found - EasyVI.exe not built'; return }
    $argsCsc = @('/nologo', '/target:winexe', '/optimize+', "/win32icon:$IconFile",
                 '/reference:System.Windows.Forms.dll', "/out:$new", $cs)
    $out = & $csc @argsCsc 2>&1 | Out-String
    Set-Content -LiteralPath (Join-Path $LogDir 'build-exe.log') -Value $out
    if (-not (Test-Path -LiteralPath $new)) { Log-Hub "EasyVI.exe build failed - see logs\build-exe.log"; return }
    try {
        if (Test-Path -LiteralPath $exe) { Rename-Item -LiteralPath $exe -NewName 'EasyVI.old.exe' -Force -ErrorAction Stop }
        Rename-Item -LiteralPath $new -NewName 'EasyVI.exe' -Force -ErrorAction Stop
        Log-Hub 'Built EasyVI.exe (used from the next start)'
        try { Start-Process -FilePath (Join-Path $env:WINDIR 'System32\ie4uinit.exe') -ArgumentList '-show' -WindowStyle Hidden } catch { }   # refresh Windows' icon cache
    } catch { Log-Hub "Could not swap in the new EasyVI.exe: $($_.Exception.Message)" }
}
Load-Ui
Fill-Mods
Fill-Runtimes
try { Build-HubExe } catch { Log-Hub "Build failed: $($_.Exception.Message)" }
if (Test-Path -LiteralPath $IconFile) { Set-HubShortcut $false }      # give an existing shortcut the icon / point it at EasyVI.exe
$cbLog.SelectedIndex = 0
Show-Page 'PLAY'
# Pages taller than the window scroll with the same slim floating bar as the tables
if ($script:Fancy) {
    foreach ($pn in 'PLAY', 'MONITOR', 'CONFIG', 'SETTINGS') {
        try { [void](New-Object EasyVI.UI.PageScroll($pages[$pn])) } catch { Log-Hub "PageScroll ${pn}: $($_.Exception.Message)" }
    }
}
if ($script:Fancy) { try { [EasyVI.UI.GridLook]::Buffer($form) } catch { Log-Hub "Buffer: $($_.Exception.Message)" } }   # less flicker
$timer.Start()
[void]$form.ShowDialog()
$timer.Stop()
