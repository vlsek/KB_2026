#!/usr/bin/env python3
"""Draws medals_wide_bg.png (needs Pillow). Owner does not need to run it: the picture is in the repo."""
import os
from PIL import Image, ImageDraw, ImageFont
SLOT, GAP, PAD, TITLE_H, ROWS, COLS, S = 48, 10, 16, 42, 10, 9, 2
W = PAD * 2 + COLS * SLOT + (COLS - 1) * GAP
H = TITLE_H + PAD + ROWS * SLOT + (ROWS - 1) * GAP + PAD
img = Image.new('RGBA', (W * S, H * S)); d = ImageDraw.Draw(img)
gold, dark = (201, 160, 72), (112, 84, 36)
for y in range(H * S):
    t = y / (H * S); d.line([(0, y), (W * S, y)], fill=(int(46 - 14 * t), int(36 - 12 * t), int(28 - 10 * t), 244))
d.rectangle([0, 0, W * S - 1, H * S - 1], outline=gold, width=3 * S)
d.rectangle([4 * S, 4 * S, W * S - 5 * S, H * S - 5 * S], outline=dark, width=S)
f = ImageFont.truetype('/usr/share/fonts/truetype/dejavu/DejaVuSerif-Bold.ttf', 18 * S)
split = PAD + 3 * (SLOT + GAP) - GAP // 2
for text, a, b in (('НАГРАДЫ', 0, split), ('ИНВЕНТАРЬ', split, W)):
    d.text(((a + b) * S / 2, 21 * S), text, font=f, fill=gold, anchor='mm')
d.line([(split * S, 10 * S), (split * S, (H - 10) * S)], fill=dark, width=S)
d.line([(20 * S, (TITLE_H - 4) * S), ((W - 20) * S, (TITLE_H - 4) * S)], fill=dark, width=S)
for r in range(ROWS):
    for c in range(COLS):
        x, y = PAD + c * (SLOT + GAP), TITLE_H + PAD + r * (SLOT + GAP)
        d.rounded_rectangle([(x - 3) * S, (y - 3) * S, (x + SLOT + 3) * S, (y + SLOT + 3) * S], radius=4 * S, fill=(20, 15, 11), outline=dark, width=2 * S)
img.resize((W, H), Image.LANCZOS).save(os.path.join(os.path.dirname(os.path.abspath(__file__)), 'medals_wide_bg.png'))
