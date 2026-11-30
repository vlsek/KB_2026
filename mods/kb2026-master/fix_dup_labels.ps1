# KB_2026 fix for "dublicate label hash found: kb26_..." at game start (agent 1).
# 1) removes from loose loc_ses\rus\*.lng every line whose key is also defined in our sub-mod 190 lng (the sub-mod is the single source);
# 2) inside each loose lng keeps only the LAST line of every duplicated kb26 key (old installs appended the same block twice).
# Safe to run many times. Backups: <file>.kb26dup.bak (created once). Game closed.
param(
  [Parameter(Mandatory=$true)][string]$GameDir,
  [string]$Sub190 = (Join-Path $PSScriptRoot 'build_out\mod_17_master_190_kb26medals.kfs')
)
$ErrorActionPreference = 'Stop'
Add-Type -AssemblyName System.IO.Compression.FileSystem
$subKeys = @{}
$zip = [IO.Compression.ZipFile]::OpenRead($Sub190)
try {
  $entry = $zip.Entries | Where-Object { $_.FullName -like '*loc/rus_kb26_medals.lng' } | Select-Object -First 1
  if (-not $entry) { throw 'lng entry not found in sub-mod archive' }
  $sr = New-Object IO.StreamReader($entry.Open(), [Text.Encoding]::Unicode)
  $body = $sr.ReadToEnd(); $sr.Close()
} finally { $zip.Dispose() }
foreach ($l in ($body -split "`r?`n")) {
  $i = $l.IndexOf('=')
  if ($i -gt 0 -and -not $l.StartsWith('//')) { $subKeys[$l.Substring(0,$i).Trim([char]0xFEFF).Trim()] = $true }
}
Write-Host ("sub-mod keys: " + $subKeys.Count)
$dir = Join-Path $GameDir 'sessions\base\loc_ses\rus'
if (-not (Test-Path $dir)) { throw "Not found: $dir" }
foreach ($f in (Get-ChildItem $dir -Filter '*.lng')) {
  $t = [Text.Encoding]::Unicode.GetString([IO.File]::ReadAllBytes($f.FullName))
  if (-not ($t -match 'kb26')) { continue }
  $nl = if ($t.Contains("`r`n")) { "`r`n" } else { "`n" }
  $lines = $t -split "`r?`n"
  $seen = @{}; $keep = New-Object System.Collections.ArrayList; $removed = 0
  for ($n = $lines.Count - 1; $n -ge 0; $n--) {          # from the end: last occurrence wins
    $l = $lines[$n]; $i = $l.IndexOf('=')
    if ($i -gt 0 -and -not $l.StartsWith('//')) {
      $k = $l.Substring(0,$i).Trim([char]0xFEFF).Trim()
      if ($subKeys.ContainsKey($k)) { $removed++; continue }
      if ($k -like '*kb26*' -or $k -like 'hero_slot_mslot' -or $k -like 'hero_slot_magic') {
        if ($seen.ContainsKey($k)) { $removed++; continue }
        $seen[$k] = $true
      }
    }
    [void]$keep.Add($l)
  }
  if ($removed -gt 0) {
    $keep.Reverse()
    $bak = $f.FullName + '.kb26dup.bak'
    if (-not (Test-Path $bak)) { Copy-Item $f.FullName $bak }
    $out = [Text.Encoding]::Unicode.GetBytes(($keep -join $nl))
    [IO.File]::WriteAllBytes($f.FullName, $out)
    Write-Host ($f.Name + ": removed " + $removed + " duplicate lines")
  } else { Write-Host ($f.Name + ": no duplicates") }
}
Write-Host 'Done. Start the game again.'
