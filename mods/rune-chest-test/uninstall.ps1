# rune-chest-test: remove the patch (restores the newest backup of boxes.lua). ASCII only.
param([Parameter(Mandatory=$true)][string]$GameDir)
$ErrorActionPreference = 'Stop'
$bk = Get-ChildItem (Join-Path $GameDir 'kb2026_backups') -Directory -Filter 'rune-chest-*' -ErrorAction SilentlyContinue | Sort-Object Name | Select-Object -Last 1
if (-not $bk) { throw 'no rune-chest backup found' }
$f = Get-ChildItem -Path $GameDir -Recurse -Filter 'boxes.lua' -ErrorAction SilentlyContinue | Where-Object { $_.FullName -notlike '*kb2026_backups*' } | Select-Object -First 1
if (-not $f) { throw 'boxes.lua not found' }
Copy-Item (Join-Path $bk.FullName 'boxes.lua') $f.FullName -Force
Write-Host "Restored $($f.FullName) from $($bk.FullName)"
