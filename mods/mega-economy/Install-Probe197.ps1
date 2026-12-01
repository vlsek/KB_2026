# KB_2026 probe 197 (Claude): edit price of simple_belt in the loose items.txt (3000 -> 777777) + install the Master submod 197.
# Only on the TEST COPY, game closed.  Install:  .\Install-Probe197.ps1 -GameDir "<copy>\KB The Legend EE"
# Undo: same with -Uninstall (restores items.txt from items.txt.kb197.bak, removes the .kfs)
param([Parameter(Mandatory=$true)][string]$GameDir, [switch]$Uninstall)
$ErrorActionPreference = 'Stop'
$enc = [Text.Encoding]::GetEncoding(28591)
$items = Join-Path $GameDir 'sessions\base\ses\items.txt'
$bak = $items + '.kb197.bak'
$kfsName = 'mod_17_master_197_edit_probe.kfs'
$dst = Join-Path $GameDir ('data\mods\' + $kfsName)
if ($Uninstall) {
  if (Test-Path -LiteralPath $bak) { Copy-Item -LiteralPath $bak -Destination $items -Force; Remove-Item -LiteralPath $bak; Write-Host 'items.txt restored' } else { Write-Host 'no backup, items.txt untouched' }
  if (Test-Path -LiteralPath $dst) { Remove-Item -LiteralPath $dst; Write-Host 'kfs removed' }
  return
}
if (-not (Test-Path -LiteralPath $items)) { throw "items.txt not found: $items (wrong -GameDir?)" }
$src = Join-Path $PSScriptRoot ('out\' + $kfsName)
if (-not (Test-Path -LiteralPath $src)) { throw "Build first: python mods\mega-economy\build_probe197.py ($src not found)" }
$t = $enc.GetString([IO.File]::ReadAllBytes($items))
$re = '(?m)^(simple_belt[ \t]*\{(?:(?!^\}).)*?^  price=)(\d+)'
$ms = [regex]::Matches($t, $re, 'Singleline')
if ($ms.Count -ne 1) { throw "simple_belt price line: expected 1 match, found $($ms.Count). Nothing changed." }
if (-not (Test-Path -LiteralPath $bak)) { Copy-Item -LiteralPath $items -Destination $bak }
$new = [regex]::Replace($t, $re, '${1}777777', 'Singleline')
[IO.File]::WriteAllBytes($items, $enc.GetBytes($new))
Copy-Item -LiteralPath $src -Destination $dst -Force
Write-Host ('items.txt: simple_belt price ' + $ms[0].Groups[2].Value + ' -> 777777; installed ' + $kfsName)
Write-Host 'Now: NEW game, any one battle -> a window "KB197 PROBE" appears after it. Send its text.'
