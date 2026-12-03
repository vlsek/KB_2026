# KB_2026 Check-Prices (agent 5): READ ONLY. Where do the 250000 item prices come from?
# 1) sessions\base\ses\items.txt and all its backups (items.txt*.bak): number of items, the most common prices, count of price=250000, file date
# 2) every data\mods\*.kfs: entries with item tables (master_itm_*.txt, items*.txt) and how many price=250000 lines they hold
# Result is printed and saved to Desktop\prices_diag.txt (send it to the chat). Nothing is changed.
#   powershell -ExecutionPolicy Bypass -File ".\Check-Prices.ps1" -GameDir "C:\Users\NewHero\Desktop\KB_test_copy\KB The Legend EE"
param([Parameter(Mandatory=$true)][string]$GameDir)
$ErrorActionPreference = 'Stop'
Add-Type -AssemblyName System.IO.Compression
Add-Type -AssemblyName System.IO.Compression.FileSystem
$latin1 = [Text.Encoding]::GetEncoding(28591)
$out = New-Object System.Collections.Generic.List[string]
function Summ([string]$label, [string]$text) {
  $prices = [regex]::Matches($text, '(?m)^\s*price=(\d+)') | ForEach-Object { $_.Groups[1].Value }
  $n = @($prices).Count
  $top = $prices | Group-Object | Sort-Object Count -Descending | Select-Object -First 4 | ForEach-Object { "$($_.Name) x$($_.Count)" }
  $b = [regex]::Match($text, '(?ms)^simple_belt[ \t]*\{.*?^  price=(\d+)')
  $out.Add(("{0}: price lines={1}; top: {2}; 250000 x{3}; simple_belt={4}" -f $label, $n, ($top -join ', '), @($prices | Where-Object { $_ -eq '250000' }).Count, $b.Groups[1].Value))
}
$ses = Join-Path $GameDir 'sessions\base\ses'
$out.Add('== items.txt and backups')
foreach ($f in @(Get-ChildItem -LiteralPath $ses -Filter 'items.txt*' | Sort-Object LastWriteTime)) {
  Summ ("{0} [{1}]" -f $f.Name, $f.LastWriteTime.ToString('yyyy-MM-dd HH:mm')) ($latin1.GetString([IO.File]::ReadAllBytes($f.FullName)))
}
$out.Add('== data\mods\*.kfs item tables')
foreach ($k in @(Get-ChildItem -LiteralPath (Join-Path $GameDir 'data\mods') -Filter '*.kfs')) {
  try {
    $zip = [IO.Compression.ZipFile]::OpenRead($k.FullName)
    try {
      foreach ($e in @($zip.Entries | Where-Object { $_.FullName -match '(master_itm_\d+|items[^/]*)\.txt$' })) {
        $ms = New-Object IO.MemoryStream; $s = $e.Open(); $s.CopyTo($ms); $s.Dispose()
        Summ ("{0} :: {1} [{2}]" -f $k.Name, $e.FullName, $k.LastWriteTime.ToString('yyyy-MM-dd HH:mm')) ($latin1.GetString($ms.ToArray()))
      }
    } finally { $zip.Dispose() }
  } catch { $out.Add("$($k.Name): cannot read ($($_.Exception.Message))") }
}
$out | ForEach-Object { Write-Host $_ }
$dst = Join-Path ([Environment]::GetFolderPath('Desktop')) 'prices_diag.txt'
$out | Set-Content -LiteralPath $dst -Encoding ASCII
Write-Host "`nSaved: $dst   <- send this file to the chat"
