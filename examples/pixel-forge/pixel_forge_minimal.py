#!/usr/bin/env python3
"""pixel_forge_minimal.py — Standalone Pixel Forge V2 reference pipeline (Pillow only).

Demonstrates the exact deterministic pixel-art forging techniques used across jonathangu.com:
  1. Sub-pixel grid phase alignment (`find_best_grid_offset`) + inner-45% median extraction
  2. Border-seeded BFS flood-fill background removal + magenta despill (zero blue-sky holes)
  3. Hue-shifted 32-bit Oklab palette quantization (zero pure black #000000 -> #161024 ink)
  4. Orphan-island (<5 px) and interior speckle cleanup + exterior-only 1 px ink outline
  5. Selective emissive glow mask extraction (rejecting matte wood/sand/shell surfaces)
  6. Automated anti-slop sprite audit (fill ratio, pure-black count, strict binary alpha)

Usage:
  python3 pixel_forge_minimal.py --self-test
  python3 pixel_forge_minimal.py --src input.png --out forged.png --size 64
  python3 pixel_forge_minimal.py --src grid_art.png --out crisp.png --extract-grid 64x64
"""
import argparse
import json
import os
import sys
from collections import Counter, deque
from PIL import Image, ImageDraw, ImageFilter

# Hue-shifted 32-bit master palette: deep plum/navy shadows, vivid midtones, warm cream highlights.
MASTER_PALETTE_HEX = [
    # Cool deep inks & obsidian shadows (never flat #000000)
    "161024", "241938", "362652", "1b2436", "2c3b54", "435674",
    # Warm stone, parchment & earth ramps
    "3b241d", "5e3727", "8a5235", "b8764a", "dea26c", "f5d29c", "fff1cf",
    # Cool stone, silver & armor ramps
    "5b6d8a", "7d91ad", "a4b8cf", "cfe0ee", "f2f7fc",
    # Gold, amber & starlight ramps
    "6e3a10", "a85c16", "dc8d1d", "f7be38", "ffe46b", "fff8b8",
    # Crimson, coral, ember & lava ramps
    "4f131f", "871d29", "c42d30", "eb5538", "ff8942", "ffc25c",
    # Turquoise, seafoam, glacier ice & cyan ramps
    "113347", "19576e", "228599", "39b8bf", "7ce6e0", "c7fcf5",
    # Deep cobalt & starlight blue ramps
    "152152", "233c85", "3463bd", "5492e8", "8ec4ff",
    # Lush emerald, palm, marsh & venom green ramps
    "143326", "1e5435", "2e7d43", "52ad50", "8ed95b", "d2f582",
    # Royal violet, arcane rune & magenta ramps
    "31164a", "56247d", "853ab3", "ba5ce0", "eb8ef7", "ffd1fc",
    # Rose, shell pink & coral blossom
    "782344", "b83966", "eb658f", "ffa3bd",
]

OUTLINE_INK = (22, 16, 36, 255)  # #161024 deep plum-indigo ink


def _srgb_to_lin(c):
    c = c / 255.0
    return c / 12.92 if c <= 0.04045 else ((c + 0.055) / 1.055) ** 2.4


def rgb_to_oklab(r, g, b):
    rl, gl, bl = _srgb_to_lin(r), _srgb_to_lin(g), _srgb_to_lin(b)
    l = 0.4122214708 * rl + 0.5363325363 * gl + 0.0514459929 * bl
    m = 0.2119034982 * rl + 0.6806995451 * gl + 0.1073969566 * bl
    s = 0.0883024619 * rl + 0.2817188376 * gl + 0.6299787005 * bl
    l_ = l ** (1.0 / 3.0) if l > 0 else 0.0
    m_ = m ** (1.0 / 3.0) if m > 0 else 0.0
    s_ = s ** (1.0 / 3.0) if s > 0 else 0.0
    return (
        0.2104542553 * l_ + 0.7936177850 * m_ - 0.0040720468 * s_,
        1.9779984951 * l_ - 2.4285922050 * m_ + 0.4505937099 * s_,
        0.0259040371 * l_ + 0.7827717662 * m_ - 0.8086757660 * s_,
    )


def hex_to_rgb(h):
    h = h.lstrip("#")
    return (int(h[0:2], 16), int(h[2:4], 16), int(h[4:6], 16))


MASTER_RGB = [hex_to_rgb(h) for h in MASTER_PALETTE_HEX]


def build_palette_lut(palette_rgb=None):
    """Perceptual Oklab palette matcher with luminance weighting (1.18x) and 6-bit RGB cache."""
    pal = palette_rgb or MASTER_RGB
    pal_lab = [rgb_to_oklab(*c) for c in pal]
    cache = {}

    def map_rgb(r, g, b):
        key = (r >> 2, g >> 2, b >> 2)
        hit = cache.get(key)
        if hit is not None:
            return hit
        L, a, bb = rgb_to_oklab(r, g, b)
        best_i, best_d = 0, 1e9
        for i, (pL, pa, pb) in enumerate(pal_lab):
            dL = (L - pL) * 1.18
            da = a - pa
            db = bb - pb
            d = dL * dL + da * da + db * db
            if d < best_d:
                best_d, best_i = d, i
        out = pal[best_i]
        cache[key] = out
        return out

    return map_rgb


def remove_background_flood(im, tol=38, chroma_key=(255, 0, 255)):
    """Remove backdrop connected to the image border via BFS flood fill + fringe cleanup."""
    rgba = im.convert("RGBA")
    w, h = rgba.size
    px = rgba.load()

    border = []
    step = max(1, min(w, h) // 48)
    for x in range(0, w, step):
        border.append(px[x, 0][:3])
        border.append(px[x, h - 1][:3])
    for y in range(0, h, step):
        border.append(px[0, y][:3])
        border.append(px[w - 1, y][:3])

    buckets = Counter((c[0] >> 4, c[1] >> 4, c[2] >> 4) for c in border)
    bg_modes = []
    for bk, cnt in buckets.most_common(4):
        if cnt >= max(2, len(border) * 0.08):
            members = [c for c in border if (c[0] >> 4, c[1] >> 4, c[2] >> 4) == bk]
            bg_modes.append(tuple(sum(m[i] for m in members) // len(members) for i in range(3)))
    if chroma_key:
        bg_modes.insert(0, chroma_key)
    if not bg_modes:
        bg_modes = [px[0, 0][:3]]

    tol2 = tol * tol * 3

    def is_bg(rgb):
        for bg in bg_modes:
            dr, dg, db = rgb[0] - bg[0], rgb[1] - bg[1], rgb[2] - bg[2]
            if dr * dr + dg * dg + db * db <= tol2:
                return True
        if chroma_key == (255, 0, 255) and rgb[0] > 185 and rgb[2] > 185 and rgb[1] < 95:
            return True
        return False

    visited = bytearray(w * h)
    q = deque()
    for x in range(w):
        for y in (0, h - 1):
            idx = y * w + x
            if not visited[idx] and (px[x, y][3] < 20 or is_bg(px[x, y][:3])):
                visited[idx] = 1
                q.append((x, y))
    for y in range(h):
        for x in (0, w - 1):
            idx = y * w + x
            if not visited[idx] and (px[x, y][3] < 20 or is_bg(px[x, y][:3])):
                visited[idx] = 1
                q.append((x, y))

    while q:
        x, y = q.popleft()
        px[x, y] = (0, 0, 0, 0)
        for nx, ny in ((x - 1, y), (x + 1, y), (x, y - 1), (x, y + 1)):
            if 0 <= nx < w and 0 <= ny < h:
                idx = ny * w + nx
                if not visited[idx]:
                    c = px[nx, ny]
                    if c[3] < 20 or is_bg(c[:3]):
                        visited[idx] = 1
                        q.append((nx, ny))

    # Strip semi-transparent or backdrop-tinted halo pixels along outer contour
    fringe_tol2 = (tol * 1.45) ** 2 * 3
    to_clear = []
    for y in range(1, h - 1):
        for x in range(1, w - 1):
            c = px[x, y]
            if c[3] == 0:
                continue
            if px[x - 1, y][3] == 0 or px[x + 1, y][3] == 0 or px[x, y - 1][3] == 0 or px[x, y + 1][3] == 0:
                if c[3] < 160:
                    to_clear.append((x, y))
                else:
                    for bg in bg_modes:
                        dr, dg, db = c[0] - bg[0], c[1] - bg[1], c[2] - bg[2]
                        if dr * dr + dg * dg + db * db <= fringe_tol2:
                            to_clear.append((x, y))
                            break
    for x, y in to_clear:
        px[x, y] = (0, 0, 0, 0)
    return rgba


def find_best_grid_offset(im, gw, gh, steps=5):
    """Search sub-pixel grid phase offsets (ox, oy) minimizing intra-cell RGB variance."""
    rgb = im.convert("RGB")
    w, h = rgb.size
    px = rgb.load()
    sx, sy = w / float(gw), h / float(gh)
    if sx < 2.0 or sy < 2.0:
        return (0.0, 0.0, 0.0)
    xs = [int(gw * (0.12 + 0.76 * i / 11)) for i in range(12)]
    ys = [int(gh * (0.12 + 0.76 * j / 11)) for j in range(12)]
    best = (1e18, 0.0, 0.0)
    half = steps // 2
    for iy in range(-half, half + 1):
        oy = (iy / max(1, steps)) * sy
        for ix in range(-half, half + 1):
            ox = (ix / max(1, steps)) * sx
            score = 0.0
            for gy in ys:
                y0 = max(0, int(round(gy * sy + oy + sy * 0.22)))
                y1 = min(h, max(y0 + 1, int(round((gy + 1) * sy + oy - sy * 0.22))))
                for gx in xs:
                    x0 = max(0, int(round(gx * sx + ox + sx * 0.22)))
                    x1 = min(w, max(x0 + 1, int(round((gx + 1) * sx + ox - sx * 0.22))))
                    sr = sg = sb = cnt = 0
                    pts = []
                    step_x = max(1, (x1 - x0) // 3)
                    step_y = max(1, (y1 - y0) // 3)
                    for py in range(y0, y1, step_y):
                        for px_ in range(x0, x1, step_x):
                            c = px[px_, py]
                            sr += c[0]; sg += c[1]; sb += c[2]; cnt += 1
                            pts.append(c)
                    if cnt > 1:
                        mr, mg, mb = sr / cnt, sg / cnt, sb / cnt
                        for c in pts:
                            score += (c[0] - mr) ** 2 + (c[1] - mg) ** 2 + (c[2] - mb) ** 2
            if score < best[0]:
                best = (score, ox, oy)
    return (round(best[1], 3), round(best[2], 3), round(best[0], 2))


def extract_virtual_grid(im, gw, gh, core=0.45, chroma_key=(255, 0, 255)):
    """Extract a crisp 1:1 pixel canvas by locking grid phase and sampling the inner-45% median."""
    rgba = im.convert("RGBA")
    w, h = rgba.size
    px = rgba.load()
    ox, oy, _ = find_best_grid_offset(rgba, gw, gh)
    sx, sy = w / float(gw), h / float(gh)
    margin = max(0.05, min(0.42, (1.0 - core) * 0.5))

    def is_chroma(r, g, b):
        return chroma_key == (255, 0, 255) and r > 155 and b > 145 and g < min(r, b) - 46

    out = Image.new("RGBA", (gw, gh), (0, 0, 0, 0))
    opx = out.load()
    for gy in range(gh):
        y0 = max(0, int(round((gy + margin) * sy + oy)))
        y1 = min(h, max(y0 + 1, int(round((gy + 1.0 - margin) * sy + oy))))
        for gx in range(gw):
            x0 = max(0, int(round((gx + margin) * sx + ox)))
            x1 = min(w, max(x0 + 1, int(round((gx + 1.0 - margin) * sx + ox))))
            rs, gs, bs = [], [], []
            total = 0
            for py in range(y0, y1):
                for px_ in range(x0, x1):
                    c = px[px_, py]
                    total += 1
                    if c[3] < 128 or (chroma_key and is_chroma(c[0], c[1], c[2])):
                        continue
                    rs.append(c[0]); gs.append(c[1]); bs.append(c[2])
            if len(rs) * 2 < total:
                continue
            mid = len(rs) // 2
            r, g, b = sorted(rs)[mid], sorted(gs)[mid], sorted(bs)[mid]
            if r == 0 and g == 0 and b == 0:
                r, g, b = OUTLINE_INK[:3]
            opx[gx, gy] = (r, g, b, 255)
    return out


def crisp_downsample(rgba, target_w, target_h, pad=2):
    """Bottom-grounded dominant-cluster median downsampling (zero bilinear mush)."""
    bbox = rgba.getbbox()
    if not bbox:
        return Image.new("RGBA", (target_w, target_h), (0, 0, 0, 0))
    crop = rgba.crop(bbox)
    cw, ch = crop.size
    scale = min(max(4, target_w - pad * 2) / cw, max(4, target_h - pad * 2) / ch)
    nw, nh = max(2, int(round(cw * scale))), max(2, int(round(ch * scale)))

    cpx = crop.load()
    out = Image.new("RGBA", (target_w, target_h), (0, 0, 0, 0))
    opx = out.load()
    ox, oy = (target_w - nw) // 2, target_h - pad - nh

    for dy in range(nh):
        sy0, sy1 = int(dy * ch / nh), max(int(dy * ch / nh) + 1, int((dy + 1) * ch / nh))
        bh = sy1 - sy0
        cy0 = sy0 + (bh // 4) if bh >= 4 else sy0
        cy1 = max(cy0 + 1, sy1 - (bh // 4)) if bh >= 4 else sy1
        for dx in range(nw):
            sx0, sx1 = int(dx * cw / nw), max(int(dx * cw / nw) + 1, int((dx + 1) * cw / nw))
            bw = sx1 - sx0
            cx0 = sx0 + (bw // 4) if bw >= 4 else sx0
            cx1 = max(cx0 + 1, sx1 - (bw // 4)) if bw >= 4 else sx1
            opaque, total = [], 0
            for sy in range(cy0, min(ch, cy1)):
                for sx in range(cx0, min(cw, cx1)):
                    total += 1
                    c = cpx[sx, sy]
                    if c[3] >= 128:
                        opaque.append(c[:3])
            if len(opaque) * 2 < total:
                continue
            top_bk = Counter((c[0] >> 4, c[1] >> 4, c[2] >> 4) for c in opaque).most_common(1)[0][0]
            members = [c for c in opaque if (c[0] >> 4, c[1] >> 4, c[2] >> 4) == top_bk]
            mid = len(members) // 2
            opx[ox + dx, oy + dy] = (
                sorted(m[0] for m in members)[mid],
                sorted(m[1] for m in members)[mid],
                sorted(m[2] for m in members)[mid],
                255,
            )
    return out


def purge_orphans_and_outline(im, map_rgb, add_outline=True, ink=OUTLINE_INK):
    """Delete <5 px islands, quantize in Oklab, denoise speckles, and add 1 px exterior outline."""
    w, h = im.size
    px = im.load()

    seen = bytearray(w * h)
    for y in range(h):
        for x in range(w):
            if seen[y * w + x] or px[x, y][3] == 0:
                continue
            comp, q = [], deque([(x, y)])
            seen[y * w + x] = 1
            while q:
                cx, cy = q.popleft()
                comp.append((cx, cy))
                for nx, ny in ((cx - 1, cy), (cx + 1, cy), (cx, cy - 1), (cx, cy + 1)):
                    if 0 <= nx < w and 0 <= ny < h and not seen[ny * w + nx] and px[nx, ny][3] > 0:
                        seen[ny * w + nx] = 1
                        q.append((nx, ny))
            if len(comp) < 5:
                for cx, cy in comp:
                    px[cx, cy] = (0, 0, 0, 0)

    for y in range(h):
        for x in range(w):
            c = px[x, y]
            if c[3] > 0:
                px[x, y] = (*map_rgb(c[0], c[1], c[2]), 255)

    snap = [px[x, y] for y in range(h) for x in range(w)]
    for y in range(1, h - 1):
        for x in range(1, w - 1):
            c = snap[y * w + x]
            if c[3] == 0:
                continue
            nbs = [snap[(y - 1) * w + x], snap[(y + 1) * w + x], snap[y * w + x - 1], snap[y * w + x + 1]]
            if all(nb[3] > 0 for nb in nbs) and c not in nbs:
                common, cnt = Counter(nbs).most_common(1)[0]
                if cnt >= 3:
                    px[x, y] = common

    if add_outline:
        border = []
        for y in range(h):
            for x in range(w):
                if px[x, y][3] == 0 and any(
                    0 <= nx < w and 0 <= ny < h and px[nx, ny][3] > 0
                    for nx, ny in ((x - 1, y), (x + 1, y), (x, y - 1), (x, y + 1))
                ):
                    border.append((x, y))
        for x, y in border:
            px[x, y] = ink
    return im


def extract_emissive_mask(im, glow_threshold=0.86, sat_threshold=0.46):
    """Extract glowing eyes/runes/flames while rejecting matte sand, wood, and shell hues."""
    w, h = im.size
    px = im.load()
    em = Image.new("RGBA", (w, h), (0, 0, 0, 0))
    epx = em.load()
    for y in range(h):
        for x in range(w):
            r, g, b, a = px[x, y]
            if a < 128:
                continue
            mx, mn = max(r, g, b) / 255.0, min(r, g, b) / 255.0
            sat = (mx - mn) / mx if mx > 1e-4 else 0.0
            lum = (0.299 * r + 0.587 * g + 0.114 * b) / 255.0
            is_warm_matte = (r > g > b) and lum < 0.68 and not (r >= 242 and g >= 145 and b <= 90)
            is_cool_neon = (b >= 210 or g >= 220) and mx >= 0.84 and sat >= 0.42
            is_hot_core = mx >= glow_threshold and sat >= sat_threshold and not is_warm_matte
            is_white_core = lum >= 0.94 and sat >= 0.14
            if is_cool_neon or is_hot_core or is_white_core:
                epx[x, y] = (r, g, b, 255)
    return em


def audit_sprite_craft(im, name="", min_fill=0.14):
    """Automated anti-slop quality gate: zero pure black, strict binary alpha, healthy fill."""
    w, h = im.size
    px = im.load()
    opaque = pure_black = soft_alpha = 0
    colors = set()
    x0, y0, x1, y1 = w, h, -1, -1
    for y in range(h):
        for x in range(w):
            r, g, b, a = px[x, y]
            if a == 0:
                continue
            opaque += 1
            if a < 255:
                soft_alpha += 1
            if r == 0 and g == 0 and b == 0:
                pure_black += 1
            colors.add((r, g, b))
            x0, y0, x1, y1 = min(x0, x), min(y0, y), max(x1, x), max(y1, y)
    fill = opaque / max(1, w * h)
    return {
        "name": name,
        "ok": opaque > 24 and fill >= min_fill and pure_black == 0 and soft_alpha == 0,
        "fill": round(fill, 3),
        "colors": len(colors),
        "pure_black": pure_black,
        "soft_alpha": soft_alpha,
        "box": [x0, y0, x1, y1] if x1 >= x0 else [0, 0, 0, 0],
    }


def run_self_test():
    """Synthesize a blurry magenta-backed lantern with pure black ink and verify the full forge."""
    raw = Image.new("RGBA", (256, 256), (255, 0, 255, 255))
    d = ImageDraw.Draw(raw)
    d.rounded_rectangle([64, 48, 192, 224], radius=18, fill=(92, 56, 38, 255), outline=(0, 0, 0, 255), width=8)
    d.rectangle([92, 84, 164, 184], fill=(255, 226, 98, 255))
    d.ellipse([112, 112, 144, 152], fill=(255, 250, 210, 255))
    d.rectangle([10, 10, 13, 13], fill=(40, 200, 120, 255))  # stray orphan speckle
    blurry = raw.filter(ImageFilter.GaussianBlur(radius=1.8))

    map_rgb = build_palette_lut()
    clean = remove_background_flood(blurry, tol=42, chroma_key=(255, 0, 255))
    down = crisp_downsample(clean, 32, 32, pad=2)
    forged = purge_orphans_and_outline(down, map_rgb, add_outline=True)
    em = extract_emissive_mask(forged)
    rep = audit_sprite_craft(forged, "synthetic-lantern-32")

    epx = em.load()
    em_px = sum(1 for y in range(em.height) for x in range(em.width) if epx[x, y][3] > 0)
    assert rep["ok"], f"Craft audit failed: {rep}"
    assert rep["pure_black"] == 0, "Pure black leaked into forged sprite"
    assert rep["soft_alpha"] == 0, "Soft alpha leaked into forged sprite"
    assert em_px > 10, f"Expected emissive core pixels, got {em_px}"

    grid_out = extract_virtual_grid(blurry, 32, 32)
    grid_rep = audit_sprite_craft(grid_out, "synthetic-grid-32")
    assert grid_rep["ok"], f"Grid extraction audit failed: {grid_rep}"

    print(json.dumps({"self_test": "PASS", "forged": rep, "emissive_px": em_px, "grid_extract": grid_rep}, indent=2))


def main():
    ap = argparse.ArgumentParser(description="Standalone Pixel Forge V2 reference script")
    ap.add_argument("--self-test", action="store_true", help="Run built-in synthetic sprite verification")
    ap.add_argument("--src", help="Input image path")
    ap.add_argument("--out", help="Output forged PNG path")
    ap.add_argument("--size", type=int, default=64, help="Target square pixel size")
    ap.add_argument("--extract-grid", help="Extract virtual grid WxH (e.g. 64x64)")
    args = ap.parse_args()

    if args.self_test:
        run_self_test()
        return
    if not args.src or not args.out:
        ap.error("Provide --src and --out, or run --self-test")

    im = Image.open(args.src).convert("RGBA")
    map_rgb = build_palette_lut()
    if args.extract_grid:
        gw, gh = [int(v) for v in args.extract_grid.lower().split("x")]
        out = purge_orphans_and_outline(extract_virtual_grid(im, gw, gh), map_rgb, add_outline=False)
    else:
        out = purge_orphans_and_outline(crisp_downsample(remove_background_flood(im), args.size, args.size), map_rgb)
    os.makedirs(os.path.dirname(os.path.abspath(args.out)), exist_ok=True)
    out.save(args.out, "PNG", optimize=True)
    em = extract_emissive_mask(out)
    em.save(os.path.splitext(args.out)[0] + "-em.png", "PNG", optimize=True)
    rep = audit_sprite_craft(out, os.path.basename(args.src))
    print(json.dumps(rep, indent=2))
    sys.exit(0 if rep["ok"] else 2)


if __name__ == "__main__":
    main()
