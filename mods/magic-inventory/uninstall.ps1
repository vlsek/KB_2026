# KB_2026 magic-inventory uninstaller. Removes slots 43..72 lines, texts, panel; restores the previous hero_3360x945.ui.
param([Parameter(Mandatory=$true)][string]$GameDir)
$ErrorActionPreference = 'Stop'
$hf  = Join-Path $GameDir 'sessions\base\ses\hero.txt'
$mod = Join-Path $GameDir 'data\mods\32_9-nsf'
$lng = Join-Path $GameDir 'sessions\base\loc_ses\rus\rus_hero.lng'
$enc = [Text.Encoding]::GetEncoding(28591)
$h = $enc.GetString([IO.File]::ReadAllBytes($hf))
$h = [regex]::Replace($h, '(?m)^[ \t]*(4[3-9]|[5-6][0-9]|7[0-2])=weapon,shield,boots,artefact,regalia,helmet,belt,armor\r?\n', '')
$h = [regex]::Replace($h, '(?m)^[ \t]*weapon,shield,boots,artefact,regalia,helmet,belt,armor=inventory_slot_bg8\.png/hero_slot_magic\r?\n', '')
[IO.File]::WriteAllBytes($hf, $enc.GetBytes($h))
Write-Host 'hero.txt: magic slots removed'
$MB = '//==== kb2026 magic-inventory begin'; $ME = '//==== kb2026 magic-inventory end'
$lt = [Text.Encoding]::Unicode.GetString([IO.File]::ReadAllBytes($lng))
$i = $lt.IndexOf($MB)
if ($i -ge 0) { $j = $lt.IndexOf($ME, $i); if ($j -ge 0) { $lt = $lt.Remove($i, ($j + $ME.Length) - $i).TrimEnd("`r","`n") + "`r`n"; [IO.File]::WriteAllBytes($lng, [Text.Encoding]::Unicode.GetBytes($lt)); Write-Host 'rus_hero.lng: block removed' } }
$ui = Join-Path $mod 'hero_3360x945.ui'
if (Test-Path ($ui + '.kb2026mag.bak')) { Copy-Item ($ui + '.kb2026mag.bak') $ui -Force; Remove-Item ($ui + '.kb2026mag.bak'); Write-Host 'hero_3360x945.ui restored' }
Remove-Item (Join-Path $mod 'magic_bg.png') -ErrorAction SilentlyContinue
Write-Host 'magic-inventory removed. Existing saves may hold items in these slots: load an older save or re-equip.'
