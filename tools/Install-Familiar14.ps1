# KB_2026 (Claude): which familiar mod (101) is installed - old or v1.4 - and put v1.4 back.
# Check only:  powershell -ExecutionPolicy Bypass -File tools\Install-Familiar14.ps1 -GameDir "<copy>\KB The Legend EE" -CheckOnly
# Install:     powershell -ExecutionPolicy Bypass -File tools\Install-Familiar14.ps1 -GameDir "<copy>\KB The Legend EE"
# Removes every data\mods\mod_17_master_101_familiar*.kfs (backup: <game>\kb26_backup_familiar_<time>), copies v1.4 from the repo.
# v1.4 is recognised by 'familiar_xray' in Master_inc\master_itm_101.txt (the old 101 has no such effect).
param([Parameter(Mandatory=$true)][string]$GameDir, [switch]$CheckOnly)
$ErrorActionPreference = 'Stop'
Add-Type -AssemblyName System.IO.Compression.FileSystem
$mods = Join-Path $GameDir 'data\mods'
if (-not (Test-Path -LiteralPath $mods)) { throw "Not found: $mods (check -GameDir)" }
$v14 = Join-Path $PSScriptRoot '..\mods\familiar-legends\out\mod_17_master_101_familiar_v14.kfs'
function Test-V14([string]$p) {
  $z = [IO.Compression.ZipFile]::OpenRead($p)
  try {
    foreach ($e in $z.Entries) {
      if ($e.FullName -like '*master_itm_101.txt') {
        $r = New-Object IO.StreamReader($e.Open()); $t = $r.ReadToEnd(); $r.Close()
        if ($t -match 'familiar_xray') { return $true }
      }
    }
    return $false
  } finally { $z.Dispose() }
}
$cur = @(Get-ChildItem -LiteralPath $mods -Filter 'mod_17_master_101_familiar*.kfs' -ErrorAction SilentlyContinue)
if ($cur.Count -eq 0) { Write-Host 'No familiar (101) mod installed in data\mods.' }
foreach ($f in $cur) {
  $kind = if (Test-V14 $f.FullName) { 'v1.4 (new)' } else { 'OLD (before v1.4)' }
  Write-Host ("{0}  {1} bytes  {2}  -> {3}" -f $f.Name, $f.Length, $f.LastWriteTime, $kind)
}
if ($cur.Count -gt 1) { Write-Host 'WARNING: more than one 101 file - Master will see a duplicate mod number.' }
if ($CheckOnly) { return }
if (-not (Test-Path -LiteralPath $v14)) { throw "v1.4 file not found: $v14 (git pull / download the repo first)" }
if (-not (Test-V14 $v14)) { throw "The repo file is not v1.4 (no familiar_xray): $v14" }
if ($cur.Count -eq 1 -and $cur[0].Name -eq 'mod_17_master_101_familiar_v14.kfs' -and (Test-V14 $cur[0].FullName)) { Write-Host 'v1.4 is already installed - nothing to do.'; return }
$bak = Join-Path $GameDir ('kb26_backup_familiar_' + (Get-Date -Format 'yyyyMMdd_HHmmss'))
New-Item -ItemType Directory -Path $bak | Out-Null
foreach ($f in $cur) { Move-Item -LiteralPath $f.FullName -Destination $bak }
Copy-Item -LiteralPath $v14 -Destination (Join-Path $mods 'mod_17_master_101_familiar_v14.kfs') -Force
Write-Host ('Installed v1.4. Old files moved to ' + $bak + '. Start a NEW game or an early save.')
