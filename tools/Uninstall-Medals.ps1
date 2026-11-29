# Removes everything installed by Install-Medals.ps1 (reverse order). Safe to run when something was not installed.
param([Parameter(Mandatory=$true)][string]$GameDir, [string]$RepoRoot = '')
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
$ErrorActionPreference = 'Continue'
foreach ($m in @('medal-types','achievements-30','ach-lua','magic-inventory','universal-medal-slots','medals-book','medals-grid','medals-grid30','medal-slots')) {
  $u = Join-Path $root "mods\$m\uninstall.ps1"
  if (Test-Path $u) { Write-Host "--- uninstall $m"; try { & $u -GameDir $GameDir } catch { Write-Warning "$m : $($_.Exception.Message)" } }
}
Write-Host 'Done. Start a NEW game.'
