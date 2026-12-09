#!/usr/bin/env python3
"""PROD-004: derivação 1024, máscaras independentes, verificações e pranchas demonstrativas.

Uso: p2_qc_boards.py <out_dir> <pranchas_dir> <simbolo_png_opcional>
- Máscaras independentes (uma por cor, 8 bits, cinza) e máscara compactada RGB, em 4096 e 1024.
- Pranchas com silhuetas laterais e superiores ORIGINAIS e ILUSTRATIVAS (não são os modelos 3D, que não existem).
"""
import json
import sys
from pathlib import Path

import numpy as np
from PIL import Image, ImageDraw, ImageFont

OUT, BRD = Path(sys.argv[1]), Path(sys.argv[2])
SYMBOL = Path(sys.argv[3]) if len(sys.argv) > 3 else None
BRD.mkdir(parents=True, exist_ok=True)
REP = json.loads((OUT / "p1_report.json").read_text())
SLOTS = ("primary", "secondary", "tertiary")
F = "/usr/share/fonts/truetype/dejavu/DejaVuSans.ttf"
FB = "/usr/share/fonts/truetype/dejavu/DejaVuSans-Bold.ttf"
BG = (17, 24, 39)
TXT = (226, 232, 240)
MUTED = (148, 163, 184)


def font(s, b=False):
    return ImageFont.truetype(FB if b else F, s)


def hx(h):
    h = h.lstrip("#")
    return tuple(int(h[i:i + 2], 16) for i in (0, 2, 4))


# ------------------------------------------------------------------ 1. derivação e máscaras
results = {}
for p in REP["patterns"]:
    base = p["base"]
    d = OUT / base
    rgb4096 = np.asarray(Image.open(d / f"{base}_mask_rgb_4096.png").convert("RGB")).astype(np.int32)
    s = rgb4096.sum(-1)
    part_err_4096 = int(np.abs(s - 255).max())
    # redução 4096 -> 1024 por média de blocos 4x4 (preserva a partição da unidade até o arredondamento)
    m = rgb4096.reshape(1024, 4, 1024, 4, 3).mean(axis=(1, 3))
    r, g = np.rint(m[..., 0]), np.rint(m[..., 1])
    b = np.clip(255 - r - g, 0, 255)  # fecha a soma em 255 depois do arredondamento
    rgb1024 = np.stack([r, g, b], -1).astype(np.uint8)
    Image.fromarray(rgb1024, "RGB").save(d / f"{base}_mask_rgb_1024.png", optimize=True)
    for i, k in enumerate(SLOTS):
        Image.fromarray(rgb4096[..., i].astype(np.uint8), "L").save(d / f"{base}_mask_{k}_4096.png", optimize=True)
        Image.fromarray(rgb1024[..., i], "L").save(d / f"{base}_mask_{k}_1024.png", optimize=True)
    s1024 = rgb1024.astype(np.int32).sum(-1)
    cov = {k: round(float(rgb4096[..., i].sum() / (255 * 4096 * 4096) * 100), 2) for i, k in enumerate(SLOTS)}
    # comparação com a média em ponto flutuante (erro de arredondamento da derivação)
    deriv_err = float(np.abs(rgb1024.astype(np.float64) - m).max())
    results[base] = {"partitionMaxErr4096": part_err_4096, "partitionMaxErr1024": int(np.abs(s1024 - 255).max()),
                     "coveragePct": cov, "derivationMaxAbsErr1024": round(deriv_err, 2)}

zones4096 = Image.open(OUT / "livery_atlas_zones_4096.png").convert("RGBA")
zones4096.resize((1024, 1024), Image.BOX).save(OUT / "livery_atlas_zones_1024.png", optimize=True)

# distinção entre padrões: diferença média das máscaras RGB em 256
small = {b: np.asarray(Image.open(OUT / b / f"{b}_mask_rgb_1024.png").resize((256, 256), Image.BOX)).astype(np.float32)
         for b in results}
names = list(small)
pair = {}
for i, a in enumerate(names):
    for b in names[i + 1:]:
        pair[f"{a[7:]} x {b[7:]}"] = round(float(np.abs(small[a] - small[b]).mean() / 255 * 100), 1)
min_pair = min(pair.items(), key=lambda kv: kv[1])

# zonas: quanto de cada zona cai sobre cada camada (afeta o contraste do número, símbolo e patrocinador)
zone_cover = {}
zarr = np.asarray(zones4096.resize((1024, 1024), Image.NEAREST))
BANDS = REP["bands"]
for bname in results:
    mk = np.asarray(Image.open(OUT / bname / f"{bname}_mask_rgb_1024.png")).astype(np.float32) / 255
    zc = {}
    for bi, band in enumerate(BANDS):
        for z, (u0, v0, u1, v1) in REP["zones"][band].items():
            y0, y1 = int((bi + v0) * 1024 / 3), int((bi + v1) * 1024 / 3)
            x0, x1 = int(u0 * 1024), int(u1 * 1024)
            sub = mk[y0:y1, x0:x1].reshape(-1, 3).mean(0)
            zc[f"{band}.{z}"] = {k: round(float(sub[i]) * 100, 1) for i, k in enumerate(SLOTS)}
    zone_cover[bname] = zc
(BRD / "PROD-004_verificacoes.json").write_text(json.dumps(
    {"patterns": results, "pairwiseMaskDiffPct": pair, "minPairwise": min_pair, "zoneSlotCoverage": zone_cover},
    indent=2, ensure_ascii=False))


# ------------------------------------------------------------------ 2. recoloração
def recolor(base, pal, size=2048):
    m = np.asarray(Image.open(OUT / base / f"{base}_mask_rgb_4096.png").convert("RGB").resize((size, size), Image.BOX)).astype(np.float32) / 255
    cols = np.array([hx(pal[k]) for k in SLOTS], np.float32)
    s = m.sum(-1, keepdims=True)
    s[s == 0] = 1
    return Image.fromarray(np.clip((m @ cols) / s, 0, 255).astype(np.uint8), "RGB")


PALETTES = {
    "A Rubro": {"primary": "#1B1F24", "secondary": "#C8102E", "tertiary": "#F2F2F2"},
    "B Real": {"primary": "#1D3E9E", "secondary": "#F2F2F2", "tertiary": "#F2C94C"},
    "C Lima": {"primary": "#16181C", "secondary": "#B5E61D", "tertiary": "#E8E8E8"},
    "D Laranja": {"primary": "#F2F2F2", "secondary": "#F27405", "tertiary": "#1B1F24"},
}
PANEL = {  # paletas próximas às do painel aprovado ART-004B, só para a prancha-resumo
    1: ("#16181C", "#D7141A", "#F2F2F2"), 2: ("#123A8C", "#F2F2F2", "#0B1B40"), 3: ("#16181C", "#C6EB1A", "#F2F2F2"),
    4: ("#F2F2F2", "#F2780C", "#16181C"), 5: ("#16181C", "#8A2BE2", "#F2F2F2"), 6: ("#13B3A6", "#16181C", "#F2F2F2"),
    7: ("#1D3E9E", "#F2F2F2", "#D7141A"), 8: ("#16181C", "#C9A646", "#F2F2F2"), 9: ("#16181C", "#24D1C4", "#F2F2F2"),
    10: ("#16181C", "#E3121B", "#F2F2F2"),
}


def lum(c):
    def ch(x):
        x /= 255
        return x / 12.92 if x <= 0.03928 else ((x + 0.055) / 1.055) ** 2.4
    return 0.2126 * ch(c[0]) + 0.7152 * ch(c[1]) + 0.0722 * ch(c[2])


def contrast_color(mean_rgb):
    lw, lb, lm = lum((245, 245, 245)), lum((20, 20, 24)), lum(mean_rgb)
    rw = (max(lw, lm) + 0.05) / (min(lw, lm) + 0.05)
    rb = (max(lb, lm) + 0.05) / (min(lb, lm) + 0.05)
    return (245, 245, 245) if rw >= rb else (20, 20, 24)


# ------------------------------------------------------------------ 3. silhuetas ilustrativas (originais)
CATS = {"bronze": {"scale": 0.83, "halo": False, "wing": 0.75, "label": "Empire Bronze (F3000)"},
        "silver": {"scale": 0.93, "halo": True, "wing": 0.9, "label": "Empire Silver (F2000)"},
        "gold": {"scale": 1.0, "halo": True, "wing": 1.0, "label": "Empire Gold (F1000)"}}
BODY = [(30, 205), (120, 192), (250, 175), (360, 160), (400, 128), (450, 122), (470, 70), (545, 70), (560, 120),
        (700, 140), (860, 165), (905, 178), (905, 215), (700, 222), (420, 225), (250, 222), (30, 215)]
TOP_HALF = [(30, 14), (150, 22), (250, 30), (340, 45), (400, 95), (620, 105), (760, 70), (880, 45), (905, 40)]

SYM_IMG = None
if SYMBOL and SYMBOL.exists():
    SYM_IMG = Image.open(SYMBOL).convert("RGBA")


def zone_box(z, bx0, by0, bw, bh, flip=False):
    u0, v0, u1, v1 = z
    if flip:
        v0, v1 = 1 - v1, 1 - v0
    return (bx0 + u0 * bw, by0 + v0 * bh, bx0 + u1 * bw, by0 + v1 * bh)


def draw_decals(img, d, zones, bx0, by0, bw, bh, number, flip=False, sc=1.0):
    arr = np.asarray(img.convert("RGB"))
    for z, rect in zones.items():
        x0, y0, x1, y1 = zone_box(rect, bx0, by0, bw, bh, flip)
        x0, y0, x1, y1 = int(x0), int(y0), int(x1), int(y1)
        sub = arr[max(y0, 0):y1, max(x0, 0):x1].reshape(-1, 3)
        col = contrast_color(tuple(sub.mean(0))) if sub.size else (245, 245, 245)
        h = y1 - y0
        if z == "number":
            f = font(max(int(h * 0.85), 8), True)
            tw = d.textlength(number, font=f)
            d.text(((x0 + x1 - tw) / 2, y0 + h * 0.02), number, font=f, fill=col)
        elif z == "team_symbol" and SYM_IMG is not None:
            sidepx = int(min(x1 - x0, h))
            a = np.asarray(SYM_IMG.resize((sidepx, sidepx), Image.LANCZOS))[..., 3]
            s = Image.new("RGBA", (sidepx, sidepx), col + (0,))
            s.putalpha(Image.fromarray(a))
            img.paste(s, (int((x0 + x1 - sidepx) / 2), int((y0 + y1 - sidepx) / 2)), s)
        elif z.startswith("sponsor"):
            inv = (20, 20, 24) if col[0] > 128 else (245, 245, 245)
            pad = max(1, int(h * 0.12))
            d.rounded_rectangle((x0 + pad, y0 + pad, x1 - pad, y1 - pad), radius=max(1, int(h * 0.15)), fill=col)
            f = font(max(int(h * 0.30), 6), True)
            t = "PATROCÍNIO"
            tw = d.textlength(t, font=f)
            if tw < (x1 - x0 - 2 * pad):
                d.text(((x0 + x1 - tw) / 2, (y0 + y1) / 2 - h * 0.17), t, font=f, fill=inv)


def draw_decals_on(src, dec, zones, bx0, by0, bw, bh, number, flip=False):
    """Desenha os decalques numa camada separada, escolhendo a cor pelo contraste com a pintura de baixo."""
    d = ImageDraw.Draw(dec)
    arr = np.asarray(src.convert("RGB"))
    for z, rect in zones.items():
        x0, y0, x1, y1 = (int(v) for v in zone_box(rect, bx0, by0, bw, bh, flip))
        sub = arr[max(y0, 0):y1, max(x0, 0):x1].reshape(-1, 3)
        col = contrast_color(tuple(sub.mean(0))) if sub.size else (245, 245, 245)
        h = max(y1 - y0, 1)
        if z == "number":
            f = font(max(int(h * 0.9), 8), True)
            tw = d.textlength(number, font=f)
            if tw > (x1 - x0):
                f = font(max(int(h * 0.9 * (x1 - x0) / tw), 7), True)
                tw = d.textlength(number, font=f)
            d.text(((x0 + x1 - tw) / 2, y0), number, font=f, fill=col)
        elif z == "team_symbol" and SYM_IMG is not None:
            sidepx = max(int(min(x1 - x0, h)), 4)
            a = np.asarray(SYM_IMG.resize((sidepx, sidepx), Image.LANCZOS))[..., 3]
            sym = Image.new("RGBA", (sidepx, sidepx), col + (0,))
            sym.putalpha(Image.fromarray(a))
            dec.alpha_composite(sym, (int((x0 + x1 - sidepx) / 2), int((y0 + y1 - sidepx) / 2)))
        elif z.startswith("sponsor"):
            inv = (20, 20, 24) if col[0] > 128 else (245, 245, 245)
            pad = max(1, int(h * 0.1))
            d.rounded_rectangle((x0 + pad, y0 + pad, x1 - pad, y1 - pad), radius=max(1, int(h * 0.15)), fill=col + (255,))
            f = font(max(int(h * 0.32), 6), True)
            t = "PATROCÍNIO"
            tw = d.textlength(t, font=f)
            if tw < (x1 - x0 - 2 * pad):
                d.text(((x0 + x1 - tw) / 2, (y0 + y1) / 2 - h * 0.19), t, font=f, fill=inv + (255,))


def side_view(atlas_rgb, cat, number, pal, W=420, H=140, decals=True):
    c = CATS[cat]
    k = W / 1000 * c["scale"]
    ox, oy = (W - 1000 * k) / 2, H - 250 * k - 6
    T = lambda x, y: (ox + x * k, oy + y * k)
    img = Image.new("RGBA", (W, H), (0, 0, 0, 0))
    d = ImageDraw.Draw(img)
    pP, pS, pT = (hx(pal[s]) for s in SLOTS)
    wing = c["wing"]
    # asa traseira e dianteira (cores ilustrativas: secundária e primária; fora do atlas)
    d.rectangle([T(850, 48 + (1 - wing) * 60), T(985, 70 + (1 - wing) * 60)], fill=pP)
    d.rectangle([T(940, 40 + (1 - wing) * 60), T(990, 175)], fill=pS)
    d.rectangle([T(0, 238), T(170, 252)], fill=pS)
    d.rectangle([T(0, 215), T(25, 252)], fill=pT)
    # carroceria pintada com a faixa lateral esquerda do atlas
    xs, ys = [p[0] for p in BODY], [p[1] for p in BODY]
    bx0, by0 = T(min(xs), min(ys))
    bx1, by1 = T(max(xs), max(ys))
    bw, bh = int(bx1 - bx0), int(by1 - by0)
    A = atlas_rgb.width
    band = atlas_rgb.crop((0, 0, A, A // 3)).resize((bw, bh), Image.LANCZOS)
    mask = Image.new("L", (W, H), 0)
    ImageDraw.Draw(mask).polygon([T(*p) for p in BODY], fill=255)
    layer = Image.new("RGBA", (W, H), (0, 0, 0, 0))
    layer.paste(band, (int(bx0), int(by0)))
    img.paste(layer, (0, 0), mask)
    if decals:
        dec = Image.new("RGBA", (W, H), (0, 0, 0, 0))
        draw_decals_on(img, dec, REP["zones"]["left"], bx0, by0, bw, bh, number)
        img.paste(dec, (0, 0), Image.fromarray(np.minimum(np.asarray(dec)[..., 3], np.asarray(mask))))
    d = ImageDraw.Draw(img)
    # cockpit, piloto, halo, rodas (fora do atlas)
    d.polygon([T(372, 158), T(400, 132), T(452, 128), T(470, 150)], fill=(10, 10, 12))
    d.ellipse([T(410, 98), T(452, 140)], fill=(235, 235, 235))
    if c["halo"]:
        d.line([T(392, 150), T(415, 104), T(470, 100), T(480, 135)], fill=(30, 30, 34), width=max(2, int(7 * k)))
    for cx, cy, rr in ((205, 212, 60), (770, 208, 68)):
        d.ellipse([T(cx - rr, cy - rr), T(cx + rr, cy + rr)], fill=(18, 18, 20))
        d.ellipse([T(cx - rr * 0.45, cy - rr * 0.45), T(cx + rr * 0.45, cy + rr * 0.45)], outline=pS, width=max(1, int(4 * k)))
    return img


def top_view(atlas_rgb, number, pal, W=420, H=150):
    k = W / 1000
    oy = H / 2
    T = lambda x, y: (x * k + 10, oy + y * k)
    img = Image.new("RGBA", (W, H), (0, 0, 0, 0))
    d = ImageDraw.Draw(img)
    pP, pS, pT = (hx(pal[s]) for s in SLOTS)
    for x0, x1, y0, y1 in ((160, 250, 105, 150), (720, 830, 100, 150)):
        d.rectangle([T(x0, y0), T(x1, y1)], fill=(18, 18, 20))
        d.rectangle([T(x0, -y1), T(x1, -y0)], fill=(18, 18, 20))
    d.polygon([T(0, -140), T(45, -140), T(60, 0), T(45, 140), T(0, 140), T(15, 0)], fill=pS)
    d.rectangle([T(880, -115), T(960, 115)], fill=pP)
    outline = [T(x, -w) for x, w in TOP_HALF] + [T(x, w) for x, w in reversed(TOP_HALF)]
    bx0, by0 = T(30, -105)
    bx1, by1 = T(905, 105)
    bw, bh = int(bx1 - bx0), int(by1 - by0)
    A = atlas_rgb.width
    # v = 0 é o lado esquerdo do carro; com o bico à esquerda e vista de cima, o lado esquerdo fica embaixo
    band = atlas_rgb.crop((0, A // 3, A, 2 * A // 3)).transpose(Image.FLIP_TOP_BOTTOM).resize((bw, bh), Image.LANCZOS)
    mask = Image.new("L", (W, H), 0)
    ImageDraw.Draw(mask).polygon(outline, fill=255)
    layer = Image.new("RGBA", (W, H), (0, 0, 0, 0))
    layer.paste(band, (int(bx0), int(by0)))
    img.paste(layer, (0, 0), mask)
    dec = Image.new("RGBA", (W, H), (0, 0, 0, 0))
    draw_decals_on(img, dec, REP["zones"]["top"], bx0, by0, bw, bh, number, flip=True)
    img.paste(dec, (0, 0), Image.fromarray(np.minimum(np.asarray(dec)[..., 3], np.asarray(mask))))
    d = ImageDraw.Draw(img)
    d.ellipse([T(400, -22), T(445, 22)], fill=(235, 235, 235))
    return img


# ------------------------------------------------------------------ 4. pranchas
def board_pattern(p):
    base, n = p["base"], p["n"]
    W, H = 1940, 1290
    im = Image.new("RGB", (W, H), BG)
    d = ImageDraw.Draw(im)
    d.text((24, 18), f"PROD-004 - padrão {n:02d} {p['namePtBr']} ({p['nameEn']})", font=font(28, True), fill=TXT)
    d.text((24, 56), "Atlas 2D preliminar. Silhuetas ilustrativas e originais; não são os modelos 3D (inexistentes) nem validação de UV.",
           font=font(15), fill=MUTED)
    atlas = recolor(base, PALETTES["A Rubro"], 512)
    z = Image.open(OUT / "livery_atlas_zones_4096.png").convert("RGBA").resize((512, 512), Image.BOX)
    za = np.asarray(z).copy()
    za[..., 3] = (za[..., 3] * 0.45).astype(np.uint8)
    at = atlas.convert("RGBA")
    at.alpha_composite(Image.fromarray(za, "RGBA"))
    im.paste(at.convert("RGB"), (24, 90))
    dd = ImageDraw.Draw(im)
    for i, lab in enumerate(["lateral esquerda", "vista superior", "lateral direita"]):
        dd.text((30, 94 + i * 171), lab, font=font(13, True), fill=(255, 255, 255))
    for i, k in enumerate(SLOTS):
        mk = Image.open(OUT / base / f"{base}_mask_{k}_1024.png").resize((180, 180), Image.BOX)
        im.paste(mk.convert("RGB"), (560 + i * 196, 90))
        dd.text((560 + i * 196, 276), f"máscara {k}", font=font(13), fill=TXT)
    mk = Image.open(OUT / base / f"{base}_mask_rgb_1024.png").resize((180, 180), Image.BOX)
    im.paste(mk, (560 + 3 * 196, 90))
    dd.text((560 + 3 * 196, 276), "compactada RGB", font=font(13), fill=TXT)
    cov = results[base]["coveragePct"]
    dd.text((560, 310), "cobertura no atlas: " + " | ".join(f"{k} {v}%" for k, v in cov.items()), font=font(14), fill=MUTED)
    dd.text((560, 334), "zonas (sobreposição translúcida): vermelho número, verde símbolo, azul patrocínio principal, amarelo patrocínio do bico",
            font=font(13), fill=MUTED)
    # grade: categorias x paletas
    x0, y0 = 24, 680
    cw, ch = 440, 148
    for j, pname in enumerate(PALETTES):
        dd.text((x0 + 140 + j * cw, y0 - 24), f"paleta {pname}", font=font(15, True), fill=TXT)
        pal = PALETTES[pname]
        for ci, slot in enumerate(SLOTS):
            dd.rectangle((x0 + 140 + j * cw + 220 + ci * 26, y0 - 22, x0 + 140 + j * cw + 240 + ci * 26, y0 - 4), fill=hx(pal[slot]), outline=(90, 90, 90))
    numbers = ["07", "22", "88", "41"]
    for j, pname in enumerate(PALETTES):
        atlas_p = recolor(base, PALETTES[pname], 2048)
        for i, cat in enumerate(CATS):
            v = side_view(atlas_p, cat, numbers[j], PALETTES[pname], W=cw - 10, H=ch - 10)
            im.paste(v, (x0 + 140 + j * cw, y0 + i * ch), v)
        tv = top_view(atlas_p, numbers[j], PALETTES[pname], W=cw - 10, H=ch)
        im.paste(tv, (x0 + 140 + j * cw, y0 + 3 * ch - 4), tv)
    for i, cat in enumerate(CATS):
        dd.text((x0, y0 + i * ch + 50), CATS[cat]["label"].replace(" (", "\n("), font=font(14, True), fill=TXT)
    dd.text((x0, y0 + 3 * ch + 50), "vista superior\n(Gold)", font=font(14, True), fill=TXT)
    im.save(BRD / f"PROD-004_prancha_{n:02d}_{p['key']}.png", optimize=True)


def board_overview():
    cw, ch = 680, 330
    im = Image.new("RGB", (2 * cw + 40, 90 + 5 * ch), BG)
    d = ImageDraw.Draw(im)
    d.text((24, 18), "PROD-004 - dez padrões de pintura (atlas 2D preliminar, silhuetas ilustrativas, cores próximas ao painel ART-004B)",
           font=font(22, True), fill=TXT)
    d.text((24, 52), "Três cores personalizáveis por padrão; número, símbolo e patrocínio nas zonas previstas.", font=font(15), fill=MUTED)
    for idx, p in enumerate(REP["patterns"]):
        x, y = 20 + (idx % 2) * cw, 90 + (idx // 2) * ch
        pr, se, te = PANEL[p["n"]]
        pal = {"primary": pr, "secondary": se, "tertiary": te}
        atlas_p = recolor(p["base"], pal, 2048)
        d.rounded_rectangle((x, y, x + cw - 20, y + ch - 14), 14, fill=(26, 32, 46))
        d.text((x + 16, y + 10), f"{p['n']:02d}  {p['namePtBr'].upper()}", font=font(22, True), fill=TXT)
        sv = side_view(atlas_p, "gold", f"{p['n']:02d}", pal, W=400, H=130)
        im.paste(sv, (x + 10, y + 46), sv)
        tv = top_view(atlas_p, f"{p['n']:02d}", pal, W=400, H=135)
        im.paste(tv, (x + 10, y + 182), tv)
        sm = atlas_p.resize((220, 220), Image.LANCZOS)
        im.paste(sm, (x + 430, y + 60))
        d.text((x + 430, y + 286), "atlas (esq., sup., dir.)", font=font(12), fill=MUTED)
    im.save(BRD / "PROD-004_prancha_resumo.png", optimize=True)


def board_zones():
    im = Image.new("RGB", (1400, 1000), BG)
    d = ImageDraw.Draw(im)
    d.text((24, 18), "PROD-004 - atlas conceitual de pintura e zonas de aplicação (preliminar)", font=font(24, True), fill=TXT)
    at = Image.new("RGB", (900, 900), (60, 66, 80))
    z = Image.open(OUT / "livery_atlas_zones_4096.png").convert("RGBA").resize((900, 900), Image.BOX)
    at.paste(z, (0, 0), z)
    dz = ImageDraw.Draw(at)
    for i, lab in enumerate(["FAIXA 0 - lateral esquerda (u: bico -> traseira; v: topo -> assoalho)",
                             "FAIXA 1 - vista superior (v: lado esquerdo -> lado direito)",
                             "FAIXA 2 - lateral direita (mesmo sentido da esquerda)"]):
        dz.line((0, i * 300, 900, i * 300), fill=(255, 255, 255), width=2)
        dz.text((8, i * 300 + 6), lab, font=font(14, True), fill=(255, 255, 255))
        for zn, (u0, v0, u1, v1) in REP["zones"][["left", "top", "right"][i]].items():
            dz.text((u0 * 900 + 3, i * 300 + v0 * 300 + 2), zn, font=font(11, True), fill=(0, 0, 0))
    im.paste(at, (24, 70))
    txt = ["Fora do atlas (dependem do 3D):", "asas dianteira e traseira, placas laterais,", "rodas, halo, capacete, espelhos.", "",
           "Zonas em coordenadas normalizadas", "por faixa (u0, v0, u1, v1) no manifesto.", "",
           "Cores das zonas nesta prancha:", "vermelho = número", "verde = símbolo da equipe", "azul = patrocínio principal",
           "amarelo = patrocínio do bico", "", "Quando houver UV aprovado, os padrões", "são reamostrados pelo mesmo código",
           "(p1_liveries.py), sem redesenho."]
    for i, t in enumerate(txt):
        d.text((950, 90 + i * 26), t, font=font(16, i in (0, 7)), fill=TXT)
    im.save(BRD / "PROD-004_prancha_atlas_zonas.png", optimize=True)


for p in REP["patterns"]:
    board_pattern(p)
board_overview()
board_zones()
print(json.dumps({b: {"part": (r["partitionMaxErr4096"], r["partitionMaxErr1024"]), "cov": r["coveragePct"]} for b, r in results.items()}, indent=0))
print("menor diferença entre pares:", min_pair)
