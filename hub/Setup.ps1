# EasyVI - builds EasyVI.exe from hub\EasyVI.cs with Windows' own C# compiler (nothing is
# downloaded), then starts it. Only needed when EasyVI.exe is missing (the release zip has it):
#   powershell -NoProfile -ExecutionPolicy Bypass -File hub\Setup.ps1
# After that, EasyVI.exe is all you need and it rebuilds itself when EasyVI.cs changes. ASCII only.
$Root = Split-Path -Parent $PSScriptRoot
$cs  = Join-Path $PSScriptRoot 'EasyVI.cs'
$ico = Join-Path $PSScriptRoot 'EasyVI.ico'
$exe = Join-Path $Root 'EasyVI.exe'
if (-not (Test-Path -LiteralPath $exe)) {
    $csc = Join-Path $env:WINDIR 'Microsoft.NET\Framework64\v4.0.30319\csc.exe'
    if (-not (Test-Path -LiteralPath $csc)) { $csc = Join-Path $env:WINDIR 'Microsoft.NET\Framework\v4.0.30319\csc.exe' }
    if (-not (Test-Path -LiteralPath $csc)) { Write-Host 'Windows'' C# compiler (.NET Framework 4) was not found.' -ForegroundColor Red; Read-Host 'Press Enter to close'; exit 1 }
    Write-Host 'Building EasyVI.exe ...'
    $out = & $csc /nologo /target:winexe /optimize+ "/win32icon:$ico" /reference:System.Windows.Forms.dll "/out:$exe" $cs 2>&1 | Out-String
    if (-not (Test-Path -LiteralPath $exe)) {
        Write-Host $out
        Write-Host 'EasyVI.exe could not be built (details above).' -ForegroundColor Red
        Read-Host 'Press Enter to close'; exit 1
    }
}
Start-Process -FilePath $exe -WorkingDirectory $Root
