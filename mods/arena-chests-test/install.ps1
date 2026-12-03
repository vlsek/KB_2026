# arena-chests-test: add 3 more chest types to arenaboxes (test copy only, ASCII only)
param([Parameter(Mandatory=$true)][string]$GameDir)
$ErrorActionPreference = 'Stop'
$f = Join-Path $GameDir 'sessions\base\ses\arena.txt'
if (-not (Test-Path $f)) { throw "not found: $f (unpack/override ses as in other mods)" }
$bk = Join-Path $GameDir ('kb2026_backups\arena-chests-' + (Get-Date -Format 'yyyyMMdd-HHmmss'))
New-Item -ItemType Directory -Force $bk | Out-Null
Copy-Item $f (Join-Path $bk 'arena.txt')
$enc = [Text.Encoding]::GetEncoding(1251)
$t = [IO.File]::ReadAllText($f, $enc)
if ($t -match 'box_chest_06_1,box_temp_arena12') { Write-Host 'already patched'; exit 0 }
$old = "    10=box_chest_05_1,box_temp_arena13`r`n"
if (-not $t.Contains($old)) { throw 'arenaboxes block not found' }
$add = "    10=box_chest_01_1,box_temp_arena11`r`n    10=box_chest_06_1,box_temp_arena12`r`n    10=box_chest_04_3,box_temp_arena13`r`n"
[IO.File]::WriteAllText($f, $t.Replace($old, $old + $add), $enc)
Write-Host "OK. backup: $bk"
