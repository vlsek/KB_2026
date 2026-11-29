# KB_2026 magic-inventory installer (agent 1): 30 universal equipment slots left of the hero window.
# Needs: medal-slots (mslot) + medals-grid30 already installed (this mod replaces its hero_3360x945.ui with a superset).
# Run as ADMIN if the game is in Program Files. Close the game first. Undo: uninstall.ps1
param([Parameter(Mandatory=$true)][string]$GameDir)
$ErrorActionPreference = 'Stop'
$ses  = Join-Path $GameDir 'sessions\base\ses'
$hf   = Join-Path $ses 'hero.txt'
$mod  = Join-Path $GameDir 'data\mods\32_9-nsf'
$lng  = Join-Path $GameDir 'sessions\base\loc_ses\rus\rus_hero.lng'
$enc  = [Text.Encoding]::GetEncoding(28591)
$ALL  = 'weapon,shield,boots,artefact,regalia,helmet,belt,armor'
$MB = '//==== kb2026 magic-inventory begin'
$ME = '//==== kb2026 magic-inventory end'
foreach ($p in @($hf, $lng, (Join-Path $mod 'forms.txt'))) { if (-not (Test-Path $p)) { throw "missing: $p" } }
$h = $enc.GetString([IO.File]::ReadAllBytes($hf))
if ($h.Contains('hero_slot_magic')) { Write-Host 'hero.txt: already patched' } else {
  $bak = $hf + '.kb2026mag.bak'
  if (-not (Test-Path $bak)) { Copy-Item $hf $bak }
  $anchorBg = "  armor=inventory_slot_bg12.png/hero_slot_armor"
  if ($h.IndexOf($anchorBg) -lt 0) { throw 'slot_bgs armor line not found - nothing changed' }
  $h = $h.Replace($anchorBg, $anchorBg + "`r`n  $ALL=inventory_slot_bg8.png/hero_slot_magic")
  $lines = ''
  for ($i = 43; $i -le 72; $i++) { $lines += "`r`n      $i=$ALL" }
  $n = ([regex]::Matches($h, '(?m)^      4=boots')).Count
  if ($n -ne 3) { throw "expected 3 hero classes with '4=boots', found $n - nothing changed" }
  $h = [regex]::Replace($h, '(?m)^(      4=boots)(\r?)$', ('$1' + $lines + '$2'))
  [IO.File]::WriteAllBytes($hf, $enc.GetBytes($h))
  Write-Host 'hero.txt: slots 43..72 added (all 3 classes) + slot_bgs entry'
}
$lt = [Text.Encoding]::Unicode.GetString([IO.File]::ReadAllBytes($lng))
if ($lt.Contains($MB)) { Write-Host 'rus_hero.lng: already patched' } else {
  $lbak = $lng + '.kb2026mag.bak'
  if (-not (Test-Path $lbak)) { Copy-Item $lng $lbak }
  $txt = [Text.Encoding]::UTF8.GetString([IO.File]::ReadAllBytes((Join-Path $PSScriptRoot 'rus_hero_append.txt')))
  $add = [Text.Encoding]::Unicode.GetBytes("`r`n$MB`r`n" + $txt + "$ME`r`n")
  $fs = [IO.File]::Open($lng, 'Append'); $fs.Write($add, 0, $add.Length); $fs.Close()
  Write-Host 'rus_hero.lng: texts added'
}
$ui = Join-Path $mod 'hero_3360x945.ui'
if ((Test-Path $ui) -and -not (Test-Path ($ui + '.kb2026mag.bak'))) { Copy-Item $ui ($ui + '.kb2026mag.bak') }
Copy-Item (Join-Path $PSScriptRoot 'hero_3360x945.ui') $mod -Force
Copy-Item (Join-Path $PSScriptRoot 'magic_bg.png') $mod -Force
Write-Host 'Done. Start a NEW game (class slots are read at hero creation), open the hero window: panel on the LEFT.'
