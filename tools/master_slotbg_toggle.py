#!/usr/bin/env python3
"""KB_2026 (Claude): new game shows the same ring in every medal slot ("NAGRADY" panel), the old save shows the per-slot medal icons.
Hypothesis: for a slot type that HAS a slot_bgs entry the engine draws the type's background (ring) over the button's own podlozhka (UI icon);
the old save has slot types without such an entry, so the UI icon shows. This tool removes (or restores) the slot_bgs line(s) of the medal slots
(any line  <types>=inventory_slot_bgN.png/hero_slot_mslot[_N]). The magic-inventory line (43..72, hero_slot_magic) stays.
It looks in BOTH places where such a line can live (v2, 2026-12-01: the owner's line is in the loose file, not in Master):
  1) <game>\\sessions\\base\\ses\\hero.txt                (loose base file; backup hero.txt.kb26bg.bak)
  2) <game>\\data\\mods\\KBMaster*.kfs : txt_include 1.7/hero.txt   (backup KBMaster*.kfs.kb26bg.bak)
Usage: python tools/master_slotbg_toggle.py --game "<...>\\KB The Legend EE"          (remove the line(s))
       python tools/master_slotbg_toggle.py --game "<...>\\KB The Legend EE" --undo   (restore the backups)
Game closed, test COPY only, then start a NEW game."""
import argparse, glob, os, re, shutil, sys, zipfile
ENTRY = 'txt_include 1.7/hero.txt'
LINE = re.compile(r'(?m)^[ \t]*[A-Za-z0-9_,]+=inventory_slot_bg\d+\.png/hero_slot_mslot(?:_\d+)?[ \t]*\r?\n')
ap = argparse.ArgumentParser(); ap.add_argument('--game', required=True); ap.add_argument('--undo', action='store_true')
a = ap.parse_args()
loose = os.path.join(a.game, 'sessions', 'base', 'ses', 'hero.txt')
kfs_list = glob.glob(os.path.join(a.game, 'data', 'mods', 'KBMaster*.kfs'))
targets = ([loose] if os.path.exists(loose) else []) + kfs_list
if not targets: sys.exit('neither %s nor data\\mods\\KBMaster*.kfs found - wrong --game folder?' % loose)

if a.undo:
    done = 0
    for t in targets:
        bak = t + '.kb26bg.bak'
        if os.path.exists(bak): shutil.copyfile(bak, t); os.remove(bak); print('restored', t); done += 1
    sys.exit(0 if done else 'no backup - nothing to undo')

def show_bg(raw, title):
    print('slot_bgs lines in %s:' % title)
    for l in raw.splitlines():
        if 'inventory_slot_bg' in l: print('  ' + l.strip())

changed = 0
for t in targets:
    is_zip = t.lower().endswith('.kfs')
    if is_zip:
        zin = zipfile.ZipFile(t); raw = zin.read(ENTRY).decode('latin-1')
    else:
        raw = open(t, 'rb').read().decode('latin-1')
    found = LINE.findall(raw)
    if not found:
        print('[%s] no medal-slot slot_bgs line (hero_slot_mslot) here.' % t); show_bg(raw, t); continue
    for l in found: print('[%s] removing: %s' % (t, l.strip()))
    new = LINE.sub('', raw).encode('latin-1')
    bak = t + '.kb26bg.bak'
    if not os.path.exists(bak): shutil.copyfile(t, bak)
    if is_zip:
        tmp = t + '.tmp'
        with zipfile.ZipFile(tmp, 'w', zipfile.ZIP_DEFLATED) as zo:
            for info in zin.infolist():
                zi = zipfile.ZipInfo(info.filename, info.date_time); zi.compress_type = zipfile.ZIP_DEFLATED; zi.external_attr = info.external_attr   # fresh ZipInfo: writestr mutates its argument
                zo.writestr(zi, new if info.filename == ENTRY else zin.read(info.filename))
        zin.close(); os.replace(tmp, t)
    else:
        open(t, 'wb').write(new)
    changed += 1
if not changed: sys.exit('Nothing changed (no medal-slot slot_bgs line anywhere). Send the printed lists to Claude.')
print('done: %d file(s) changed | undo: --undo | now start a NEW game' % changed)
