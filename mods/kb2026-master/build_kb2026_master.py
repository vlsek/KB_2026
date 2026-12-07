#!/usr/bin/env python3
"""KB_2026 (agent 1): build the KBMaster-compatible package.
Inputs : kbmaster/KBMaster_1.3.1_for_1.7.kfs (original), mods/achievements-30/payload/*, mods/medal-icons/mod_17_master_190_kb26medals/ (+ Images/tex190.dds)
Outputs (in --out): KBMaster_1.3.1_for_1.7_KB2026.kfs  (patched Master: universal slots in hero.txt + registered Lua mod 'kb26')
                    mod_17_master_190_kb26medals.kfs   (items + atlas + localization)
Usage: python3 build_kb2026_master.py --master KBMaster_1.3.1_for_1.7.kfs --medals <190 folder> --payload <achievements-30/payload> --out out
       python3 build_kb2026_master.py --master ... --payload ... --out out --master-only    (only the patched Master, no sub-mod 190)

FIX 2026-11-30 (Claude): (1) the kb26 registration is now placed in the Master BOOTSTRAP (the file that calls KBMaster.loadscript), not in the
"INSERT MODS HERE" example of the core: that block lives inside `if KBM_DEBUG_MODE then ... end` and never runs in the game, so the mod was never registered
(no chest medal, no debug window). (2) Mod:insert line numbers are counted from the FIRST LINE OF THE SCRIPT STRING (the text after `KBM_script.<name>=[[`),
not from the first line of the prescript file (2 header lines more): the old index 38 pointed at the `end` after `return true` (syntax error), the right one is 36.
Check without the game: python3 tools/kb_master_check.py <built Master kfs>
"""
import argparse, os, re, zipfile, sys

ALL9 = 'weapon,shield,boots,artefact,regalia,helmet,belt,armor,mslot'   # slots 13..42: any item + medals
ALL8 = 'weapon,shield,boots,artefact,regalia,helmet,belt,armor'          # slots 43..72: magic inventory (no medals)
BG   = 'inventory_slot_bg8.png'

def esc_lua(s):
    # single token string: whitespace, quote, backslash as 3-digit decimal escapes (Lua 5.0 safe; KBMaster block_check splits on whitespace)
    out = []
    for ch in s:
        if ch in ' \t\r\n"\\':
            out.append('\\%03d' % ord(ch))
        else:
            out.append(ch)
    return ''.join(out)

def patch_hero(txt, magic=30, medal_bg=False, medal_types=None, right_extra=60):
    medal_types = medal_types or ALL9
    # txt: latin-1 decoded text with CRLF
    if 'hero_slot_magic' in txt:
        raise SystemExit('hero.txt already patched')
    anchor = re.search(r'(?m)^  armor=inventory_slot_bg12\.png/hero_slot_armor\r?$', txt)
    if not anchor: raise SystemExit('slot_bgs armor line not found')
    # medal_bg=False (default since 2026-12-03): NO slot_bgs line for the medal slots. With the line the engine draws the type's ring over the
    # per-slot UI icon (podlozhka kb26_locked_NN) and its hint (kb26_med_N): new game = plain rings, no descriptions (owner screenshots 12-01/12-03).
    add = '\r\n  %s=%s/hero_slot_mslot' % (medal_types, BG) if medal_bg else ''
    add += '\r\n  %s=%s/hero_slot_magic' % (ALL8, BG)
    txt = txt[:anchor.end()] + add + txt[anchor.end():]
    lines = ''.join('\r\n      %d=%s' % (n, medal_types) for n in range(13, 43)) + ''.join('\r\n      %d=%s' % (n, ALL8) for n in range(43, 43 + magic))
    lines += ''.join('\r\n      %d=%s' % (n, ALL8) for n in range(133, 133 + right_extra))   # mods/right-inventory-90
    n = len(re.findall(r'(?m)^      4=boots\r?$', txt))
    if n != 3: raise SystemExit('expected 3 class blocks with 4=boots, found %d' % n)
    txt = re.sub(r'(?m)^(      4=boots)(\r?)$', lambda m: m.group(1) + lines + m.group(2), txt)
    return txt

def kb26_registration(payload_lua, takebox_line, tag_hint):
    body = payload_lua.replace('\r\n', '\n')
    assert ']]' not in body, 'payload contains ]] - not allowed'
    chunk = 'loadstring("%s")()' % esc_lua(body)
    return ('\r\n-- KB_2026 kb26 mod (medals/achievements) begin\r\n'
            'local KB26_Mod = KBMaster.newmod ("kb26","0.4")\r\n'
            '  KB26_Mod:insert ("logic_hero", %s, 1)\r\n'
            '  KB26_Mod:insert ("logic_hero", "pcall(kb2026_check_ach,\\"takebox\\")", %d)\r\n'
            '  KB26_Mod:insert ("arena", "pcall(kb2026_check_ach,\\"battle\\")", KBMaster.PREDEF.arena_on_combat_end)\r\n'
            'KB26_Mod:load ()\r\n'
            '-- KB_2026 kb26 mod end\r\n') % ('"' + chunk.replace('\\', '\\\\').replace('"', '\\"') + '"', takebox_line)

def utf16(s):
    return b'\xff\xfe' + s.replace('\r\n', '\n').replace('\n', '\r\n').encode('utf-16-le')

def main():
    ap = argparse.ArgumentParser()
    ap.add_argument('--master', required=True); ap.add_argument('--medals', default='')
    ap.add_argument('--payload', required=True); ap.add_argument('--out', required=True)
    ap.add_argument('--master-only', action='store_true', help='build only the patched Master (no sub-mod 190)')
    ap.add_argument('--magic-slots', type=int, default=90, help='size of the left "magic inventory" (slots 43..42+N); 90 = 3x (use tools/magic_slots.py for the UI)')
    ap.add_argument('--right-extra', type=int, default=60, help='extra slots 133.. of the right panel (mods/right-inventory-90); 0 = off')
    ap.add_argument('--medal-types', default=ALL9, help='slot types of the medal slots 13..42. Default = all 8 types + mslot (accepts ANY item; the engine seems to draw such slots as plain inventory: no per-slot icons/hints). Test: mslot (medals only) or artefact,mslot')
    ap.add_argument('--medal-bg', action='store_true', help='also write the slot_bgs line for the medal slots 13..42 (ring + hint of the TYPE; hides the per-slot UI icons and hints; off by default)')
    ap.add_argument('--debug', action='store_true', help='KB26_DEBUG = true (debug boxes with counter readings)')
    ap.add_argument('--probe-slots', action='store_true', help='KB26_PROBE_SLOTS = true (re-applies the hero slot table once per save: for OLD saves; test only)')
    ap.add_argument('--unlock-skills', action='store_true', help='KB26_UNLOCK_SKILLS = true (once per save: the six class-locked skills become available to every class, also in old saves)')
    ap.add_argument('--probe', action='store_true', help='KB26_PROBE_ADD = true (adds rank-I medal of every family at the first chest; test only)')
    a = ap.parse_args(); os.makedirs(a.out, exist_ok=True)
    zin = zipfile.ZipFile(a.master)
    # takebox line from the Master's own logic_hero copy; Master counts lines from the first line of the script STRING (after "KBM_script.logic_hero=[[")
    lh = zin.read('prescript 1.7/logic_hero.lua').decode('latin-1').split('\n')
    hdr = [i for i, l in enumerate(lh) if re.match(r'\s*KBM_script\.logic_hero\s*=\s*\[\[', l)][0]      # 0-based file line holding "[["
    tb = [i for i, l in enumerate(lh) if 'function scn_hero_takebox' in l][0]
    stop_file0 = [i for i in range(tb, tb + 8) if 'Scenario.stop' in lh[i]][0]
    stop = stop_file0 - hdr + 1                                                   # 1-based line inside the script string
    body_lines = ('\n'.join(lh[hdr:])).replace('[[', '', 1).split('\n')
    assert 'Scenario.stop' in body_lines[stop - 1], 'takebox line miscalculated'
    payload = open(os.path.join(a.payload, 'ach30.lua'), encoding='ascii').read()
    if a.debug:
        payload = re.sub(r'KB26_DEBUG\s*=\s*false', 'KB26_DEBUG = true', payload, count=1)
    if a.probe_slots:
        payload = re.sub(r'KB26_PROBE_SLOTS\s*=\s*false', 'KB26_PROBE_SLOTS = true', payload, count=1)
    if a.unlock_skills:
        payload = re.sub(r'KB26_UNLOCK_SKILLS\s*=\s*false', 'KB26_UNLOCK_SKILLS = true', payload, count=1)
    if a.probe:
        payload = re.sub(r'KB26_PROBE_ADD\s*=\s*false', 'KB26_PROBE_ADD = true', payload, count=1)
    reg = kb26_registration(payload, stop, '')
    boot_name = [n for n in zin.namelist() if n.startswith('!1821')][0]          # bootstrap: Mod:load(), KBMaster.check(), KBMaster.loadscript()
    outp = os.path.join(a.out, 'KBMaster_1.3.1_for_1.7_KB2026.kfs')
    with zipfile.ZipFile(outp, 'w', zipfile.ZIP_DEFLATED) as zo:
        for info in zin.infolist():
            data = zin.read(info.filename)
            if info.filename == 'txt_include 1.7/hero.txt':
                data = patch_hero(data.decode('latin-1'), a.magic_slots, a.medal_bg, a.medal_types, a.right_extra).encode('latin-1')
            elif info.filename == boot_name:
                t = data.decode('latin-1')
                m = re.search(r'Mod:load \(\)\r?\n', t)
                if not m or 'KBMaster.loadscript' not in t: raise SystemExit('bootstrap: Mod:load() / KBMaster.loadscript() not found')
                t = t[:m.end()] + reg + t[m.end():]          # BEFORE KBMaster.check()/loadscript(): registered mods are assembled by loadscript
                data = t.encode('latin-1')
            zo.writestr(info, data)
    print('written', outp, '(takebox Scenario.stop at original line %d)' % stop)

    if a.master_only:
        return
    # sub-mod 190
    if not a.medals: raise SystemExit('--medals is required unless --master-only')
    medals = a.medals
    lng = open(os.path.join(medals, 'loc', 'rus_kb26_medals.lng'), 'rb').read().decode('utf-16')
    keys = {}
    def add(text):
        for line in text.replace('\r\n', '\n').split('\n'):
            if '=' in line and not line.startswith('//'):
                keys[line.split('=', 1)[0].strip().lstrip('﻿')] = line
    add(lng)
    add(open(os.path.join(a.payload, 'rus_items_append.txt'), encoding='utf-8-sig').read())
    add(open(os.path.join(a.payload, 'rus_msgs_append.txt'), encoding='utf-8-sig').read())
    for k in [k for k in keys if k.startswith('kb26_med_') or k.startswith('hero_slot_') or k == 'kb26_mag_hint']:
        del keys[k]   # these live in loose rus_hero.lng (medals-grid30 / magic-inventory); duplicating them gives 'duplicate label hash'
    add('mod_kb26_name=KB_2026: медали и достижения\nmod_kb26_author=KB_2026')
    lng_out = '\n'.join(keys[k] for k in keys) + '\n'
    for variant, prefix in (('', ''), ('_folder', 'mod_17_master_190_kb26medals/')):
        sub = os.path.join(a.out, 'mod_17_master_190_kb26medals%s.kfs' % variant)
        with zipfile.ZipFile(sub, 'w', zipfile.ZIP_DEFLATED) as zo:
            for root, _, files in os.walk(medals):
                for f in files:
                    full = os.path.join(root, f); rel = os.path.relpath(full, medals).replace(os.sep, '/')
                    if rel.endswith('.lng') or rel.endswith('.ps1') or rel.endswith('.mod'): continue
                    zo.write(full, prefix + rel)
            zo.writestr(prefix + 'loc/rus_kb26_medals.lng', utf16(lng_out))
            zo.writestr(prefix + '190.mod', 'Мод "KB_2026: медали и достижения"\r\nАвтор мода: KB_2026'.encode('cp1251'))
        print('written', sub, '(%d lng keys)' % len(keys))

main()
