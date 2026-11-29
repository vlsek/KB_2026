# История изменений из git (генерируется)

Автоматически собрано `tools/gen_git_history.py` из `git log`. Руками не править. Человеческий ченджлог - `CHANGELOG.md` (обязателен для каждого агента).

## 2026-11-27
**Агент 5**
- `16aaa3a` mods: medals-book (панель 18 медалей в стиле игры, описание под слотом); OWNER_TODO T-29; журнал
- `8e08165` mods: lua-api-dump (выгрузка списка Lua API); tools: Run-KBMorning ставит его и собирает файл; журнал, OWNER_TODO
- `7ec2ade` Agent 1 (Claude, залито агентом 5): HANDOFF, slot_dump/slot_test1, журнал; находки: тип слота mslot подтверждён владельцем
- `18b2430` tools: Run-KBMorning.ps1 (один скрипт на все задачи владельца -> один zip); mods: medal-slots-test v2 (propbits=quest); OWNER_TODO T-19, журнал
- `80834dd` Agent 1 (Claude, залито агентом 5): LEGEND_MEDALS_FINDINGS, mods/ach-lua (Lua-выдача медали), журнал

**Владелец (vlsek)**
- `5535e1a` docs: log full medal slot and icon probe installation
- `3c9e411` docs: record full slot descriptions and art probe
- `13b5d0c` docs: prepare combined 18 medal UI playtest
- `96cefd5` docs: record 18 family tooltip and icon probes
- `13ae14d` docs: stage 18 medal tooltips and slot art
- `246459b` docs: document medal alias and quest tests
- `35aed2c` docs: update medal catalog with owner test
- `fcf0162` docs: log slot tooltip and item equip result
- `b4f0c2f` docs: record medal slot and item test result
- `fa4f0d2` docs: record alias and item lock test results
- `c158e3b` docs: record Agent 1 atlas review details
- `3354aa3` docs: record Agent 1 medal atlas review
- `a96328b` docs: use rank-specific Agent 1 icon map
- `cf13d1a` docs: map Agent 1 rank icon atlas
- `07eca3d` docs: add combined slot and medal icon test
- `82152de` docs: log medal content catalog and manual probe
- `123691b` docs: record medal catalog and pending icon probe
- `ff87819` docs: add 18 medal content catalog
- `4041060` docs: log medal quest flag experiment
- `0f7817a` docs: record medal lock flag probe
- `f6b52b8` docs: add quest flag lock probe step
- `525c935` docs: record medal start item cleanup
- `e301330` docs: record medal tooltip confirmation and cleanup
- `43f0ec0` docs: close medal tooltip and record start reward cleanup
- `d7d6c5e` fix partial medal slot installs and tooltip mapping
- `1645b13` fix medal slot installer preflight and partial layout handling
- `fe9fdd4` docs: record medal slot tooltip feedback (mods/medals-grid/README.md)
- `4069b08` docs: record medal slot tooltip feedback (mods/medal-slots/README.md)
- `4c8ea78` docs: record medal slot tooltip feedback (docs/WORKLOG.md)
- `433eb87` docs: record medal slot tooltip feedback (CHANGELOG.md)
- `bcf6012` docs: record medal slot tooltip feedback (OWNER_TODO.md)
- `58e5011` fix newline handling for mslot tooltip repair
- `c6f83e6` fix medal slot installer for existing partial mslot setup
- `03e914b` docs: record 18-slot medals UI staging (docs/WORKLOG.md)
- `57f3919` docs: record 18-slot medals UI staging (CHANGELOG.md)
- `20d0608` docs: record 18-slot medals UI staging (OWNER_TODO.md)
- `980ec3c` docs: record rank replacement probe
- `8eba0a8` docs: log medal rank replacement test
- `eb67d1c` docs: close popup test and add rank replacement
- `83bb4ab` docs: update medal progression test status
- `e6b398b` docs: record medal popup and item bonus
- `f8059dc` docs: log native medal popup test
- `13d9cf5` docs: close atlas test and add item bonus test
- `74449c0` docs: record atlas result and item bonus test
- `a677d7d` docs: add medal atlas owner test T-25
- `f390397` docs: record medal atlas integration
- `a4d8522` docs: log Agent 1 medal atlas test
- `292ce4d` docs: document medal art integration test
- `8161532` Record diagnostic cleanup in test copy
- `c89cde8` Record APIPROBE removal and preserve verified reward
- `3de67ad` Record custom form regression rollback
- `9e94f8d` Record map HUD restoration after form probe
- `513af83` Document formsolo UI regression and rollback
- `933c7ea` Record custom UI probe output
- `0d20a12` Record APIPROBE after custom form call
- `b8f8007` Record custom medal screen test stage
- `cab78b3` Record custom medal dialog probe setup
- `82902c3` Document custom medal UI screen probe
- `6e13869` Add custom dialog UI probe rollback
- `48a1bff` Add custom dialog UI probe installer
- `a5ba5d6` Record UI API probe preparation
- `95503c2` Record UI API probe setup
- `dcef729` Add UI API probe for Legend
- `1f4c39e` Record UI and reward decoupling
- `26bb894` Record decoupled rank UI and stat bonus
- `385358a` Clarify decoupled medal UI and bonus architecture
- `b8fc59e` Record independent UI marker and bonus test
- `b7c1368` Record visible inventory medal and separate reward
- `0ad51cb` Record persistent rank badge test stage
- `4825599` Record backpack badge prototype installation
- `1e5c27e` Document persistent rank badge test
- `f2c60e6` Add rollback for rank badge prototype
- `38b6bc3` Add no-equip rank badge installer
- `5446f11` Record verified medal progression gameplay
- `a0ec8d8` Record gameplay success and UI constraints
- `5d655c3` Record verified medal prototype and UI fallback
- `68748c1` Record idempotent medal reward verification
- `ae21402` Record duplicate-reward check passed
- `4fdcf5f` Record permanent medal bonus confirmation
- `0258109` Record permanent intellect reward confirmation
- `efbd69b` Record medal popup gameplay result
- `bddb3d0` Record first in-game medal popup result
- `fe67241` Record test-copy prototype installation
- `44b69f2` Record prototype installation in test copy
- `2df9db1` Record no-item medal prototype
- `36b96e8` Record permanent medal gameplay prototype
- `038b73e` Document permanent medal gameplay prototype
- `e4c48f2` Document manual permanent medal prototype
- `33274f1` Add rollback script for permanent medal prototype
- `6e07fa6` Add safe installer for permanent medal prototype
- `22d473d` Add permanent chest medal prototype
- `fa0221d` Record medal progression fallback
- `4e6543f` Record permanent medal bonus fallback research
- `b549516` Document non-equipment medal progression fallback
- `27bc5b4` docs: record medal API constraints
- `3d4715b` docs: record final APIPROBE findings
- `6a7395e` docs: update medal design with live API findings
- `b38e912` docs: record post-grant probe findings
- `5b2f43a` docs: record post-grant medal probe
- `5846041` debug: inspect h_slots table lookup
- `cc30203` docs: correct probe ordering and API name
- `6786adb` docs: correct API probe interpretation
- `7e23621` fix: correct diagnostic installer messages
- `cfafd6a` fix: order API probe after medal grant
- `aae36ce` fix: probe actual hero slot API
- `c8b2c5c` test: probe medal slot APIs
- `379e4e9` docs: record item and slot API findings
- `657bf21` test: probe medal item and slot queries
- `d0261f5` docs: record focused API probe status
- `5b1204a` docs: capture APIDUMP IO limits and medal grant
- `6c9538e` refine: keep medal API probe concise
- `6454870` refactor: show focused medal API probe
- `ba8c0fe` fix: support game Lua file output
- `f569b59` docs: record Lua 5.0 dump diagnosis
- `d573c58` fix: use Lua io output API for game dump
- `a9686ac` docs: record APIDUMP test status
- `0c547a8` docs: record APIDUMP test status
- `c76613d` docs: record medal and API dump handoff
- `d3c2783` docs: log medal system and API dump fix
- `1a39feb` docs: записать решения владельца по медалям
- `77482af` docs: уточнить автоматическую систему медалей
- `324af1b` tools: report API dump write errors

**Агент 4**
- `a2bfdea` mods: medal-slots (mslot, слоты 13..30), medals-grid (18 слотов, компактно, подсказки при наведении); docs: CHANGELOG, WORKLOG, OWNER_TODO T-24
- `dbc568f` docs: CHANGELOG.md обязателен (+AGENTS), gen_git_history; mods: items-from-wotn (16 предметов, тест pwsh); docs: boxradar в Legend нет; OWNER_TODO T-23

**Агент 2**
- `53d2640` mods: medals-panel (панель наград справа от окна героя, 32:9); OWNER_TODO T-22/Q-11; журнал

**Claude (координатор)**
- `170f9d2` docs: проект медалей (MEDALS_DESIGN), план возврата KBMaster, итоги утреннего прогона, OWNER_TODO T-21/Q-10, ROADMAP этап 9, журнал
- `5eff3b4` docs: OWNER_TODO T-20/Q-09, ROADMAP этап 8, журнал (повтор: прошлый коммит не включил эти правки)
- `85f7398` docs: официальное обновление Legend 2026 (достижения), обзор модов других игр, OWNER_TODO T-20/Q-09, ROADMAP этап 8, журнал

## 2026-11-28
**Владелец (vlsek)**
- `9550485` docs: separate medal rank bonuses and display
- `b7aef10` docs: note standard medal slots retest
- `43d8495` docs: note standard mslot rollback applied
- `98a778a` docs: mark medal type rollback ready to test
- `bd0b2e7` docs: log standard mslot retest setup
- `1ff47c6` docs: record standard medal slot test setup
- `5852007` docs: fix medal catalog paragraph formatting
- `9e7ad7e` docs: record four-rank medal test findings
- `cfd1b44` docs: update medal slot test status
- `4aa23f5` docs: add medal compatibility retest
- `dbd4016` docs: log four-grade medal feedback
- `3e61ab1` docs: record medal rank test results
- `d4e1ffc` docs: align medal catalog to four grades
- `b505595` design: define four grades for each medal family
- `04e5156` design: give all medal families four grades

## 2026-11-25
**Агент 4**
- `a4c0bf6` mods: gfx-preset; docs: поиск по ses для #12, журнал; OWNER_TODO T-18, Q-08
- `412c0b0` mods: lua-probe (проверка Lua API Legend); docs: kb.exe без медалей, журнал

**Агент 3**
- `ac8f9f4` docs: Злобоглаз и фамильяр - варианты реализации; tools: Get-KBOwnerPack собирает моды Master и скрипты фамильяра; OWNER_TODO: Q
- `e0fd610` docs: сводная таблица достижений серии с рекомендациями (ACHIEVEMENTS_MASTER); tools: Get-KBOwnerPack собирает локализацию медалей; журнал
- `74aeb4b` tools: Get-KBOwnerPack.ps1 (T-01/T-11/T-12 одним запуском); mods: medal-slots-test - проверка hero.txt до изменений; docs: роль агента 3, T-14, журнал

**Claude (координатор)**
- `344b030` docs+tools: апскейл текстур (опись, конвейер), список достижений Legend с порогами, OWNER_TODO T-14/T-15/Q-06/Q-07, ROADMAP этап 7, журнал
- `c440860` agent1 (залито Claude): mods/stats-panel, docs/FORUM_STATS.md, tools/extract_png.ps1, OWNER_TODO T-12/T-13/Q-05, журнал
- `4b5c7ff` tools: kb_split, kb_extract; docs: SERIES_FINDINGS, reports/, CROSS_GAME 4-5, OWNER_TODO T-11, журнал
- `d6df00d` tools: kb_manifest/kb_compare/kb_grep - сравнение игр по содержимому .kfs; docs: CROSS_GAME, журнал
- `46ed204` achievements-ui: extract_assets.ps1 - ошибки доступа, вывод на рабочий стол, только нужные картинки
- `5b62603` scripts: все .ps1 только ASCII; правило для агентов в AGENTS.md
- `89d7b8c` achievements-ui: пробный интерфейс достижений под 32:9 (генератор, скрипт картинок, README)
- `55f1de0` docs: интерфейс достижений WotN/DS, статистика records, пороги из Steam
- `d7dc2f0` docs: поля интерфейса CW/RS (питомец, награды, баффы) для виджетов и достижений
- `54042c9` ui: журнал заданий по центру 32:9 (v6); docs: бэклог — виджет фамильяра
- `abae092` docs: бэклог — прогресс достижений на карте и в бою (32:9); журнал
- `3149e65` ui: арена v4 — блоки по краям экрана; tools: генераторы 32:9

**Агент 2**
- `d66a12a` docs: OWNER_TODO.md - единый список задач для владельца; AGENTS.md: правила заполнения; README, журнал
- `c765b92` mods: map-stats-test (поля статистики в нижней панели карты); tools: Find-KBText.ps1; docs: план 'предметы на карте', roadmap, журнал
- `55f427d` ui: кольцо прогресса загрузки на 3 px выше, ui_nudge.py и NUDGE в gen.py; docs: полный снимок Legend перенесён из ветки, журнал
- `ecebe60` tools: Get-KBManifest.ps1 - манифест и сравнение всех игр одним запуском (без Python); docs: роль агента 2, листинг kfs Legend, журнал

**Агент 1**
- `56c9653` mods: medal-slots-ui (hero.ui + 6 слотов медалей), схема hero.ui Legend, roadmap (архив агента 1, залит агентом 2)

**Владелец (vlsek)**
- `6278326` Add files via upload
- `c6f752d` Update WORKLOG.md
- `1c442b2` Update ROADMAP.md
- `6b5e5a4` Add files via upload
- `4ccd659` Add files via upload

**Агент 5**
- `3800070` docs: схема окна героя Legend и свободные зоны под слоты медалей
- `3c1876d` gameplay: medal-slots-test (этап 1), docs: слоты 9-12 = слоты жены, журнал
- `afde7c1` docs: слоты под медали - что известно и что проверить
- `8fb616d` docs: план достижений в Legend без новых форм (путь A/B)
- `c07d2e9` docs: достижения в exe - классов форм нет в Legend kb.exe, варианты; журнал
- `a07b158` docs: исследование графики (game.ini, DXVK/dgVoodoo2), 32:9 проверен владельцем, журнал

## 2026-11-24
**Claude (координатор)**
- `f05472b` ui: мод 32:9 v4; docs: реальная структура игр, .kfs как zip, новые скрипты
- `20bcb89` docs: структура папки игры и скрипт снимка структуры
- `a02b9dd` repo: структура координации, правила для агентов, мод 32:9 v3

**Агент 4**
- `d80eeeb` achievements-test v3: тестовый порог 1
- `19e20bf` achievements-test v2: include в items.txt; бэклог: злобоглаз, UI достижений
- `0a0d807` mods: achievements-test (пробное достижение Высший маг)
- `e5acc8c` docs: достижения всей серии (DS, WotN, CW, RS), тексты, классификация
- `a2800fc` docs: kfs=zip, достижения WotN, карта скриптов Legend; tools: kfs_unpack

**Агент 5**
- `3502c8d` docs: дампы всех игр серии (GOG), находки; правила: всем агентам можно пушить в main
