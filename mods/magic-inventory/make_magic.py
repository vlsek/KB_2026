"""Builds the "magic inventory": 30 universal equipment slots to the LEFT of the hero window, mirrored to the medals grid (agent 1).
  python make_magic.py <hero_3360x945.ui of medals-grid30> [out dir]
Writes: hero_3360x945.ui (grid30 + 30 slots slot_43..slot_72), magic_bg.png.
Slots take any wearable item: the slot type list in hero.txt names all 8 item types (done by install.ps1)."""
import os, sys
W, H = 3360, 945
DX = 1040                      # hero window shift (same as medals-grid)
FIRST, N, COLS, SLOT, GAP, PAD, TITLE_H = 43, 30, 3, 48, 10, 16, 42
ROWS = N // COLS
PW = PAD * 2 + COLS * SLOT + (COLS - 1) * GAP
PH = TITLE_H + PAD + ROWS * SLOT + (ROWS - 1) * GAP + PAD
PX = DX - 20 - PW              # mirrored: left of the window
PY = 60

def pos(i):
    c, r = i % COLS, i // COLS
    x = PX + PAD + c * (SLOT + GAP)
    y = PY + TITLE_H + PAD + r * (SLOT + GAP)
    return x, y, x + SLOT, y + SLOT

def build_ui(src, dst):
    raw = open(src, newline="", encoding="latin-1").read()
    nl = "\r\n" if "\r\n" in raw else "\n"
    lines = raw.replace("\r\n", "\n").split("\n")
    tpl = None
    for i, ln in enumerate(lines):
        if ln.startswith("gui_object_begin"):
            j = i
            while lines[j].strip() != "gui_object_end":
                j += 1
            blk = lines[i:j + 1]
            if any(b.strip() == 'gui_object_name "slot_13"' for b in blk):
                tpl = blk
                break
    assert tpl, "slot_13 not found (use the medals-grid30 hero_3360x945.ui as source)"
    extra = []
    for k in range(N):
        x0, y0, x1, y1 = pos(k)
        for b in tpl:
            if b.startswith("gui_object_position"):
                b = "gui_object_position %d %d %d %d" % (x0, y0, x1, y1)
            elif b.startswith("gui_object_name"):
                b = 'gui_object_name "slot_%d"' % (FIRST + k)
            elif b.startswith("gui_object_hint"):
                b = 'gui_object_hint "rus_hero.lng" "kb26_mag_hint"'
            elif b.startswith("gui_object_button_gt_podlozhka"):
                b = 'gui_object_button_gt_podlozhka "inventory_slot_bg8.png"'
            extra.append(b)
    bg = ["gui_object_begin picture", 'gui_object_picture "magic_bg.png"', "gui_object_picture_angle 0.000000 0",
          "gui_object_position %d %d %d %d" % (PX, PY, PX + PW, PY + PH), 'gui_object_name "magic_bg"',
          "gui_object_frigid 1", "gui_object_end"]
    end = max(k for k, l in enumerate(lines) if l.strip() == "gui_end")
    lines[end:end] = extra + bg
    open(dst, "w", newline="", encoding="latin-1").write(nl.join(lines))

def build_png(dst):
    from PIL import Image, ImageDraw, ImageFont
    S = 2
    img = Image.new("RGBA", (PW * S, PH * S), (0, 0, 0, 0))
    d = ImageDraw.Draw(img)
    def font(size):
        for p in ("/usr/share/fonts/truetype/dejavu/DejaVuSerif-Bold.ttf", "DejaVuSerif-Bold.ttf"):
            try: return ImageFont.truetype(p, size * S)
            except OSError: pass
        return ImageFont.load_default()
    gold, gold_d = (201, 160, 72), (112, 84, 36)
    for y in range(PH * S):
        t = y / (PH * S)
        d.line([(0, y), (PW * S, y)], fill=(int(36 - 10 * t), int(30 - 10 * t), int(42 - 12 * t), 244))   # cooler tone than the medals panel
    d.rectangle([0, 0, PW * S - 1, PH * S - 1], outline=gold, width=3 * S)
    d.rectangle([4 * S, 4 * S, PW * S - 5 * S, PH * S - 5 * S], outline=gold_d, width=1 * S)
    f = font(12)
    for n, txt in enumerate(("ВОЛШЕБНЫЙ", "ИНВЕНТАРЬ")):
        tw = d.textlength(txt, font=f)
        d.text(((PW * S - tw) / 2, (6 + n * 15) * S), txt, font=f, fill=gold)
    d.line([(20 * S, (TITLE_H - 4) * S), ((PW - 20) * S, (TITLE_H - 4) * S)], fill=gold_d, width=1 * S)
    for k in range(N):
        x0, y0, x1, y1 = pos(k)
        sx, sy = x0 - PX, y0 - PY
        d.rounded_rectangle([(sx - 3) * S, (sy - 3) * S, (sx + SLOT + 3) * S, (sy + SLOT + 3) * S], radius=4 * S,
                            fill=(16, 13, 22, 255), outline=gold_d, width=2 * S)
    img.resize((PW, PH), Image.LANCZOS).save(dst)

if __name__ == "__main__":
    out = sys.argv[2] if len(sys.argv) > 2 else os.path.dirname(os.path.abspath(__file__))
    build_ui(sys.argv[1], os.path.join(out, "hero_3360x945.ui"))
    build_png(os.path.join(out, "magic_bg.png"))
    print("panel x %d..%d y %d..%d, slots %d..%d" % (PX, PX + PW, PY, PY + PH, FIRST, FIRST + N - 1))
