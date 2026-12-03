# KB_2026 kb2026-master installer (agent 1): puts our medals/slots/achievements on top of KBMaster.
# Run ONLY on the test copy. Game closed. PowerShell as Administrator if the game is in Program Files.
# Usage (from this folder):
#   .\install.ps1 -GameDir "C:\Users\NewHero\Desktop\KB_test_copy\KB The Legend EE" [-SourceDir "C:\Users\NewHero\Desktop\mods_off\kbmaster"] [-Layout root|folder]
# What it does:
#   1) backs up and reverts OUR loose edits of hero.txt / items.txt / logic_hero.lua (Master ignores or duplicates them);
#   2) makes sure config.txt has the mslot propbit (kept loose: Master ships no config.txt);
#   3) copies into data\mods: patched Master (slots 13..72 + Lua mod kb26), sub-mod 190 (items/icons/texts), and 101 + 129 from SourceDir.
param(
  [Parameter(Mandatory=$true)][string]$GameDir,
  [string]$SourceDir = 'C:\Users\NewHero\Desktop\mods_off\kbmaster',
  [ValidateSet('root','folder')][string]$Layout = 'root'
)
$ErrorActionPreference = 'Stop'
$enc  = [Text.Encoding]::GetEncoding(28591)
$here = $PSScriptRoot
$mods = Join-Path $GameDir 'data\mods'
$ses  = Join-Path $GameDir 'sessions\base\ses'
$cfg  = Join-Path $ses 'config.txt'
if (-not (Test-Path $ses)) { throw "Not found: $ses (check -GameDir)" }
if (-not (Test-Path $mods)) { New-Item -ItemType Directory -Path $mods | Out-Null }
$master = Join-Path $here 'build_out\KBMaster_1.3.1_for_1.7_KB2026.kfs'
$sub190 = if ($Layout -eq 'folder') { Join-Path $here 'build_out\mod_17_master_190_kb26medals_folder.kfs' } else { Join-Path $here 'build_out\mod_17_master_190_kb26medals.kfs' }
foreach ($p in @($master,$sub190)) { if (-not (Test-Path $p)) { throw "Package file missing: $p" } }
$m101 = Join-Path $SourceDir 'mod_17_master_101_familiar.kfs'
$m129 = Join-Path $SourceDir 'mod_17_Master_129_add_exp_limit.kfs'
$stamp = Get-Date -Format 'yyyyMMdd_HHmmss'
$bakDir = Join-Path $GameDir ("kb26_backup_" + $stamp)
New-Item -ItemType Directory -Path $bakDir | Out-Null

# 1) revert our loose edits (oldest .kb2026*.bak of each target = the original)
$names = @('hero.txt','items.txt','logic_hero.lua')
$baks = Get-ChildItem -Path (Join-Path $GameDir 'sessions') -Recurse -Filter '*.kb2026*.bak' -ErrorAction SilentlyContinue
foreach ($n in $names) {
  $set = $baks | Where-Object { $_.Name -like ($n + '.kb2026*.bak') } | Sort-Object LastWriteTime
  if ($set) {
    $orig = $set[0]
    $target = Join-Path $orig.DirectoryName $n
    if (Test-Path $target) { Copy-Item $target (Join-Path $bakDir ($n + '.before_revert')) }
    Copy-Item $orig.FullName $target -Force
    Write-Host ("reverted loose edit: " + $target + "  (from " + $orig.Name + ")")
  } else { Write-Host ("no backup for " + $n + " - nothing to revert") }
}

# 2) config.txt: mslot propbit
$cs = $enc.GetString([IO.File]::ReadAllBytes($cfg))
if ($cs -match '(?m)^\s*mslot=') { Write-Host 'config.txt: mslot already present' } else {
  if (-not ($cs -match '(?m)^\s*artefact=0x800000\r?$')) { throw 'config.txt: line artefact=0x800000 not found - nothing else changed.' }
  Copy-Item $cfg (Join-Path $bakDir 'config.txt.orig')
  $cs = [regex]::Replace($cs, '(?m)^(\s*artefact=0x800000\r?\n)', ('$1  mslot=0x1000000' + "`r`n"), 1)
  [IO.File]::WriteAllBytes($cfg, $enc.GetBytes($cs)); Write-Host 'config.txt: mslot=0x1000000 added'
}

# 3) mods
foreach ($f in @('KBMaster_1.3.1_for_1.7.kfs','mod_17_master_190_kb26medals.kfs')) {
  $t = Join-Path $mods $f
  if (Test-Path $t) { Copy-Item $t (Join-Path $bakDir ($f + '.old')) -Force }
}
Copy-Item $master (Join-Path $mods 'KBMaster_1.3.1_for_1.7.kfs') -Force
Copy-Item $sub190 (Join-Path $mods 'mod_17_master_190_kb26medals.kfs') -Force
# familiar 101: prefer v1.4 from the repo (SourceDir holds the OLD 101 - copying it back replaced v1.4 before)
$v14 = Join-Path $here '..\familiar-legends\out\mod_17_master_101_familiar_v14.kfs'
if (Test-Path $v14) {
  Get-ChildItem -LiteralPath $mods -Filter 'mod_17_master_101_familiar*.kfs' -ErrorAction SilentlyContinue | ForEach-Object { Copy-Item $_.FullName (Join-Path $bakDir ($_.Name + '.old')) -Force; Remove-Item -LiteralPath $_.FullName }
  Copy-Item $v14 (Join-Path $mods 'mod_17_master_101_familiar_v14.kfs') -Force
  Write-Host 'installed familiar 101 v1.4 from the repo (SourceDir 101 skipped)'
  $m101 = $null
}
foreach ($p in @($m101,$m129)) {
  if (-not $p) { continue }
  if (Test-Path $p) { Copy-Item $p (Join-Path $mods (Split-Path $p -Leaf)) -Force }
  else { Write-Host ("WARNING: not found: " + $p + " (101/129 not copied; optional)") }
}
# 4) remove duplicate labels (loose lng vs sub-mod lng)
& (Join-Path $here 'fix_dup_labels.ps1') -GameDir $GameDir -Sub190 $sub190
Write-Host ''
Write-Host ("Done. Backups: " + $bakDir)
Write-Host 'Now: start the game, begin a NEW game, open the hero window and check the list in README.md.'
