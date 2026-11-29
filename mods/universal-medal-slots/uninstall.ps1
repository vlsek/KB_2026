# KB_2026 universal-medal-slots uninstaller: medal slots back to type mslot only.
param([Parameter(Mandatory=$true)][string]$GameDir)
$ErrorActionPreference = 'Stop'
$hf  = Join-Path $GameDir 'sessions\base\ses\hero.txt'
$enc = [Text.Encoding]::GetEncoding(28591)
$ALL = 'weapon,shield,boots,artefact,regalia,helmet,belt,armor,mslot'
$h = $enc.GetString([IO.File]::ReadAllBytes($hf))
$h = [regex]::Replace($h, '(?m)^([ \t]*)(1[3-9]|2[0-9]|3[0-9]|4[0-2])=' + [regex]::Escape($ALL) + '([ \t]*\r?)$', '$1$2=mslot$3')
$h = [regex]::Replace($h, '(?m)\r?\n[ \t]*' + [regex]::Escape($ALL) + '=inventory_slot_bg8\.png/hero_slot_mslot', '')
[IO.File]::WriteAllBytes($hf, $enc.GetBytes($h))
Write-Host 'hero.txt: medal slots are type mslot again'
