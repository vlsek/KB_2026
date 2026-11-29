# KB_2026: finds where the game updates battle counters in the Lua scripts (to hook achievements at battle end). READ-ONLY.
# Output: Desktop\kb_hooks.txt . Run: powershell -ExecutionPolicy Bypass -File .\find_hooks.ps1 -GameDir "<path>\KB The Legend EE"
param([Parameter(Mandatory=$true)][string]$GameDir)
$ses = Join-Path $GameDir 'sessions\base\ses'
$out = Join-Path $env:USERPROFILE 'Desktop\kb_hooks.txt'
"== counters (GVNumInc / battles_count / enemy_units_killed / damage_ / heroes_killed / bosses)" | Out-File $out -Encoding utf8
Get-ChildItem $ses -Filter *.lua -Recurse | Select-String -Pattern 'battles_count|enemy_units_killed|damage_magic|heroes_killed|bosses_killed|killed_|GVNumInc' -Context 3,3 | ForEach-Object { $_.ToString() } | Select-Object -First 400 | Out-File $out -Append -Encoding utf8
"== function names with combat/battle/arena/end" | Out-File $out -Append -Encoding utf8
Get-ChildItem $ses -Filter *.lua -Recurse | Select-String -Pattern '^\s*function\s+\w*(combat|battle|arena|win|end|victory|kill|quest|spell|spirit|buy|sell|pacif|wife|marry)\w*' | ForEach-Object { $_.ToString() } | Select-Object -First 300 | Out-File $out -Append -Encoding utf8
Write-Host "Done: $out"
