# KB_2026 Mute-KBDebug (agent 3): switches OFF the debug pop-up windows of our Lua mods in an INSTALLED game, no reinstall needed.
# What it does in sessions\base\ses\logic_hero.lua (backup on the first run: logic_hero.lua.kb2026mute.bak):
#   * KB26_DEBUG = false    -> no "KB26 DEBUG counters" box on the first chests, no "KB26 ach error" boxes
#   * old test hook (mods\ach-lua, box "ACH takebox damage_magic=...") -> its boxes only show when KB26_DEBUG is true
#   * -Notify off           -> also no normal "medal received" window when a medal rank is reached (medals are still granted)
#     -Notify on            -> bring that window back.   Without -Notify the setting is left as it is.
# It also REPORTS leftovers it cannot switch off (lua-probe / lua-api-dump boxes): run their uninstall.ps1 for those.
# Game CLOSED. Use the TEST COPY. Run PowerShell as Administrator if the game is in Program Files.
#   .\Mute-KBDebug.ps1 -GameDir "C:\Users\NewHero\Desktop\KB_test_copy\KB The Legend EE"
#   .\Mute-KBDebug.ps1 -GameDir "..." -Notify off
#   .\Mute-KBDebug.ps1 -GameDir "..." -ReportOnly        (only look, change nothing)
# Undo: copy logic_hero.lua.kb2026mute.bak over logic_hero.lua. The saved games are not affected, the change applies at the next game start.
param(
  [Parameter(Mandatory=$true)][string]$GameDir,
  [ValidateSet('keep','on','off')][string]$Notify = 'keep',
  [switch]$ReportOnly
)
$ErrorActionPreference = 'Stop'
$enc  = [Text.Encoding]::GetEncoding(28591)
$lua  = Join-Path $GameDir 'sessions\base\ses\logic_hero.lua'
if (-not (Test-Path -LiteralPath $lua)) { throw "Not found: $lua (check -GameDir)" }
$s = $enc.GetString([IO.File]::ReadAllBytes($lua))
$orig = $s
$did = New-Object System.Collections.Generic.List[string]
function Note([string]$t) { Write-Host "  $t"; $script:did.Add($t) }

Write-Host "Mute-KBDebug: $lua" -ForegroundColor Cyan

# 1) KB26_DEBUG
$m = [regex]::Match($s, '(?m)^KB26_DEBUG[ \t]*=[ \t]*(true|false)')
if ($m.Success) {
  if ($m.Groups[1].Value -eq 'true') { $s = ([regex]'(?m)^KB26_DEBUG[ \t]*=[ \t]*true').Replace($s, 'KB26_DEBUG = false', 1); Note 'KB26_DEBUG: true -> false (debug box and error boxes off)' }
  else { Note 'KB26_DEBUG is already false' }
} elseif ($s.Contains('KB26 DEBUG counters')) {
  throw 'Found the debug box code but no KB26_DEBUG line: unknown version, nothing changed.'
} else { Note 'achievements-30 (KB26_DEBUG) is not installed - nothing to switch there' }

# 2) error boxes of the achievements-30 hook
$errOld = 'if not ok then pcall(function() Game.MessageBox("KB26 ach error: " .. tostring(err)) end) end'
$errNew = 'if (not ok) and KB26_DEBUG then pcall(function() Game.MessageBox("KB26 ach error: " .. tostring(err)) end) end'
if ($s.Contains($errOld)) { $s = $s.Replace($errOld, $errNew); Note 'error box "KB26 ach error": only with KB26_DEBUG' }

# 3) old test hook from mods\ach-lua (box on EVERY chest) - only if it is still there
$oldBox = '    Game.MessageBox(msg)'
if ($s.Contains('local msg = "ACH " .. tag') -and $s.Contains($oldBox)) {
  $s = $s.Replace($oldBox, '    if KB26_DEBUG then Game.MessageBox(msg) end')
  $errOld2 = 'if not ok then pcall(function() Game.MessageBox("KB2026 ach error: " .. tostring(err)) end) end'
  $s = $s.Replace($errOld2, 'if (not ok) and KB26_DEBUG then pcall(function() Game.MessageBox("KB2026 ach error: " .. tostring(err)) end) end')
  if ($s -notmatch '(?m)^KB26_DEBUG[ \t]*=') { $s = $s + "`r`nKB26_DEBUG = false`r`n" }
  Note 'old test hook (ACH takebox ... box on every chest): silenced'
}

# 4) normal "medal received" window
$inv = 'pcall(function() Game.InvokeMsgBox("warning", "<label=kb26_ach_" .. f.id .. "_" .. newr .. ">") end)'
$wrapped = 'if KB26_NOTIFY ~= false then ' + $inv + ' end'
if ($Notify -ne 'keep') {
  if (-not $s.Contains($inv)) { Note 'no "medal received" window code found (achievements-30 not installed) - -Notify ignored' }
  else {
    if (-not $s.Contains($wrapped)) { $s = $s.Replace($inv, $wrapped) }
    $want = if ($Notify -eq 'off') { 'false' } else { 'true' }
    if ($s -match '(?m)^KB26_NOTIFY[ \t]*=[ \t]*(true|false)') { $s = ([regex]'(?m)^KB26_NOTIFY[ \t]*=[ \t]*(true|false)').Replace($s, "KB26_NOTIFY = $want", 1) }
    else {
      $dm = [regex]::Match($s, '(?m)^KB26_DEBUG[^\r\n]*(\r?\n)')
      if ($dm.Success) { $s = $s.Insert($dm.Index + $dm.Length, "KB26_NOTIFY = $want`r`n") } else { $s = $s + "`r`nKB26_NOTIFY = $want`r`n" }
    }
    Note "KB26_NOTIFY = $want (medal-received window $(if ($want -eq 'false') { 'OFF' } else { 'ON' }))"
  }
}

# 5) leftovers we cannot switch off here
$left = @()
if ($s -match 'function kb2026_probe') { $left += 'lua-probe is installed (box "PROBE ..."): run mods\lua-probe\uninstall.ps1' }
if ($s -match 'APIPROBE|KB2026-APIDUMP|kb2026_apidump') { $left += 'lua-api-dump is installed (boxes "APIPROBE ..."): run mods\lua-api-dump\uninstall.ps1' }
foreach ($l in $left) { Write-Host "  [!] $l" -ForegroundColor Yellow }
if ($s -match 'KB2026 TEST|KB2026 UI TEST') { Write-Host '  [!] boxes "KB2026 TEST..." come from mods\ach-permanent-test (a test mod): run its uninstall.ps1' -ForegroundColor Yellow }

if ($s -eq $orig) { Write-Host 'Nothing to change in logic_hero.lua.' -ForegroundColor Green; return }
if ($ReportOnly) { Write-Host 'ReportOnly: file NOT changed.' -ForegroundColor Yellow; return }
$bak = "$lua.kb2026mute.bak"
if (-not (Test-Path -LiteralPath $bak)) { Copy-Item -LiteralPath $lua -Destination $bak; Write-Host "  backup: $bak" }
[IO.File]::WriteAllBytes($lua, $enc.GetBytes($s))
Write-Host 'Done. The change applies at the next game start (saves are fine).' -ForegroundColor Green
