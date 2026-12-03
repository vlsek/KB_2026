# -*- coding: utf-8 -*-
"""KB_2026 medal icons + KBMaster mod (agent 1).
Builds, for every medal family: 1 locked icon + one icon per rank (native WotN achievement icons, recoloured rim + rank pips),
an icon atlas tex<NNN>.dds, KBMaster includes (master_tex/master_itm), Russian strings and the .kfs mod.
Usage: python build_medal_icons.py <wotn_png_dir> <achievements_legend.csv> <out_dir>
Needs Pillow. wotn_png_dir holds heroitem_achievement_*.png and *_dis.png (64x64)."""
import sys, os, csv, struct, zipfile
from PIL import Image, ImageDraw

NUM = 190                      # provisional KBMaster registry number (101 is taken by the familiar mod)
MOD = "mod_17_master_%d_kb26medals" % NUM
SZ = 52                        # item icon size in the atlas
ATLAS = 1024
# family id (as in achievements_legend.csv) -> native icon name; slot order = make_grid.py order
FAMS = [("hero_level", "adventurer"), ("leader", "inspired"), ("treasury", "cormorant"), ("archmage", "nerd"),
        ("berserker", "butcher"), ("quester", "reliable_assistant"), ("family_man", "erik_winner"),
        ("spirit_master", "almos_sacred"), ("heavy_hit", "winner"),
        ("great_army", "god_of_war"), ("exterminator", "exterminator"), ("boss_hunter", "troubleseeker"),
        ("veteran", "true_warrior"), ("enemy_of_all", "enemy_of_all_life"), ("high_mage", "mental_madman"),
        ("no_book", "mage_commander"), ("flawless", "heartless"), ("hero_slayer", "medal_true_einherian"),
        ("treasure_hunter", "jewelry_lover"), ("crystal_collector", "medal_crystals_collector"),
        ("rune_master", "connoisseur_of_antiquities"), ("spirit_lord", "munchkin"),
        ("item_tamer", "medal_humble_follower"), ("quick_win", "medal_talanted_warrior"),
        ("buyer", "medal_fat_cat"), ("bookworm", "nice_player"), ("collector", "close"),
        ("undead_bane", "medal_vampire_hunter"), ("general", "medal_angry_tribesman"),
        ("spirit_smasher", "medal_mental_executioner")]
RIM = [(205, 127, 50), (205, 210, 220), (255, 200, 40), (140, 220, 255)]   # bronze, silver, gold, platinum
ROMAN = ["I", "II", "III", "IV"]

def load(d, name):
    return Image.open(os.path.join(d, name)).convert("RGBA")

def rank_icon(base, rank):          # rank 0..3
    S = 4
    big = base.resize((SZ * S, SZ * S), Image.LANCZOS)
    dr = ImageDraw.Draw(big)
    col = RIM[rank] + (255,)
    w = 3 * S
    dr.rounded_rectangle([0, 0, SZ * S - 1, SZ * S - 1], radius=6 * S, outline=col, width=w)
    for i in range(rank + 1):       # pips along the bottom edge
        cx = SZ * S // 2 + (i - rank / 2.0) * 8 * S
        cy = SZ * S - 7 * S
        dr.ellipse([cx - 3 * S, cy - 3 * S, cx + 3 * S, cy + 3 * S], fill=col, outline=(20, 20, 20, 255), width=S // 2)
    return big.resize((SZ, SZ), Image.LANCZOS)

def write_dds(path, img):
    mips = []
    m = img
    while True:
        mips.append(m)
        if m.width == 1: break
        m = m.resize((max(1, m.width // 2), max(1, m.height // 2)), Image.BOX)
    hdr = bytearray(128)
    hdr[0:4] = b"DDS "
    struct.pack_into("<I", hdr, 4, 124)
    struct.pack_into("<I", hdr, 8, 0x2100F)
    struct.pack_into("<II", hdr, 12, img.height, img.width)
    struct.pack_into("<I", hdr, 20, img.width * 4)
    struct.pack_into("<I", hdr, 28, len(mips))
    struct.pack_into("<I", hdr, 76, 32)
    struct.pack_into("<I", hdr, 80, 0x41)
    struct.pack_into("<I", hdr, 88, 32)
    struct.pack_into("<IIII", hdr, 92, 0x00FF0000, 0x0000FF00, 0x000000FF, 0xFF000000)
    struct.pack_into("<I", hdr, 108, 0x401008)
    with open(path, "wb") as f:
        f.write(hdr)
        for m in mips:
            r, g, b, a = m.split()
            f.write(Image.merge("RGBA", (b, g, r, a)).tobytes())

def main(wotn, csvp, out):
    rows = {}
    with open(csvp, encoding="utf-8-sig") as f:
        for r in csv.DictReader(f):
            rows[r["id"]] = r
    for sub in ("icons", "slot_locked", MOD + "/Images", MOD + "/Master_inc", MOD + "/loc"):
        os.makedirs(os.path.join(out, sub), exist_ok=True)
    atlas = Image.new("RGBA", (ATLAS, ATLAS), (0, 0, 0, 0))
    blocks, items, lng = [], [], []
    pos = [0, 0]
    def put(name, img):
        x, y = pos
        if x + SZ > ATLAS: x, y = 0, y + SZ
        atlas.paste(img, (x, y))
        blocks.append("  block {\r\n    filename=%s\r\n    in_tex_pos=%d,%d\r\n    in_tex_size=%d,%d\r\n    geom_pos=0,0\r\n    geom_size=1,1\r\n    mask=179052,338\r\n  }\r\n" % (name, x, y, SZ, SZ))
        pos[0], pos[1] = x + SZ, y
        img.save(os.path.join(out, "icons", name))
    for idx, (fid, nat) in enumerate(FAMS, 1):
        r = rows[fid]
        ths = [r["rank%d" % i] for i in range(1, 5) if r.get("rank%d" % i)]
        if nat.startswith("medal_"):
            col = load(wotn, "heroitem_%s.png" % nat)
            fr = ImageDraw.Draw(col)       # medal_* sources have no gold frame: draw one like the achievement icons
            fr.rounded_rectangle([0, 0, col.width - 1, col.height - 1], radius=5, outline=(201, 160, 72, 255), width=3)
            fr.rounded_rectangle([3, 3, col.width - 4, col.height - 4], radius=3, outline=(112, 84, 36, 255), width=1)
        else:
            col = load(wotn, "heroitem_achievement_%s.png" % nat)
        # one uniform "locked" look for every family: grayscale mapped to a dark warm tone, alpha kept
        from PIL import ImageOps
        g = ImageOps.colorize(ImageOps.autocontrast(ImageOps.grayscale(col.convert("RGB")), cutoff=2), (14, 11, 8), (150, 136, 112)).convert("RGBA")
        g.putalpha(col.split()[3])
        dis = g
        put("heroitem_kb26_%s_0.png" % fid, dis.resize((SZ, SZ), Image.LANCZOS))
        dis.resize((48, 48), Image.LANCZOS).save(os.path.join(out, "slot_locked", "kb26_locked_%02d.png" % idx))
        allr = "; ".join("%s - %s" % (ROMAN[i], ths[i]) for i in range(len(ths)))
        for k in range(len(ths)):
            put("heroitem_kb26_%s_%d.png" % (fid, k + 1), rank_icon(col, k))
            key = "kb26m_%s_%d" % (fid, k + 1)
            lng.append("itm_%s_name=%s %s" % (key, r["name_ru"], ROMAN[k]))
            lng.append("itm_%s_hint=^?^%s: %s.<br><br>[s]Ранг %s из %d<br>Все ранги: %s" % (key, r["name_ru"], r["condition_ru"], ROMAN[k], len(ths), allr))
            items.append("%s {\r\n  category=o\r\n  image=heroitem_kb26_%s_%d.png\r\n  hint_config=object_item\r\n  label=itm_%s_name\r\n  hint=itm_%s_hint\r\n  information_label=\r\n  maphint=\r\n  mapinfo=\r\n  price=10\r\n  maxcount=0\r\n  level=1\r\n  race=neutral\r\n  use {}\r\n  propbits=mslot\r\n  mods {}\r\n  params {}\r\n}\r\n" % (key, fid, k + 1, key, key))
    atlas.save(os.path.join(out, "atlas_preview.png"))
    write_dds(os.path.join(out, MOD, "Images", "tex%d.dds" % NUM), atlas)
    with open(os.path.join(out, MOD, "Master_inc", "master_tex_%d.txt" % NUM), "w", newline="") as f:
        f.write("TEX%d {\r\n%s  texture_size=%d,%d\r\n}\r\n" % (NUM, "".join(blocks), ATLAS, ATLAS))   # texture_size is REQUIRED (the engine scales UV by it; Familiar has texture_size=512,512)
    with open(os.path.join(out, MOD, "Master_inc", "master_itm_%d.txt" % NUM), "w", newline="") as f:
        f.write("// KB2026 medals\r\n" + "".join(items))
    with open(os.path.join(out, MOD, "loc", "rus_kb26_medals.lng"), "wb") as f:
        f.write(b"\xff\xfe" + ("\r\n".join(lng) + "\r\n").encode("utf-16-le"))
    with open(os.path.join(out, MOD, "%d.txt" % NUM), "wb") as f:
        f.write("KB2026 medals, version 0.1 for Master mod\r\nAuthor: KB_2026\r\n".encode("cp1251"))
    # .kfs = zip with the mod folder at the root
    kfs = os.path.join(out, MOD + ".kfs")
    with zipfile.ZipFile(kfs, "w", zipfile.ZIP_STORED) as z:
        root = os.path.join(out, MOD)
        for dp, _, fs in os.walk(root):
            for fn in fs:
                full = os.path.join(dp, fn)
                z.write(full, os.path.relpath(full, out).replace(os.sep, "/"))
    print("icons:", len(blocks), "items:", len(items), "kfs:", kfs)

if __name__ == "__main__":
    main(*sys.argv[1:4])
