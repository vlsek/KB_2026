# rune-chest-test: every opened chest/box gives N runes (default: 7 x rune_mind). ASCII only.
# Test copy only, game closed. Backup is made automatically.
# Usage: powershell -ExecutionPolicy Bypass -File install.ps1 -GameDir "<KB The Legend EE>" [-Rune rune_mind] [-Count 7]
param(
  [Parameter(Mandatory=$true)][string]$GameDir,
  [ValidateSet('rune_mind','rune_might','rune_magic')][string]$Rune = 'rune_mind',
  [int]$Count = 7
)
$ErrorActionPreference = 'Stop'
$f = Join-Path $GameDir 'sessions\base\ses\boxes.lua'
if (-not (Test-Path $f)) {
  $found = Get-ChildItem -Path $GameDir -Recurse -Filter 'boxes.lua' -ErrorAction SilentlyContinue | Select-Object -First 1
  if (-not $found) { throw "boxes.lua not found under $GameDir (ses must be unpacked, same place as arena.txt)" }
  $f = $found.FullName
}
$enc = [Text.Encoding]::GetEncoding(1251)
$t = [IO.File]::ReadAllText($f, $enc)
if ($t.Contains('KB26_RUNES')) { throw 'already patched (run uninstall.ps1 first to change values)' }
$anchor = 'Logic.cur_to_hero_add_items()'
$idx = $t.IndexOf($anchor)
if ($idx -lt 0 -or $t.IndexOf($anchor, $idx + 1) -ge 0) { throw 'anchor not found exactly once in boxes.lua' }
$bk = Join-Path $GameDir ('kb2026_backups\rune-chest-' + (Get-Date -Format 'yyyyMMdd-HHmmss'))
New-Item -ItemType Directory -Force $bk | Out-Null
Copy-Item $f (Join-Path $bk 'boxes.lua')
$nl = "`r`n"
$add = $nl + '        local kb26_c = tonumber(Logic.hero_lu_item("' + $Rune + '","count")) or 0 -- KB26_RUNES' + $nl +
       '        Logic.hero_lu_item("' + $Rune + '","count",kb26_c+' + $Count + ') -- KB26_RUNES'
$t2 = $t.Insert($idx + $anchor.Length, $add)
[IO.File]::WriteAllText($f, $t2, $enc)
Write-Host "OK: +$Count x $Rune per opened box. File: $f"
Write-Host "Backup: $bk"
