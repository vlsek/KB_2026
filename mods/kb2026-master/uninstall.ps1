# KB_2026 kb2026-master uninstaller: removes our patched Master and sub-mod 190 from data\mods.
# After that, put the ORIGINAL KBMaster back from the backup folder (kb26_backup_*\KBMaster_1.3.1_for_1.7.kfs.old) or from the repo kbmaster\ folder.
param([Parameter(Mandatory=$true)][string]$GameDir)
$ErrorActionPreference = 'Stop'
$mods = Join-Path $GameDir 'data\mods'
foreach ($f in @('KBMaster_1.3.1_for_1.7.kfs','mod_17_master_190_kb26medals.kfs')) {
  $t = Join-Path $mods $f
  if (Test-Path $t) { Remove-Item $t -Force; Write-Host ("removed " + $t) }
}
Write-Host 'Done. Restore the original KBMaster kfs from kb26_backup_* (*.old) or from the repo, then start a NEW game.'
