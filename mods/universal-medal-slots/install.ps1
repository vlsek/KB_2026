# KB_2026 universal-medal-slots (agent 1): medal slots 13..42 accept ANY wearable item (and medals), not only type mslot.
# Run after medal-slots (and optionally magic-inventory). Game closed. ADMIN if the game is in Program Files. Undo: uninstall.ps1
# Hover text of an empty slot still comes from slot_bgs (hero_slot_mslot = "Medal").
param([Parameter(Mandatory=$true)][string]$GameDir)
$ErrorActionPreference = 'Stop'
$hf  = Join-Path $GameDir 'sessions\base\ses\hero.txt'
$enc = [Text.Encoding]::GetEncoding(28591)
$ALL = 'weapon,shield,boots,artefact,regalia,helmet,belt,armor,mslot'
$h = $enc.GetString([IO.File]::ReadAllBytes($hf))
if ($h.Contains("13=$ALL")) { Write-Host 'already patched'; return }
$n = ([regex]::Matches($h, '(?m)^[ \t]*(1[3-9]|2[0-9]|3[0-9]|4[0-2])=mslot[ \t]*\r?$')).Count
if ($n -eq 0) { throw 'no "N=mslot" slot lines found - install medal-slots first. Nothing changed.' }
$bak = $hf + '.kb2026univ.bak'
if (-not (Test-Path $bak)) { Copy-Item $hf $bak }
$h = [regex]::Replace($h, '(?m)^([ \t]*)(1[3-9]|2[0-9]|3[0-9]|4[0-2])=mslot([ \t]*\r?)$', ('$1$2=' + $ALL + '$3'))
$bgOld = [regex]::Match($h, '(?m)^[ \t]*mslot=inventory_slot_bg\d+\.png/hero_slot_mslot[ \t]*\r?$')
if (-not $bgOld.Success) { throw 'slot_bgs line for mslot not found. Nothing changed.' }
$h = $h.Insert($bgOld.Index + $bgOld.Length, "`r`n  $ALL=inventory_slot_bg8.png/hero_slot_mslot")
[IO.File]::WriteAllBytes($hf, $enc.GetBytes($h))
Write-Host "hero.txt: $n slot lines now accept any item + medals. Start a NEW game."
