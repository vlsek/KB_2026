# arena-chests-test
Test: arena.txt `arenaboxes` 3 -> 6 entries (added box_chest_01_1, 06_1, 04_3 reusing templates box_temp_arena11-13).
Hypothesis (owner): engine places at most one chest per distinct type, so 3 types = 3 chests.
Install (TEST COPY, game closed): `powershell -ExecutionPolicy Bypass -File install.ps1 -GameDir "<KB The Legend EE>"`
Rollback: copy backup arena.txt from `kb2026_backups\arena-chests-*` back.
Unverified: that types 01_1/06_1/04_3 and templates work in arena; if a battle crashes or shows <6, report which.
