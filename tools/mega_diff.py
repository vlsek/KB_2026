#!/usr/bin/env python3
"""Compare MEGA_Mod tables with original ses by record id. Usage:
python tools/mega_diff.py <mega Files dir> <ses dir> <out dir>"""
import os, re, sys, csv, json, collections

def load(p):
    b = open(p, 'rb').read()
    try: t = b.decode('utf-8')
    except UnicodeDecodeError: t = b.decode('cp1251', 'replace')
    return t.replace('\r\n', '\n')

def norm(s):
    s = re.sub(r'//[^\n]*', '', s)
    return re.sub(r'\s+', ' ', s).strip()

def blocks(t):
    """top-level 'name { ... }' records (nested braces ok)"""
    t = re.sub(r'//[^\n]*', '', t)
    out = collections.OrderedDict(); i = 0; n = len(t)
    pat = re.compile(r'([A-Za-z_][\w.\-]*)\s*\{')
    while True:
        m = pat.search(t, i)
        if not m: break
        d = 1; j = m.end()
        while j < n and d:
            c = t[j]
            d += (c == '{') - (c == '}'); j += 1
        out[m.group(1)] = norm(t[m.end():j - 1]); i = j
    return out

def keyvals(t):
    t = re.sub(r'//[^\n]*', '', t); out = {}
    for l in t.split('\n'):
        m = re.match(r'\s*([A-Za-z_][\w.]*)\s*=\s*(.*)', l)
        if m: out[m.group(1)] = m.group(2).strip()
    return out

def luafuncs(t):
    t = re.sub(r'--\[\[.*?\]\]', '', t, flags=re.S); t = re.sub(r'--[^\n]*', '', t)
    out = {}; parts = re.split(r'(?m)^\s*function\s+([\w.:]+)\s*\(', t)
    for k in range(1, len(parts), 2): out[parts[k]] = norm(parts[k + 1])
    return out

def find(root, name):
    for r, _, fs in os.walk(root):
        for f in fs:
            if f.lower() == name.lower(): return os.path.join(r, f)

mega, ses, outd = sys.argv[1:4]
os.makedirs(outd, exist_ok=True)
files = {'items.txt': blocks, 'spells.txt': blocks, 'skills.txt': blocks, 'specials.txt': blocks,
         'wifes.txt': blocks, 'morale.txt': blocks, 'hero.txt': blocks, 'items_monster.txt': blocks,
         'items_quest.txt': blocks, 'effects.txt': blocks, 'arena.txt': blocks, 'special_params.txt': blocks,
         'logic.txt': keyvals, 'spells.lua': luafuncs, 'skills.lua': luafuncs, 'special_attacks.lua': luafuncs,
         'spells_power.lua': luafuncs, 'spells_common.lua': luafuncs, 'spells_hint.lua': luafuncs,
         'unit_features.lua': luafuncs, 'arena.lua': luafuncs, 'logic_hero.lua': luafuncs, 'pawn.lua': luafuncs,
         'spell_effects.lua': luafuncs, 'armygen.lua': luafuncs, 'boss.lua': luafuncs, 'boxes.lua': luafuncs,
         'combat_log.lua': luafuncs}
summary = []; newids = {}
for f, fn in files.items():
    pm, po = find(mega, f), find(ses, f)
    if not pm or not po: summary.append((f, 'missing', '', '', '', '')); continue
    a, b = fn(load(po)), fn(load(pm))
    new = [k for k in b if k not in a]; gone = [k for k in a if k not in b]
    chg = [k for k in b if k in a and a[k] != b[k]]; same = len(b) - len(new) - len(chg)
    summary.append((f, len(a), len(b), len(new), len(chg), len(gone)))
    newids[f] = new
    with open(os.path.join(outd, f + '.csv'), 'w', newline='', encoding='utf-8') as fh:
        w = csv.writer(fh); w.writerow(['id', 'status'])
        for k in new: w.writerow([k, 'new'])
        for k in chg: w.writerow([k, 'changed'])
        for k in gone: w.writerow([k, 'removed_in_mega'])
with open(os.path.join(outd, 'SUMMARY.csv'), 'w', newline='', encoding='utf-8') as fh:
    w = csv.writer(fh); w.writerow(['file', 'orig_records', 'mega_records', 'new', 'changed', 'removed_in_mega']); w.writerows(summary)
# map dependencies
allnew = set(); [allnew.update(v) for v in newids.values()]
deps = collections.defaultdict(set)
for fn_ in sorted(os.listdir(mega)):
    if fn_.endswith('.embryos.loc'):
        b = open(os.path.join(mega, fn_), 'rb').read()
        for x in set(re.findall(rb'[a-z][a-z0-9_]{3,40}', b)):
            if x.decode() in allnew: deps[fn_].add(x.decode())
with open(os.path.join(outd, 'maps_deps_new_records.csv'), 'w', newline='', encoding='utf-8') as fh:
    w = csv.writer(fh); w.writerow(['map', 'n_new_refs', 'new_records']); 
    for k in sorted(deps): w.writerow([k, len(deps[k]), ' '.join(sorted(deps[k]))])
for r in summary: print(*r)
print('maps referencing new records:', len(deps), 'distinct new ids used:', len(set().union(*deps.values())) if deps else 0)
