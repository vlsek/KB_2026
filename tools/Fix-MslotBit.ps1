# KB_2026 (Claude): the NEW game has no medal bit in the slot types 13..42 -> the right panel is a plain inventory (no icons / hints).
# Evidence (owner's two saves, 2026-12-03): hero slot table, mask of slot 13: good save 0x01FF0000 (8 types + mslot bit 0x1000000), new game 0x00FF0000 (8 types only).
# The engine drops the type 'mslot' from the slot list when config.txt has no propbit  mslot=0x1000000  at the moment the hero is created.
# Check only:  powershell -ExecutionPolicy Bypass -File tools\Fix-MslotBit.ps1 -GameDir "<copy>\KB The Legend EE" -CheckOnly
# Fix:         powershell -ExecutionPolicy Bypass -File tools\Fix-MslotBit.ps1 -GameDir "<copy>\KB The Legend EE"      (backup config.txt.kb26mslot.bak), then start a NEW game
param([Parameter(Mandatory=$true)][string]$GameDir, [switch]$CheckOnly)
$ErrorActionPreference = 'Stop'
$enc = [Text.Encoding]::GetEncoding(28591)
$cfg = Join-Path $GameDir 'sessions\base\ses\config.txt'
if (-not (Test-Path -LiteralPath $cfg)) { throw "Not found: $cfg (check -GameDir)" }
$t = $enc.GetString([IO.File]::ReadAllBytes($cfg))
Write-Host "config.txt: $cfg ($((Get-Item -LiteralPath $cfg).LastWriteTime))"
Write-Host 'propbit lines (name=0x...):'
foreach ($m in [regex]::Matches($t, '(?m)^[ \t]*/*[ \t]*([A-Za-z_0-9]+)=(0x[0-9A-Fa-f]+)[ \t]*(?://.*)?\r?$')) { Write-Host ('  ' + $m.Value.Trim()) }
$m = [regex]::Match($t, '(?m)^[ \t]*mslot=(0x[0-9A-Fa-f]+)[ \t]*\r?$')
if ($m.Success) {
  Write-Host ("RESULT: mslot IS defined: " + $m.Groups[1].Value)
  if ($m.Groups[1].Value -ne '0x1000000') { Write-Host 'WARNING: value differs from 0x1000000 (the save expects bit 0x1000000).' }
  Write-Host 'The cause is not config.txt. Send this output to Claude.'
  return
}
Write-Host 'RESULT: mslot is NOT defined in config.txt  <- this is the cause'
$others = [regex]::Matches($t, '(?m)^[ \t]*([A-Za-z_0-9]+)=0x1000000[ \t]*\r?$')
if ($others.Count -gt 0) { throw ("Bit 0x1000000 is already used by: " + $others[0].Groups[1].Value + " - nothing changed, send the output to Claude.") }
if ($CheckOnly) { return }
$a = [regex]::Match($t, '(?m)^[ \t]*artefact=0x800000[ \t]*\r?\n')
if (-not $a.Success) { throw 'Line artefact=0x800000 not found in config.txt - nothing changed, send the output to Claude.' }
$bak = $cfg + '.kb26mslot.bak'
if (-not (Test-Path -LiteralPath $bak)) { Copy-Item -LiteralPath $cfg -Destination $bak }
$nl = if ($t.Contains("`r`n")) { "`r`n" } else { "`n" }
$t = $t.Insert($a.Index + $a.Length, '  mslot=0x1000000' + $nl)
[IO.File]::WriteAllBytes($cfg, $enc.GetBytes($t))
Write-Host 'config.txt: mslot=0x1000000 added (backup: config.txt.kb26mslot.bak). Start a NEW game and look at the right panel.'
