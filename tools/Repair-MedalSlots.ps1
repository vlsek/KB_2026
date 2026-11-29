# KB_2026 Repair-MedalSlots (agent 2): makes ALL medal slots 13..42 the same type, whatever state the earlier scripts / manual tests left.
# Why: slots 13..30 and 31..42 can differ (e.g. 13..30 keep an old alias like "mslot_01" or a damaged line, 31..42 are the universal list),
#      then only one half accepts items and the tooltips differ. This script reads hero.txt, prints what it finds, then unifies it.
# Also: -Magic installs the LEFT panel (slots 43..72, mods\magic-inventory). Install-Medals.ps1 only does that when you pass -Magic.
# Game CLOSED. Use the TEST COPY. Run PowerShell as Administrator if the game is in Program Files.
#   .\Repair-MedalSlots.ps1 -GameDir "C:\Users\NewHero\Desktop\KB_test_copy\KB The Legend EE" -ReportOnly   (only look, change nothing)
#   .\Repair-MedalSlots.ps1 -GameDir "..." -Magic                                                           (unify 13..42 + left panel)
# Options: -Types "weapon,shield,..."  force the type list (default: taken from what slots 31..42 already use, else all 8 types + mslot)
#          -RepoRoot "C:\path\to\KB_2026"  folder that contains mods\ (only needed for -Magic if the script is NOT inside the repo; it is also searched automatically upward from the script folder and from the current folder)
# Duplicate slot lines (two lines for the same slot in one class, e.g. "13=mslot_01" AND "13=weapon,...") are merged into ONE line per slot and class automatically.
# Backups (first run only): hero.txt.kb2026rep.bak, config.txt.kb2026rep.bak.  Report: Desktop\medal_slots_repair.txt
param(
  [Parameter(Mandatory=$true)][string]$GameDir,
  [string]$Types = '',
  [switch]$Magic,
  [switch]$ReportOnly,
  [string]$RepoRoot = ''
)
$ErrorActionPreference = 'Stop'
$enc  = [Text.Encoding]::GetEncoding(28591)
$ses  = Join-Path $GameDir 'sessions\base\ses'
$hero = Join-Path $ses 'hero.txt'
$cfg  = Join-Path $ses 'config.txt'
foreach ($p in @($hero, $cfg)) { if (-not (Test-Path -LiteralPath $p)) { throw "Not found: $p (check -GameDir)" } }
$known = 'weapon|shield|boots|artefact|regalia|helmet|belt|armor|mslot'
$ALL8  = 'weapon,shield,boots,artefact,regalia,helmet,belt,armor'
$desk  = [Environment]::GetFolderPath('Desktop'); if (-not $desk) { $desk = [IO.Path]::GetTempPath() }
$rep   = Join-Path $desk 'medal_slots_repair.txt'
$log   = New-Object System.Collections.Generic.List[string]
function Say([string]$s) { Write-Host $s; $script:log.Add($s) }

# --- find the repo folder (the one that contains mods\<name>\install.ps1): hint, script folder and current folder, each searched upward
function Find-KBMod([string]$name) {
  $starts = New-Object System.Collections.Generic.List[string]
  if ($RepoRoot) { $starts.Add($RepoRoot) }
  if ($PSScriptRoot) { $starts.Add($PSScriptRoot) }
  $starts.Add((Get-Location).Path)
  $tried = New-Object System.Collections.Generic.List[string]
  foreach ($s in $starts) {
    $d = $s
    for ($i = 0; $i -lt 8 -and $d; $i++) {
      foreach ($c in @((Join-Path $d "mods\$name\install.ps1"), (Join-Path $d "KB_2026\mods\$name\install.ps1"), (Join-Path $d "$name\install.ps1"))) {
        if (Test-Path -LiteralPath $c) { return [pscustomobject]@{ Path = $c; Tried = $tried } }
        $tried.Add($c)
      }
      $parent = Split-Path -Parent $d
      if (-not $parent -or $parent -eq $d) { break }
      $d = $parent
    }
  }
  return [pscustomobject]@{ Path = $null; Tried = $tried }
}

# --- hero.txt: the three class blocks (the slots { ... } blocks). Fallback: split at the three "8=artefact" lines.
function Get-ClassRegions([string]$text) {
  $regs = @()
  foreach ($m in [regex]::Matches($text, '(?m)^[ \t]*slots[ \t]*\{')) {
    $open = $m.Index + $m.Length - 1; $depth = 0; $end = -1
    for ($i = $open; $i -lt $text.Length; $i++) {
      $ch = $text[$i]
      if ($ch -eq '{') { $depth++ } elseif ($ch -eq '}') { $depth--; if ($depth -eq 0) { $end = $i; break } }
    }
    if ($end -gt $open) { $regs += [pscustomobject]@{ Start = $open; Length = $end - $open + 1 } }
  }
  $ok = ($regs.Count -eq 3)
  if ($ok) { foreach ($r in $regs) { if ($text.Substring($r.Start, $r.Length) -notmatch '(?m)^[ \t]*8=artefact') { $ok = $false } } }
  if ($ok) { return $regs }
  $anch = @([regex]::Matches($text, '(?m)^[ \t]*8=artefact'))
  if ($anch.Count -ne 3) { throw "hero.txt: expected 3 class blocks (3 lines 8=artefact), found $($anch.Count). Different file version - nothing changed." }
  $regs = @()
  for ($k = 0; $k -lt 3; $k++) {
    $s = $anch[$k].Index
    $e = if ($k -lt 2) { $anch[$k + 1].Index } else { $text.Length }
    $regs += [pscustomobject]@{ Start = $s; Length = $e - $s }
  }
  return $regs
}

# --- slot lines 13..42 per class: report the duplicates; with -Apply: keep ONE line per slot and class (value = target), drop the rest
$lineRe = '^([ \t]*)(?:\$1)?(\d{1,2})=([A-Za-z0-9_,]+)([ \t]*)(\r?\n?)$'
function Merge-SlotDuplicates([string]$text, [string]$target, [bool]$apply) {
  $regs = @(Get-ClassRegions $text)
  $info = @(); $out = $text
  for ($k = $regs.Count - 1; $k -ge 0; $k--) {
    $r = $regs[$k]
    $body = $text.Substring($r.Start, $r.Length)
    $seen = @{}; $dups = @{}; $sb = New-Object System.Text.StringBuilder
    foreach ($ln in [regex]::Split($body, '(?<=\n)')) {
      $m = [regex]::Match($ln, $lineRe)
      if ($m.Success) {
        $n = [int]$m.Groups[2].Value; $v = $m.Groups[3].Value
        if ($n -ge 13 -and $n -le 42 -and $v -match $known) {
          if ($seen.ContainsKey($n)) { $seen[$n]++; $dups[$n] = $seen[$n] - 1; continue }
          $seen[$n] = 1
          [void]$sb.Append($m.Groups[1].Value + $n + '=' + $target + $m.Groups[4].Value + $m.Groups[5].Value)
          continue
        }
      }
      [void]$sb.Append($ln)
    }
    $info += [pscustomobject]@{ Class = $k + 1; Seen = $seen; Dups = $dups }
    if ($apply) { $out = $out.Substring(0, $r.Start) + $sb.ToString() + $out.Substring($r.Start + $r.Length) }
  }
  return [pscustomobject]@{ Text = $out; Info = @($info | Sort-Object Class) }
}

$slotRe = '(?m)^([ \t]*)(?:\$1)?(\d{1,2})=([A-Za-z0-9_,]+)([ \t]*\r?)$'   # also catches damaged lines like "$113=mslot" (a "$1" + "13" replace bug)
function Get-Slots([string]$text) {
  $res = @()
  foreach ($m in [regex]::Matches($text, $slotRe)) {
    $n = [int]$m.Groups[2].Value; $v = $m.Groups[3].Value
    if ($n -ge 13 -and $n -le 72 -and $v -match $known) { $res += [pscustomobject]@{ N = $n; V = $v; Raw = $m.Value } }
  }
  return $res
}
function Show-Slots($slots, [string]$title) {
  Say "--- $title"
  $by = $slots | Group-Object N | Sort-Object { [int]$_.Name }
  foreach ($g in $by) {
    $vals = ($g.Group | Group-Object V | ForEach-Object { "$($_.Name) x$($_.Count)" }) -join ' | '
    Say ("slot {0,2}: {1}" -f $g.Name, $vals)
  }
}

$h = $enc.GetString([IO.File]::ReadAllBytes($hero))
$damaged = [regex]::Matches($h, '(?m)^[ \t]*\$\d+=').Count
$slots = Get-Slots $h
Say "hero.txt: $($slots.Count) slot lines (13..72) found; damaged lines with a stray '$' sign: $damaged"
Show-Slots $slots 'BEFORE'
$med = $slots | Where-Object { $_.N -ge 13 -and $_.N -le 42 }
# per class: which slots 13..42 exist, which are doubled
$probe = Merge-SlotDuplicates $h 'x' $false
$missing = @(); $dupTotal = 0
foreach ($ci in $probe.Info) {
  $dl = @(); foreach ($n in 13..42) { if (-not $ci.Seen.ContainsKey($n)) { $missing += "class $($ci.Class): slot $n" } }
  foreach ($k2 in ($ci.Dups.Keys | Sort-Object { [int]$_ })) { $dupTotal += ($ci.Dups[$k2]); $dl += "$k2(+$($ci.Dups[$k2]))" }
  Say ("class {0}: {1} of 30 medal slots present; extra duplicate lines: {2}" -f $ci.Class, $ci.Seen.Count, $(if ($dl.Count) { $dl -join ' ' } else { 'none' }))
}
if ($dupTotal -gt 0) { Say "Duplicates found: $dupTotal extra line(s). They will be merged into one line per slot and class (nothing is lost: the value is set to the target list below)." }
if ($missing.Count -gt 0) { Say "WARNING: missing slot lines: $($missing -join '; ')"; Say 'Slots 13..42 must exist first: run mods\medal-slots\install.ps1 -Count 30. Nothing changed.'; $log | Set-Content -Path $rep -Encoding UTF8; throw 'incomplete slot set' }

# target type list
if ($Types) { $target = (($Types -split ',') | ForEach-Object { $_.Trim() } | Where-Object { $_ }) -join ',' }
else {
  $hi = $med | Where-Object { $_.N -ge 31 -and $_.V.Contains(',') } | Group-Object V | Sort-Object Count -Descending | Select-Object -First 1
  if ($hi) { $target = $hi.Name; Say "target type list = what slots 31..42 already use: $target" }
  else { $target = "$ALL8,mslot"; Say "target type list = default (all 8 types + mslot): $target" }
}
if (($target -eq $ALL8) -and ($Magic -or ($h -match 'hero_slot_magic'))) {
  $target = "$ALL8,mslot"
  Say "NOTE: the left panel already uses the plain 8-type list as its slot type; medal slots get '$target' instead so the two tooltips do not clash."
}
foreach ($t in ($target -split ',')) { if ($known -notmatch "(^|\|)$t(\||$)") { throw "Unknown type '$t' in the target list." } }

# slot_bgs lines of the medal slots (the key must equal the slot type, else the tooltip/background are wrong)
$bgRe = '(?m)^([ \t]*)([A-Za-z0-9_,]+)(=inventory_slot_bg\d+\.png/hero_slot_mslot(?:_\d+)?)([ \t]*\r?)$'   # any key: the path hero_slot_mslot marks the medal tooltip line
$bgLines = [regex]::Matches($h, $bgRe)
Say "slot_bgs lines for the medal slots: $($bgLines.Count)"
$medItems = ([regex]::Matches($h, 'kb26_[A-Za-z0-9_]+=1')).Count
if ($ReportOnly) { Say 'ReportOnly: nothing was changed.'; $log | Set-Content -Path $rep -Encoding UTF8; Write-Host "Report: $rep"; return }

# ---- change hero.txt
$bak = "$hero.kb2026rep.bak"; if (-not (Test-Path -LiteralPath $bak)) { Copy-Item -LiteralPath $hero -Destination $bak; Say "backup: $bak" }
$h = (Merge-SlotDuplicates $h $target $true).Text
$h = [regex]::Replace($h, $slotRe, {
  param($m)
  $n = [int]$m.Groups[2].Value; $v = $m.Groups[3].Value
  if ($n -ge 13 -and $n -le 42 -and $v -match $known) { return $m.Groups[1].Value + $n + '=' + $target + $m.Groups[4].Value }
  return $m.Value })
# slot_bgs: keep ONE medal line with the target key; drop alias lines (mslot_01 ...) and duplicates. Line by line, so no blank lines remain.
$bgLine = '^([ \t]*)([A-Za-z0-9_,]+)=inventory_slot_bg\d+\.png/hero_slot_mslot(?:_\d+)?([ \t]*)(\r?\n)?$'
$script:first = $true
$sb = New-Object System.Text.StringBuilder
foreach ($part in [regex]::Split($h, '(?<=\n)')) {
  $m = [regex]::Match($part, $bgLine)
  if ($m.Success) {
    if ($m.Groups[2].Value -match 'mslot_\d') { continue }
    if ($script:first) { $script:first = $false; [void]$sb.Append($m.Groups[1].Value + $target + '=inventory_slot_bg8.png/hero_slot_mslot' + $m.Groups[3].Value + $m.Groups[4].Value) }
    continue
  }
  [void]$sb.Append($part)
}
$h = $sb.ToString()
if ($script:first) {                                              # no medal bg line existed at all: add one after the artefact line
  $am = '(?m)^([ \t]*artefact=inventory_slot_bg\d+\.png/hero_slot_artefact)([ \t]*\r?)$'
  if (-not [regex]::IsMatch($h, $am)) { throw 'hero.txt: slot_bgs line for artefact not found - cannot add the medal tooltip line. Restore from backup.' }
  $h = ([regex]$am).Replace($h, ('$1' + "`r`n  $target=inventory_slot_bg8.png/hero_slot_mslot" + '$2'), 1)   # instance Replace: the count argument of the static overload is NOT a count
  Say 'slot_bgs: medal line was missing, added.'
}
[IO.File]::WriteAllBytes($hero, $enc.GetBytes($h))
Say "hero.txt: slots 13..42 in all 3 classes are now: $target"

# ---- config.txt: alias bits left from the tests (mslot_01=...) are useless, remove them; keep mslot=0x1000000
$c = $enc.GetString([IO.File]::ReadAllBytes($cfg))
$al = [regex]::Matches($c, '(?m)^[ \t]*mslot_\d+=[^\r\n]*\r?\n')
if ($al.Count -gt 0) {
  $cb = "$cfg.kb2026rep.bak"; if (-not (Test-Path -LiteralPath $cb)) { Copy-Item -LiteralPath $cfg -Destination $cb; Say "backup: $cb" }
  $c = [regex]::Replace($c, '(?m)^[ \t]*mslot_\d+=[^\r\n]*\r?\n', '')
  [IO.File]::WriteAllBytes($cfg, $enc.GetBytes($c)); Say "config.txt: removed $($al.Count) leftover alias line(s) mslot_NN"
} else { Say 'config.txt: no leftover aliases' }
if ($c -notmatch '(?m)^\s*mslot=0x1000000') { Say 'WARNING: config.txt has no "mslot=0x1000000" line: run mods\medal-slots\install.ps1 (it adds it).' }

# ---- left panel
if ($Magic) {
  $found = Find-KBMod 'magic-inventory'
  if (-not $found.Path) {
    Say 'WARNING: the left-panel installer (mods\magic-inventory\install.ps1) was not found next to this script, above it, or above the current folder.'
    Say '         The slots 13..42 are already repaired. To add the left panel run (path to YOUR repo folder that contains mods\):'
    Say ("         powershell -ExecutionPolicy Bypass -File `"{0}`" -GameDir `"{1}`" -Magic -RepoRoot `"C:\path\to\KB_2026`"" -f $PSCommandPath, $GameDir)
    $script:exitCode = 2
  } else {
    Say "=== magic-inventory (left panel, slots 43..72): $($found.Path)"
    & $found.Path -GameDir $GameDir
    if ($LASTEXITCODE -ne 0 -and $null -ne $LASTEXITCODE) { throw "magic-inventory failed (exit $LASTEXITCODE)" }
  }
} else {
  $hasMagic = [regex]::IsMatch($enc.GetString([IO.File]::ReadAllBytes($hero)), 'hero_slot_magic')
  Say ("left panel (slots 43..72): " + $(if ($hasMagic) { 'already in hero.txt' } else { 'NOT installed (run again with -Magic)' }))
}

$after = Get-Slots ($enc.GetString([IO.File]::ReadAllBytes($hero)))
Show-Slots $after 'AFTER'
Say "medal items in start backpack lines (kb26_*=1): $medItems. Medal items need a type that is in the list above (mslot, or propbits=artefact if you used mods\medal-types)."
Say 'DONE. Start a NEW game (slots are read when the hero is created). Undo: copy hero.txt.kb2026rep.bak over hero.txt.'
$log | Set-Content -Path $rep -Encoding UTF8
Write-Host "Report: $rep"
if ($script:exitCode) { exit $script:exitCode }
