#!/usr/bin/env python3
"""KB_2026 (agent 5): READ ONLY. Dump the medal atlas tex190.dds to a PNG and print per-icon statistics (is the icon content really there, or is it a flat grey square?).
Usage: python tools\\kb_atlas_view.py "<GameDir>" [--out <png path>]
Reads data\\mods\\mod_17_master_190_kb26medals.kfs.kb26atlas.bak if it exists (the original 1024 atlas), else the .kfs itself. No third-party modules."""
import sys, os, zipfile, struct, zlib, re

def main():
    a = sys.argv[1:]
    if not a: raise SystemExit(__doc__)
    game = a[0]
    out = a[a.index('--out') + 1] if '--out' in a else os.path.join(os.path.expanduser('~'), 'Desktop', 'tex190_atlas.png')
    kfs = os.path.join(game, 'data', 'mods', 'mod_17_master_190_kb26medals.kfs')
    src = kfs + '.kb26atlas.bak' if os.path.exists(kfs + '.kb26atlas.bak') else kfs
    z = zipfile.ZipFile(src)
    dn = [n for n in z.namelist() if n.lower().endswith('images/tex190.dds')][0]
    tn = [n for n in z.namelist() if n.lower().endswith('master_tex_190.txt')][0]
    d = z.read(dn); t = z.read(tn).decode('latin-1')
    h, w = struct.unpack_from('<II', d, 12)
    print('source:', src); print('atlas %dx%d, %d bytes' % (w, h, len(d)))
    px = d[128:128 + w * h * 4]                      # BGRA
    # PNG (RGBA, 8 bit), rows
    raw = bytearray()
    for y in range(h):
        raw.append(0)
        row = px[y * w * 4:(y + 1) * w * 4]
        rgba = bytearray(len(row))
        rgba[0::4] = row[2::4]; rgba[1::4] = row[1::4]; rgba[2::4] = row[0::4]; rgba[3::4] = row[3::4]
        raw += rgba
    def ch(k, b): c = struct.pack('>I', len(b)) + k + b; return c + struct.pack('>I', zlib.crc32(k + b) & 0xffffffff)
    png = b'\x89PNG\r\n\x1a\n' + ch(b'IHDR', struct.pack('>IIBBBBB', w, h, 8, 6, 0, 0, 0)) + ch(b'IDAT', zlib.compress(bytes(raw), 6)) + ch(b'IEND', b'')
    open(out, 'wb').write(png); print('PNG saved:', out)
    blocks = re.findall(r'filename=(\S+)\s+in_tex_pos=(\d+),(\d+)\s+in_tex_size=(\d+),(\d+)', t)
    print('blocks:', len(blocks))
    pick = [b for b in blocks if re.search(r'_(0|1|2)\.png$', b[0])][:12]
    for name, x, y, sw, sh in pick:
        x, y, sw, sh = int(x), int(y), int(sw), int(sh)
        n = sw * sh; sr = sg = sb = sa = opaque = 0; cols = set()
        for yy in range(y, y + sh):
            o = (yy * w + x) * 4
            for xx in range(sw):
                b, g, r, al = px[o + xx * 4: o + xx * 4 + 4]
                sr += r; sg += g; sb += b; sa += al; opaque += al > 8
                if len(cols) < 64: cols.add((r >> 4, g >> 4, b >> 4))
        print('%-36s mean RGB=(%3d,%3d,%3d) alpha=%3d opaque=%3d%% colours(>=)%d' % (name, sr // n, sg // n, sb // n, sa // n, 100 * opaque // n, len(cols)))

main()
