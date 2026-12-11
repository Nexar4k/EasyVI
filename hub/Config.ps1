# EasyVI Hub - CONFIG page: every [launcher] setting in settings.ini as a form, grouped, with a dropdown,
# number box or path box each. Nothing is written until "Save changes". Dot-sourced by Hub.ps1 inside
# try/catch (a problem here never stops the hub opening). ASCII only.

$pCfg = $pages['CONFIG']

# ---------------------------------------------------------------- what each setting is
# Type: choice (Values / Texts), num (Min Max Dec Step), path (free text), text. Hint = shown under the name.
function Get-CfgSchema {
    $S = Read-Settings
    if (Test-CfgLarp $S) { return (Get-CfgSchemaLarp $S) }
    $presets = @($BuiltinPresets.Keys) + @($S.presets.Keys | Where-Object { -not $BuiltinPresets.Contains("$_".ToLower()) -and $_ -ne 'custom' }) + @('custom')
    $yn = @('yes', 'no')
    return @(
        @{ Group = 'GAME'; Key = 'Profile'; Label = 'Graphics preset'; Type = 'choice'; Values = $presets; Texts = $presets
           Hint = 'A built-in preset overrides DLSS, console and resolution at launch. custom = use the values below.' }
        @{ Group = 'GAME'; Key = 'FPSCap'; Label = 'FPS cap'; Type = 'choice'; Values = @('0', '30', '40', '45', '50', '60'); Texts = @('0 (no cap)', '30', '40', '45', '50', '60')
           Hint = 'Set a little below your usual FPS for steadier motion.' }
        @{ Group = 'GAME'; Key = 'FrameGen'; Label = 'Frame generation'; Type = 'choice'; Values = @('off', '2'); Texts = @('set in F1 menu', 'force FSR 3 x2')
           Hint = 'x2 doubles the frames you see; adds a little input lag and uses more graphics memory.' }
        @{ Group = 'GAME'; Key = 'FrameGenReady'; Label = 'Keep frame generation loaded'; Type = 'choice'; Values = $yn; Texts = $yn
           Hint = 'no saves graphics memory while frame generation is off.' }
        @{ Group = 'GAME'; Key = 'FOV'; Label = 'Field of view'; Type = 'num'; Min = 0.5; Max = 2; Dec = 2; Step = 0.05
           Hint = '1.00 = normal, 1.20 = 20% wider (needs the FOV mod).' }

        @{ Group = 'GRAPHICS'; Key = 'SeriesS'; Label = 'Console profile'; Type = 'choice'; Values = @('no', 'yes'); Texts = @('Series X (full detail)', 'Series S (faster, softer)')
           Hint = 'Which Xbox the runtime imitates.' }
        @{ Group = 'GRAPHICS'; Key = 'DLSS'; Label = 'DLSS'; Type = 'choice'; Values = @('dlaa', 'quality', 'balanced', 'performance', 'off'); Texts = @('DLAA (native, sharpest)', 'quality', 'balanced', 'performance', 'off')
           Hint = 'Upscaling. performance = most FPS.' }
        @{ Group = 'GRAPHICS'; Key = 'Resolution'; Label = 'Resolution'; Type = 'choice'; Values = @('1440', '1080to1440', '4k'); Texts = @('2560x1440', '1080p upscaled to 1440p', '3840x2160 (4K)')
           Hint = 'Output size. Ignored while an ultrawide mod is on.' }
        @{ Group = 'GRAPHICS'; Key = 'RayTracing'; Label = 'Ray tracing'; Type = 'choice'; Values = @('off', 'native', 'native-rr'); Texts = @('off (recommended)', 'native RT (experimental)', 'native RT + Ray Reconstruction')
           Hint = 'Experimental in current builds: expect around 5-8 FPS.' }
        @{ Group = 'GRAPHICS'; Key = 'HDR'; Label = 'HDR'; Type = 'choice'; Values = @('no', 'yes'); Texts = @('off', 'HDR10 (Windows HDR on)')
           Hint = 'Turn on HDR in Windows display settings first.' }

        @{ Group = 'LAUNCH'; Key = 'WarmUp'; Label = 'Build recorded shaders first'; Type = 'choice'; Values = $yn; Texts = $yn
           Hint = 'Builds every shader the game has used before it starts. Keep on.' }
        @{ Group = 'LAUNCH'; Key = 'PreloadToRAMGB'; Label = 'Preload into RAM (GB)'; Type = 'num'; Min = 0; Max = 48; Dec = 0; Step = 1
           Hint = 'Game files read into memory before start. Leave plenty free for the game.' }
        @{ Group = 'LAUNCH'; Key = 'VCacheCores'; Label = 'Lock to 3D V-Cache cores'; Type = 'choice'; Values = $yn; Texts = $yn
           Hint = 'Only for AMD X3D CPUs with two core groups.' }
        @{ Group = 'LAUNCH'; Key = 'UniversalSaves'; Label = 'Shared saves for every runtime'; Type = 'choice'; Values = $yn; Texts = @('yes (one save for all builds)', 'no (each build keeps its own)')
           Hint = 'EasyVI\saves is copied into the build before PLAY and back after; the newer side wins. Backups: EasyVI\backups\saves.' }
        @{ Group = 'LAUNCH'; Key = 'Fullscreen'; Label = 'Fullscreen without border'; Type = 'choice'; Values = $yn; Texts = $yn; Hint = '' }
        @{ Group = 'LAUNCH'; Key = 'SettingsIniWins'; Label = 'EasyVI settings beat the F1 menu'; Type = 'choice'; Values = $yn; Texts = $yn
           Hint = 'yes = resolution, DLSS, FPS and the other settings here replace what was saved in the runtime''s F1 menu.' }
        @{ Group = 'LAUNCH'; Key = 'WatchAuto'; Label = 'Port watch checks by itself'; Type = 'choice'; Values = $yn; Texts = $yn
           Hint = 'Checks GitHub for new builds every 6 hours (the only thing that goes online).' }

        @{ Group = 'PATHS'; Key = 'RuntimeExe'; Label = 'Runtime (victory.exe)'; Type = 'path'; Hint = 'Switch builds on the RUNTIMES page instead where you can.' }
        @{ Group = 'PATHS'; Key = 'RuntimeKind'; Label = 'Build family'; Type = 'choice'; Values = @('auto', 'victory', 'revictory', 'larp'); Texts = @('auto (read the build''s folder)', 'VIctory (EasyVI sets everything)', 'ReVIctory (opens its own launcher)', 'larp (console and FPS here, the rest in F10)')
           Hint = 'ReVIctory builds have their own launcher and switches; EasyVI then only preloads, pins the V-Cache cores and monitors.' }
        @{ Group = 'PATHS'; Key = 'CacheFolder'; Label = 'Shader cache folder'; Type = 'path'; Hint = 'Inside the EasyVI folder. Each build has its own.' }
        @{ Group = 'PATHS'; Key = 'GameExe'; Label = 'Game program'; Type = 'path'; Hint = 'The game''s main .exe from your game files.' }
        @{ Group = 'PATHS'; Key = 'GameDir'; Label = 'Game folder'; Type = 'path'; Hint = 'The folder that holds it.' }
    )
}
$CfgHidden = @('WatchLastCheck', 'NoWide')        # internal bookkeeping, not settings

# larp builds: EasyVI's launch options plus every option in larp's own settings.ini (the F10 menu's file)
function Get-CfgSchemaLarp($S) {
    $yn = @('yes', 'no')
    $rows = New-Object System.Collections.Generic.List[object]
    $rows.Add(@{ Group = 'LAUNCH'; Key = 'SeriesS'; Label = 'Console'; Type = 'choice'; Values = @('no', 'yes'); Texts = @('Xbox Series X (full detail)', 'Xbox Series S (lighter, 6-12 GB cards)')
                 Hint = 'Which Xbox the game sees. Given to larp at each launch.' })
    $rows.Add(@{ Group = 'LAUNCH'; Key = 'opt:frame_rate'; Store = 'larpopt'; Name = 'frame_rate'; Label = 'Frame-rate cap at launch'; Type = 'choice'; Values = @('30', '40', '60'); Texts = @('30', '40', '60')
                 Hint = 'larp''s options.ini. Used while the in-game Frame-rate cap below is default; set that one (here or in F10) and it wins.' })
    $rows.Add(@{ Group = 'LAUNCH'; Key = 'opt:stream_budget'; Store = 'larpopt'; Name = 'stream_budget'; Label = 'Stream budget (MB)'; Type = 'choice'
                 Values = @('default', '1500', '2000', '2500', '3000', '4000'); Texts = @('default', '1500', '2000', '2500 (8-12 GB cards)', '3000', '4000')
                 Hint = 'larp''s options.ini. Graphics memory larp streams textures into; lower it if the card''s memory fills.' })
    $rows.Add(@{ Group = 'LAUNCH'; Key = 'HDR'; Label = 'HDR'; Type = 'choice'; Values = @('no', 'yes'); Texts = @('off', 'HDR10 (Windows HDR on)'); Hint = 'Not in F10. Turn on HDR in Windows first.' })
    $rows.Add(@{ Group = 'LAUNCH'; Key = 'Fullscreen'; Label = 'Borderless fullscreen'; Type = 'choice'; Values = $yn; Texts = @('yes (borderless)', 'no (window)'); Hint = 'Not in F10.' })
    $rows.Add(@{ Group = 'LAUNCH'; Key = 'PreloadToRAMGB'; Label = 'Preload into RAM (GB)'; Type = 'num'; Min = 0; Max = 48; Dec = 0; Step = 1
                 Hint = 'Game files read into memory before start. Leave plenty free for the game.' })
    $rows.Add(@{ Group = 'LAUNCH'; Key = 'VCacheCores'; Label = 'Lock to 3D V-Cache cores'; Type = 'choice'; Values = $yn; Texts = $yn; Hint = 'Only for AMD X3D CPUs with two core groups.' })
    $rows.Add(@{ Group = 'LAUNCH'; Key = 'UniversalSaves'; Label = 'Shared saves for every runtime'; Type = 'choice'; Values = $yn; Texts = @('yes (one save for all builds)', 'no (each build keeps its own)')
                 Hint = 'EasyVI\saves is copied into the build before PLAY and back after; the newer side wins. Backups: EasyVI\backups\saves.' })
    $rows.Add(@{ Group = 'LAUNCH'; Key = 'Ultrawide'; Label = 'Ultrawide at the monitor''s shape (Vodka)'; Type = 'choice'; Values = @('no', 'yes'); Texts = @('no', 'yes (21:9, 32:9 - HUD laid out for it)')
                 Hint = 'Vodka builds only (LARP_ULTRAWIDE). Other larp builds ignore it: use Resolution 3440x1440 there.' })
    $rows.Add(@{ Group = 'LAUNCH'; Key = 'WatchAuto'; Label = 'Port watch checks by itself'; Type = 'choice'; Values = $yn; Texts = $yn
                 Hint = 'Checks GitHub for new builds every 6 hours (the only thing that goes online).' })
    foreach ($o in (Read-LarpSettings (Get-LarpSettingsFile $S.launcher['RuntimeExe']))) {
        $grp = switch ($o.Section) { 'picture' { 'IN GAME (F10)' } 'untested' { 'IN GAME - UNTESTED (F10)' } default { "IN GAME - $("$($o.Section)".ToUpper()) (F10)" } }
        $r = @{ Group = $grp; Key = "game:$($o.Section):$($o.Key)"; Store = 'larpset'; Section = $o.Section; Name = $o.Key; Label = $o.Label; Hint = $o.Hint }
        if ($o.Values) { $r.Type = 'choice'; $r.Values = @($o.Values); $r.Texts = @($o.Values) } else { $r.Type = 'text' }
        $rows.Add($r)
    }
    $rows.Add(@{ Group = 'PATHS'; Key = 'RuntimeExe'; Label = 'Runtime (larp.exe)'; Type = 'path'; Hint = 'Switch builds on the RUNTIMES page instead where you can.' })
    $rows.Add(@{ Group = 'PATHS'; Key = 'RuntimeKind'; Label = 'Build family'; Type = 'choice'; Values = @('auto', 'victory', 'revictory', 'larp'); Texts = @('auto (read the build''s folder)', 'VIctory (EasyVI sets everything)', 'ReVIctory (opens its own launcher)', 'larp (this page edits larp''s own settings)')
                 Hint = 'auto works for larp.exe.' })
    $rows.Add(@{ Group = 'PATHS'; Key = 'GameExe'; Label = 'Game program'; Type = 'path'; Hint = 'The game''s main .exe from your game files.' })
    $rows.Add(@{ Group = 'PATHS'; Key = 'GameDir'; Label = 'Game folder'; Type = 'path'; Hint = 'The folder that holds it.' })
    return $rows.ToArray()
}
function Test-CfgLarp($S) { return ((Get-RuntimeKind $S.launcher['RuntimeExe'] $S.launcher['RuntimeKind']) -eq 'larp') }
# The values each row shows: EasyVI's [launcher], larp's options.ini or larp's settings.ini
function Load-CfgSources($S) {
    $script:cfgIsLarp = Test-CfgLarp $S
    $script:cfgOpts = @{}; $script:cfgLarpVals = @{}; $script:cfgLarpFile = ''
    if (-not $script:cfgIsLarp) { return }
    $exe = $S.launcher['RuntimeExe']
    $script:cfgOpts = Read-LarpOptions $exe
    $script:cfgLarpFile = Get-LarpSettingsFile $exe
    foreach ($o in (Read-LarpSettings $script:cfgLarpFile)) { $script:cfgLarpVals["$($o.Section)|$($o.Key)"] = $o.Value }
}
function Get-CfgStored($d, $L) {
    switch ("$($d.Store)") {
        'larpopt' { return "$($script:cfgOpts[$d.Name])" }
        'larpset' { return "$($script:cfgLarpVals["$($d.Section)|$($d.Name)"])" }
        default   { return "$($L[$d.Key])" }
    }
}

# ---------------------------------------------------------------- page layout
$cfgTop = New-Object System.Windows.Forms.TableLayoutPanel
$cfgTop.Dock = 'Top'; $cfgTop.AutoSize = $true; $cfgTop.ColumnCount = 2; $cfgTop.BackColor = [System.Drawing.Color]::Transparent
[void]$cfgTop.ColumnStyles.Add((New-Object System.Windows.Forms.ColumnStyle('Percent', 100)))
[void]$cfgTop.ColumnStyles.Add((New-Object System.Windows.Forms.ColumnStyle('AutoSize')))
$cfgTitle = New-Object System.Windows.Forms.FlowLayoutPanel
$cfgTitle.FlowDirection = 'TopDown'; $cfgTitle.AutoSize = $true; $cfgTitle.WrapContents = $false; $cfgTitle.BackColor = [System.Drawing.Color]::Transparent
$cfgH = New-Label 'SETTINGS.INI' $fg $fHead; $cfgH.Margin = Pad 4 4 4 2
$cfgState = New-Label 'No changes' $dim $fSmall; $cfgState.Margin = Pad 4 0 4 4
$cfgTitle.Controls.AddRange(@($cfgH, $cfgState))
$cfgBtns = New-Flow; $cfgBtns.WrapContents = $false; $cfgBtns.Anchor = 'Right'
$btnCfgSave = New-Button 'Save changes' $true; $btnCfgUndo = New-Button 'Discard changes'; $btnCfgRaw = New-Button 'Edit as text...'
$cfgBtns.Controls.AddRange(@($btnCfgSave, $btnCfgUndo, $btnCfgRaw))
$cfgTop.Controls.Add($cfgTitle, 0, 0); $cfgTop.Controls.Add($cfgBtns, 1, 0)

$cfgBody = New-Object System.Windows.Forms.Panel
$cfgBody.Dock = 'Top'; $cfgBody.AutoSize = $true; $cfgBody.AutoSizeMode = 'GrowAndShrink'; $cfgBody.BackColor = [System.Drawing.Color]::Transparent
$cfgNote = New-Label ('Watched repositories and runtime builds are kept in their own sections of settings.ini - change those on the WATCH and RUNTIMES pages. ' +
                      'Raw runtime switches live in [extra]: use Edit as text for those.') $dim $fSmall 900
$cfgNote.Dock = 'Top'; $cfgNote.Margin = Pad 4 10 4 0
# Dock=Top: the last added sits on top
$pCfg.Controls.Add($cfgNote); $pCfg.Controls.Add($cfgBody); $pCfg.Controls.Add((Gap 8)); $pCfg.Controls.Add($cfgTop)

$script:cfgOrig = @{}; $script:cfgCtl = @{}; $script:cfgDef = @{}; $script:cfgLbl = @{}; $script:cfgLoading = $false

function Get-CfgValue($key) {
    $d = $script:cfgDef[$key]; $c = $script:cfgCtl[$key]
    if (-not $c) { return '' }
    switch ($d.Type) {
        'choice' { $i = $c.SelectedIndex; if ($i -lt 0) { return $script:cfgOrig[$key] }; return "$($d.Values[$i])" }
        'num'    { if ($d.Dec -gt 0) { return ([double]$c.Value).ToString(('0.' + ('0' * $d.Dec)), [System.Globalization.CultureInfo]::InvariantCulture) }; return "$([int]$c.Value)" }
        default  { return "$($c.Text)".Trim() }
    }
}
function Update-CfgState {
    if ($script:cfgLoading) { return }
    $n = 0
    foreach ($k in $script:cfgCtl.Keys) {
        $changed = (Get-CfgValue $k) -ne "$($script:cfgOrig[$k])"
        if ($changed) { $n++ }
        $l = $script:cfgLbl[$k]
        if ($l) {
            $base = $script:cfgDef[$k].Label
            $l.Text = $(if ($changed) { "$base   - changed" } else { $base })
            $l.ForeColor = $(if ($changed) { $pink } else { $fg })
        }
    }
    $script:cfgDirty = $n
    # each tab shows how many unsaved changes it holds
    $per = @{}
    foreach ($k in $script:cfgCtl.Keys) { if ((Get-CfgValue $k) -ne "$($script:cfgOrig[$k])") { $g = $script:cfgDef[$k].Group; $per[$g] = 1 + [int]$per[$g] } }
    foreach ($g in @($script:cfgTabBtns.Keys)) {
        $t = $(if ($per[$g]) { "$g  ($($per[$g]))" } else { $g })
        if ($script:cfgTabBtns[$g].Text -ne $t) { $script:cfgTabBtns[$g].Text = $t }
    }
    if ($n) { $cfgState.Text = "$n unsaved change$(if ($n -gt 1) { 's' }) - press Save changes"; $cfgState.ForeColor = $amber }
    else { $cfgState.Text = 'No changes'; $cfgState.ForeColor = $dim }
}

# What decides the page's layout: the preset names and any extra [launcher] keys. Values can change
# without a rebuild; only a change here needs one.
function Get-CfgSignature {
    $S = Read-Settings
    $extra = @($S.launcher.Keys | Where-Object { $CfgHidden -notcontains $_ } | Sort-Object)
    $sig = (@($S.presets.Keys) -join '|') + '#' + ($extra -join '|')
    if (Test-CfgLarp $S) {
        $f = Get-LarpSettingsFile $S.launcher['RuntimeExe']
        $sig += '#larp#' + $f + '#' + (@(foreach ($o in (Read-LarpSettings $f)) { "$($o.Section).$($o.Key)" }) -join ',')
    }
    return $sig
}
# Put the file's values into the existing controls (no rebuild, so nothing flickers or smears)
function Sync-ConfigValues {
    $S = Read-Settings; $L = $S.launcher
    Load-CfgSources $S
    $script:cfgLoading = $true
    $ok = $true
    try {
        foreach ($k in @($script:cfgCtl.Keys)) {
            $d = $script:cfgDef[$k]; $c = $script:cfgCtl[$k]; $v = Get-CfgStored $d $L
            switch ($d.Type) {
                'choice' {
                    $i = [array]::IndexOf([object[]]$d.Values, [object]$v)
                    if ($i -lt 0) { if ($v) { $ok = $false } else { $i = 0 } }        # a value the dropdown does not have: rebuild
                    if ($i -ge 0) { if ($c.SelectedIndex -ne $i) { $c.SelectedIndex = $i }; $script:cfgOrig[$k] = "$($d.Values[$i])" }
                }
                'num' {
                    $x = [double]$d.Min; [void][double]::TryParse($v, [System.Globalization.NumberStyles]::Float, [System.Globalization.CultureInfo]::InvariantCulture, [ref]$x)
                    $nv = [decimal][math]::Min([double]$d.Max, [math]::Max([double]$d.Min, $x))
                    if ($c.Value -ne $nv) { $c.Value = $nv }
                    $script:cfgOrig[$k] = Get-CfgValue $k
                }
                default { if ("$($c.Text)" -ne $v) { $c.Text = $v }; $script:cfgOrig[$k] = $v }
            }
        }
    } catch { $ok = $false; Log-Hub "Sync-ConfigValues: $($_.Exception.Message)" }
    $script:cfgLoading = $false
    Update-CfgState
    return $ok
}
# Rebuild only when the layout has to change; otherwise just refresh the values
function Refresh-Config {
    if ((Get-CfgSignature) -ne $script:cfgSig -or -not (Sync-ConfigValues)) { Build-Config }
}
function Build-Config {
    $script:cfgLoading = $true
    try {
        $S = Read-Settings; $L = $S.launcher
        Load-CfgSources $S
        $schema = @(Get-CfgSchema)
        $cfgH.Text = $(if ($script:cfgIsLarp) { 'LARP SETTINGS' } else { 'SETTINGS.INI' })
        $cfgNote.Text = $(if ($script:cfgIsLarp) {
            "IN GAME rows are larp's own settings file ($script:cfgLarpFile). The F10 menu changes the same file, so what you change in game shows here the next time you open this page, and what you save here shows in F10. Close the game before saving IN GAME rows. Other larp switches (LARP_...) go in [extra]: use Edit as text."
        } else {
            'Watched repositories and runtime builds are kept in their own sections of settings.ini - change those on the WATCH and RUNTIMES pages. Raw runtime switches live in [extra]: use Edit as text for those.'
        })
        # any other [launcher] keys get a plain text row, so nothing in the file is hidden (VIctory builds)
        $known = @($schema | ForEach-Object { $_.Key })
        foreach ($k in @($L.Keys | Sort-Object)) {
            if (-not $script:cfgIsLarp -and $known -notcontains $k -and $CfgHidden -notcontains $k) {
                $schema += @{ Group = 'OTHER'; Key = $k; Label = $k; Type = 'text'; Hint = 'Not one of EasyVI''s own settings - kept as it is.' }
            }
        }
        $cfgBody.SuspendLayout()
        foreach ($c in @($cfgBody.Controls)) { $cfgBody.Controls.Remove($c); $c.Dispose() }
        $script:cfgOrig = @{}; $script:cfgCtl = @{}; $script:cfgDef = @{}; $script:cfgLbl = @{}
        $script:cfgCards = [ordered]@{}; $script:cfgTabBtns = [ordered]@{}; $script:cfgTabOf = @{}
        $cards = New-Object System.Collections.Generic.List[object]
        $groups = New-Object System.Collections.Generic.List[string]
        foreach ($d in $schema) { if (-not $groups.Contains($d.Group)) { $groups.Add($d.Group) } }
        foreach ($grp in $groups) {
            $rows = @($schema | Where-Object { $_.Group -eq $grp })
            if (-not $rows.Count) { continue }
            $t = New-Object System.Windows.Forms.TableLayoutPanel
            $t.AutoSize = $true; $t.ColumnCount = 2; $t.Dock = 'Top'; $t.BackColor = [System.Drawing.Color]::Transparent
            [void]$t.ColumnStyles.Add((New-Object System.Windows.Forms.ColumnStyle('Percent', 100)))
            [void]$t.ColumnStyles.Add((New-Object System.Windows.Forms.ColumnStyle('AutoSize')))
            $h = New-Label $grp $fg $fHead; $h.Margin = Pad 4 0 4 10
            $t.Controls.Add($h, 0, 0); $t.SetColumnSpan($h, 2)
            $r = 1
            foreach ($d in $rows) {
                $k = $d.Key; $v = Get-CfgStored $d $L
                $script:cfgOrig[$k] = $v; $script:cfgDef[$k] = $d
                $stack = New-Object System.Windows.Forms.FlowLayoutPanel
                $stack.FlowDirection = 'TopDown'; $stack.AutoSize = $true; $stack.WrapContents = $false
                $stack.BackColor = [System.Drawing.Color]::Transparent; $stack.Margin = Pad 0 4 16 8; $stack.Anchor = 'Left'
                $l1 = New-Label $d.Label $fg $fBold; $l1.Margin = Pad 4 0 4 2
                $l2 = New-Label ($(if ($d.Hint) { $d.Hint } else { ' ' }) + "   [$(if ($d.Name) { $d.Name } else { $k })]") $dim $fSmall 420; $l2.Margin = Pad 4 0 4 0
                $stack.Controls.AddRange(@($l1, $l2))
                $script:cfgLbl[$k] = $l1
                switch ($d.Type) {
                    'choice' {
                        $vals = @($d.Values); $texts = @($d.Texts)
                        if ($v -and $vals -notcontains $v) { $vals += $v; $texts += "$v (as in the file)" }       # keep odd values visible
                        $d.Values = $vals; $d.Texts = $texts
                        $ctl = New-Combo $texts 260
                        $ctl.SelectedIndex = [array]::IndexOf([object[]]$vals, [object]$v)
                        if ($ctl.SelectedIndex -lt 0 -and $vals.Count) { $ctl.SelectedIndex = 0; $script:cfgOrig[$k] = "$($vals[0])" }   # missing in file: first value
                        $ctl.Add_SelectedIndexChanged({ Update-CfgState })
                    }
                    'num' {
                        $ctl = New-Num $d.Min $d.Max $d.Dec $d.Step
                        $x = [double]$d.Min; [void][double]::TryParse($v, [System.Globalization.NumberStyles]::Float, [System.Globalization.CultureInfo]::InvariantCulture, [ref]$x)
                        $ctl.Value = [decimal][math]::Min([double]$d.Max, [math]::Max([double]$d.Min, $x))
                        $script:cfgOrig[$k] = $(if ($d.Dec -gt 0) { ([double]$ctl.Value).ToString(('0.' + ('0' * $d.Dec)), [System.Globalization.CultureInfo]::InvariantCulture) } else { "$([int]$ctl.Value)" })
                        $ctl.Add_ValueChanged({ Update-CfgState })
                    }
                    default {
                        $ctl = New-Field; $ctl.Dock = 'None'; $ctl.Width = 460; $ctl.Text = $v
                        if ($script:Fancy) { $ctl.Box.Add_TextChanged({ Update-CfgState }) } else { $ctl.Add_TextChanged({ Update-CfgState }) }
                    }
                }
                $ctl.Anchor = 'Right'
                $t.Controls.Add($stack, 0, $r); $t.Controls.Add($ctl, 1, $r); $r++
                $script:cfgCtl[$k] = $ctl
            }
            if ($grp -eq 'GAME') {                                   # saved presets: make one from these settings, or delete one
                $pb = New-Flow; $pb.WrapContents = $false; $pb.Margin = Pad 0 6 0 0
                $b1 = New-Button 'Save as preset...'; $b2 = New-Button 'Delete preset'
                $cur = "$($L['Profile'])"
                $b2.Enabled = -not ($BuiltinPresets.Contains($cur.ToLower()) -or $cur -eq 'custom' -or -not $cur)
                $b1.Add_Click({ Cfg-SavePreset }); $b2.Add_Click({ Cfg-DeletePreset })
                $pb.Controls.AddRange(@($b1, $b2))
                $t.Controls.Add($pb, 0, $r); $t.SetColumnSpan($pb, 2); $r++
            }
            $card = New-Card; $card.Dock = 'Top'; $card.AutoSize = $true; $card.AutoSizeMode = 'GrowAndShrink'; $card.Margin = Pad 0 0 0 16
            $card.Controls.Add($t)
            $cards.Add($card)
            $script:cfgCards[$grp] = $card
        }
        # Tabs: one button per group; only the chosen group's card is shown
        $tabs = New-Flow; $tabs.WrapContents = $true; $tabs.Dock = 'Top'; $tabs.AutoSize = $true
        $tabs.BackColor = [System.Drawing.Color]::Transparent
        foreach ($g in @($script:cfgCards.Keys)) {
            $tb = New-Button $g
            $tb.Add_Click({ param($s, $e) Show-CfgTab $script:cfgTabOf[$s] })
            $script:cfgTabBtns[$g] = $tb; $script:cfgTabOf[$tb] = $g
            $tabs.Controls.Add($tb)
        }
        # Dock=Top stacks the last added on top: cards first, then a gap, then the tabs above them
        for ($i = $cards.Count - 1; $i -ge 0; $i--) { $cfgBody.Controls.Add($cards[$i]) }
        $cfgBody.Controls.Add((Gap 12))
        $cfgBody.Controls.Add($tabs)
        Show-CfgTab $script:cfgTab
        $cfgBody.ResumeLayout()
        if ($script:Fancy) { try { [EasyVI.UI.GridLook]::Buffer($cfgBody) } catch { } }     # new controls: less flicker
        $script:cfgSig = Get-CfgSignature
    } catch { Log-Hub "Build-Config: $($_.Exception.Message)" }
    $script:cfgLoading = $false
    Update-CfgState
    # a fresh set of controls: draw the whole page again so nothing old is left on screen
    try { $pCfg.Invalidate($true); $pCfg.Update() } catch { }
}

# Show one group's card and light up its tab (the choice is kept while the hub is open)
function Set-CfgTabLook($b, $on) {
    if ($b -is [System.Windows.Forms.Button]) {
        if ($on) { $b.BackColor = $pink; $b.ForeColor = $white; $b.FlatAppearance.BorderColor = $pink }
        else { $b.BackColor = $panel2; $b.ForeColor = $fg; $b.FlatAppearance.BorderColor = $line }
    } else { try { $b.Accent = [bool]$on; $b.Invalidate() } catch { } }
}
function Show-CfgTab($grp) {
    if (-not $script:cfgCards -or -not $script:cfgCards.Count) { return }
    if (-not $grp -or -not $script:cfgCards.Contains($grp)) { $grp = @($script:cfgCards.Keys)[0] }
    $script:cfgTab = $grp
    $cfgBody.SuspendLayout()
    foreach ($g in @($script:cfgCards.Keys)) { $script:cfgCards[$g].Visible = ($g -eq $grp) }
    foreach ($g in @($script:cfgTabBtns.Keys)) { Set-CfgTabLook $script:cfgTabBtns[$g] ($g -eq $grp) }
    $cfgBody.ResumeLayout()
    try { $pCfg.Invalidate($true); $pCfg.Update() } catch { }
}

function Save-Config {
    $n = 0; $larpCh = @{}; $exe = (Read-Settings).launcher['RuntimeExe']; $larpSkipped = 0
    foreach ($k in @($script:cfgCtl.Keys)) {
        $v = Get-CfgValue $k
        if ($v -eq "$($script:cfgOrig[$k])") { continue }
        $d = $script:cfgDef[$k]
        switch ("$($d.Store)") {
            'larpopt' { Save-LarpOption $exe $d.Name $v; $n++ }
            'larpset' { $larpCh["$($d.Section)|$($d.Name)"] = $v }
            default   { Set-Setting $k $v; $n++ }
        }
    }
    if ($larpCh.Count) {
        # larp rewrites its settings.ini whenever F10 changes something, so do not write it under a running game
        if (@(Get-GameProcess | Where-Object { $_.ProcessName -in 'larp', 'vodka' }).Count) {
            $larpSkipped = $larpCh.Count
            [void][System.Windows.Forms.MessageBox]::Show("The game is running, and larp rewrites its settings file whenever F10 changes something. The $larpSkipped IN GAME change(s) were not saved: change them in F10 now, or close the game and save them here.", 'EasyVI')
        } else {
            try { $n += Save-LarpSettings $script:cfgLarpFile $larpCh } catch { Log-Hub "CONFIG page: larp settings: $($_.Exception.Message)" }
        }
    }
    if (-not $n) { if ($larpSkipped) { Refresh-Config }; return }
    # a built-in preset chosen here writes its values too, the same as on the PLAY page
    $p = $(if ($script:cfgCtl.Contains('Profile')) { Get-CfgValue 'Profile' } else { "$($script:cfgOrig['Profile'])" })
    if (-not $script:cfgCtl.Contains('Profile')) { }
    elseif ($p -ne "$($script:cfgOrig['Profile'])") {
        $vals = Get-PresetValues $p
        if ($vals) { foreach ($k in $vals.Keys) { if ($PresetKeys -contains $k) { Set-Setting $k $vals[$k] } } }
    } else {
        # A built-in preset sets console, DLSS and resolution at every launch. If one of those was
        # changed by hand, switch to 'custom' so the choice is kept instead of being overridden.
        $pn = "$p".Trim().ToLower()
        if ($BuiltinPresets.Contains($pn)) {
            $bp = $BuiltinPresets[$pn]
            $over = @(foreach ($k in 'DLSS', 'SeriesS', 'Resolution') {
                if ($script:cfgCtl.Contains($k) -and $bp.Contains($k) -and "$(Get-CfgValue $k)" -ne "$($bp[$k])") { $k } })
            if ($over.Count) {
                Set-Setting 'Profile' 'custom'
                Log-Hub "CONFIG page: $($over -join ', ') changed by hand - preset '$p' switched to custom so it is kept"
                $script:cfgToCustom = $true
            }
        }
    }
    Log-Hub "CONFIG page: saved $n change(s)"
    try { Load-Ui; Fill-Runtimes; Fill-Mods } catch { Log-Hub "After CONFIG save: $($_.Exception.Message)" }
    if ($script:ExtrasOk) { try { $chkWAuto.Checked = ((Read-Settings).launcher['WatchAuto'] -eq 'yes') } catch { } }
    Refresh-Config
    $cfgState.Text = "Saved $n change$(if ($n -gt 1) { 's' }) at $(Get-Date -Format 'HH:mm')" + $(if ($script:cfgToCustom) { ' - preset is now custom' } else { '' }); $cfgState.ForeColor = $green
    $script:cfgToCustom = $false
}
function Cfg-SavePreset {
    if ($script:cfgDirty) { Save-Config }                     # the preset is made from saved settings
    $name = Clean-Name (Ask-Text 'Name for this preset (it stores console, DLSS, resolution, ray tracing, HDR and FPS cap):' 'My preset')
    if (-not $name) { return }
    if ($BuiltinPresets.Contains($name.ToLower()) -or $name -eq 'custom') {
        [void][System.Windows.Forms.MessageBox]::Show("'$name' is a built-in preset name. Pick another name.", 'EasyVI'); return
    }
    $S = Read-Settings; $L = $S.launcher
    $map = [ordered]@{}; foreach ($k in $S.presets.Keys) { $map[$k] = $S.presets[$k] }
    $defaults = @{ DLSS = 'balanced'; SeriesS = 'no'; Resolution = '1440'; RayTracing = 'off'; HDR = 'no'; FPSCap = '0' }
    $vals = [ordered]@{}; foreach ($k in $PresetKeys) { $vals[$k] = $(if ($L[$k]) { "$($L[$k])" } else { $defaults[$k] }) }
    $map[$name] = ConvertTo-PresetText $vals
    Save-Section 'presets' $map 'Saved graphics presets: Name=Key:value;Key:value (managed by the CONFIG page)'
    Set-Setting 'Profile' $name
    try { Load-Ui } catch { }
    Build-Config
    $cfgState.Text = "Saved the preset '$name'"; $cfgState.ForeColor = $green
}
function Cfg-DeletePreset {
    $S = Read-Settings; $name = "$($S.launcher['Profile'])"
    if (-not $S.presets.Contains($name)) { return }
    if ([System.Windows.Forms.MessageBox]::Show("Delete the preset '$name'?", 'EasyVI', 'YesNo') -ne 'Yes') { return }
    $map = [ordered]@{}; foreach ($k in $S.presets.Keys) { if ($k -ne $name) { $map[$k] = $S.presets[$k] } }
    Save-Section 'presets' $map 'Saved graphics presets: Name=Key:value;Key:value (managed by the CONFIG page)'
    Set-Setting 'Profile' 'custom'
    try { Load-Ui } catch { }
    Build-Config
}
$btnCfgSave.Add_Click({ Save-Config })
$btnCfgUndo.Add_Click({ Refresh-Config })
$btnCfgRaw.Add_Click({
    if ($script:cfgDirty) {
        if ([System.Windows.Forms.MessageBox]::Show('You have unsaved changes on this page. Throw them away and edit the file as text?', 'EasyVI', 'YesNo') -ne 'Yes') { return }
    }
    Show-SettingsEditor
    Refresh-Config
})
# Coming back to the page shows what other pages changed, unless you are in the middle of editing
function Show-Config { if (-not $script:cfgDirty) { Refresh-Config } }
$script:cfgDirty = 0
Build-Config
