#!/usr/bin/env python3
"""magic_slots.py (Claude, 2026-12-03): resize the LEFT "magic inventory" (slots 43..42+N) of the hero window, 3360x945 layout.

  python tools/magic_slots.py --game "C:\\...\\KB_test_copy\\KB The Legend EE" --slots 90        # 3x: 9 columns x 10 rows
  python tools/magic_slots.py --game ... --slots 30                                                # back to 3 x 10
  python tools/magic_slots.py --game ... --undo                                                    # restore the .kb26m.bak copies
Does three things (game must be closed; use the TEST COPY; backups *.kb26m.bak are made once):
  1. data/mods/KBMaster_1.3.1_for_1.7.kfs  txt_include 1.7/hero.txt : slot lines 43..42+N in every hero class (types: same list as the existing slot 43);
  2. data/mods/32_9-nsf/hero_3360x945.ui    : slot_43..slot_(42+N) buttons + panel background, N/10 columns x 10 rows, the panel grows to the LEFT
                                             (its right edge and top stay where they are);
  3. data/mods/32_9-nsf/magic_bg.png        : panel picture (Pillow is used when installed: `pip install pillow`; otherwise a plain picture without the title).
Slot numbers above 72 are unproven in the engine: if slots beyond some number do not take items, tell Claude the number and use --slots <that number - 42>.
Start a NEW game afterwards.
"""
import argparse, glob, math, os, re, shutil, struct, sys, zipfile, zlib

SLOT, GAP, PAD, TITLE_H, ROWS, FIRST = 48, 10, 16, 42, 10, 43
END = 133   # slots 133+ belong to mods/right-inventory-90: never remove them here
ALL8 = 'weapon,shield,boots,artefact,regalia,helmet,belt,armor'
BAK = '.kb26m.bak'
HERO_ENTRY = 'txt_include 1.7/hero.txt'

def patch_hero(text, n):
    lines = text.split('\n')
    types = None
    for l in lines:
        m = re.match(r'^      43=(.*?)\r?$', l)
        if m: types = m.group(1); break
    types = types or ALL8
    out, hits = [], 0
    for l in lines:
        m = re.match(r'^      (\d+)=', l)
        if m and FIRST <= int(m.group(1)) < END:
            continue
        out.append(l)
        if re.match(r'^      42=', l):
            cr = '\r' if l.endswith('\r') else ''
            out.extend('      %d=%s%s' % (k, types, cr) for k in range(FIRST, FIRST + n)); hits += 1
    if hits != 3: raise SystemExit('hero.txt: expected the line "      42=" in 3 class blocks, found %d (is the patched KB2026 Master installed?)' % hits)
    return '\n'.join(out)

def parse_blocks(lines):
    blocks, i = [], 0
    while i < len(lines):
        if lines[i].startswith('gui_object_begin'):
            j = i
            while lines[j].strip() != 'gui_object_end': j += 1
            blocks.append((i, j)); i = j
        i += 1
    return blocks

def bname(b): return next((l.split('"')[1] for l in b if l.startswith('gui_object_name')), '')
def bpos(b): return next((list(map(int, l.split()[1:5])) for l in b if l.startswith('gui_object_position')), None)

def geometry(n, right, top):
    cols = max(1, math.ceil(n / ROWS)); rows = min(ROWS, n)
    pw = PAD * 2 + cols * SLOT + (cols - 1) * GAP
    ph = TITLE_H + PAD + rows * SLOT + (rows - 1) * GAP + PAD
    return cols, pw, ph, right - pw, top

def patch_ui(raw, n):
    nl = '\r\n' if '\r\n' in raw else '\n'
    lines = raw.replace('\r\n', '\n').split('\n')
    blocks = parse_blocks(lines)
    tpl = bg = None; keep = []
    for (i, j) in blocks:
        b = lines[i:j + 1]; nm = bname(b); m = re.match(r'^slot_(\d+)$', nm)
        if nm == 'magic_bg': bg = b
        if m and FIRST <= int(m.group(1)) < END:
            tpl = tpl or b
        else:
            keep.append((i, j))
    if tpl is None:
        for (i, j) in blocks:
            if bname(lines[i:j + 1]) == 'slot_13': tpl = lines[i:j + 1]; break
    if tpl is None: raise SystemExit('hero_3360x945.ui: neither slot_43 nor slot_13 found (install the 30-slot panels first)')
    right, top = (bg and bpos(bg) and (bpos(bg)[2], bpos(bg)[1])) or (1020, 60)
    cols, pw, ph, px, py = geometry(n, right, top)
    if px < 0: raise SystemExit('panel would leave the screen (x=%d); use fewer slots' % px)
    drop = set()
    for (i, j) in blocks:
        nm = bname(lines[i:j + 1]); m = re.match(r'^slot_(\d+)$', nm)
        if nm == 'magic_bg' or (m and FIRST <= int(m.group(1)) < END): drop.update(range(i, j + 1))
    base = [l for k, l in enumerate(lines) if k not in drop]
    extra = []
    for k in range(n):
        c, r = k % cols, k // cols
        x0 = px + PAD + c * (SLOT + GAP); y0 = py + TITLE_H + PAD + r * (SLOT + GAP)
        for b in tpl:
            if b.startswith('gui_object_position'): b = 'gui_object_position %d %d %d %d' % (x0, y0, x0 + SLOT, y0 + SLOT)
            elif b.startswith('gui_object_name'): b = 'gui_object_name "slot_%d"' % (FIRST + k)
            extra.append(b)
    pic = ['gui_object_begin picture', 'gui_object_picture "magic_bg.png"', 'gui_object_picture_angle 0.000000 0',
           'gui_object_position %d %d %d %d' % (px, py, px + pw, py + ph), 'gui_object_name "magic_bg"', 'gui_object_frigid 1', 'gui_object_end']
    end = max(k for k, l in enumerate(base) if l.strip() == 'gui_end')
    base[end:end] = extra + pic
    return nl.join(base), (cols, pw, ph, px, py)

def slot_xy(k, cols, px, py):
    c, r = k % cols, k // cols
    return px + PAD + c * (SLOT + GAP) - px, py + TITLE_H + PAD + r * (SLOT + GAP) - py   # relative to the panel

def write_png(path, n, cols, pw, ph):
    try:
        from PIL import Image, ImageDraw, ImageFont
    except ImportError:
        Image = None
    if Image:
        S = 2; img = Image.new('RGBA', (pw * S, ph * S), (0, 0, 0, 0)); d = ImageDraw.Draw(img)
        gold, gold_d = (201, 160, 72), (112, 84, 36)
        for y in range(ph * S):
            t = y / (ph * S); d.line([(0, y), (pw * S, y)], fill=(int(36 - 10 * t), int(30 - 10 * t), int(42 - 12 * t), 244))
        d.rectangle([0, 0, pw * S - 1, ph * S - 1], outline=gold, width=3 * S)
        d.rectangle([4 * S, 4 * S, pw * S - 5 * S, ph * S - 5 * S], outline=gold_d, width=S)
        f = None
        for p in ('DejaVuSerif-Bold.ttf', 'C:/Windows/Fonts/timesbd.ttf', 'C:/Windows/Fonts/arialbd.ttf', '/usr/share/fonts/truetype/dejavu/DejaVuSerif-Bold.ttf'):
            try: f = ImageFont.truetype(p, 12 * S); break
            except OSError: pass
        if f:
            for k, txt in enumerate(('ВОЛШЕБНЫЙ', 'ИНВЕНТАРЬ')):
                tw = d.textlength(txt, font=f); d.text(((pw * S - tw) / 2, (6 + k * 15) * S), txt, font=f, fill=gold)
        d.line([(20 * S, (TITLE_H - 4) * S), ((pw - 20) * S, (TITLE_H - 4) * S)], fill=gold_d, width=S)
        for k in range(n):
            sx, sy = slot_xy(k, cols, 0, 0)
            d.rounded_rectangle([(sx - 3) * S, (sy - 3) * S, (sx + SLOT + 3) * S, (sy + SLOT + 3) * S], radius=4 * S, fill=(16, 13, 22, 255), outline=gold_d, width=2 * S)
        img.resize((pw, ph), Image.LANCZOS).save(path); return 'pillow'
    # plain fallback: no title text, square slot plates
    rows = [bytearray(pw * 4) for _ in range(ph)]
    def px_(x, y, c):
        o = x * 4; rows[y][o:o + 4] = bytes(c)
    for y in range(ph):
        t = y / ph; c = (int(36 - 10 * t), int(30 - 10 * t), int(42 - 12 * t), 244)
        for x in range(pw): px_(x, y, c)
    def rect(x0, y0, x1, y1, c, w=1, fill=None):
        for y in range(y0, y1 + 1):
            for x in range(x0, x1 + 1):
                if fill and x0 + w <= x <= x1 - w and y0 + w <= y <= y1 - w: px_(x, y, fill)
                elif x < x0 + w or x > x1 - w or y < y0 + w or y > y1 - w: px_(x, y, c)
    gold, gold_d = (201, 160, 72, 255), (112, 84, 36, 255)
    rect(0, 0, pw - 1, ph - 1, gold, 3); rect(4, 4, pw - 5, ph - 5, gold_d, 1)
    for x in range(20, pw - 20): px_(x, TITLE_H - 4, gold_d)
    for k in range(n):
        sx, sy = slot_xy(k, cols, 0, 0); rect(sx - 3, sy - 3, sx + SLOT + 2, sy + SLOT + 2, gold_d, 2, (16, 13, 22, 255))
    raw = b''.join(b'\x00' + bytes(r) for r in rows)
    def chunk(t, d): c = struct.pack('>I', len(d)) + t + d; return c + struct.pack('>I', zlib.crc32(t + d) & 0xffffffff)
    open(path, 'wb').write(b'\x89PNG\r\n\x1a\n' + chunk(b'IHDR', struct.pack('>IIBBBBB', pw, ph, 8, 6, 0, 0, 0)) + chunk(b'IDAT', zlib.compress(raw, 9)) + chunk(b'IEND', b''))
    return 'plain (no title; pip install pillow for the title)'

def rewrite_zip(path, fn):
    tmp = path + '.tmp'
    with zipfile.ZipFile(path) as zin, zipfile.ZipFile(tmp, 'w', zipfile.ZIP_DEFLATED) as zout:
        for info in zin.infolist():
            data = zin.read(info.filename)
            if info.filename.replace('\\', '/') == HERO_ENTRY: data = fn(data.decode('latin-1')).encode('latin-1')
            zout.writestr(info, data)
    os.replace(tmp, path)

def backup(p):
    if os.path.exists(p) and not os.path.exists(p + BAK): shutil.copyfile(p, p + BAK); print('backup:', p + BAK)

def main():
    ap = argparse.ArgumentParser(); ap.add_argument('--game', required=True); ap.add_argument('--slots', type=int, default=90); ap.add_argument('--undo', action='store_true')
    a = ap.parse_args(); mods = os.path.join(a.game, 'data', 'mods'); ui_dir = os.path.join(mods, '32_9-nsf')
    master = os.path.join(mods, 'KBMaster_1.3.1_for_1.7.kfs'); ui = os.path.join(ui_dir, 'hero_3360x945.ui'); png = os.path.join(ui_dir, 'magic_bg.png')
    if a.undo:
        n = 0
        for p in (master, ui, png):
            if os.path.exists(p + BAK): shutil.copyfile(p + BAK, p); print('restored:', p); n += 1
        print('Undo done.' if n else 'Nothing to restore.'); return
    if not 10 <= a.slots <= 90: sys.exit('--slots must be 10..90')
    for p in (master, ui):
        if not os.path.exists(p): sys.exit('not found: %s (check --game; the KB2026 Master and the 32:9 hero window must be installed)' % p)
    ui_raw = open(ui, 'rb').read().decode('latin-1')
    new_ui, (cols, pw, ph, px, py) = patch_ui(ui_raw, a.slots)           # may exit: do it before touching anything
    for p in (master, ui, png): backup(p)
    rewrite_zip(master, lambda t: patch_hero(t, a.slots))
    open(ui, 'wb').write(new_ui.encode('latin-1'))
    how = write_png(png, a.slots, cols, pw, ph)
    print('Master hero.txt: slots %d..%d in all 3 classes' % (FIRST, FIRST + a.slots - 1))
    print('hero_3360x945.ui: %d columns x %d rows, panel x %d..%d y %d..%d' % (cols, min(ROWS, a.slots), px, px + pw, py, py + ph))
    print('magic_bg.png: %s' % how)
    print('\nStart a NEW game. Check: the left panel is wider; items go into the first AND the last slot; bonuses of worn items count.')

main()
