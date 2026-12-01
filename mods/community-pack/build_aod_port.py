#!/usr/bin/env python3
"""
build_aod_port.py - собирает порт мода 114 «Армия Тьмы» для KB_2026 (Claude, 2026-12-01).

Что делает с оригинальным mod_17_master_114_armyofdark.kfs:
  * убирает xtra/itextures.dat      - по содержимому совпадает с itextures.dat из KBMaster 1.3.1 (проверяется ниже),
                                      но затеняет его и нашу регистрацию иконок (include master_tex_190);
  * убирает sound/sound_tables.txt  - он затирает список звуков Master (master_snd_101..200.csv);
                                      вместо него кладёт ту же таблицу под именем master_snd_114.csv (штатный способ Master)
                                      и оставляет оригинальный aod.csv (на него ссылается sound_tables мода 107);
  * убирает xtra/items.txt и xtra/special_params.txt - это полные копии игровых файлов с 1.7 (добавляют icethorn/driad в
                                      списки случайных армий и spiritist/darkmage в список «Архимага»). Заменами из .kfs
                                      их не сделать, а копия 1.7 затёрла бы файл из EE 2026. Правки перечислены в
                                      docs/ARMY_OF_DARKNESS_PORT.md.
  * всё остальное (юниты, текстуры, Lua, textures.sub, локализация, master/*) - без изменений.

  python mods/community-pack/build_aod_port.py            # из корня репозитория
Результат: mods/community-pack/ported/mod_17_master_114_armyofdark_kb26.kfs. Ничего в игре не трогает.
"""
import os, re, sys, zipfile, glob

HERE = os.path.dirname(os.path.abspath(__file__))
REPO = os.path.abspath(os.path.join(HERE, '..', '..'))
DROP = {'xtra/itextures.dat', 'sound/sound_tables.txt', 'xtra/items.txt', 'xtra/special_params.txt'}

def find(pattern):
    hits = glob.glob(os.path.join(REPO, 'Mods_ModdingExperiment_kingsbounty', '**', pattern), recursive=True)
    if not hits: sys.exit('not found: ' + pattern)
    return hits[0]

def norm_itextures(data):
    t = data.decode('utf-8', 'replace')
    t = re.sub(r'^==\S+', '', t, flags=re.M)
    return re.sub(r'\s+', '', t)

src = find('mod_17_master_114_armyofdark.kfs')
master = os.path.join(REPO, 'kbmaster', 'KBMaster_1.3.1_for_1.7.kfs')
zin = zipfile.ZipFile(src)
zm = zipfile.ZipFile(master)

# 1) itextures.dat: убеждаемся, что отбрасываем эквивалент, а не уникальные данные
a = zin.read('xtra/itextures.dat'); b = zm.read('txt_include 1.7/itextures.dat')
inc = lambda d: sorted(re.findall(r'^==(\S+)', d.decode('utf-8', 'replace'), re.M))
if norm_itextures(a) != norm_itextures(b) or inc(a) != inc(b):
    sys.exit('itextures.dat of 114 differs from Master: do not drop it blindly')
if 'master_tex_190.txt' not in inc(b):
    sys.exit('Master itextures has no include for 190 (our medals): check')

out_dir = os.path.join(HERE, 'ported'); os.makedirs(out_dir, exist_ok=True)
out = os.path.join(out_dir, 'mod_17_master_114_armyofdark_kb26.kfs')
if os.path.exists(out): os.remove(out)
with zipfile.ZipFile(out, 'w', zipfile.ZIP_DEFLATED) as zout:
    for i in zin.infolist():
        if i.filename in DROP: continue
        data = zin.read(i.filename)
        zout.writestr(i, data)
        if i.filename == 'sound/aod.csv':
            zout.writestr('sound/master_snd_114.csv', data)
print('written', out, os.path.getsize(out), 'bytes; dropped', sorted(DROP))
