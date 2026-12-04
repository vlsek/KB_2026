# rune-chest-test
Opened chest/box (map and battle) adds N runes (default 7 x rune_mind (spirit rune: paladin class in logic_hero.lua gets rune_mind; by analogy warrior=rune_might, mage=rune_magic=mind; in-game name not yet verified)) via boxes.lua `box_taken`.
Patch is inserted after `Logic.cur_to_hero_add_items()`; lines are marked `KB26_RUNES`.
Install/rollback: see install.ps1 / uninstall.ps1 (backup in `kb2026_backups\rune-chest-*`).
Params: `-Rune rune_mind|rune_might|rune_magic`, `-Count 7`.
Unverified in game: setter `Logic.hero_lu_item(name,"count",v)` is the same call logic_hero.lua uses at hero creation; getter form is from CHANGELOG notes.
Note: applies to every box (no per-chest filter); savegames made before the patch are not affected.
