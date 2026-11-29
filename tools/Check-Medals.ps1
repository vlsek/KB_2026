# KB_2026 Check-Medals (agent 5): read-only DIAGNOSTIC of the medal setup in a game folder (usually the TEST COPY).
# Changes nothing. Prints a report, saves it to Desktop\medals_diag.txt - send that file to the chat.
#   powershell -ExecutionPolicy Bypass -File .\Check-Medals.ps1 -GameDir "C:\Users\NewHero\Desktop\KB_test_copy\KB The Legend EE"
# It compares what hero.txt promises (medal slots), what the hero window file draws (UI slots) and what items exist (propbits=mslot).
param([Parameter(Mandatory=$true)][string]$GameDir, [string]$Out = '')
$ErrorActionPreference = 'Continue'
$enc = [Text.Encoding]::GetEncoding(28591)
$L = New-Object System.Collections.Generic.List[string]
function P([string]$t, [string]$c = 'Gray') { Write-Host $t -ForegroundColor $c; $script:L.Add($t) }
function Warn([string]$t) { P ('  [!] ' + $t) 'Yellow' }
function Ok([string]$t) { P ('  [ok] ' + $t) 'Green' }
function ReadL([string]$p) { if (Test-Path -LiteralPath $p) { return $enc.GetString([IO.File]::ReadAllBytes($p)) } return $null }

P ('KB_2026 Check-Medals  ' + (Get-Date)) 'Cyan'
P ('GameDir: ' + $GameDir)
$ses = Join-Path $GameDir 'sessions\base\ses'
$cfg = ReadL (Join-Path $ses 'config.txt'); $hero = ReadL (Join-Path $ses 'hero.txt'); $items = ReadL (Join-Path $ses 'items.txt')
if (-not $hero) { P '[X] hero.txt not found - wrong -GameDir?' 'Red' }

# 1) slot type
P ''; P '1. Slot type mslot (config.txt)' 'Cyan'
if ($cfg -match '(?m)^\s*mslot=(0x[0-9A-Fa-f]+)') { Ok ('mslot=' + $Matches[1]) } else { Warn 'mslot is not defined in config.txt propbits' }

# medal-types (Claude): state of the "existing types" mode, if installed
$mtypes = ''; $mmedal = ''
$stF = Join-Path $ses 'kb2026_medal_types.txt'
if (Test-Path -LiteralPath $stF) {
  foreach ($ln in (Get-Content -LiteralPath $stF)) { if ($ln -like 'types=*') { $mtypes = $ln.Substring(6) } elseif ($ln -like 'medal=*') { $mmedal = $ln.Substring(6) } }
}
$slotAlt = '[a-z,]*mslot[a-z,]*'
if ($mtypes) { $slotAlt = $slotAlt + '|' + [regex]::Escape($mtypes) }

# 2) hero.txt slots
$maxSlot = 0
P ''; P '2. Medal slots promised by hero.txt (need 3 = one per hero class)' 'Cyan'
if ($hero) {
  $have = @()
  for ($i = 13; $i -le 72; $i++) {
    $c = [regex]::Matches($hero, "(?m)^[ \t]*$i=($slotAlt)[ \t]*\r?$").Count
    if ($c -gt 0) { $have += ,@($i, $c) }
  }
  if ($have.Count -eq 0) { Warn 'no N=mslot lines in hero.txt' }
  else {
    $first = $have[0][0]; $last = $have[$have.Count - 1][0]
    $bad = @($have | Where-Object { $_[1] -ne 3 })
    P ('  slots ' + $first + '..' + $last + ' = ' + $have.Count + ' slots per class')
    if ($bad.Count -gt 0) { Warn ('slots not present in all 3 classes: ' + (($bad | ForEach-Object { $_[0] }) -join ',')) }
    $maxSlot = $last
    foreach ($k in @($first, ($first + 5), 30, 31, $last)) { $mm = [regex]::Match($hero, "(?m)^[ \t]*$k=(\S+)"); if ($mm.Success) { P ('  slot ' + $k + ' accepts: ' + $mm.Groups[1].Value) } }
    if ($mtypes) { Ok ('medal-types installed: slots take ' + $mtypes + ', medals have propbits=' + $mmedal) } else { P '  (medal-types not installed: slots take only mslot; ordinary items do NOT fit)' }
    if ($last -gt 30) { Warn ('slots above 30 are defined (up to ' + $last + '). Only 13..30 (18 slots) were confirmed in the game; higher numbers are NOT confirmed and may break the hero window.') }
  }
  if ($hero -match '(?m)^[ \t]*([a-z,]+)=inventory_slot_bg\d+\.png/(hero_slot_mslot)') { Ok ('slot_bgs ' + $Matches[1] + ' -> ' + $Matches[2]) } else { Warn 'slot_bgs has no mslot line (empty slot art/tooltip may be wrong)' }
  if ($hero -match '\$\d+=') { Warn 'hero.txt contains a broken line like $113=mslot' }
}

# 3) UI files
P ''; P '3. Hero window files (data\mods\*)' 'Cyan'
$uiSlots = @{}
$modsRoot = Join-Path $GameDir 'data\mods'
if (Test-Path -LiteralPath $modsRoot) {
  foreach ($f in @(Get-ChildItem -LiteralPath $modsRoot -Recurse -File -Filter 'hero*.ui' -ErrorAction SilentlyContinue)) {
    $t = $enc.GetString([IO.File]::ReadAllBytes($f.FullName))
    $ns = @([regex]::Matches($t, 'gui_object_name "slot_(\d+)"') | ForEach-Object { [int]$_.Groups[1].Value } | Where-Object { $_ -ge 13 })
    $rel = $f.FullName.Substring($GameDir.Length).TrimStart('\', '/')
    $max = 0; if ($ns.Count -gt 0) { $max = ($ns | Measure-Object -Maximum).Maximum }
    P ('  ' + $rel + '   medal slots in UI: ' + $ns.Count + ' (max slot_' + $max + ')   ' + $f.Length + ' bytes, ' + $f.LastWriteTime)
    $uiSlots[$rel] = $ns.Count
    if ($maxSlot -gt 0 -and $ns.Count -gt 0 -and $max -gt $maxSlot) { Warn ('UI draws slot_' + $max + ' but hero.txt only defines up to ' + $maxSlot + ' -> MISMATCH (extra UI slots have nothing behind them)') }
    if ($maxSlot -gt 0 -and $ns.Count -gt 0 -and $max -lt $maxSlot) { Warn ('hero.txt defines up to ' + $maxSlot + ' but the UI draws up to slot_' + $max + ' (the rest cannot be used)') }
  }
  $fm = ReadL (Join-Path $modsRoot '32_9-nsf\forms.txt')
  if ($fm) { if ($fm -match '3360x945=hero_3360x945\.ui') { Ok 'forms.txt (32_9-nsf) points 3360x945 to hero_3360x945.ui' } else { Warn 'forms.txt (32_9-nsf) has no 3360x945=hero_3360x945.ui line: the medal window is not used' } }
  else { Warn 'data\mods\32_9-nsf\forms.txt not found' }
} else { Warn 'data\mods not found' }

# 4) items
P ''; P '4. Medal items (propbits)' 'Cyan'
$all = ''
if ($items) { $all = $items }
foreach ($n in @('items_kb26_medals.txt', 'achievements.txt', 'items_kb26_ach30.txt')) { $x = ReadL (Join-Path $ses $n); if ($x) { $all += "`n" + $x; P ('  also read: ' + $n) } }
$incl = @([regex]::Matches($all, '(?m)^==(\S+)') | ForEach-Object { $_.Groups[1].Value })
foreach ($n in $incl) { $x = ReadL (Join-Path $ses $n); if ($x -and -not ($all.Contains($x))) { $all += "`n" + $x } }
$blocks = [regex]::Matches($all, '(?ms)^(\w+)\s*\{(.*?)^\}')
$ms = @(); $mq = @(); $both = @()
foreach ($b in $blocks) {
  $pb = [regex]::Match($b.Groups[2].Value, '(?m)^\s*propbits=(.*)$').Groups[1].Value
  $isMedalName = ($b.Groups[1].Value -match '^(kb26|medal_test)')
  if ($mmedal -and $isMedalName -and ($pb.Trim() -eq $mmedal)) { $ms += $b.Groups[1].Value }
  elseif ($pb -match 'mslot' -and $pb -match 'quest') { $both += $b.Groups[1].Value } elseif ($pb -match 'mslot') { $ms += $b.Groups[1].Value } elseif ($b.Groups[1].Value -match 'kb26' -and $pb -match 'quest') { $mq += $b.Groups[1].Value }
}
P ('  medal items (propbits=' + $(if ($mmedal) { $mmedal } else { 'mslot' }) + '): ' + $ms.Count + ($(if ($ms.Count -gt 0) { '   e.g. ' + (($ms | Select-Object -First 4) -join ', ') } else { '' })))
if ($ms.Count -eq 0) { Warn 'no item has propbits=mslot - there is nothing the medal slots can accept (normal items do NOT fit; use -Universal in Install-Medals to test with any item)' }
if ($both.Count -gt 0) { Warn ('items with BOTH quest and mslot (cannot be equipped): ' + ($both -join ', ')) }
if ($mq.Count -gt 0) { Warn ('medal items with propbits=quest (do NOT fit medal slots): ' + (($mq | Select-Object -First 6) -join ', ')) }

# 5) installed mods and backups
P ''; P '5. Installed pieces (markers / backups)' 'Cyan'
$lua = ReadL (Join-Path $ses 'logic_hero.lua')
if ($lua) {
  foreach ($m in @('KB2026-ACH', 'kb2026_check_ach', 'kb2026_probe', 'KB2026-APIDUMP')) { if ($lua.Contains($m)) { P ('  logic_hero.lua contains ' + $m) } }
}
foreach ($f in @(Get-ChildItem -LiteralPath $GameDir -Recurse -File -Filter '*.kb2026*.bak' -ErrorAction SilentlyContinue | Select-Object -First 30)) { P ('  backup: ' + $f.FullName.Substring($GameDir.Length).TrimStart('\', '/') + '  ' + $f.LastWriteTime) }
$lt = $null
try { $lt = [Text.Encoding]::Unicode.GetString([IO.File]::ReadAllBytes((Join-Path $GameDir 'sessions\base\loc_ses\rus\rus_hero.lng'))) } catch { }
if ($lt) { P ('  rus_hero.lng: hero_slot_mslot ' + ($(if ($lt -match '(?m)^hero_slot_mslot=') { 'present' } else { 'MISSING' })) + ', kb26_med_ keys: ' + [regex]::Matches($lt, '(?m)^kb26_med_\d+=').Count) }

# 6) logs
P ''; P '6. Game logs (last lines of the 3 newest)' 'Cyan'
$logs = @(Get-ChildItem -LiteralPath $GameDir -Recurse -File -Include '*.log' -ErrorAction SilentlyContinue | Where-Object { $_.Length -lt 3MB } | Sort-Object LastWriteTime -Descending | Select-Object -First 3)
if ($logs.Count -eq 0) { P '  no *.log files found' }
foreach ($g in $logs) { P ('  --- ' + $g.FullName.Substring($GameDir.Length).TrimStart('\', '/') + '  ' + $g.LastWriteTime); try { Get-Content -LiteralPath $g.FullName -Tail 40 -ErrorAction Stop | ForEach-Object { P ('    ' + $_) } } catch { P '    (cannot read)' } }

# verdict
P ''; P 'VERDICT' 'Cyan'
$w = @($L | Where-Object { $_ -like '*[!]*' })
if ($w.Count -eq 0) { Ok 'no obvious mismatch in the files. If slots still do not accept an item: it must have propbits=mslot, and the hero must be created AFTER hero.txt changed (start a NEW game).' }
else { P ('  ' + $w.Count + ' problem(s) marked [!] above.') 'Yellow' }
$desk = ''; try { $desk = [Environment]::GetFolderPath('Desktop') } catch { }
if ([string]::IsNullOrWhiteSpace($Out)) { if ($desk) { $Out = Join-Path $desk 'medals_diag.txt' } else { $Out = Join-Path (Get-Location).Path 'medals_diag.txt' } }
Set-Content -LiteralPath $Out -Value $L -Encoding UTF8
P ''; P ('Saved: ' + $Out + '   <- send this file to the chat') 'Green'
