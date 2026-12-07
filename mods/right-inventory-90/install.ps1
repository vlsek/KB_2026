# right-inventory-90: right panel of the hero window 30 -> 90 slots. ASCII only. Close the game first.
# Usage: .\install.ps1 -GameDir "<...>\KB The Legend EE"          Undo: add -Undo
param(
  [string]$GameDir = 'C:\Users\NewHero\Desktop\KB_test_copy\KB The Legend EE',
  [switch]$Undo
)
$ErrorActionPreference = 'Stop'
$src = $PSScriptRoot
if (-not $src -or -not (Test-Path -LiteralPath (Join-Path $src 'apply.py'))) {
  # started as a single downloaded file: fetch the other files
  [Net.ServicePointManager]::SecurityProtocol = [Net.SecurityProtocolType]::Tls12
  $src = Join-Path $env:TEMP 'kb26_right90'
  New-Item -ItemType Directory -Force -Path $src | Out-Null
  foreach ($f in 'apply.py', 'medals_wide_bg.png') {
    Invoke-WebRequest -UseBasicParsing "https://raw.githubusercontent.com/vlsek/KB_2026/main/mods/right-inventory-90/$f" -OutFile (Join-Path $src $f)
  }
}
$py = $null
foreach ($c in 'python', 'py', 'python3') { if (Get-Command $c -ErrorAction SilentlyContinue) { $py = $c; break } }
if (-not $py) { throw 'Python 3 not found in PATH.' }
$a = @((Join-Path $src 'apply.py'), '--game', $GameDir)
if ($Undo) { $a += '--undo' }
& $py @a
if ($LASTEXITCODE -ne 0) { throw 'Not installed, see the message above.' }
