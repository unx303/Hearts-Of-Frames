<#
Measures simulation speed and the regular freezes from the game's own log.
No overlay or extra mod needed.

  1. Load the same save each time, set speed 5 and let six or more in-game months pass.
     Short pauses are fine: any day that takes over 4 seconds is ignored.
  2. Quit, then run this BEFORE starting the game again, because the game wipes the log:
       powershell -ExecutionPolicy Bypass -File .\tools\HOF-Bench.ps1 -Label "with mod"
  3. Compare the rows in bench-results.csv. Lower is better everywhere except days per second.

It needs at least one log line per game day. Millennium Dawn writes plenty, plain vanilla fewer.
#>
param(
    [string]$Label = 'run',
    [string]$Log = (Join-Path ([Environment]::GetFolderPath('MyDocuments')) 'Paradox Interactive\Hearts of Iron IV\logs\game.log'),
    [string]$Out = (Join-Path $PSScriptRoot '..\bench-results.csv'),
    [int]$PauseSeconds = 4
)
$ErrorActionPreference = 'Stop'
$ci = [Globalization.CultureInfo]::InvariantCulture
$rx = [regex]'^\[(\d\d):(\d\d):(\d\d)\]\[(\d{1,4})\.(\d\d?)\.(\d\d?)\.(\d\d?)\]'

# When was each game day first seen, in real seconds? A loaded save starts a new list.
$sessions = New-Object System.Collections.ArrayList
$days = New-Object System.Collections.ArrayList
$shift = 0; $lastClock = -1; $lastDay = $null
$fs = New-Object IO.FileStream($Log, [IO.FileMode]::Open, [IO.FileAccess]::Read, [IO.FileShare]::ReadWrite)
$reader = New-Object IO.StreamReader($fs)
try {
    while ($null -ne ($line = $reader.ReadLine())) {
        $m = $rx.Match($line)
        if (-not $m.Success) { continue }
        $g = $m.Groups
        $clock = [int]$g[1].Value * 3600 + [int]$g[2].Value * 60 + [int]$g[3].Value
        if ($clock -lt $lastClock) { $shift += 86400 }     # passed midnight
        $lastClock = $clock
        try { $day = New-Object DateTime([int]$g[4].Value, [int]$g[5].Value, [int]$g[6].Value) } catch { continue }
        if ($day -eq $lastDay) { continue }
        if ($null -ne $lastDay -and ($day -lt $lastDay -or ($day - $lastDay).TotalDays -gt 60)) {
            [void]$sessions.Add($days); $days = New-Object System.Collections.ArrayList
        }
        [void]$days.Add([pscustomobject]@{ Day = $day; At = $clock + $shift })
        $lastDay = $day
    }
} finally { $reader.Dispose() }
[void]$sessions.Add($days)

$all = New-Object System.Collections.ArrayList; $skipped = 0
foreach ($s in $sessions) {
    for ($i = 0; $i -lt $s.Count - 1; $i++) {
        if (($s[$i + 1].Day - $s[$i].Day).TotalDays -ne 1) { continue }
        $sec = $s[$i + 1].At - $s[$i].At
        if ($sec -gt $PauseSeconds) { $skipped++; continue }
        [void]$all.Add([pscustomobject]@{ Day = $s[$i].Day; Sec = $sec })
    }
}
if ($all.Count -lt 90) { Write-Warning "Only $($all.Count) usable game days. Play at least three months, then try again."; exit 1 }

function Mean($rows) { if (@($rows).Count) { (@($rows) | Measure-Object -Property Sec -Average).Average } else { 0 } }
$first    = @($all | Where-Object { $_.Day.Day -eq 1 })
$rest     = @($all | Where-Object { $_.Day.Day -ne 1 })
$avg      = Mean $all
$byWeek   = 0..6 | ForEach-Object { $w = $_; [pscustomobject]@{ Name = [DayOfWeek]$w; Sec = (Mean @($rest | Where-Object { [int]$_.Day.DayOfWeek -eq $w })) } }
$slowest  = $byWeek | Sort-Object Sec -Descending | Select-Object -First 1
$weekly   = $slowest.Sec - (Mean @($rest | Where-Object { $_.Day.DayOfWeek -ne $slowest.Name }))
$monthly  = (Mean $first) - (Mean $rest)
$f = { param($n, $p) $n.ToString($p, $ci) }

"$Label"
"  Speed            {0} days per second ({1} s per day, {2} ms per game hour)" -f (& $f (1 / $avg) '0.00'), (& $f $avg '0.00'), (& $f ($avg / 24 * 1000) '0')
"  Weekly freeze    {0} s extra, on {1}s" -f (& $f $weekly '0.00'), $slowest.Name
"  Monthly freeze   {0} s extra, on the 1st" -f (& $f $monthly '0.00')
"  Based on         {0} game days, {1} skipped as pauses" -f $all.Count, $skipped

[pscustomobject]@{
    When = (Get-Date).ToString('yyyy-MM-dd HH:mm', $ci); Label = $Label; GameDays = $all.Count
    From = ($all | Select-Object -First 1).Day.ToString('yyyy-MM-dd', $ci); To = ($all | Select-Object -Last 1).Day.ToString('yyyy-MM-dd', $ci)
    DaysPerSecond = (& $f (1 / $avg) '0.000'); MsPerGameHour = (& $f ($avg / 24 * 1000) '0.0')
    WeeklyFreezeSec = (& $f $weekly '0.00'); MonthlyFreezeSec = (& $f $monthly '0.00')
} | Export-Csv -Path $Out -Append -NoTypeInformation -Encoding UTF8
