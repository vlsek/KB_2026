# Медали-ачивки в Legend: что выяснено (агент 1, 2026-11-27)

## Подтверждено в игре
- Нативной формы ачивок в `kb.exe` нет (кода медалей нет) -> ачивки только скриптами Lua.
- Слоты под медали в окне героя (6 кнопок `slot_13..18`, `mods/medal-slots-ui`) отображаются; клики проходят как у кнопок.
- Предмет-медаль в формате Legend (`category=o`, `race=neutral`, `hint_config=object_item`, `mods {}`, `params {}`) работает. **`propbits=medal` движок молча отвергает** (предмет не добавляется) - использовать `quest`.
- Стартовые предметы через `hero.txt` -> `items { имя=1 }` работают (медаль в рюкзаке с начала новой игры). Выдача из Lua `Logic.hero_add_item(name)` работает.
- Иконка: PNG-файлы мода не подходят, иконки предметов берутся из атласов. Родная `heroitem_quest_medal.png` показалась; тип в подсказке «Квестовый» при `propbits=quest`. При `rare` писалось «Unknow item type!».
- Названия типов: `rus_items_base.lng` -> `itm_weapon/armor/artefact/boots/regalia/shield/helmet/belt/quest/resource/map/usual/wife/child/diamond/recept`. Своего типа «Медаль» нет, добавлять строку в lng можно, но надо знать, как движок выбирает тип (по propbits).
- KBMaster 1.3.1 держит свои копии скриптов/hero.txt/items_monster.txt/itextures.dat; при нём правки loose-файлов игнорируются. Правки только через `Mod:insert` и инклюды `master_itm_NNN.txt`, `master_cfg_NNN.txt`, `master_tex_NNN.txt` (+ `texNNN.dds`, номера 101-200, реестр kingsbounty.ru). Хуки `KBMaster.PREDEF.arena_on_combat_end`, `logic_generation_hero`, `logic_regular_script`.

## Lua API (проверено)
Есть: `Game.GVNum/GVNumInc/GVSNum`, `Game.MessageBox` (заголовок «Ошибка»), `Game.InfoHint`, `Game.InvokeMsgBox`, `Logic.hero_add_item/hero_lu_item/hero_lu_var`. Нет: `Logic.hero_remove_item`, `Rec`. Lua 5.0 (нет `#`). Читаются счётчики `damage_magic`, `battles_count`, `enemy_units_killed`, `res_crystals_received`, `runes_might_received`.

## Формат itextures.dat
ASCII, CRLF, блоки `TEX1..TEX11`; каждый `block { filename, in_tex_pos, in_tex_size, geom_pos, geom_size, mask=offset,len }` (иконка предмета 52x52, mask len 338). Атлас - DDS 32 бита (мод фамильяра: `tex101.dds` 512x512 BGRA с мип-уровнями). `heroitem_quest_medal.png` в блоке на позиции (52,779).

## Карта-панель (статистика)
Поля `rec_*` значений не отдают (шаблоны подписей), `hero_*` - подписи. Ждём результат пробы `probe2` (`hero_*_num`).

## План (пожелания владельца 2026-11-27)
1. Отдельные слоты только для медалей-ачивок; медаль надевается автоматически, снять нельзя.
2. При повышении ранга медаль заменяется автоматически (`_1.._4`).
3. Подсказка слота: какая медаль может лежать и за что выдаётся.
4. Всплывающее окно «медаль получена».
Техника: слоты не как предметы, а как собственная отрисовка в hero.ui + Lua-флаги `kb26_med_<имя>=ранг`; подсказки через lng-ключи; окно через InvokeMsgBox/InfoHint; своя иконка - атлас `tex1NN.dds` через KBMaster.

## Подтверждено владельцем (2026-11-27, дописал агент 5 по консоли `kb_slot_test2.ps1`)
- Свой тип слота `mslot` работает: в `config.txt` в `propbits` добавлен следующий свободный бит (`mslot=0x1000000`, последний занятый - `artefact=0x800000`), в `hero.txt` слоты `13..18=mslot` + запись в `slot_bgs`, медаль `propbits=mslot`. Медаль надевается **только** в слоты 13-18 и не лезет в слоты артефактов. Откат: `kb_slot_test2.ps1 -Undo`, затем `kb_slot_test1.ps1 -Undo`.
- Скрипт `kb_slot_test2.ps1` в архивах агента 1 не пришёл (описание в консоли владельца); в репо будет воспроизведён как `mods/medal-slots` (агент 5).
- Не решено: автонадевание (в Lua Legend `Logic.hero_lu_item_on_body` не встречается - нужна проба API), запрет снятия, замена при повышении ранга (нет `Logic.hero_remove_item`; кандидат - `Logic.hero_lu_item(имя,"count",0)`), подсказка слота (ключ lng), окно «медаль получена».

## Результаты утреннего прогона 27.11 (владелец, `kb_morning_20261127_1123`; записал Claude)
- MS-1: в новой игре тестовая медаль лежит **в рюкзаке**, владелец вручную надевает её в один из 6 слотов. Автонадевание без Lua невозможно (`docs/MEDALS_DESIGN.md`).
- AD-1: окно APIDUMP появилось (файл `kb2026_apidump.txt` в копии, в zip не попал - запрошен в T-21). AL-1 нет, AL-2 нет, AL-3 да (ответы противоречат; гипотеза: два окна подряд из одного хука `scn_hero_takebox`).
- T-07 кольцо загрузки: нижнее. T-09: слоты не закрывают фон (нет). FPS до: 120.
- В `data\mods` основной игры и копии **нет модов KBMaster** (были 25.11). План возврата: `docs/KBMASTER_PLAN.md`.
- Образцы медалей других игр (`owner_pack/ref`): `medals.txt`, `achievements.txt`, `addon_rewards.lua` разобраны в `docs/MEDALS_DESIGN.md`. Идея эксперимента M-1: перенести реальную медаль Crossworlds в Legend один в один, возможно `propbits=medal` тогда будет принят.

## Обновление 2026-11-27 (вечер): подтверждено владельцем в игре
- Слоты 13..18 + тип `artefact` + медаль `propbits=artefact`: надевается и снимается (но влезает и в обычные артефактные слоты).
- Свой тип `mslot` (config.txt: следующий свободный бит 0x1000000; hero.txt: `slot_bgs` + `slots 13..18=mslot`; медаль `propbits=mslot`): **медаль надевается только в слоты 13..18**. Это то, что оформлено как `mods/medal-slots` (агент 4). Скрипт-проба: `mods/ach-lua/tests/kb_slot_test2.ps1`.
- Блок `propbits` в config.txt: wife 1, map 2, quest 4, medal 8, moral 0x10, container 0x20, nobody 0x40, rare 0x80, usable 0x100, dialog 0x200, child 0x400, npc 0x800, setbonus 0x1000, hidden 0x2000, multiuse 0x4000, helmet 0x10000, weapon 0x20000, shield 0x40000, armor 0x80000, belt 0x100000, boots 0x200000, regalia 0x400000, artefact 0x800000.
- Проба карты `probe2` (`mods/stats-panel/probe2`): `hero_attack_num/defense/intellect/money/mana/rage/level/ldrshp1` отдают числа (мана `13(13)`, ярость `0(25)`); `hero_crystals_num`, `mc1` пустые.
- Не проверено: автонадевание Lua (`Logic.hero_lu_item_on_body` - только проверка «надет ли»; команды «надеть» не найдено), запрет снятия, замена при апгрейде, подсказки слотов с условием, popup (путь Codex через `Game.InvokeMsgBox` работает).

## Типы предметов и подсказка «Unknow item type!» (Claude, 2026-11-29)
- Строка типа в подсказке предмета берётся из `rus_items_base.lng` (`itm_weapon`, `itm_armor`, `itm_artefact`, `itm_boots`, `itm_regalia`, `itm_shield`, `itm_helmet`, `itm_belt`, `itm_quest`, `itm_map`, `itm_wife`, `itm_child` и др.). У `propbits=rare` и у нашего `mslot` такой строки нет, поэтому подсказка показывает **«Unknow item type!»**. Механизм выбора строки (по имени бита или по таблице в exe) не подтверждён ❓.
- Диагностика владельца 29.11 (`medals_diag.txt`): слоты 13..42 типа `mslot` в 3 классах; `hero_3360x945.ui` рисует 30 слотов; 122 предмета с `propbits=mslot`; бэкапа `hero.txt.kb2026univ.bak` нет, то есть `universal-medal-slots` **не был установлен**. Поэтому в панель на 30 слотов не влезало ничего, кроме предметов `mslot`.
- Решение (мод `mods/medal-types`): слоты принимают набор существующих типов, медаль получает `propbits=artefact` (родное название «Артефакт»). Остаётся неизвестным, принимает ли движок слоты выше 30 (T-33 проверит по слотам 13, 30, 31, 42).
- Побочная находка: `-split "`r`n", -1` в PowerShell 7 не разрезает строки (счёт 1), в 5.1 это могло работать. Для разбиения на строки использовать `[regex]::Split($s, "`r`n")`.
