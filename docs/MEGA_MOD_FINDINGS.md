# 📦 Kings Bounty MEGA_Mod: что внутри (Claude, 2026-12-01)

Владелец перепаковал `Kings Bounty MEGA_Mod.rar` в `Mods_ModdingExperiment_kingsbounty/mega mod.zip` (748 файлов). Разобрано статически, сравнено с настоящей `ses` Legend (`МОДИНГ/reserve/ses.kfs`).

**Что это.** Не подмод Master, а самостоятельный мод-переделка из старых лет: плоская папка файлов (`Mod/Mod/Files`, `Creatures`, `Shop and Runen`), которую копируют поверх игры. Из 596 файлов `Files` 5 совпадают с оригиналом, 226 изменены, 365 новые.
- **Баланс и контент:** `items.txt` (405 КБ против 292 КБ), `spells.txt/lua` (222 КБ против 115 КБ), `skills.txt/lua`, `special_attacks.lua`, `spells_power/common/hint.lua`, `unit_features.lua`, `morale.txt`, `specials.txt`, `wifes.txt`, `hero.txt`, `logic.txt` (комментарии на немецком, `difficulty_k`: опыт 6.7-13.4, лидерство 170-306 и т.д.).
- **Карты:** переписаны почти все `*.embryos.loc` (расстановка врагов и объектов на всех локациях) и `embryos.txt`.
- **Скрипты боя:** изменены `arena.lua`, `pawn.lua`, `boss.lua`, `boxes.lua`, `armygen.lua`, `logic_hero.lua`, `combat_log.lua`, `spirit_*.lua`; добавлены `kritchance.lua`, `herolups_hint.lua` (= наш 111), `book.ui`.
- **Графика/звук:** 70 `.atom` (эффекты заклинаний), 22 `.png`, 122 `.atom` юнитов (`Creatures`), текстовые `*.lng` (en/de), диалоги (`.chat/.hero/.qst`).
- **«Shop and Runen»:** тот же Армейский магазин и Обменник рун, что мы ставим как 102/103, в старой loose-форме.

**Вывод: целиком не ставим.** Он заменяет те самые файлы, которые правят Master и наши моды (`arena.lua`, `logic_hero.lua`, `items.txt`, `hero.txt`, `logic.txt`), и переписывает баланс/карты под другой набор правил: совместимость в принципе невозможна (см. readme Master, п. 1). Статус «X».
Как копилка идей: схема «Shop and Runen» (есть у нас), `kritchance.lua` (шанс крита; в Master 1.3.1 уже есть), разные `difficulty_k`, атомы эффектов заклинаний. Если понравится конкретная часть - вырезать её по одной и переносить в формат подмода Master отдельной задачей.

**Подсветка предметов:** в `logic.txt` мода нет ни `boxradar`, ни `radar` (проверено поиском по всем 748 файлам).
