# KB_2026 Check-Tex190 (agent 5): READ ONLY. Why do the own medal icons show a grey square? Compares the atlas of the medal sub-mod (tex190.dds)
# with the atlas of the working Familiar sub-mod (tex101.dds) and checks the TEX190 blocks. Nothing is changed.
#   powershell -ExecutionPolicy Bypass -File ".\Check-Tex190.ps1" -GameDir "C:\Users\NewHero\Desktop\KB_test_copy\KB The Legend EE"
param([Parameter(Mandatory=$true)][string]$GameDir)
$ErrorActionPreference = 'Stop'
Add-Type -AssemblyName System.IO.Compression
Add-Type -AssemblyName System.IO.Compression.FileSystem
$mods = Join-Path $GameDir 'data\mods'
$latin1 = [Text.Encoding]::GetEncoding(28591)
function Read-Entry($zip, [string]$like) {
  $e = $zip.Entries | Where-Object { $_.FullName -like $like } | Select-Object -First 1
  if (-not $e) { return $null }
  $ms = New-Object IO.MemoryStream; $s = $e.Open(); $s.CopyTo($ms); $s.Dispose()
  return [pscustomobject]@{ Name = $e.FullName; Bytes = $ms.ToArray() }
}
function Dds-Info($r) {
  if (-not $r) { return 'entry not found' }
  $b = $r.Bytes
  if ($b.Length -lt 128 -or [BitConverter]::ToUInt32($b, 0) -ne 0x20534444) { return "$($r.Name): $($b.Length) bytes, NOT a DDS (no DDS magic)" }
  $h = [BitConverter]::ToUInt32($b, 12); $w = [BitConverter]::ToUInt32($b, 16); $mip = [BitConverter]::ToUInt32($b, 28)
  $pfFlags = [BitConverter]::ToUInt32($b, 80); $fourcc = $latin1.GetString($b, 84, 4); $bits = [BitConverter]::ToUInt32($b, 88)
  $rm = [BitConverter]::ToUInt32($b, 92); $gm = [BitConverter]::ToUInt32($b, 96); $bm = [BitConverter]::ToUInt32($b, 100); $am = [BitConverter]::ToUInt32($b, 104)
  return ("{0}: {1} bytes, {2}x{3}, mips={4}, pfFlags=0x{5:X}, fourCC='{6}', bits={7}, masks R{8:X} G{9:X} B{10:X} A{11:X}" -f $r.Name, $b.Length, $w, $h, $mip, $pfFlags, ($fourcc -replace '[^\x20-\x7E]', '.'), $bits, $rm, $gm, $bm, $am)
}
$files = @(Get-ChildItem -LiteralPath $mods -Filter 'mod_17_master_1*.kfs' | Where-Object { $_.Name -notlike '*.bak*' -and $_.Name -notlike '*.before*' })
$out = @()
foreach ($f in $files) {
  $zip = [IO.Compression.ZipFile]::OpenRead($f.FullName)
  try {
    $out += "== $($f.Name)"
    $n = if ($f.Name -like '*190*') { '190' } elseif ($f.Name -like '*101*') { '101' } else { $null }
    if (-not $n) { continue }
    $out += '  ' + (Dds-Info (Read-Entry $zip "*Images/tex$n.dds"))
    $out += '  images in zip: ' + (($zip.Entries | Where-Object { $_.FullName -like '*Images/*' -and $_.Length -gt 0 } | ForEach-Object { $_.FullName + ' (' + $_.Length + ')' }) -join '; ')
    $tx = Read-Entry $zip "*Master_inc/master_tex_$n.txt"
    $it = Read-Entry $zip "*Master_inc/master_itm_$n.txt"
    if ($tx) {
      $t = $latin1.GetString($tx.Bytes)
      $names = [regex]::Matches($t, '(?m)^\s*filename=(\S+)') | ForEach-Object { $_.Groups[1].Value }
      $out += "  TEX blocks: $($names.Count); header: $(($t -split "`n")[0].Trim())"
      $out += '  first block: ' + (($t -split "`n" | Select-Object -First 8 | ForEach-Object { $_.Trim() }) -join ' ')
      if ($it) {
        $im = [regex]::Matches($latin1.GetString($it.Bytes), '(?m)^\s*image=(\S+)') | ForEach-Object { $_.Groups[1].Value } | Sort-Object -Unique
        $missing = @($im | Where-Object { $names -notcontains $_ -and $_ -ne 'heroitem_quest_medal.png' })
        $out += "  item images: $($im.Count) unique; not in TEX blocks: $($missing.Count) $((@($missing) | Select-Object -First 3) -join ', ')"
      }
    } else { $out += "  master_tex_$n.txt: not found" }
    $out += '  entries: ' + (($zip.Entries | Where-Object { $_.Length -gt 0 -and $_.FullName -notlike '*Images/*' } | ForEach-Object { $_.FullName }) -join '; ')
  } finally { $zip.Dispose() }
}
$out | ForEach-Object { Write-Host $_ }
$dst = Join-Path ([Environment]::GetFolderPath('Desktop')) 'tex190_diag.txt'
$out | Set-Content -LiteralPath $dst -Encoding ASCII
Write-Host "`nSaved: $dst   <- send this file to the chat"
