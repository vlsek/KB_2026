#!/usr/bin/env python3
"""Layer 1 'MEGA content' (mod 195): extract NEW records/functions of MEGA_Mod.
usage: build_mega_content.py <mega Files dir> <ses dir> <out dir>
Writes: Master_inc/master_itm_195.txt (new spells/skills/specials/special_params),
scripts/mega_content_lua.lua (new Lua functions), deps_report.txt (undefined calls)."""
import os, re, sys, collections
sys.path.insert(0, os.path.join(os.path.dirname(__file__), '..', '..', 'tools'))
src = open(os.path.join(os.path.dirname(__file__), '..', '..', 'tools', 'mega_diff.py'), encoding='utf-8').read().split("mega, ses, outd")[0]
exec(src)

mega, ses, out = sys.argv[1:4]
os.makedirs(out + '/Master_inc', exist_ok=True); os.makedirs(out + '/scripts', exist_ok=True)

def raw_blocks(t):
    """like blocks() but keeps original text (with comments stripped) for emit"""
    t = re.sub(r'//[^\n]*', '', t); res = collections.OrderedDict(); i = 0
    pat = re.compile(r'(?m)^[ \t]*([A-Za-z_][\w.\-]*)[ \t]*\{')
    while True:
        m = pat.search(t, i)
        if not m: break
        d = 1; j = m.end()
        while j < len(t) and d:
            d += (t[j] == '{') - (t[j] == '}'); j += 1
        res[m.group(1)] = t[m.start():j]; i = j
    return res

parts = []; stats = {}
for f in ('spells.txt', 'skills.txt', 'specials.txt', 'special_params.txt'):
    a = blocks(load(find(ses, f))); rb = raw_blocks(load(find(mega, f)))
    new = [k for k in rb if k not in a]
    stats[f] = len(new)
    parts.append('// ---- from MEGA %s: %d new records ----\n' % (f, len(new)) + '\n'.join(rb[k] for k in new) + '\n')
# economy: 'original' (default) rescales new spell prices to base_price*tier; 'mega' keeps MEGA numbers (layer 2)
ECON = os.environ.get('MEGA_ECON', 'original')
if ECON == 'original':
    sp_base = raw_blocks(load(find(ses, 'spells.txt')))
    def _resc(mt):
        blk = mt.group(0); nm = mt.group(1); mm = re.match(r'(.+?)([2-4])$', nm)
        if not mm or mm.group(1) not in sp_base: return blk
        bp = re.search(r'\bprice\s*=\s*(\d+)', sp_base[mm.group(1)])
        if not bp: return blk
        return re.sub(r'\bprice\s*=\s*\d+', 'price=%d' % (int(bp.group(1)) * int(mm.group(2))), blk, count=1)
    parts = [re.sub(r'(?m)^[ \t]*(spell_\w+)[ \t]*\{.*?^\}', _resc, x, flags=re.S) if 'spells.txt' in x.split('\n')[0] else x for x in parts]
open(out + '/Master_inc/master_itm_195.txt', 'w', encoding='cp1251', errors='replace').write('\n'.join(parts))

# new lua functions
def funcs_raw(t):
    t = re.sub(r'--\[\[.*?\]\]', '', t, flags=re.S)
    lines = t.split('\n'); res = collections.OrderedDict(); cur = None; buf = []
    for l in lines:
        m = re.match(r'\s*function\s+([\w.:]+)\s*\(', l)
        if m and not l.startswith(' ' * 2 + 'function') or m and cur is None:
            if cur: res[cur] = '\n'.join(buf)
            cur = m.group(1); buf = [l]
        elif cur: buf.append(l)
    if cur: res[cur] = '\n'.join(buf)
    return res
luafiles = ['spells.lua', 'spells_power.lua', 'special_attacks.lua', 'spells_common.lua', 'skills.lua', 'unit_features.lua', 'pawn.lua', 'spells_hint.lua']
allnew = []; defined_ses = set(); newsrc = []; per = {}
for f in luafiles:
    a = luafuncs(load(find(ses, f))); defined_ses |= set(a)
    rf = funcs_raw(load(find(mega, f)))
    new = [k for k in rf if k not in a]
    per[f] = len(new); allnew += new
    newsrc.append('-- ==== new functions from MEGA %s (%d) ====\n' % (f, len(new)) + '\n'.join(rf[k] for k in new))
open(out + '/scripts/mega_content_lua.lua', 'w', encoding='cp1251', errors='replace').write('\n'.join(newsrc))
# dependency report: calls inside new functions to names defined nowhere
# every function name defined anywhere in the original scripts
for r, _, fs in os.walk(ses):
    for fn in fs:
        if fn.endswith('.lua'): defined_ses |= set(luafuncs(load(os.path.join(r, fn))))
text = '\n'.join(newsrc)
calls = set(re.findall(r'(?<![\w.:])([A-Za-z_]\w*)\s*\(', text))
known_api = {'if','while','for','function','and','or','not','return','local','pairs','ipairs','tonumber','tostring','string','table','math','type','print','loadstring','assert','error','select','unpack','next','setmetatable','getmetatable','rawget','rawset'}
unk = sorted(c for c in calls if c not in defined_ses and c not in set(allnew) and c not in known_api and not c[0].isupper())
rep = ['functions per file: %s' % per, 'records per table: %s' % stats, 'total new lua functions: %d' % len(allnew), 'calls to names not defined in original or new (%d, lowercase only):' % len(unk)] + unk
open(out + '/deps_report.txt', 'w', encoding='utf-8').write('\n'.join(rep))
print('\n'.join(rep[:4])); print(unk[:60])

# ---------- stage 2: texts, atoms, packaging ----------
import glob, shutil, zipfile, csv as _csv, gzip
def L2(p):
    b = open(p, 'rb').read()
    if b[:2] in (b'\xff\xfe', b'\xfe\xff'): return b.decode('utf-16')
    for e in ('utf-8-sig', 'cp1251'):
        try: return b.decode(e)
        except Exception: pass
def lkeys(t):
    d = collections.OrderedDict()
    for l in t.replace('\r\n', '\n').split('\n'):
        m = re.match(r'([^=/\s][^=]*)=(.*)', l)
        if m: d[m.group(1).strip()] = m.group(2)
    return d
locdir = sys.argv[4] if len(sys.argv) > 4 else None     # unpacked loc_ses (Russian)
creatures = os.path.join(mega, '..', 'Creatures')
rus = {}
if locdir:
    for p in glob.glob(locdir + '/*.lng'): rus.update(lkeys(L2(p)))
en = {}
for p in glob.glob(mega + '/en_*.lng'): en.update(lkeys(L2(p)))
itm_text = open(out + '/Master_inc/master_itm_195.txt', 'rb').read().decode('cp1251', 'replace')
ids = set(re.findall(r'(?m)^[ \t]*([A-Za-z_][\w.\-]*)[ \t]*\{', itm_text))
toks = set(re.findall(r'[A-Za-z_]\w*', itm_text))
need = [k for k in en if k in toks or any(k.startswith(i + '_') for i in ids)]
roman = {'2': ' II', '3': ' III', '4': ' IV', '5': ' V', '6': ' VI'}
def rbase(k):
    return re.sub(r'((?:spell|skill|special|feat)_[a-z_]*?[a-z])([2-6])(_|$)', r'\1\3', k) if not k.startswith('SN_') else re.sub(r'([a-z])([2-6])$', r'\1', k)
out_lines = ['// MEGA content (195): Russian = base Russian text with level suffix; [EN] = English fallback from MEGA']
derived = fallback = 0; fb_keys = []
for k in need:
    if k in rus: continue
    b = rbase(k); v = None
    if b != k and b in rus:
        v = rus[b]
        if k.endswith('_name') or k.endswith('_caption'):
            m = re.search(r'([2-6])(?:_name|_caption)?$', k.replace('_name', '').replace('_caption', ''))
            v = v.rstrip() + roman.get(m.group(1), '') if m else v
        derived += 1
    else:
        v = en[k]
        if not v.startswith('^') and v.strip() and not re.match(r'^\[|^<', v): v = '[EN] ' + v
        fallback += 1; fb_keys.append(k)
    out_lines.append('%s=%s' % (k, v))
os.makedirs(out + '/Loc', exist_ok=True)
open(out + '/Loc/rus_mega_content.lng', 'wb').write(b'\xff\xfe' + ('\r\n'.join(out_lines) + '\r\n').encode('utf-16-le'))
# atoms referenced by new records/functions that MEGA ships and the original game lacks
listing = set()
lp = os.path.join(os.path.dirname(__file__), '..', '..', 'docs', 'dumps', '2026-11-25_legend_kfs_listing.csv.gz')
for r in _csv.DictReader(gzip.open(lp, 'rt', encoding='utf-8-sig', errors='replace')):
    listing.add(os.path.basename(r['Path'].replace('\\', '/')).lower())
alltext = itm_text + text
atoms_new = []; atoms_repl = []
for p in sorted(glob.glob(mega + '/*.atom')):
    n = os.path.basename(p)
    if n[:-5] in alltext:
        (atoms_repl if n.lower() in listing else atoms_new).append(n)
for n in atoms_new: shutil.copy(os.path.join(mega, n), os.path.join(out, n))
open(out + '/195.mod', 'wb').write('MEGA: новый контент (ступени заклинаний, навыки, специальности), версия 0.1 для Мастер-Мода\r\nАвтор: MEGA_Mod, порт для KB_2026'.encode('cp1251'))
with open(out + '/README_build.txt', 'w', encoding='utf-8') as fh:
    fh.write('texts: derived_from_rus_base=%d english_fallback=%d (already in rus: %d)\n' % (derived, fallback, len(need) - derived - fallback))
    fh.write('atoms new (included): %s\natoms replacing originals (NOT included): %d\n' % (atoms_new, len(atoms_repl)))
    fh.write('english fallback keys:\n' + '\n'.join(fb_keys))
print('texts: derived', derived, 'fallback', fallback, '| atoms new', atoms_new, '| atoms replacing (skipped)', len(atoms_repl))

# package
kfs = os.path.join(out, '..', 'mod_17_master_195_mega_content.kfs'); root = 'mod_17_master_195_mega_content/'
with zipfile.ZipFile(kfs, 'w', zipfile.ZIP_DEFLATED) as z:
    for r, _, fs in os.walk(out):
        for f in fs:
            if f in ('README_build.txt', 'deps_report.txt'): continue
            full = os.path.join(r, f); z.write(full, root + os.path.relpath(full, out).replace('\\', '/'))
print('kfs:', os.path.abspath(kfs), os.path.getsize(kfs), 'bytes; economy =', ECON)
