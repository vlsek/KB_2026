#!/usr/bin/env python3
"""KB_2026 (Claude): read-only snapshot of the state that decides the medal panel (right) / familiar / bottom panel. Changes NOTHING.
  python tools/kb_state.py --game "C:\\...\\KB_test_copy\\KB The Legend EE"
Writes Desktop\\kb_state.txt (or ./kb_state.txt) and prints the same. Send the file."""
import argparse, glob, os, re, sys, time, zipfile
ap = argparse.ArgumentParser(); ap.add_argument('--game', required=True); a = ap.parse_args()
G = a.game; out = []
def p(s=''): out.append(s)
def dt(f): return time.strftime('%Y-%m-%d %H:%M', time.localtime(os.path.getmtime(f)))
def rd(f): return open(f, 'rb').read().decode('cp1251', 'replace')
mods = os.path.join(G, 'data', 'mods')
p('== data\\mods (top level)')
for f in sorted(os.listdir(mods)) if os.path.isdir(mods) else []:
    fp = os.path.join(mods, f); p('  %-60s %10s  %s' % (f + ('\\' if os.path.isdir(fp) else ''), '' if os.path.isdir(fp) else os.path.getsize(fp), dt(fp)))
nsf = os.path.join(mods, '32_9-nsf')
p(); p('== data\\mods\\32_9-nsf')
for f in sorted(os.listdir(nsf)) if os.path.isdir(nsf) else []:
    fp = os.path.join(nsf, f); p('  %-40s %10s  %s' % (f, os.path.getsize(fp), dt(fp)))
p(); p('== .ui files: counts (podlozhka / kb26_med_ / slot_13 / slot_43 / slot_132 / rec_)')
for fp in sorted(glob.glob(os.path.join(mods, '**', '*.ui'), recursive=True)):
    t = rd(fp); c = [t.count(k) for k in ('podlozhka', 'kb26_med_', 'slot_13', 'slot_43', 'slot_132', 'rec_')]
    if any(c): p('  %-70s %s  %s' % (os.path.relpath(fp, mods), c, dt(fp)))
hu = os.path.join(nsf, 'hero_3360x945.ui')
if os.path.exists(hu):
    t = rd(hu); i = t.find('slot_13')
    p(); p('== hero_3360x945.ui around slot_13 (600 chars)'); p(t[max(0, i - 200):i + 400] if i >= 0 else '  slot_13 NOT in this file')
def hero_info(txt, label):
    p(); p('== ' + label)
    L = txt.split('\n'); shown = 0
    for k, l in enumerate(L):
        if re.match(r'^\s*(13|14|30|31|42|43|72|90|132)=', l) and shown < 14: p('  %d: %s' % (k + 1, l.strip()[:120])); shown += 1
    m = re.search(r'(?m)^\s*slot_bgs\s*\{', txt)
    if m:
        d = 0; j = m.end() - 1; s = j
        while j < len(txt):
            d += (txt[j] == '{') - (txt[j] == '}'); j += 1
            if d == 0: break
        blk = txt[m.start():j]; p('  slot_bgs block (%d chars):' % len(blk))
        for l in blk.split('\n')[:30]: p('    ' + l.rstrip()[:150])
    else: p('  no slot_bgs block')
ses = os.path.join(G, 'sessions', 'base', 'ses')
hf = os.path.join(ses, 'hero.txt')
if os.path.exists(hf): hero_info(rd(hf), 'loose sessions\\base\\ses\\hero.txt')
for kf in glob.glob(os.path.join(mods, 'KBMaster*.kfs')):
    z = zipfile.ZipFile(kf)
    if 'txt_include 1.7/hero.txt' in z.namelist(): hero_info(z.read('txt_include 1.7/hero.txt').decode('cp1251', 'replace'), os.path.basename(kf) + ' : txt_include 1.7/hero.txt')
p(); p('== backups / tool traces next to the game files')
for pat in ('*.kb26*', '*.kb2026*'):
    for f in sorted(glob.glob(os.path.join(ses, pat)) + glob.glob(os.path.join(nsf, pat)) + glob.glob(os.path.join(mods, pat))): p('  %s  %s' % (os.path.relpath(f, G), dt(f)))
p(); p('== hints kb26_med_ / hero_slot_mslot in lng inside kfs')
for kf in sorted(glob.glob(os.path.join(mods, '*.kfs'))):
    try:
        z = zipfile.ZipFile(kf); n1 = n2 = 0
        for n in z.namelist():
            if n.lower().endswith('.lng'):
                b = z.read(n); t = b.decode('utf-16', 'replace') if b[:2] in (b'\xff\xfe', b'\xfe\xff') else b.decode('cp1251', 'replace')
                n1 += t.count('kb26_med_'); n2 += t.count('hero_slot_mslot')
        if n1 or n2: p('  %-55s kb26_med_=%d hero_slot_mslot=%d' % (os.path.basename(kf), n1, n2))
    except Exception as e: p('  %s: %s' % (kf, e))
p(); p('== loose .lng files in the game folder: kb26_med_ / hero_slot_mslot / kb26_ach counts')
for fp in sorted(glob.glob(os.path.join(G, '**', '*.lng'), recursive=True)):
    if os.sep + 'mods' + os.sep in fp and fp.endswith('.lng') and '.kfs' in fp: continue
    try:
        b = open(fp, 'rb').read(); t = b.decode('utf-16', 'replace') if b[:2] in (b'\xff\xfe', b'\xfe\xff') else b.decode('cp1251', 'replace')
        c = (t.count('kb26_med_'), t.count('hero_slot_mslot'), t.count('kb26_ach_'))
        if any(c): p('  %-70s %s  %s' % (os.path.relpath(fp, G), c, dt(fp)))
    except Exception: pass
p(); p('== familiar 101 files')
for f in sorted(glob.glob(os.path.join(mods, 'mod_17_master_101_familiar*.kfs'))):
    z = zipfile.ZipFile(f); new = any(n.endswith('master_itm_101.txt') and b'familiar_xray' in z.read(n) for n in z.namelist())
    p('  %s  %d bytes  %s  -> %s' % (os.path.basename(f), os.path.getsize(f), dt(f), 'v1.4 (new)' if new else 'OLD'))
s = '\n'.join(out); print(s)
for d in (os.path.join(os.path.expanduser('~'), 'Desktop'), '.'):
    try: open(os.path.join(d, 'kb_state.txt'), 'w', encoding='utf-8').write(s); print('\nsaved:', os.path.abspath(os.path.join(d, 'kb_state.txt'))); break
    except Exception: pass
