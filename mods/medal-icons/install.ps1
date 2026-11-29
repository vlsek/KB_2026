# KB_2026 medal-icons installer (agent 1): copies the KBMaster mod with medal icons/items into data\mods. Run as ADMIN.
# Needs KBMaster 1.3.1 (data\mods\KBMaster_1.3.1_for_1.7.kfs) active. Undo: -Undo
param([string]$GameDir = 'C:\Program Files (x86)\Blefonix Studios\KB The Legend EE', [switch]$Undo)
$name = 'mod_17_master_190_kb26medals.kfs'
$dst = Join-Path $GameDir ('data\mods\' + $name)
if ($Undo) { if (Test-Path $dst) { Remove-Item $dst -Force; Write-Host "removed $dst" } else { Write-Host 'not installed' }; return }
$src = Join-Path $PSScriptRoot $name
if (-not (Test-Path $src)) { Write-Host "missing $src"; return }
if (-not (Test-Path (Join-Path $GameDir 'data\mods\KBMaster_1.3.1_for_1.7.kfs'))) { Write-Host 'WARNING: KBMaster kfs not found in data\mods - icons will not load' }
Copy-Item $src $dst -Force
Write-Host "installed: $dst"
