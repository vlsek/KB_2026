# KB_2026 slot test #2 (agent 1): own slot type "mslot" for medals only (slots 13..18).
# Adds a new bit to config.txt propbits (next free bit), slot_bgs entry and slots 13..18=mslot in hero.txt, medal_test_ok propbits=mslot.
# Run as ADMIN. Undo: -Undo (restores test1 state is NOT done; use kb_slot_test1.ps1 -Undo for original files)
param([switch]$Undo)
$g = 'C:\Program Files (x86)\Blefonix Studios\KB The Legend EE'
$ses = Join-Path $g 'sessions\base\ses'
$files = @('hero.txt','items.txt','config.txt')
if ($Undo) {
  foreach ($n in $files) { $b = Join-Path $ses ($n + '.kb2026slot2.bak'); if (Test-Path $b) { Copy-Item $b (Join-Path $ses $n) -Force; Write-Host "$n restored" } }
  return
}
foreach ($n in $files) { $p = Join-Path $ses $n; $b = $p + '.kb2026slot2.bak'; if (-not (Test-Path $b)) { Copy-Item $p $b } }
$enc = [Text.Encoding]::Default
# config.txt: find propbits block, compute next free bit
$cf = Join-Path $ses 'config.txt'
$c = [IO.File]::ReadAllText($cf, $enc)
if ($c.Contains('mslot=0x')) { Write-Host 'config.txt: mslot already present' } else {
  $s = $c.IndexOf('propbits {')
  if ($s -lt 0) { Write-Host 'propbits block not found'; return }
  $e = $c.IndexOf('}', $s)
  $blockText = $c.Substring($s, $e - $s)
  $max = 0
  foreach ($m in [regex]::Matches($blockText, '=0x([0-9A-Fa-f]+)')) { $v = [Convert]::ToInt64($m.Groups[1].Value, 16); if ($v -gt $max) { $max = $v } }
  $bit = $max * 2
  $hex = '0x{0:X4}' -f $bit
  Write-Host ("propbits block: max bit 0x{0:X}, new bit {1}" -f $max, $hex)
  $c = $c.Substring(0, $e) + "  mslot=$hex`r`n" + $c.Substring($e)
  [IO.File]::WriteAllText($cf, $c, $enc)
  Write-Host 'config.txt: mslot added'
  Write-Host ("--- propbits block now:`r`n" + $blockText)
}
# hero.txt
$hf = Join-Path $ses 'hero.txt'
$h = [IO.File]::ReadAllText($hf, $enc)
if (-not $h.Contains('mslot=')) {
  $h = $h.Replace("  armor=inventory_slot_bg12.png/hero_slot_armor`r`n", "  armor=inventory_slot_bg12.png/hero_slot_armor`r`n  mslot=inventory_slot_bg8.png/hero_slot_artefact`r`n")
}
for ($i = 13; $i -le 18; $i++) { $h = $h.Replace("      $i=artefact", "      $i=mslot") }
[IO.File]::WriteAllText($hf, $h, $enc)
Write-Host 'hero.txt: slot_bgs mslot + slots 13..18=mslot'
# items.txt
$itf = Join-Path $ses 'items.txt'
$t = [IO.File]::ReadAllText($itf, $enc)
$i = $t.IndexOf('medal_test_ok {')
if ($i -ge 0) {
  $blk = $t.Substring($i).Replace('propbits=artefact', 'propbits=mslot')
  [IO.File]::WriteAllText($itf, $t.Substring(0, $i) + $blk, $enc)
  Write-Host 'items.txt: medal_test_ok propbits=mslot'
}
Write-Host 'Start a NEW game. Expected: medal goes only to slots 13..18, not to artefact slots. If no medal in backpack - tell me.'
