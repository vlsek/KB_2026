# KB_2026 Test-Atlas512 (agent 5): TEST of the grey-icon hypothesis "the engine does not accept the 1024x1024 medal atlas (the working Familiar atlas is 512x512)".
# Takes the 2nd mip level of tex190.dds (= the same atlas at 512x512, icons 26x26), halves the TEX190 block coordinates and
# switches the medal items to their OWN icons (image=heroitem_kb26_*). If the own (small) icon shows in the game: the atlas size is the cause.
# Game closed, TEST COPY. Backup: mod_17_master_190_kb26medals.kfs.kb26atlas.bak (made once). Undo: -Undo
#   powershell -ExecutionPolicy Bypass -File ".\Test-Atlas512.ps1" -GameDir "C:\Users\NewHero\Desktop\KB_test_copy\KB The Legend EE"
param([Parameter(Mandatory=$true)][string]$GameDir, [switch]$Undo)
$ErrorActionPreference = 'Stop'
Add-Type -AssemblyName System.IO.Compression
Add-Type -AssemblyName System.IO.Compression.FileSystem
$mods = Join-Path $GameDir 'data\mods'
$kfs = Join-Path $mods 'mod_17_master_190_kb26medals.kfs'
$bak = $kfs + '.kb26atlas.bak'
if (-not (Test-Path -LiteralPath $kfs)) { throw "Not found: $kfs" }
if ($Undo) { if (-not (Test-Path -LiteralPath $bak)) { throw "No backup: $bak" }; Copy-Item -LiteralPath $bak -Destination $kfs -Force; Write-Host "restored: $kfs"; return }
$latin1 = [Text.Encoding]::GetEncoding(28591)
$repoFile = Join-Path $PSScriptRoot '..\mods\achievements-30\payload\master_itm_190.txt'
if (-not (Test-Path -LiteralPath $repoFile)) { throw "Not found: $repoFile (git pull the repo first)" }
if (-not (Test-Path -LiteralPath $bak)) { Copy-Item -LiteralPath $kfs -Destination $bak; Write-Host "backup: $bak" }
function Get-Bytes($e) { $ms = New-Object IO.MemoryStream; $s = $e.Open(); $s.CopyTo($ms); $s.Dispose(); return ,$ms.ToArray() }
function Put-Bytes($zip, [string]$name, [byte[]]$b) {
  $old = $zip.GetEntry($name); if ($old) { $old.Delete() }
  $ne = $zip.CreateEntry($name, [IO.Compression.CompressionLevel]::Optimal)
  $o = $ne.Open(); $o.Write($b, 0, $b.Length); $o.Dispose()
}
$zip = [IO.Compression.ZipFile]::Open($kfs, 'Update')
try {
  # 1) atlas: header of 512x512 + mip levels 1..10 of the 1024 atlas
  $de = $zip.Entries | Where-Object { $_.FullName -like '*Images/tex190.dds' } | Select-Object -First 1
  if (-not $de) { throw 'Images/tex190.dds not found' }
  $d = Get-Bytes $de
  $w = [BitConverter]::ToUInt32($d, 16); $h = [BitConverter]::ToUInt32($d, 12); $mips = [BitConverter]::ToUInt32($d, 28)
  if ($w -eq 512) { Write-Host 'atlas is already 512x512 - nothing to do for the atlas' }
  elseif ($w -ne 1024 -or $h -ne 1024 -or $mips -lt 2) { throw "unexpected atlas: ${w}x${h}, mips=$mips" }
  else {
    $skip = 128 + (1024 * 1024 * 4)
    $n = New-Object byte[] ($d.Length - $skip + 128)
    [Array]::Copy($d, 0, $n, 0, 128)
    [Array]::Copy($d, $skip, $n, 128, $d.Length - $skip)
    [BitConverter]::GetBytes([uint32]512).CopyTo($n, 12)
    [BitConverter]::GetBytes([uint32]512).CopyTo($n, 16)
    [BitConverter]::GetBytes([uint32](512 * 4)).CopyTo($n, 20)
    [BitConverter]::GetBytes([uint32]($mips - 1)).CopyTo($n, 28)
    Put-Bytes $zip $de.FullName $n
    Write-Host "atlas: 1024x1024 -> 512x512 ($($n.Length) bytes)"
    # 2) TEX190 blocks: halve positions and sizes
    $te = $zip.Entries | Where-Object { $_.FullName -like '*Master_inc/master_tex_190.txt' } | Select-Object -First 1
    $t = $latin1.GetString((Get-Bytes $te))
    $ev = [Text.RegularExpressions.MatchEvaluator]{ param($m) $m.Groups[1].Value + ([int]$m.Groups[2].Value / 2) + ',' + ([int]$m.Groups[3].Value / 2) }
    $t = [regex]::Replace($t, '(in_tex_pos=)(\d+),(\d+)', $ev)
    $t = [regex]::Replace($t, '(in_tex_size=)(\d+),(\d+)', $ev)
    Put-Bytes $zip $te.FullName $latin1.GetBytes($t)
    Write-Host 'TEX190 blocks: coordinates halved'
  }
  # 3) items: own icons + bonuses (repo file)
  $ie = $zip.Entries | Where-Object { $_.FullName -like '*Master_inc/master_itm_190.txt' } | Select-Object -First 1
  Put-Bytes $zip $ie.FullName ([IO.File]::ReadAllBytes($repoFile))
  Write-Host 'items: own icons (heroitem_kb26_*) + bonuses'
} finally { $zip.Dispose() }
Write-Host "`nDone. Start the game (current save, then a chest/backpack). Expected if the size was the cause: a SMALL own medal icon (26 px) instead of a grey square."
Write-Host 'Report: icon = small picture / grey square / native. Undo: -Undo'
