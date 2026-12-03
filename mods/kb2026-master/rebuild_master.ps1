# KB_2026 kb2026-master: REBUILD the patched KBMaster with the fixed registration of the kb26 mod and put it into the game (Claude, 2026-11-30).
# Why: the first build registered the mod in a block of the Master core that never runs in the game (no chest medal, no debug window),
#      and used a wrong line number for the chest hook. Details: docs/KBMASTER_PLAN.md, section "Why the medal was not given".
# Run on the TEST COPY, game closed, PowerShell (admin if the game is in Program Files). Python 3 is needed (the same one as for kb_manifest.py).
#   .\rebuild_master.ps1 -GameDir "C:\Users\NewHero\Desktop\KB_test_copy\KB The Legend EE"          # with the debug windows (first 3 chests)
#   .\rebuild_master.ps1 -GameDir "..." -NoDebug                                                    # without debug windows
# Needs the ORIGINAL Master in the repo: kbmaster\KBMaster_1.3.1_for_1.7.kfs (git pull). Backup of the old file: *.before_fix_<time>.
param(
  [Parameter(Mandatory=$true)][string]$GameDir,
  [switch]$NoDebug,
  [switch]$UnlockSkills,   # the 6 class-locked skills (hi_magic, alchemist, rune_stone, holy_rage, iron_fist, rage) become available to EVERY class, once per save, also OLD saves (applied at the first chest/battle)
  [switch]$ProbeSlots,   # TEST for OLD saves: at the first chest/battle re-apply the hero slot table once (window "KB26 slots probe")
  [int]$MagicSlots = 90, # size of the left magic inventory (43..42+N); keep equal to what tools\magic_slots.py set
  [string]$MedalTypes = '',   # slot types of the medal slots 13..42 (default: any item). TEST: mslot  (medals only; per-slot icons/hints may come back)
  [switch]$ProbeAdd     # TEST: at the first chest add the rank-I medal of every family and show the result of each add
)
$ErrorActionPreference = 'Stop'
$here = $PSScriptRoot
$orig = [IO.Path]::GetFullPath((Join-Path $here '..\..\kbmaster\KBMaster_1.3.1_for_1.7.kfs'))
$payload = [IO.Path]::GetFullPath((Join-Path $here '..\achievements-30\payload'))
$checker = [IO.Path]::GetFullPath((Join-Path $here '..\..\tools\kb_master_check.py'))
$out = Join-Path $here 'build_out_fix'
$mods = Join-Path $GameDir 'data\mods'
foreach ($p in @($orig, (Join-Path $payload 'ach30.lua'))) { if (-not (Test-Path -LiteralPath $p)) { throw "Not found: $p (git pull the repo first)" } }
if (-not (Test-Path -LiteralPath $mods)) { throw "Not found: $mods (check -GameDir)" }
$py = $null
foreach ($c in @('python', 'py', 'python3')) { if (Get-Command $c -ErrorAction SilentlyContinue) { $py = $c; break } }
if (-not $py) { throw 'Python 3 not found in PATH.' }
$args1 = @((Join-Path $here 'build_kb2026_master.py'), '--master', $orig, '--payload', $payload, '--out', $out, '--master-only')
if (-not $NoDebug) { $args1 += '--debug' }
if ($ProbeAdd) { $args1 += '--probe' }
if ($ProbeSlots) { $args1 += '--probe-slots' }
if ($UnlockSkills) { $args1 += '--unlock-skills' }
$args1 += @('--magic-slots', $MagicSlots)
if ($MedalTypes) { $args1 += @('--medal-types', $MedalTypes) }
Write-Host "building the patched Master ($py) ..."
& $py @args1
if ($LASTEXITCODE -ne 0) { throw "build failed (exit $LASTEXITCODE)" }
$built = Join-Path $out 'KBMaster_1.3.1_for_1.7_KB2026.kfs'
if (-not (Test-Path -LiteralPath $built)) { throw "build output missing: $built" }
# optional static check without the game (needs: pip install lupa)
& $py -c "import lupa" 2>$null
if ($LASTEXITCODE -eq 0) {
  Write-Host "`nstatic check (Lua emulation):"
  & $py $checker $built --level 3
  if ($LASTEXITCODE -ne 0) { throw 'static check FAILED - nothing was copied to the game.' }
} else { Write-Host "`n(static check skipped: pip install lupa to enable it)" }
$target = Join-Path $mods 'KBMaster_1.3.1_for_1.7.kfs'
if (Test-Path -LiteralPath $target) {
  $bak = $target + '.before_fix_' + (Get-Date -Format 'yyyyMMdd_HHmmss')
  Copy-Item -LiteralPath $target -Destination $bak; Write-Host "backup: $bak"
} else { Write-Host 'WARNING: no KBMaster kfs in data\mods yet (copying the fixed one anyway); the .txt manifest must be there too.' }
Copy-Item -LiteralPath $built -Destination $target -Force
Write-Host "`nDone: $target"
Write-Host 'Start a NEW game (or load an early save), open a chest. Expected: a window "KB26 DEBUG counters" (first 3 chests), then at hero level >= 2 the window "Medal received" and the medal in the backpack.'
