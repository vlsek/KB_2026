# Removes everything installed by Install-Medals.ps1 (reverse order). Safe to run when something was not installed.
param([Parameter(Mandatory=$true)][string]$GameDir)
$ErrorActionPreference = 'Continue'
$root = $PSScriptRoot
if (-not (Test-Path (Join-Path $root 'mods'))) { $root = Split-Path -Parent $PSScriptRoot }
foreach ($m in @('medal-types','achievements-30','ach-lua','magic-inventory','universal-medal-slots','medals-book','medals-grid','medals-grid30','medal-slots')) {
  $u = Join-Path $root "mods\$m\uninstall.ps1"
  if (Test-Path $u) { Write-Host "--- uninstall $m"; try { & $u -GameDir $GameDir } catch { Write-Warning "$m : $($_.Exception.Message)" } }
}
Write-Host 'Done. Start a NEW game.'
