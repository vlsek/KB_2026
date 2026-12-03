# KB_2026 Fix-MedalItems (agent 5): fixes the chest medal under KBMaster WITHOUT rebuilding anything.
#  1) medal items in mod_17_master_190_kb26medals*.kfs are REPLACED by mods\achievements-30\payload\master_itm_190.txt: type artefact + the real bonuses (mods {...}) + info text
#     (mslot has no type name in the game = "unknown item type"; artefact is accepted by the medal slots 13..42 in the patched Master hero.txt)
#  2) medal icon: image=heroitem_kb26_*.png -> heroitem_quest_medal.png (native icon, known to show; -CustomIcons keeps the own icons from tex190.dds - they showed a grey square so far)
#  3) debug windows: KB26_DEBUG true -> false inside KBMaster_1.3.1_for_1.7.kfs (-KeepDebug leaves them)
# Game closed. Use the TEST COPY. Backups: <file>.kb26fix.bak (made once). Undo: -Undo
#   powershell -ExecutionPolicy Bypass -File ".\Fix-MedalItems.ps1" -GameDir "C:\Users\NewHero\Desktop\KB_test_copy\KB The Legend EE"
param(
  [Parameter(Mandatory=$true)][string]$GameDir,
  [switch]$CustomIcons,
  [switch]$KeepDebug,
  [switch]$Undo
)
$ErrorActionPreference = 'Stop'
Add-Type -AssemblyName System.IO.Compression
Add-Type -AssemblyName System.IO.Compression.FileSystem
$mods = Join-Path $GameDir 'data\mods'
if (-not (Test-Path -LiteralPath $mods)) { throw "Not found: $mods (check -GameDir)" }
$latin1 = [Text.Encoding]::GetEncoding(28591)

# edit one entry (matched by name suffix) of a zip/kfs: $fn gets the text (latin-1) and returns the new text
function Edit-Entry([string]$zipPath, [string]$suffix, [scriptblock]$fn) {
  $zip = [IO.Compression.ZipFile]::Open($zipPath, 'Update')
  try {
    $e = $zip.Entries | Where-Object { $_.FullName -like $suffix } | Select-Object -First 1
    if (-not $e) { Write-Host "  entry $suffix not found in $zipPath"; return $false }
    $ms = New-Object IO.MemoryStream
    $s = $e.Open(); $s.CopyTo($ms); $s.Dispose()
    $old = $latin1.GetString($ms.ToArray())
    $new = & $fn $old
    if ($new -ceq $old) { Write-Host "  no change needed: $($e.FullName)"; return $false }
    $name = $e.FullName
    $e.Delete()
    $ne = $zip.CreateEntry($name, [IO.Compression.CompressionLevel]::Optimal)
    $o = $ne.Open(); $b = $latin1.GetBytes($new); $o.Write($b, 0, $b.Length); $o.Dispose()
    Write-Host "  patched: $name"
    return $true
  } finally { $zip.Dispose() }
}
function Backup([string]$p) { $b = $p + '.kb26fix.bak'; if (-not (Test-Path -LiteralPath $b)) { Copy-Item -LiteralPath $p -Destination $b; Write-Host "  backup: $b" } }

if ($Undo) {
  Get-ChildItem -LiteralPath $mods -Filter '*.kb26fix.bak' | ForEach-Object {
    $t = $_.FullName.Substring(0, $_.FullName.Length - '.kb26fix.bak'.Length)
    Copy-Item -LiteralPath $_.FullName -Destination $t -Force; Write-Host "restored: $t"
  }
  Write-Host 'Undo done.'; return
}

# 1+2: medal sub-mod 190 (both name variants, if present)
$repoFile = Join-Path $PSScriptRoot '..\mods\achievements-30\payload\master_itm_190.txt'
if (-not (Test-Path -LiteralPath $repoFile)) { throw "Not found: $repoFile (git pull the repo first)" }
$repoItems = $latin1.GetString([IO.File]::ReadAllBytes($repoFile))
$subs = @(Get-ChildItem -LiteralPath $mods -Filter 'mod_17_master_190_kb26medals*.kfs' | Where-Object { $_.Name -notlike '*.bak*' -and $_.Name -notlike '*.before*' })
if ($subs.Count -eq 0) { Write-Warning 'mod_17_master_190_kb26medals.kfs not found in data\mods - nothing to patch for the items.' }
foreach ($f in $subs) {
  Write-Host "medal items: $($f.FullName)"
  Backup $f.FullName
  $custom = $CustomIcons.IsPresent
  $sbItems = {
    param($t)
    $t = $repoItems
    if (-not $custom) { $t = [regex]::Replace($t, '(?m)^([ \t]*image=)heroitem_kb26_[A-Za-z0-9_]+\.png', '${1}heroitem_quest_medal.png') }
    return $t
  }
  $null = Edit-Entry $f.FullName '*Master_inc/master_itm_190.txt' $sbItems
}

# 3: debug windows in the patched Master
if (-not $KeepDebug) {
  $m = Join-Path $mods 'KBMaster_1.3.1_for_1.7.kfs'
  if (Test-Path -LiteralPath $m) {
    Write-Host "debug windows: $m"
    Backup $m
    $null = Edit-Entry $m '!1821*.lua' {
      param($t)
      return [regex]::Replace($t, '(KB26_DEBUG(?:\\)+032=(?:\\)+032)true', '${1}false')
    }
  } else { Write-Warning "KBMaster_1.3.1_for_1.7.kfs not found in $mods" }
}
Write-Host "`nDone. Start the game: try the CURRENT save first (medal already in the backpack), then a NEW game + a chest."
Write-Host 'Report: (1) tooltip type of the medal, (2) icon visible?, (3) can it be put into a medal slot?, (4) debug windows gone?'
