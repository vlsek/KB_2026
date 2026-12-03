#!/usr/bin/env python3
"""medal_shop_fix.py (Claude, 2026-12-03): keep the KB26 medals OUT of castle shops.

Why: the medals are plain `propbits=artefact` items, so the game's random shop stock (ir_type=artefact / '*') can pick them.
Quest items (propbits has `quest`) never reach shops but cannot be worn in the medal slots (checked by the owner), so we use the
other flag that stock "unique" artefacts carry: `rare` -> `propbits=artefact,rare` (9 stock artefacts have exactly this pair and are wearable).
This is a TEST of an engine rule that cannot be read from the data: new game, look at the stock of several castle shops.

  python tools/medal_shop_fix.py --game "C:\\...\\KB_test_copy\\KB The Legend EE"          # apply
  python tools/medal_shop_fix.py --game ... --undo                                         # restore the .kb26shop.bak copies
Edits Master_inc/master_itm_190.txt inside data/mods/mod_17_master_190_kb26medals*.kfs (only kb26m_* blocks). Game must be closed.
"""
import argparse, glob, os, re, shutil, sys, zipfile

ENTRY = 'Master_inc/master_itm_190.txt'
BAK = '.kb26shop.bak'

def patch_text(text):
    """propbits=artefact -> propbits=artefact,rare inside kb26m_* item blocks. Returns (new_text, changed_blocks)."""
    changed = 0
    def block(m):
        nonlocal changed
        body = m.group(0)
        new = re.sub(r'(?m)^([ \t]*propbits=)artefact([ \t]*\r?)$', r'\1artefact,rare\2', body)
        if new != body: changed += 1
        return new
    out = re.sub(r'(?ms)^kb26m_\w+[ \t]*\{.*?^\}', block, text)
    return out, changed

def rewrite(path, fn):
    tmp = path + '.tmp'
    n = 0
    with zipfile.ZipFile(path) as zin, zipfile.ZipFile(tmp, 'w', zipfile.ZIP_DEFLATED) as zout:
        for info in zin.infolist():
            data = zin.read(info.filename)
            if info.filename.replace('\\', '/').endswith(ENTRY):
                new, n = fn(data.decode('latin-1'))
                data = new.encode('latin-1')
            zout.writestr(info, data)
    os.replace(tmp, path)
    return n

def main():
    ap = argparse.ArgumentParser(); ap.add_argument('--game', required=True); ap.add_argument('--undo', action='store_true')
    a = ap.parse_args()
    mods = os.path.join(a.game, 'data', 'mods')
    if not os.path.isdir(mods): sys.exit('not found: %s (check --game)' % mods)
    files = [f for f in glob.glob(os.path.join(mods, 'mod_17_master_190_kb26medals*.kfs')) if not f.endswith('.bak')]
    if a.undo:
        done = 0
        for b in glob.glob(os.path.join(mods, '*' + BAK)):
            shutil.copyfile(b, b[:-len(BAK)]); print('restored:', b[:-len(BAK)]); done += 1
        print('Undo done.' if done else 'Nothing to restore.'); return
    if not files: sys.exit('mod_17_master_190_kb26medals*.kfs not found in data\\mods (is the medal sub-mod installed?)')
    for f in files:
        if not os.path.exists(f + BAK): shutil.copyfile(f, f + BAK); print('backup:', f + BAK)
        n = rewrite(f, patch_text)
        print('%s: %d medal blocks now propbits=artefact,rare' % (os.path.basename(f), n))
        if n == 0: print('  (0 changed: already patched, or the item file still has mslot/other propbits; run Fix-MedalItems.ps1 first)')
    print('\nNow start a NEW game: (1) castle shops - medals gone? (2) medals still wearable in the slots? (3) tooltip type of a medal.')

main()
