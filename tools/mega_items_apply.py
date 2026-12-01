#!/usr/bin/env python3
"""KB_2026 layer 2 (Claude): MEGA economy for ITEMS by plain file edit (proved by probe 197: editing sessions/base/ses/items.txt works under KBMaster).
Replaces the whole record of every item that MEGA changed (by id, comments ignored) with MEGA's record. No duplicates are created.
Skips a record if MEGA's version references a localisation label that our files do not have yet (those items stay original).
Usage:  python tools/mega_items_apply.py --game "<...>\\KB The Legend EE" [--dry-run]
Undo:   python tools/mega_items_apply.py --game "<...>" --undo        (restores items.txt.kb26mega.bak)
Use ONLY on the test copy. Backup: items.txt.kb26mega.bak (made once, never overwritten)."""
import argparse, os, re, sys, zipfile, shutil, collections

def dec(b):
    try: return b.decode('utf-8'), 'utf-8'
    except UnicodeDecodeError: return b.decode('cp1251'), 'cp1251'

def strip_c(t): return re.sub(r'//[^\n]*', '', t)
def norm(s): return re.sub(r'\s+', ' ', strip_c(s)).strip()

def records(t):
    """name -> (start, end) spans of top-level 'name {' ... '}' in text t (comments are blanked in place so offsets stay valid)"""
    blank = re.sub(r'//[^\n]*', lambda m: ' ' * len(m.group(0)), t)
    out = collections.OrderedDict(); i = 0
    pat = re.compile(r'(?m)^([A-Za-z_][\w.\-]*)[ \t]*\{')
    while True:
        m = pat.search(blank, i)
        if not m: break
        d = 1; j = m.end()
        while j < len(blank) and d:
            d += (blank[j] == '{') - (blank[j] == '}'); j += 1
        out[m.group(1)] = (m.start(), j); i = j
    return out, blank

def main():
    ap = argparse.ArgumentParser()
    ap.add_argument('--game', required=True); ap.add_argument('--mega-zip', default='')
    ap.add_argument('--undo', action='store_true'); ap.add_argument('--dry-run', action='store_true')
    a = ap.parse_args()
    items = os.path.join(a.game, 'sessions', 'base', 'ses', 'items.txt'); bak = items + '.kb26mega.bak'
    if a.undo:
        if not os.path.exists(bak): print('no backup - nothing to undo'); return
        shutil.copyfile(bak, items); os.remove(bak); print('items.txt restored'); return
    if not os.path.exists(items): sys.exit('items.txt not found: ' + items)
    repo = os.path.abspath(os.path.join(os.path.dirname(__file__), '..'))
    mz = a.mega_zip or os.path.join(repo, 'Mods_ModdingExperiment_kingsbounty', 'mega mod.zip')
    mega_t, _ = dec(zipfile.ZipFile(mz).read('Kings Bounty Mod/Mod/Mod/Files/items.txt'))
    mega_t = mega_t.replace('\r\n', '\n')
    raw = open(items, 'rb').read()
    if raw[:2] in (b'\xff\xfe', b'\xfe\xff'): sys.exit('items.txt is UTF-16 - not supported, nothing changed')
    cur, enc = dec(raw)
    crlf = '\r\n' in cur; cur = cur.replace('\r\n', '\n')
    # labels we know: every label-like value in the current items.txt (MEGA's own new labels are not in our loc files)
    known = set(re.findall(r'(?m)^\s*(?:label|hint|information_label)\s*=\s*(\S+)', strip_c(cur)))
    rc, _ = records(cur); rm, mb = records(mega_t)
    changed = []; skipped = []; same = 0
    for name, (s, e) in rm.items():
        if name not in rc: continue                       # MEGA-only record: not touched here (new content is layer 1)
        cs, ce = rc[name]
        if norm(cur[cs:ce]) == norm(mega_t[s:e]): same += 1; continue
        newrec = mega_t[s:e]
        miss = [l for l in re.findall(r'(?m)^\s*(?:label|hint|information_label)\s*=\s*(\S+)', strip_c(newrec)) if l not in known]
        if miss: skipped.append((name, miss)); continue
        changed.append((name, newrec))
    print('records in game items.txt: %d | in MEGA: %d | already equal: %d | to replace: %d | skipped (unknown label): %d' % (len(rc), len(rm), same, len(changed), len(skipped)))
    for n, miss in skipped: print('  skipped', n, miss)
    if a.dry_run or not changed: print('dry run / nothing to do - file not changed'); return
    # replace from the end so offsets stay valid
    out = cur
    for name, newrec in sorted(changed, key=lambda x: -rc[x[0]][0]):
        cs, ce = rc[name]; out = out[:cs] + newrec + out[ce:]
    if not os.path.exists(bak): shutil.copyfile(items, bak)
    if crlf: out = out.replace('\n', '\r\n')
    open(items, 'wb').write(out.encode(enc))
    # sanity: same set of ids, balanced braces
    chk, _ = records(out.replace('\r\n', '\n'))
    assert list(chk) == list(rc), 'record list changed - restore with --undo'
    print('items.txt patched (%s, %s). Undo: --undo' % (enc, 'CRLF' if crlf else 'LF'))

if __name__ == '__main__': main()
