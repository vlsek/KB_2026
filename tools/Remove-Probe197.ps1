# KB_2026 Remove-Probe197 (agent 5): removes the test leftovers of probe 197: simple_belt price 777777 -> 3000 (original) in sessions\base\ses\items.txt
# and deletes data\mods\mod_17_master_197_edit_probe.kfs (the "KB197 PROBE" window after a battle). Only these two things; the rest of items.txt is not touched
# (unlike Install-Probe197 -Uninstall, which would restore a whole old copy of items.txt). Game closed, TEST COPY.
#   powershell -ExecutionPolicy Bypass -File ".\Remove-Probe197.ps1" -GameDir "C:\Users\NewHero\Desktop\KB_test_copy\KB The Legend EE"
param([Parameter(Mandatory=$true)][string]$GameDir, [int]$Price = 3000)
$ErrorActionPreference = 'Stop'
$enc = [Text.Encoding]::GetEncoding(28591)
$items = Join-Path $GameDir 'sessions\base\ses\items.txt'
if (-not (Test-Path -LiteralPath $items)) { throw "items.txt not found: $items (wrong -GameDir?)" }
$t = $enc.GetString([IO.File]::ReadAllBytes($items))
$re = '(?m)^(simple_belt[ \t]*\{(?:(?!^\}).)*?^  price=)(\d+)'
$ms = [regex]::Matches($t, $re, 'Singleline')
if ($ms.Count -ne 1) { throw "simple_belt price line: expected 1 match, found $($ms.Count). Nothing changed." }
$cur = $ms[0].Groups[2].Value
if ($cur -eq "$Price") { Write-Host "simple_belt price is already $Price" }
else {
  $b = $items + '.kb197rm.bak'; if (-not (Test-Path -LiteralPath $b)) { Copy-Item -LiteralPath $items -Destination $b; Write-Host "backup: $b" }
  [IO.File]::WriteAllBytes($items, $enc.GetBytes([regex]::Replace($t, $re, ('${1}' + $Price), 'Singleline')))
  Write-Host "simple_belt price: $cur -> $Price"
}
$k = Join-Path $GameDir 'data\mods\mod_17_master_197_edit_probe.kfs'
if (Test-Path -LiteralPath $k) { Remove-Item -LiteralPath $k; Write-Host "removed: $k" } else { Write-Host 'probe kfs not installed' }
Write-Host 'Done. NEW game is not required (price is read from items.txt).'
