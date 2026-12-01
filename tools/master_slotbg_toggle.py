#!/usr/bin/env python3
"""KB_2026 (Claude): new game shows the same ring in every medal slot ("NAGRADY" panel), the old save shows the per-slot medal icons.
Hypothesis: for a slot type that HAS a slot_bgs entry the engine draws the type's background (ring) over the button's own podlozhka (UI icon);
the old save has slot types without such an entry, so the UI icon shows. This tool removes (or restores) the slot_bgs line of the medal slots
(key = 8 item types + mslot) inside KBMaster's txt_include 1.7/hero.txt in data\\mods\\KBMaster_*.kfs. The magic-inventory line (43..72) stays.
Usage: python tools/master_slotbg_toggle.py --game "<...>\\KB The Legend EE"          (remove the line; backup KBMaster_*.kfs.kb26bg.bak)
       python tools/master_slotbg_toggle.py --game "<...>\\KB The Legend EE" --undo   (restore the backup)
Game closed, test COPY only, then start a NEW game."""
import argparse, glob, os, re, shutil, sys, zipfile
ENTRY = 'txt_include 1.7/hero.txt'
LINE = re.compile(r'(?m)^[ \t]*weapon,shield,boots,artefact,regalia,helmet,belt,armor,mslot=[^\r\n]*hero_slot_mslot[ \t]*\r?\n')
ap = argparse.ArgumentParser(); ap.add_argument('--game', required=True); ap.add_argument('--undo', action='store_true')
a = ap.parse_args()
fs = glob.glob(os.path.join(a.game, 'data', 'mods', 'KBMaster*.kfs'))
if len(fs) != 1: sys.exit('expected exactly one KBMaster*.kfs in data\\mods, found %d' % len(fs))
kfs = fs[0]; bak = kfs + '.kb26bg.bak'
if a.undo:
    if not os.path.exists(bak): sys.exit('no backup - nothing to undo')
    shutil.copyfile(bak, kfs); os.remove(bak); print('restored', os.path.basename(kfs)); sys.exit()
zin = zipfile.ZipFile(kfs)
raw = zin.read(ENTRY).decode('latin-1')
n = len(LINE.findall(raw))
if n != 1: sys.exit('slot_bgs line for the medal slots: expected 1, found %d - this Master is not the KB2026 build. Nothing changed.' % n)
new = LINE.sub('', raw, count=1).encode('latin-1')
tmp = kfs + '.tmp'
with zipfile.ZipFile(tmp, 'w', zipfile.ZIP_DEFLATED) as zo:
    for info in zin.infolist():
        zo.writestr(info, new if info.filename == ENTRY else zin.read(info.filename))
zin.close()
if not os.path.exists(bak): shutil.copyfile(kfs, bak)
os.replace(tmp, kfs)
print('removed the medal-slot slot_bgs line from', os.path.basename(kfs), '| undo: --undo')
