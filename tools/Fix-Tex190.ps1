# KB_2026 Fix-Tex190 (agent 5): FIX of the grey medal icons. Cause: master_tex_190.txt had NO "texture_size=1024,1024" line at the end of the TEX190 block
# (every native block and the working Familiar block have it) - the engine could not scale the icon coordinates, so it drew a grey square.
# Does, in data\mods\mod_17_master_190_kb26medals.kfs:  master_tex_190.txt = repo version (with texture_size),  master_itm_190.txt = repo version (own icons + bonuses),
# and if Test-Atlas512 was run, puts back the original 1024x1024 atlas from mod_17_master_190_kb26medals.kfs.kb26atlas.bak.
# Game closed, TEST COPY. Backup (once): <kfs>.kb26tex.bak. Undo: -Undo
#   powershell -ExecutionPolicy Bypass -File ".\Fix-Tex190.ps1" -GameDir "C:\Users\NewHero\Desktop\KB_test_copy\KB The Legend EE"
param([Parameter(Mandatory=$true)][string]$GameDir, [switch]$Undo)
$ErrorActionPreference = 'Stop'
Add-Type -AssemblyName System.IO.Compression
Add-Type -AssemblyName System.IO.Compression.FileSystem
$kfs = Join-Path $GameDir 'data\mods\mod_17_master_190_kb26medals.kfs'
$bak = $kfs + '.kb26tex.bak'
if (-not (Test-Path -LiteralPath $kfs)) { throw "Not found: $kfs" }
if ($Undo) { if (-not (Test-Path -LiteralPath $bak)) { throw "No backup: $bak" }; Copy-Item -LiteralPath $bak -Destination $kfs -Force; Write-Host "restored: $kfs"; return }
$repoTex = Join-Path $PSScriptRoot '..\mods\medal-icons\mod_17_master_190_kb26medals\Master_inc\master_tex_190.txt'
$repoItm = Join-Path $PSScriptRoot '..\mods\achievements-30\payload\master_itm_190.txt'
foreach ($p in @($repoTex, $repoItm)) { if (-not (Test-Path -LiteralPath $p)) { throw "Not found: $p (git pull the repo first)" } }
$texBytes = [IO.File]::ReadAllBytes($repoTex)
if (-not [Text.Encoding]::GetEncoding(28591).GetString($texBytes).Contains('texture_size=')) { throw 'repo master_tex_190.txt has no texture_size line - git pull' }
$atlasBak = $kfs + '.kb26atlas.bak'
function Get-Bytes($e) { $ms = New-Object IO.MemoryStream; $s = $e.Open(); $s.CopyTo($ms); $s.Dispose(); return ,$ms.ToArray() }
function Put-Bytes($zip, [string]$name, [byte[]]$b) {
  $old = $zip.GetEntry($name); if ($old) { $old.Delete() }
  $ne = $zip.CreateEntry($name, [IO.Compression.CompressionLevel]::Optimal)
  $o = $ne.Open(); $o.Write($b, 0, $b.Length); $o.Dispose()
}
# original 1024 atlas, if Test-Atlas512 had replaced it
$atlas1024 = $null
$cur = [IO.Compression.ZipFile]::OpenRead($kfs)
try {
  $ae = $cur.Entries | Where-Object { $_.FullName -like '*Images/tex190.dds' } | Select-Object -First 1
  if (-not $ae) { throw 'Images/tex190.dds not found in the kfs' }
  $d = Get-Bytes $ae
  if ([BitConverter]::ToUInt32($d, 16) -ne 1024) {
    if (-not (Test-Path -LiteralPath $atlasBak)) { throw 'atlas is not 1024 and there is no kb26atlas.bak - cannot restore the original atlas' }
    $z2 = [IO.Compression.ZipFile]::OpenRead($atlasBak)
    try { $a2 = $z2.Entries | Where-Object { $_.FullName -like '*Images/tex190.dds' } | Select-Object -First 1; $atlas1024 = Get-Bytes $a2 } finally { $z2.Dispose() }
    if ([BitConverter]::ToUInt32($atlas1024, 16) -ne 1024) { throw 'the atlas in kb26atlas.bak is not 1024 either' }
  }
} finally { $cur.Dispose() }
if (-not (Test-Path -LiteralPath $bak)) { Copy-Item -LiteralPath $kfs -Destination $bak; Write-Host "backup: $bak" }
$zip = [IO.Compression.ZipFile]::Open($kfs, 'Update')
try {
  $te = $zip.Entries | Where-Object { $_.FullName -like '*Master_inc/master_tex_190.txt' } | Select-Object -First 1
  $ie = $zip.Entries | Where-Object { $_.FullName -like '*Master_inc/master_itm_190.txt' } | Select-Object -First 1
  $ae = $zip.Entries | Where-Object { $_.FullName -like '*Images/tex190.dds' } | Select-Object -First 1
  if (-not $te -or -not $ie) { throw 'master_tex_190.txt / master_itm_190.txt not found in the kfs' }
  Put-Bytes $zip $te.FullName $texBytes; Write-Host 'master_tex_190.txt: texture_size=1024,1024 added (repo version)'
  Put-Bytes $zip $ie.FullName ([IO.File]::ReadAllBytes($repoItm)); Write-Host 'master_itm_190.txt: own icons + bonuses (repo version)'
  if ($atlas1024) { Put-Bytes $zip $ae.FullName $atlas1024; Write-Host 'tex190.dds: original 1024x1024 atlas restored' }
} finally { $zip.Dispose() }
Write-Host "`nDone. Start the game (current save is fine). Expected: the own medal icon (frame with dots) instead of the grey square."
