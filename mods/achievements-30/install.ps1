# KB_2026 achievements-30 installer (agent 1): 30 medal families x 4 ranks, Lua counting, notifications, medal items.
# Close the game first. Run as ADMIN if the game is in Program Files.
# Needs: medal-slots (type mslot), medals-grid30 (UI). The chest hook kb2026_check_ach("takebox") must already exist in logic_hero.lua.
# -KB26Icons : use the own icons (needs the KBMaster mod mod_17_master_190_kb26medals.kfs); default = native quest medal icon.
# Undo: uninstall.ps1
param([Parameter(Mandatory=$true)][string]$GameDir, [switch]$KB26Icons)
$ErrorActionPreference = 'Stop'
$ses  = Join-Path $GameDir 'sessions\base\ses'
$loc  = Join-Path $GameDir 'sessions\base\loc_ses\rus'
$lua  = Join-Path $ses 'logic_hero.lua'
$items = Join-Path $ses 'items.txt'
$lngI = Join-Path $loc 'rus_items.lng'
$lngM = Join-Path $loc 'rus_units_specials.lng'
foreach ($f in @($lua, $items, $lngI, $lngM)) { if (-not (Test-Path -LiteralPath $f)) { throw "missing: $f" } }
$latin = [Text.Encoding]::GetEncoding(28591)
$suffix = '.kb2026ach30.bak'
function Backup($f) { if (-not (Test-Path -LiteralPath ($f + $suffix))) { Copy-Item -LiteralPath $f -Destination ($f + $suffix) } }
function AppendLng($f, $srcName, $marker) {
  $b = [IO.File]::ReadAllBytes($f)
  if ($b.Length -lt 2 -or $b[0] -ne 0xFF -or $b[1] -ne 0xFE) { throw "not UTF-16 LE: $f" }
  $t = [Text.Encoding]::Unicode.GetString($b)
  if ($t.Contains($marker)) { Write-Host "$([IO.Path]::GetFileName($f)): already patched"; return }
  Backup $f
  $txt = [Text.Encoding]::UTF8.GetString([IO.File]::ReadAllBytes((Join-Path $PSScriptRoot ('payload\' + $srcName))))
  $add = [Text.Encoding]::Unicode.GetBytes("`r`n// $marker`r`n" + $txt)
  [IO.File]::WriteAllBytes($f, [byte[]]($b + $add))
  Write-Host "$([IO.Path]::GetFileName($f)): texts added"
}
# 1) items.txt
$it = $latin.GetString([IO.File]::ReadAllBytes($items))
if ($it.Contains('kb26m_hero_level_1 {')) { Write-Host 'items.txt: already patched' } else {
  Backup $items
  $srcItems = if ($KB26Icons) { 'items_kb26.txt' } else { 'items_native.txt' }
  $add = [IO.File]::ReadAllBytes((Join-Path $PSScriptRoot ('payload\' + $srcItems)))
  [IO.File]::WriteAllBytes($items, [byte[]]([IO.File]::ReadAllBytes($items) + $add))
  Write-Host "items.txt: 120 medal items added ($srcItems)"
}
# 2) texts
AppendLng $lngI 'rus_items_append.txt' 'KB2026 achievements30 items'
AppendLng $lngM 'rus_msgs_append.txt' 'KB2026 achievements30 messages'
# 3) logic_hero.lua
$s = $latin.GetString([IO.File]::ReadAllBytes($lua))
if (-not $s.Contains('kb2026_check_ach("takebox")')) { throw 'chest hook kb2026_check_ach("takebox") not found in logic_hero.lua - nothing changed for Lua' }
$payload = [IO.File]::ReadAllText((Join-Path $PSScriptRoot 'payload\ach30.lua'), [Text.Encoding]::ASCII)
$B = '-- KB_2026 achievements30 begin'; $E = '-- KB_2026 achievements30 end'
$bi = $s.IndexOf($B)
if ($bi -ge 0) {
  $ei = $s.IndexOf($E, $bi); if ($ei -lt 0) { throw 'begin marker without end marker' }
  $ei = $ei + $E.Length
  Backup $lua
  $s = $s.Substring(0, $bi) + $payload.TrimEnd() + $s.Substring($ei)
} else {
  $fi = $s.IndexOf('function kb2026_check_ach(tag)')
  if ($fi -lt 0) { throw 'function kb2026_check_ach not found' }
  $ei = $s.IndexOf('-- KB_2026 lua-api-dump', $fi)
  if ($ei -lt 0) { $m = [regex]::Match($s.Substring($fi + 10), '(?m)^function '); if ($m.Success) { $ei = $fi + 10 + $m.Index } }
  if ($ei -lt 0) { $ei = $s.Length }   # old function is the last thing in the file (ach-lua appends at the end, nothing after it)
  Backup $lua
  $s = $s.Substring(0, $fi) + $payload.TrimEnd() + "`r`n" + $s.Substring($ei)
}
[IO.File]::WriteAllBytes($lua, $latin.GetBytes($s))
Write-Host 'logic_hero.lua: achievements30 installed'
Write-Host 'Done. Start a NEW game. Medal ranks pop up a normal "medal received" window (switch off: tools\Mute-KBDebug.ps1 -Notify off). Debug boxes are OFF by default (KB26_DEBUG = false).'
