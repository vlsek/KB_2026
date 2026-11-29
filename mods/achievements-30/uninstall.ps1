# KB_2026 achievements-30 uninstaller: restores the files from the .kb2026ach30.bak backups.
param([Parameter(Mandatory=$true)][string]$GameDir)
$ErrorActionPreference = 'Stop'
$files = @('sessions\base\ses\logic_hero.lua', 'sessions\base\ses\items.txt', 'sessions\base\loc_ses\rus\rus_items.lng', 'sessions\base\loc_ses\rus\rus_units_specials.lng')
foreach ($r in $files) {
  $f = Join-Path $GameDir $r
  $b = $f + '.kb2026ach30.bak'
  if (Test-Path -LiteralPath $b) { Copy-Item -LiteralPath $b -Destination $f -Force; Remove-Item -LiteralPath $b; Write-Host "restored: $r" } else { Write-Host "no backup: $r" }
}
