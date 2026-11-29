# KB_2026 medal-types: undo. Slots and tooltip key go back to "mslot", medal items back to propbits=mslot.
# Needs the state file written by install.ps1. Game closed.   .\uninstall.ps1 -GameDir "C:\...\KB The Legend EE"
param([Parameter(Mandatory=$true)][string]$GameDir)
$ErrorActionPreference = 'Stop'
$latin = [Text.Encoding]::GetEncoding(28591)
$ses = Join-Path $GameDir 'sessions\base\ses'
$state = Join-Path $ses 'kb2026_medal_types.txt'
if (-not (Test-Path -LiteralPath $state)) { throw 'No state file (kb2026_medal_types.txt): medal-types is not installed. Nothing changed.' }
$st = Get-Content -LiteralPath $state
$types = ($st | Where-Object { $_ -like 'types=*' } | Select-Object -First 1) -replace '^types=',''
$medal = ($st | Where-Object { $_ -like 'medal=*' } | Select-Object -First 1) -replace '^medal=',''
$hero = Join-Path $ses 'hero.txt'
$h = $latin.GetString([IO.File]::ReadAllBytes($hero))
$e = [regex]::Escape($types)
$h = [regex]::Replace($h, '(?m)^([ \t]*)(1[3-9]|[23][0-9]|4[0-2])=' + $e + '([ \t]*\r?)$', '${1}${2}=mslot${3}')
$h = [regex]::Replace($h, '(?m)^([ \t]*)' + $e + '(=inventory_slot_bg\d+\.png/hero_slot_mslot)([ \t]*\r?)$', '${1}mslot${2}${3}')
[IO.File]::WriteAllBytes($hero, $latin.GetBytes($h)); Write-Host 'hero.txt: slots and tooltip key back to mslot'
foreach ($p in @((Join-Path $ses 'items.txt'), (Join-Path $ses 'items_kb26_medals.txt'))) {
  if (-not (Test-Path -LiteralPath $p)) { continue }
  $lines = [regex]::Split($latin.GetString([IO.File]::ReadAllBytes($p)), "`r`n")
  $name = ''; $n = 0
  for ($i = 0; $i -lt $lines.Count; $i++) {
    $ln = $lines[$i]
    if ($ln -match '^([A-Za-z0-9_]+) \{\s*$') { $name = $Matches[1]; continue }
    if ($ln -match '^\}\s*$') { $name = ''; continue }
    if ($name -and (($name -like 'kb26*') -or ($name -like 'medal_test*')) -and ($ln -match '^(\s*)propbits=(.+?)\s*$') -and $Matches[2] -eq $medal) { $lines[$i] = $Matches[1] + 'propbits=mslot'; $n++ }
  }
  if ($n -gt 0) { [IO.File]::WriteAllBytes($p, $latin.GetBytes(($lines -join "`r`n"))); Write-Host "$([IO.Path]::GetFileName($p)): $n medal items back to propbits=mslot" }
}
Remove-Item -LiteralPath $state
Write-Host 'Done. Start a NEW game. (Backups *.kb2026mtype.bak left in place.)'
