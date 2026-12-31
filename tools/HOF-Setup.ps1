<#
Hearts of Frames V setup. Close the game and launcher first.

  Add the mod to your launcher:
    powershell -ExecutionPolicy Bypass -File .\tools\HOF-Setup.ps1 -Install

  Apply the smoothness settings (your old settings are backed up first):
    powershell -ExecutionPolicy Bypass -File .\tools\HOF-Setup.ps1 -Settings -Resolution 2560x1440 -RefreshRate 240

  Same, plus a plainer map for the highest frame rate (no trees, city sprawl, weather, bloom or shadows):
    powershell -ExecutionPolicy Bypass -File .\tools\HOF-Setup.ps1 -Settings -MaxFps

  Put the old settings back:
    powershell -ExecutionPolicy Bypass -File .\tools\HOF-Setup.ps1 -Restore
#>
param(
    [switch]$Install,
    [switch]$Settings,
    [switch]$Restore,
    [switch]$MaxFps,
    [ValidatePattern('^(\d{3,5}x\d{3,5})?$')][string]$Resolution = '',
    [ValidateRange(0, 1000)][int]$RefreshRate = 0,
    [ValidateSet(0, 2, 4, 8)][int]$Msaa = 4,
    [ValidateRange(30, 1000)][int]$FpsCap = 1000,
    [string]$UserDir = (Join-Path ([Environment]::GetFolderPath('MyDocuments')) 'Paradox Interactive\Hearts of Iron IV')
)
$ErrorActionPreference = 'Stop'
$utf8 = New-Object System.Text.UTF8Encoding($false)

if (-not ($Install -or $Settings -or $Restore)) { Get-Content $PSCommandPath -TotalCount 14 | Select-Object -Skip 1; return }
if ($MaxFps -and -not $Settings) { throw 'Use -MaxFps together with -Settings.' }
if ($Settings -and $Restore) { throw 'Use -Settings or -Restore, not both.' }
if (-not (Test-Path -LiteralPath $UserDir)) { throw "HOI4 user folder not found: $UserDir" }
if (Get-Process -Name 'hoi4' -ErrorAction SilentlyContinue) { throw 'Close Hearts of Iron IV first, or it will overwrite these changes.' }

$settingsFile = Join-Path $UserDir 'settings.txt'
$pdxFile      = Join-Path $UserDir 'pdx_settings.txt'
$files        = @($settingsFile, $pdxFile)

function Set-Value([string]$text, [string]$pattern, [string]$value, [string]$label) {
    $rx = New-Object System.Text.RegularExpressions.Regex($pattern)
    $m = $rx.Match($text)
    if (-not $m.Success) { Write-Warning "$label not found, skipped"; return $text }
    $g = $m.Groups['v']
    if ($g.Value -ne $value) { Write-Host ("  {0}: {1} -> {2}" -f $label, $g.Value, $value) }
    return $text.Substring(0, $g.Index) + $value + $text.Substring($g.Index + $g.Length)
}

if ($Install) {
    $modPath = (Resolve-Path (Join-Path $PSScriptRoot '..\hearts_of_frames')).Path
    $desc = [IO.File]::ReadAllText((Join-Path $modPath 'descriptor.mod')).TrimEnd()
    $desc += "`npath=`"" + $modPath.Replace('\', '/') + "`"`n"
    $target = Join-Path (Join-Path $UserDir 'mod') 'hearts_of_frames.mod'
    [IO.File]::WriteAllText($target, $desc, $utf8)
    Write-Host "Installed: $target"
    Write-Host 'Now enable "Hearts of Frames V" in your launcher playset.'
}

if ($Settings) {
    foreach ($f in $files) {
        if (-not (Test-Path -LiteralPath $f)) { throw "Missing $f. Start the game once, then run this again." }
    }
    foreach ($f in $files) {
        # Keep the first backup: it is the only one that holds your original settings.
        if (-not (Test-Path -LiteralPath "$f.hof-backup")) { Copy-Item -LiteralPath $f -Destination "$f.hof-backup" }
    }
    Write-Host 'Changing:'
    $s = [IO.File]::ReadAllText($settingsFile)
    $p = [IO.File]::ReadAllText($pdxFile)
    $s = Set-Value $s '(?m)^\s*vsync=(?<v>\w+)' 'no' 'vsync'
    $p = Set-Value $p '"vsync"=\{\s*enabled=(?<v>\w+)' 'no' 'vsync (launcher)'
    # HOI4 ships with a hidden 75 FPS cap. A value this high switches it off.
    $s = Set-Value $s '(?m)^\s*max_refresh_rate=(?<v>\d+)' "$FpsCap" 'FPS cap'
    $s = Set-Value $s '(?m)^\s*multi_sampling=(?<v>\d+)' "$Msaa" 'anti-aliasing'
    $s = Set-Value $s '(?m)^\s*draw_water_reflections=(?<v>\w+)' 'no' 'water reflections'
    if ($MaxFps) {
        foreach ($k in 'draw_trees', 'draw_citysprawl', 'draw_weather_effects', 'draw_bloom', 'draw_shadows', 'draw_postfx') {
            $s = Set-Value $s "(?m)^\s*$k=(?<v>\w+)" 'no' $k
        }
    }
    if ($RefreshRate -gt 0) { $s = Set-Value $s '(?m)^\s*refreshRate=(?<v>\d+)' "$RefreshRate" 'refresh rate' }
    if ($Resolution) {
        $w, $h = $Resolution.Split('x')
        $s = Set-Value $s '(?m)^\s*size=\{ x=(?<v>\d+)' $w 'width'
        $s = Set-Value $s '(?m)^\s*size=\{ x=\d+ y=(?<v>\d+)' $h 'height'
        $p = Set-Value $p '"fullscreen_resolution"=\{\s*value="(?<v>[^"]*)"' $Resolution 'resolution (launcher)'
    }
    [IO.File]::WriteAllText($settingsFile, $s, $utf8)
    [IO.File]::WriteAllText($pdxFile, $p, $utf8)
    Write-Host 'Done. Undo any time with -Restore.'
}

if ($Restore) {
    foreach ($f in $files) {
        if (Test-Path -LiteralPath "$f.hof-backup") {
            Copy-Item -LiteralPath "$f.hof-backup" -Destination $f -Force
            Remove-Item -LiteralPath "$f.hof-backup" -Force
            Write-Host "Restored $f"
        } else { Write-Warning "No backup for $f" }
    }
}
