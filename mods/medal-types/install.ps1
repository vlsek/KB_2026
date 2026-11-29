# KB_2026 medal-types (Claude): medals and medal slots use EXISTING item types instead of the custom "mslot".
# Fixes: (1) the medal tooltip said "Unknow item type!" (the game has no name for the custom type mslot);
#        (2) nothing could be put into the medal slots except mslot items.
# What it does (game closed; use the TEST COPY; ADMIN if the game is in Program Files):
#   hero.txt   slot lines 13..42 that say "mslot" (or a previous list) -> the type list  -Types   (3 classes)
#              slot_bgs key for mslot -> the same list (the empty-slot tooltip "Medal" stays)
#   items      every "propbits=mslot" in items.txt (+ items_kb26_medals.txt) -> "propbits=<MedalType>"
#   config.txt is NOT touched (the unused mslot bit is harmless).
# Usage:  .\install.ps1 -GameDir "C:\...\KB The Legend EE"                       default: all 8 types, medals = artefact
#         .\install.ps1 -GameDir "..." -Types artefact,regalia                   narrow set (artefacts + regalia only)
# Then start a NEW game (slots are read at hero creation). Undo: .\uninstall.ps1 -GameDir "..."
# Backups: *.kb2026mtype.bak. State file: sessions\base\ses\kb2026_medal_types.txt
param(
  [Parameter(Mandatory=$true)][string]$GameDir,
  [string[]]$Types = @('weapon','shield','boots','artefact','regalia','helmet','belt','armor'),
  [string]$MedalType = 'artefact'
)
$ErrorActionPreference = 'Stop'
$allowed = @('weapon','shield','boots','artefact','regalia','helmet','belt','armor')
$Types = @($Types | ForEach-Object { $_ -split ',' } | ForEach-Object { $_.Trim() } | Where-Object { $_ })
foreach ($t in $Types) { if ($allowed -notcontains $t) { throw "Unknown type '$t'. Allowed: $($allowed -join ', ')" } }
if ($Types.Count -lt 2) { throw 'Give at least 2 types: a single type would reuse the tooltip key of a regular hero slot.' }
if ($Types -notcontains $MedalType) { throw "MedalType '$MedalType' must be one of -Types, otherwise medals would not fit the slots." }
$new = $Types -join ','
$latin = [Text.Encoding]::GetEncoding(28591)
$ses   = Join-Path $GameDir 'sessions\base\ses'
$hero  = Join-Path $ses 'hero.txt'
$items = Join-Path $ses 'items.txt'
$inc   = Join-Path $ses 'items_kb26_medals.txt'
$state = Join-Path $ses 'kb2026_medal_types.txt'
foreach ($p in @($hero, $items)) { if (-not (Test-Path -LiteralPath $p)) { throw "Not found: $p (check -GameDir)" } }

$old = $null; $oldMedal = $null
if (Test-Path -LiteralPath $state) {
  $st = Get-Content -LiteralPath $state
  $old = ($st | Where-Object { $_ -like 'types=*' } | Select-Object -First 1) -replace '^types=',''
  $oldMedal = ($st | Where-Object { $_ -like 'medal=*' } | Select-Object -First 1) -replace '^medal=',''
}
$h = $latin.GetString([IO.File]::ReadAllBytes($hero))
$slotRe = '(?m)^([ \t]*)(1[3-9]|[23][0-9]|4[0-2])=([a-z,]*)([ \t]*\r?)$'
$cur = @($old, $new, 'mslot') | Where-Object { $_ }

# ---- preflight (nothing is written before every check passes)
$slotMatches = [regex]::Matches($h, $slotRe) | Where-Object { $m = $_.Groups[3].Value; ($m -eq 'mslot') -or ($m -eq $old) -or ($m -eq $new) -or ($m -like '*mslot*') }
if ($slotMatches.Count -eq 0) { throw 'hero.txt: no medal slot lines (13..42) found. Install mods\medal-slots first. Nothing changed.' }
if (($slotMatches.Count % 3) -ne 0) { throw "hero.txt: found $($slotMatches.Count) medal slot lines, expected a multiple of 3 (3 classes). Nothing changed." }
$bgRe = '(?m)^([ \t]*)([a-z,]*mslot[a-z,]*|' + [regex]::Escape($new) + ')(=inventory_slot_bg\d+\.png/hero_slot_mslot)([ \t]*\r?)$'
if ($old) { $bgRe = '(?m)^([ \t]*)([a-z,]*mslot[a-z,]*|' + [regex]::Escape($new) + '|' + [regex]::Escape($old) + ')(=inventory_slot_bg\d+\.png/hero_slot_mslot)([ \t]*\r?)$' }
$bgM = [regex]::Matches($h, $bgRe)
if ($bgM.Count -ne 1) { throw "hero.txt: expected exactly 1 slot_bgs line for the medal slots (hero_slot_mslot), found $($bgM.Count). Nothing changed." }
# the new key must not collide with a regular slot_bgs key
$keys = [regex]::Matches($h, '(?m)^[ \t]*([a-z,]+)=inventory_slot_bg\d+\.png/') | ForEach-Object { $_.Groups[1].Value }
$ours = $bgM[0].Groups[2].Value
if (($keys | Where-Object { $_ -eq $new }).Count -gt $(if ($ours -eq $new) { 1 } else { 0 })) { throw "slot_bgs already has the key '$new' (a regular slot). Choose another -Types set. Nothing changed." }

# ---- 1) hero.txt
$bak = $hero + '.kb2026mtype.bak'; if (-not (Test-Path -LiteralPath $bak)) { Copy-Item -LiteralPath $hero -Destination $bak; Write-Host "backup: $bak" }
$h = [regex]::Replace($h, $slotRe, {
  param($m)
  $v = $m.Groups[3].Value
  if (($v -eq 'mslot') -or ($v -eq $old) -or ($v -eq $new) -or ($v -like '*mslot*')) { return $m.Groups[1].Value + $m.Groups[2].Value + '=' + $new + $m.Groups[4].Value }
  return $m.Value })
$h = [regex]::Replace($h, $bgRe, ('${1}' + $new + '${3}${4}'))
[IO.File]::WriteAllBytes($hero, $latin.GetBytes($h))
Write-Host "hero.txt: $($slotMatches.Count / 3) medal slots per class now take: $new ; empty-slot tooltip key updated"

# ---- 2) medal items: propbits=mslot (or the previous MedalType in OUR blocks) -> MedalType
function Convert-Items([string]$path, [string]$from, [string]$to) {
  if (-not (Test-Path -LiteralPath $path)) { return 0 }
  $txt = $latin.GetString([IO.File]::ReadAllBytes($path))
  $lines = [regex]::Split($txt, "`r`n")
  $name = ''; $n = 0
  for ($i = 0; $i -lt $lines.Count; $i++) {
    $ln = $lines[$i]
    if ($ln -match '^([A-Za-z0-9_]+) \{\s*$') { $name = $Matches[1]; continue }
    if ($ln -match '^\}\s*$') { $name = ''; continue }
    if ($name -and ($ln -match '^(\s*)propbits=(.+?)\s*$')) {
      $val = $Matches[2]; $ind = $Matches[1]
      $isOurs = ($name -like 'kb26*') -or ($name -like 'medal_test*')
      if ($val -eq 'mslot' -or $val -eq 'quest,mslot') { $lines[$i] = $ind + 'propbits=' + $to; $n++ }
      elseif ($isOurs -and $from -and $val -eq $from -and $from -ne $to) { $lines[$i] = $ind + 'propbits=' + $to; $n++ }
    }
  }
  if ($n -gt 0) {
    $b = $path + '.kb2026mtype.bak'; if (-not (Test-Path -LiteralPath $b)) { Copy-Item -LiteralPath $path -Destination $b; Write-Host "backup: $b" }
    [IO.File]::WriteAllBytes($path, $latin.GetBytes(($lines -join "`r`n")))
  }
  return $n
}
$n1 = Convert-Items $items $oldMedal $MedalType
$n2 = Convert-Items $inc $oldMedal $MedalType
Write-Host "items: $($n1 + $n2) medal items now have propbits=$MedalType (tooltip type: existing name)"
if (($n1 + $n2) -eq 0) { Write-Host 'NOTE: no propbits=mslot items found (already converted, or the medals are not installed yet).' }

# ---- 3) state file
[IO.File]::WriteAllLines($state, @("types=$new", "medal=$MedalType"))
Write-Host "`nDone. Start a NEW game. Test: medal slots accept an artefact/ring/helmet...; a received medal says type '$MedalType'."
