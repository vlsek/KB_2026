# KB_2026 medals chain (agent 4): installs the medal mods in the right order and stops at the first error.
# Close the game first. Use a COPY of the game. Run PowerShell as Administrator if the game is in Program Files.
#   .\Install-Medals.ps1 -GameDir "C:\Users\NewHero\Desktop\KB_test_copy\KB The Legend EE"
#   Options:  -Count 30 (slots 13..42, default)   -Count 18 (slots 13..30; use if 30 does not work)
#             -Universal  (any item fits the medal slots)   -Magic (30 extra slots left of the hero window)
#             -SkipAch    (slots and UI only, no achievements logic)
#             -ExistingTypes  (Claude) medals and medal slots use EXISTING item types (medal = artefact, slots take any wearable item):
#                             fixes the tooltip "Unknow item type!" and "nothing fits the slots". Runs LAST (after the achievements). mods\medal-types
#             -Panel auto|grid|book|grid30   hero-window panel. auto = grid30 for -Count 30, otherwise the 18-slot grid (proven in the game).
#                                            book = the 18-slot panel in game style with a text card under each slot (mods\medals-book).
# NOTE: only slots 13..30 (-Count 18) are confirmed in the game. -Count 30 (slots up to 42) is NOT confirmed and may break the hero window.
#       After the install this script runs tools\Check-Medals.ps1 (read only) and saves Desktop\medals_diag.txt.
# Undo everything:  .\Uninstall-Medals.ps1 -GameDir "..."
param(
  [Parameter(Mandatory=$true)][string]$GameDir,
  [ValidateRange(6,30)][int]$Count = 30,
  [switch]$Universal,
  [switch]$Magic,
  [switch]$SkipAch,
  [switch]$ExistingTypes,
  [ValidateSet('auto','grid','book','grid30')][string]$Panel = 'auto',
  [string]$RepoRoot = ''     # folder that contains mods\ ; only needed if this script was copied away from the repo
)
$ErrorActionPreference = 'Stop'
# find the folder that contains mods\medal-slots\install.ps1: -RepoRoot, the script folder, the current folder (each searched upward, also a KB_2026 subfolder)
function Find-KBRoot([string]$hint) {
  $starts = @(); if ($hint) { $starts += $hint }; if ($PSScriptRoot) { $starts += $PSScriptRoot }; $starts += (Get-Location).Path
  foreach ($s in $starts) {
    $d = $s
    for ($i = 0; $i -lt 8 -and $d; $i++) {
      foreach ($c in @($d, (Join-Path $d 'KB_2026'))) { if (Test-Path -LiteralPath (Join-Path $c 'mods\medal-slots\install.ps1')) { return $c } }
      $p = Split-Path -Parent $d
      if (-not $p -or $p -eq $d) { break }
      $d = $p
    }
  }
  return $null
}
$root = Find-KBRoot $RepoRoot
if (-not $root) { throw "Folder with mods\medal-slots not found (looked above the script folder and above the current folder). Pass -RepoRoot `"C:\path\to\KB_2026`" (the folder that contains mods\)." }
function Step($name, $script, $argList) {
  Write-Host "`n=== $name" -ForegroundColor Cyan
  & (Join-Path $root $script) @argList
  if ($LASTEXITCODE -ne 0 -and $null -ne $LASTEXITCODE) { throw "$name failed (exit $LASTEXITCODE)" }
}
if ($Panel -eq 'auto') {
  if ($Count -ge 30) { $Panel = 'grid30' }
  elseif ($Count -eq 18) { $Panel = 'grid' }
  else { throw "No hero-window panel for -Count $Count. Use -Count 18 (panel 'grid' or 'book') or -Count 30 (panel 'grid30')." }
}
$need = @{ grid = 18; book = 18; grid30 = 30 }[$Panel]
if ($Count -ne $need) { throw "Panel '$Panel' draws $need slots but -Count is ${Count}: the window and hero.txt would not match. Use -Count $need." }
if ($Count -gt 18) { Write-Warning 'Slots above 30 (13..42) are NOT confirmed in the game. If the hero window or the slots misbehave, run Uninstall-Medals.ps1 and use -Count 18.' }
# the panel installers copy their own hero_3360x945.ui and would wipe the LEFT panel: if it is already there, put it back after the panel step
$heroTxt = Join-Path $GameDir 'sessions\base\ses\hero.txt'
if (-not $Magic -and (Test-Path -LiteralPath $heroTxt) -and ([Text.Encoding]::GetEncoding(28591).GetString([IO.File]::ReadAllBytes($heroTxt)).Contains('hero_slot_magic'))) {
  Write-Warning 'The left panel (magic-inventory) is already installed: it is re-applied after the panel step so it is not overwritten (same as -Magic).'
  $Magic = $true
}
Step 'medal-slots' 'mods\medal-slots\install.ps1' @{ GameDir = $GameDir; Count = $Count }
Step "panel $Panel" ("mods\" + @{ grid = 'medals-grid'; book = 'medals-book'; grid30 = 'medals-grid30' }[$Panel] + '\install.ps1') @{ GameDir = $GameDir }
if ($Universal) { Step 'universal-medal-slots' 'mods\universal-medal-slots\install.ps1' @{ GameDir = $GameDir } }
if ($Magic)     { Step 'magic-inventory' 'mods\magic-inventory\install.ps1' @{ GameDir = $GameDir } }
if (-not $SkipAch) {
  Step 'ach-lua (chest hook)' 'mods\ach-lua\install.ps1' @{ GameDir = $GameDir }
  Step 'achievements-30' 'mods\achievements-30\install.ps1' @{ GameDir = $GameDir }
}
if ($ExistingTypes) { Step 'medal-types' 'mods\medal-types\install.ps1' @{ GameDir = $GameDir } }
Write-Host "`nAll done. Start a NEW game (slots are read at hero creation), 3360x945. Then see TEST_CHECKLIST.txt" -ForegroundColor Green
$chk = Join-Path $PSScriptRoot 'Check-Medals.ps1'
if (-not (Test-Path $chk)) { $chk = Join-Path (Join-Path $root 'tools') 'Check-Medals.ps1' }
if (Test-Path $chk) { Write-Host "`n=== Check-Medals (read only)" -ForegroundColor Cyan; try { & $chk -GameDir $GameDir } catch { Write-Warning "Check-Medals: $($_.Exception.Message)" } }
