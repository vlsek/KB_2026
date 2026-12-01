# KB_2026 community mods installer (Claude, 2026-12-01).
# Copies community KBMaster sub-mods (Legend 1.7) from Mods_ModdingExperiment_kingsbounty into <game>\data\mods.
# Game files are NOT modified, only new .kfs files are added. Everything is listed in a manifest, so -Uninstall is exact.
# ASCII only on purpose (owner PowerShell rejects Cyrillic). Works in Windows PowerShell 5.1 and PowerShell 7.
#
# One-line usage (run from the repo root, game closed, test copy first):
#   powershell -ExecutionPolicy Bypass -File .\mods\community-pack\Install-CommunityMods.ps1 -GameDir "C:\Users\NewHero\Desktop\KB_test_copy\KB The Legend EE" -Profile Recommended
# Other forms:
#   -List                         show the catalog and exit (does not need -GameDir)
#   -Profile Full                 Recommended + gameplay/content mods
#   -Include 120,123 -Exclude 104 add or remove single mods by number
#   -DryRun                       show what would be copied, change nothing
#   -Uninstall                    remove everything this script installed (restores replaced files)
#   -Force                        allow blocked / conflicting combinations (not advised)
param(
  [string]$GameDir = '',
  [string]$RepoDir = '',
  [ValidateSet('Recommended','Full','None')][string]$Profile = 'Recommended',
  [int[]]$Include = @(),
  [int[]]$Exclude = @(),
  [switch]$List,
  [switch]$DryRun,
  [switch]$Uninstall,
  [switch]$Force
)
$ErrorActionPreference = 'Stop'
Add-Type -AssemblyName System.IO.Compression.FileSystem

# Tier: R = Recommended (hints, fixes, convenience), F = Full only (balance / content / new abilities),
#       O = optional, only by -Include, X = blocked (needs -Force).
function New-Entry([int]$Id, [string]$Kfs, [string]$Tier, [string]$Name, [int[]]$Conflicts, [string]$Note, [string]$Zip) {
  return @{ Id = $Id; Kfs = $Kfs; Tier = $Tier; Name = $Name; Conflicts = $Conflicts; Note = $Note; Zip = $Zip }
}
$catalog = @(
  (New-Entry 102 'mod_17_Master_102_rune_changer.kfs'              'R' 'Rune changer item (2 runes -> 1)'                @() '' ''),
  (New-Entry 103 'mod_17_Master_103_army_shop.kfs'                 'R' 'Army shop item (buy troops up to leadership)'    @() '' ''),
  (New-Entry 104 'mod_17_Master_104_Training_camp.kfs'            'R' 'Training camp item (upgrade troops)'             @() '' ''),
  (New-Entry 111 'mod_17_Master_111_herolups_hint.kfs'            'R' 'Level-up history and rune forecast in exp hint'  @(122) 'duplicate label keys with 122' ''),
  (New-Entry 112 'mod_17_Master_112_skills_hint.kfs'              'R' 'Skill hint shows all unlearned levels'           @() '' ''),
  (New-Entry 113 'mod_17_Master_113_spells_hint.kfs'              'R' 'Spell hint shows all levels, scroll price'       @() '' ''),
  (New-Entry 116 'mod_17_Master_116_fixed.kfs'                    'R' 'Text fixes (unit/skill descriptions)'            @() 'replaces 7 .atom files + rus_!!!fix.lng' ''),
  (New-Entry 119 'mod_17_Master_119_anim_spirit.kfs'              'R' 'Short spirit attack animation'                   @() '' ''),
  (New-Entry 121 'mod_17_Master_121_enemy_color.kfs'              'R' 'Colored enemy strength messages'                 @() '' ''),
  (New-Entry 105 'mod_17_Master_105_Sacrificial_knife.kfs'        'F' 'Sacrificial knife item (troops -> undead)'       @() '' ''),
  (New-Entry 110 'mod_17_Master_110_demon_dream.kfs'              'F' 'Satanist dream item (troops -> demons)'          @() '' ''),
  (New-Entry 106 'mod_17_Master_106_Ent2.kfs'                     'F' 'Ancient ent: root entangle ability'              @() 'replaces ent2.atom' ''),
  (New-Entry 107 'mod_17_Master_107_priests.kfs'                  'F' 'Priest: banish undead; inquisitor: exorcism'     @() 'replaces priest atoms + sound_tables.txt (lists aod.csv for 114)' ''),
  (New-Entry 108 'mod_17_Master_108_knight_call.kfs'              'F' 'Knight call ability'                             @() 'replaces knight.atom' ''),
  (New-Entry 109 'mod_17_Master_109_counterattack.kfs'            'F' 'Guardsman counterattack ability'                 @() 'replaces footman2.atom' ''),
  (New-Entry 118 'mod_17_Master_118_bonus.kfs'                    'F' 'Rage/mana potion chance after battle'            @() '' ''),
  (New-Entry 125 'mod_17_Master_125_hero_awards.kfs'              'F' 'Hero awards (3 spell-usage medals)'              @() 'overlaps our own achievements/medals system' ''),
  (New-Entry 128 'mod_17_Master_128_rune_master_ring.kfs'         'F' 'Rune master ring item'                           @() '' 'mod_17_Master_128_rune_master_ring.zip'),
  (New-Entry 135 'mod_17_Master_135_posteffects.kfs'              'F' 'Burn/poison damage scales with leadership'       @() 'balance change' 'mod_17_Master_135_posteffects.zip'),
  (New-Entry 139 'mod_17_Master_139_boxes.kfs'                    'F' 'Arena chests = map chests contents'              @() 'touches chest loot (see Issue 14)' 'mod_17_Master_139_boxes.zip'),
  (New-Entry 120 'mod_17_Master_120_battle_hint.kfs'              'O' 'Colored damage hint (Master 1.3.1 already has it)' @() 'probably redundant' ''),
  (New-Entry 122 'mod_17_Master_122_scan_levelup_hint.kfs'        'O' 'Level-up tree forecast in hint (+4 levels)'      @(111) 'exclusive with 111; other 122 variants not offered' ''),
  (New-Entry 123 'mod_17_Master_123_exponent_damage.kfs'          'O' 'Exponential damage formula'                      @() 'rewrites game balance' ''),
  (New-Entry 114 'mod_17_master_114_armyofdark_kb26.kfs'          'O' 'Army of Darkness (new units), KB26 port'         @() 'port without own itextures.dat/sound_tables.txt/items.txt/special_params.txt; test after Full (docs/ARMY_OF_DARKNESS_PORT.md)' '')
)

if ($List) {
  $catalog | Sort-Object { $_.Tier }, { $_.Id } | ForEach-Object {
    Write-Host ("{0}  {1}  {2}{3}" -f $_.Tier, $_.Id, $_.Name, $(if ($_.Note) { "   [" + $_.Note + "]" } else { '' }))
  }
  Write-Host ''
  Write-Host 'Tier: R recommended, F full only, O optional (-Include), X blocked (-Force)'
  return
}

if (-not $GameDir) { throw 'Give -GameDir "<folder of KB The Legend EE>" (or use -List).' }
if (-not $RepoDir) { $RepoDir = (Resolve-Path (Join-Path $PSScriptRoot '..\..')).Path }
$modsDir  = Join-Path (Join-Path $GameDir 'data') 'mods'
$manifest = Join-Path $modsDir 'kb26_community_manifest.txt'
if (-not (Test-Path -LiteralPath $modsDir)) { throw ("Not found: " + $modsDir + " (check -GameDir)") }

# ---------- uninstall ----------
if ($Uninstall) {
  if (-not (Test-Path -LiteralPath $manifest)) { Write-Host 'No manifest: nothing installed by this script.'; return }
  foreach ($line in (Get-Content -LiteralPath $manifest)) {
    $p = $line.Split('|')
    if ($p.Length -lt 2) { continue }
    $target = Join-Path $modsDir $p[1]
    if ($DryRun) { Write-Host ("would remove " + $target); continue }
    if (Test-Path -LiteralPath $target) { Remove-Item -LiteralPath $target -Force; Write-Host ("removed " + $p[1]) }
    if ($p.Length -ge 3 -and $p[2] -and (Test-Path -LiteralPath $p[2])) {
      Copy-Item -LiteralPath $p[2] -Destination $target -Force; Write-Host ("restored previous " + $p[1])
    }
  }
  if (-not $DryRun) { Remove-Item -LiteralPath $manifest -Force }
  Write-Host 'Done. Community mods removed.'
  return
}

# ---------- pick the set ----------
$ids = New-Object System.Collections.Generic.List[int]
foreach ($e in $catalog) {
  $take = $false
  if ($Profile -eq 'Recommended' -and $e.Tier -eq 'R') { $take = $true }
  if ($Profile -eq 'Full' -and ($e.Tier -eq 'R' -or $e.Tier -eq 'F')) { $take = $true }
  if ($Include -contains $e.Id) { $take = $true }
  if ($Exclude -contains $e.Id) { $take = $false }
  if ($take) { $ids.Add($e.Id) }
}
$chosen = @($catalog | Where-Object { $ids.Contains($_.Id) })
foreach ($e in $chosen) {
  if ($e.Tier -eq 'X' -and -not $Force) { throw ("Mod " + $e.Id + " is blocked (" + $e.Note + "). Use -Force only if you know why.") }
  foreach ($c in $e.Conflicts) {
    if ($ids.Contains($c) -and $e.Id -lt $c -and -not $Force) { throw ("Conflict: " + $e.Id + " and " + $c + " cannot be installed together (" + $e.Note + "). Use -Exclude.") }
  }
}

# ---------- preflight ----------
$master = @(Get-ChildItem -LiteralPath $modsDir -Filter 'KBMaster*.kfs' -ErrorAction SilentlyContinue)
if ($master.Count -eq 0) {
  if ($Force) { Write-Host 'WARNING: no KBMaster*.kfs in data\mods. These mods do nothing without Master.' }
  else { throw 'KBMaster*.kfs not found in data\mods. Install Master first (mods\kb2026-master\install.ps1).' }
} else { Write-Host ("Master found: " + $master[0].Name) }

$srcRoot = Join-Path $RepoDir 'Mods_ModdingExperiment_kingsbounty'
if (-not (Test-Path -LiteralPath $srcRoot)) { throw ("Not found: " + $srcRoot + " (check -RepoDir)") }
$tmp = Join-Path ([IO.Path]::GetTempPath()) ('kb26_comm_' + [guid]::NewGuid().ToString('N'))
New-Item -ItemType Directory -Path $tmp | Out-Null

function Find-Source($e) {
  $portFile = Join-Path (Join-Path $PSScriptRoot 'ported') $e.Kfs
  if (Test-Path -LiteralPath $portFile) { return $portFile }
  $hit = Get-ChildItem -LiteralPath $srcRoot -Recurse -Filter $e.Kfs -File -ErrorAction SilentlyContinue | Select-Object -First 1
  if ($hit) { return $hit.FullName }
  if ($e.Zip) {
    $z = Get-ChildItem -LiteralPath $srcRoot -Recurse -Filter $e.Zip -File -ErrorAction SilentlyContinue | Select-Object -First 1
    if ($z) {
      $d = Join-Path $tmp ([string]$e.Id)
      [IO.Compression.ZipFile]::ExtractToDirectory($z.FullName, $d)
      $k = Get-ChildItem -LiteralPath $d -Recurse -Filter $e.Kfs -File | Select-Object -First 1
      if ($k) { return $k.FullName }
    }
  }
  return $null
}
function Test-Zip([string]$p) {
  try { $a = [IO.Compression.ZipFile]::OpenRead($p); $n = $a.Entries.Count; $a.Dispose(); return ($n -gt 0) } catch { return $false }
}

$plan = New-Object System.Collections.Generic.List[object]
foreach ($e in ($chosen | Sort-Object { $_.Id })) {
  $src = Find-Source $e
  if (-not $src) { Write-Host ("SKIP " + $e.Id + ": source " + $e.Kfs + " not found under " + $srcRoot); continue }
  if (-not (Test-Zip $src)) { Write-Host ("SKIP " + $e.Id + ": " + $e.Kfs + " is not a valid .kfs (zip)"); continue }
  $plan.Add(@{ E = $e; Src = $src })
}

Write-Host ''
Write-Host ("Plan (" + $plan.Count + " mods) -> " + $modsDir)
foreach ($p in $plan) { Write-Host ("  " + $p.E.Id + "  " + $p.E.Kfs + "   " + $p.E.Name) }
if ($DryRun) { Write-Host 'DryRun: nothing copied.'; Remove-Item -LiteralPath $tmp -Recurse -Force; return }

# ---------- install ----------
$stamp = Get-Date -Format 'yyyyMMdd_HHmmss'
$bakDir = Join-Path $GameDir ('kb26_community_backup_' + $stamp)
$old = @{}
if (Test-Path -LiteralPath $manifest) {
  foreach ($line in (Get-Content -LiteralPath $manifest)) { $q = $line.Split('|'); if ($q.Length -ge 2) { $old[$q[1]] = $line } }
}
$newLines = New-Object System.Collections.Generic.List[string]
foreach ($p in $plan) {
  $name = [IO.Path]::GetFileName($p.Src)
  $target = Join-Path $modsDir $name
  $bak = ''
  if ((Test-Path -LiteralPath $target) -and -not $old.ContainsKey($name)) {
    if (-not (Test-Path -LiteralPath $bakDir)) { New-Item -ItemType Directory -Path $bakDir | Out-Null }
    $bak = Join-Path $bakDir $name
    Copy-Item -LiteralPath $target -Destination $bak -Force
  } elseif ($old.ContainsKey($name)) {
    $parts = $old[$name].Split('|'); if ($parts.Length -ge 3) { $bak = $parts[2] }
  }
  Copy-Item -LiteralPath $p.Src -Destination $target -Force
  $newLines.Add(([string]$p.E.Id) + '|' + $name + '|' + $bak)
  Write-Host ("installed " + $name)
}
# keep manifest lines of earlier runs that are not part of this run
foreach ($k in $old.Keys) { if (-not ($newLines | Where-Object { $_.Split('|')[1] -eq $k })) { $newLines.Add($old[$k]) } }
Set-Content -LiteralPath $manifest -Value $newLines -Encoding ASCII
Remove-Item -LiteralPath $tmp -Recurse -Force
Write-Host ''
Write-Host 'Done. Start a game and check: no Lua / KBMaster error windows at start.'
Write-Host 'Rollback: run this script again with -Uninstall (same -GameDir).'
Write-Host 'If KBMaster shows "insertion priority conflict" or "delete range intersect conflict", send me the full text.'
