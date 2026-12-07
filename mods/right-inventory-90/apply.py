#!/usr/bin/env python3
"""right-inventory-90: widen the RIGHT panel of the 3360x945 hero window from 30 to 90 slots (9 x 10).

  python apply.py --game "C:\\...\\KB The Legend EE"          # install
  python apply.py --game "C:\\...\\KB The Legend EE" --undo   # back to 30 slots
The medal slots 13..42 (first 3 columns) are not touched. New slots are 133..192: any wearable item.
Changes: data/mods/KBMaster_1.3.1_for_1.7.kfs (txt_include 1.7/hero.txt), data/mods/32_9-nsf/hero_3360x945.ui,
copies medals_wide_bg.png. Backups *.kb26r.bak are made once. Game must be closed. Start a NEW game afterwards.
"""
import argparse, os, re, shutil, sys, zipfile

FIRST, COUNT = 133, 60
SLOT, GAP, PAD, TITLE_H, ROWS, COLS = 48, 10, 16, 42, 10, 9
TYPES = 'weapon,shield,boots,artefact,regalia,helmet,belt,armor'
HERO = 'txt_include 1.7/hero.txt'
HERE = os.path.dirname(os.path.abspath(__file__))

def mine(n):
    return FIRST <= n < FIRST + COUNT

def patch_hero(text, on):
    out, hits = [], 0
    for line in text.split('\n'):
        m = re.match(r'^      (\d+)=', line)
        if m and mine(int(m.group(1))):
            continue
        out.append(line)
        if m and m.group(1) == '42':
            hits += 1
            if on:
                cr = '\r' if line.endswith('\r') else ''
                out += ['      %d=%s%s' % (n, TYPES, cr) for n in range(FIRST, FIRST + COUNT)]
    if hits != 3:
        sys.exit('hero.txt in KBMaster: expected "42=" in 3 hero classes, found %d. Nothing changed.' % hits)
    return '\n'.join(out)

def patch_ui(raw, on):
    nl = '\r\n' if '\r\n' in raw else '\n'
    lines = raw.replace('\r\n', '\n').split('\n')
    out, i, bg, tpl = [], 0, None, None
    while i < len(lines):
        if not lines[i].startswith('gui_object_begin'):
            out.append(lines[i]); i += 1; continue
        j = i
        while lines[j].strip() != 'gui_object_end':
            j += 1
        block = lines[i:j + 1]; i = j + 1
        name = next((b.split('"')[1] for b in block if b.startswith('gui_object_name')), '')
        m = re.match(r'^slot_(\d+)$', name)
        if m and mine(int(m.group(1))):
            continue
        if name == 'slot_13':
            tpl = block
        if name == 'medals_grid_bg':
            bg = (len(out), len(block))
        out += block
    if bg is None or tpl is None:
        sys.exit('hero_3360x945.ui: the right panel (slot_13, medals_grid_bg) was not found. Nothing changed.')
    at, size = bg
    block = out[at:at + size]
    px, py, _, bottom = next(list(map(int, b.split()[1:5])) for b in block if b.startswith('gui_object_position'))
    cols = COLS if on else 3
    right = px + PAD * 2 + cols * SLOT + (cols - 1) * GAP
    for k, b in enumerate(block):
        if b.startswith('gui_object_position'):
            block[k] = 'gui_object_position %d %d %d %d' % (px, py, right, bottom)
        elif b.startswith('gui_object_picture '):
            block[k] = 'gui_object_picture "%s"' % ('medals_wide_bg.png' if on else 'medals_grid_bg.png')
    slots = []
    for k in range(COUNT if on else 0):
        c, r = 3 + k % (COLS - 3), k // (COLS - 3)
        x, y = px + PAD + c * (SLOT + GAP), py + TITLE_H + PAD + r * (SLOT + GAP)
        for b in tpl:
            if b.startswith('gui_object_position'):
                b = 'gui_object_position %d %d %d %d' % (x, y, x + SLOT, y + SLOT)
            elif b.startswith('gui_object_name'):
                b = 'gui_object_name "slot_%d"' % (FIRST + k)
            elif b.startswith('gui_object_hint'):
                b = 'gui_object_hint "rus_hero.lng" "kb26_mag_hint"'
            elif b.startswith('gui_object_button_gt_podlozhka'):
                b = 'gui_object_button_gt_podlozhka "inventory_slot_bg8.png"'
            slots.append(b)
    out[at:at + size] = slots + block      # slots must stay BEFORE the background picture
    return nl.join(out)

def main():
    ap = argparse.ArgumentParser()
    ap.add_argument('--game', required=True); ap.add_argument('--undo', action='store_true')
    a = ap.parse_args(); on = not a.undo
    mods = os.path.join(a.game, 'data', 'mods')
    ui_dir = os.path.join(mods, '32_9-nsf')
    master = os.path.join(mods, 'KBMaster_1.3.1_for_1.7.kfs')
    ui = os.path.join(ui_dir, 'hero_3360x945.ui')
    png = os.path.join(HERE, 'medals_wide_bg.png')
    for p in (master, ui, png):
        if not os.path.exists(p):
            sys.exit('not found: ' + p)
    wide_bg = os.path.join(ui_dir, 'medals_wide_bg.png')
    if a.undo:
        backups = [master + '.kb26r.bak', ui + '.kb26r.bak']
        missing = [p for p in backups if not os.path.exists(p)]
        if missing:
            sys.exit('cannot undo safely; backup not found: ' + ', '.join(missing))
        for p in (master, ui):
            shutil.copyfile(p + '.kb26r.bak', p)
            print('restored:', p)
        bg_backup = wide_bg + '.kb26r.bak'
        if os.path.exists(bg_backup):
            shutil.copyfile(bg_backup, wide_bg)
            print('restored:', wide_bg)
        elif os.path.exists(wide_bg):
            os.remove(wide_bg)
            print('removed:', wide_bg)
        print('Undo done.')
        return

    # prepare both results before writing anything
    new_ui = patch_ui(open(ui, 'rb').read().decode('latin-1'), on)
    with zipfile.ZipFile(master) as z:
        entries = [(i, z.read(i.filename)) for i in z.infolist()]
    if not any(i.filename == HERO for i, _ in entries):
        sys.exit('no %s inside KBMaster. Nothing changed.' % HERO)
    entries = [(i, patch_hero(d.decode('latin-1'), on).encode('latin-1') if i.filename == HERO else d) for i, d in entries]
    for p in (master, ui, wide_bg):
        if os.path.exists(p) and not os.path.exists(p + '.kb26r.bak'):
            shutil.copyfile(p, p + '.kb26r.bak')
    with zipfile.ZipFile(master + '.tmp', 'w', zipfile.ZIP_DEFLATED) as z:
        for i, d in entries:
            z.writestr(i, d)
    os.replace(master + '.tmp', master)
    open(ui, 'wb').write(new_ui.encode('latin-1'))
    shutil.copyfile(png, wide_bg)
    print('Done: right panel now has 90 slots. Start a NEW game.')

main()
