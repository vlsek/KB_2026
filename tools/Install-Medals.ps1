# KB_2026 medals chain (agent 4): installs the medal mods in the right order and stops at the first error.
# Close the game first. Use a COPY of the game. Run PowerShell as Administrator if the game is in Program Files.
#   .\Install-Medals.ps1 -GameDir "C:\Users\NewHero\Desktop\KB_test_copy\KB The Legend EE"
#   Options:  -Count 30 (slots 13..42, default)   -Count 18 (slots 13..30; use if 30 does not work)
#             -Universal  (any item fits the medal slots)   -Magic (30 extra slots left of the hero window)
#             -SkipAch    (slots and UI only, no achievements logic)
# Undo everything:  .\Uninstall-Medals.ps1 -GameDir "..."
param(
  [Parameter(Mandatory=$true)][string]$GameDir,
  [ValidateRange(6,30)][int]$Count = 30,
  [switch]$Universal,
  [switch]$Magic,
  [switch]$SkipAch
)
$ErrorActionPreference = 'Stop'
function Step($name, $script, $argList) {
  Write-Host "`n=== $name" -ForegroundColor Cyan
  & (Join-Path $PSScriptRoot $script) @argList
  if ($LASTEXITCODE -ne 0 -and $null -ne $LASTEXITCODE) { throw "$name failed (exit $LASTEXITCODE)" }
}
Step 'medal-slots' 'mods\medal-slots\install.ps1' @{ GameDir = $GameDir; Count = $Count }
$grid = if ($Count -ge 30) { 'mods\medals-grid30\install.ps1' } else { 'mods\medals-grid30\install.ps1' }
Step 'medals-grid30 (hero window with the medal grid)' $grid @{ GameDir = $GameDir }
if ($Universal) { Step 'universal-medal-slots' 'mods\universal-medal-slots\install.ps1' @{ GameDir = $GameDir } }
if ($Magic)     { Step 'magic-inventory' 'mods\magic-inventory\install.ps1' @{ GameDir = $GameDir } }
if (-not $SkipAch) {
  Step 'ach-lua (chest hook)' 'mods\ach-lua\install.ps1' @{ GameDir = $GameDir }
  Step 'achievements-30' 'mods\achievements-30\install.ps1' @{ GameDir = $GameDir }
}
Write-Host "`nAll done. Start a NEW game (slots are read at hero creation), 3360x945. Then see TEST_CHECKLIST.txt" -ForegroundColor Green
