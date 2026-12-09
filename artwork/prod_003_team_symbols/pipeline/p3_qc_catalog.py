#!/usr/bin/env python3
"""PROD-003 etapa 3: testes de legibilidade, catálogo numerado e demonstração das máscaras.

Uso: p3_qc_catalog.py <out_dir> <work_dir>
Lê out/vectorize_report.json e os PNG gerados por p2_vectorize.py.
Gera work/legibility.json, work/legibility_sheet.png, out/_catalog/*.png.
"""
import json
import sys
from pathlib import Path

import numpy as np
from PIL import Image, ImageDraw, ImageFont
from scipy import ndimage

OUT = Path(sys.argv[1])
WORK = Path(sys.argv[2])
CAT = OUT / "_catalog"
CAT.mkdir(parents=True, exist_ok=True)
REPORT = json.loads((OUT / "vectorize_report.json").read_text())

FONT = "/usr/share/fonts/truetype/dejavu/DejaVuSans.ttf"
FONT_B = "/usr/share/fonts/truetype/dejavu/DejaVuSans-Bold.ttf"
SMALL_SIZES = [32, 48, 64]


def font(sz, bold=False):
    return ImageFont.truetype(FONT_B if bold else FONT, sz)


def load(base, suffix):
    return Image.open(OUT / base / f"{base}_{suffix}.png").convert("RGBA")


# ---------------------------------------------------------------- legibilidade
def legibility(rec):
    """Mede, na renderização 2048, quanto da área visível é traço fino para cada tamanho alvo.

    Um pixel opaco é 'fino' para o tamanho S se a espessura local (2 x distância à borda) for
    menor que 1 pixel no tamanho S, isto é, menor que 2048/S unidades da renderização 2048.
    Também mede quantos componentes desconectados aparecem ao reduzir para S (fragmentação)
    e a perda de área opaca na redução.
    """
    img = load(rec["base"], "2048")
    a = np.asarray(img)[:, :, 3] > 127
    dt = ndimage.distance_transform_edt(a)
    total = int(a.sum())
    n_comp_2048 = int(ndimage.label(a)[1])
    res = {"opaqueAreaPct2048": round(100 * total / a.size, 2), "components2048": n_comp_2048}
    for s in SMALL_SIZES:
        px = 2048 / s
        thin = a & (2 * dt < px)
        # medida de traço: só o 'esqueleto' conta, para não penalizar bordas normais de formas largas
        core = a & (dt >= px / 2)
        small = np.asarray(img.resize((s, s), Image.LANCZOS))[:, :, 3]
        small_bin = small > 127
        n_comp_small = int(ndimage.label(small_bin)[1])
        cover_small = small_bin.sum() / (s * s)
        res[str(s)] = {
            "thinPct": round(100 * thin.sum() / total, 1),
            "solidCorePct": round(100 * core.sum() / total, 1),
            "componentsAtSize": n_comp_small,
            "opaqueAreaPctAtSize": round(100 * cover_small, 1),
        }
    t32 = res["32"]["thinPct"]
    t48 = res["48"]["thinPct"]
    if t48 >= 45:
        verdict = "risco_alto"
    elif t32 >= 45 or t48 >= 30:
        verdict = "atencao"
    else:
        verdict = "ok"
    res["verdict"] = verdict
    return res


leg = {}
for rec in REPORT:
    leg[rec["base"]] = legibility(rec)
(WORK / "legibility.json").write_text(json.dumps(leg, indent=2, ensure_ascii=False))

# folha de legibilidade: cada símbolo em 64, 48, 32 sobre fundo escuro e claro, em tamanho real
# (sem ampliação), mais a ampliação 4x de 32 px com vizinho mais próximo para inspeção.
cell_w, cell_h = 340, 118
cols = 3
rows = (len(REPORT) + cols - 1) // cols
sheet = Image.new("RGB", (cols * cell_w, rows * cell_h + 40), (24, 26, 30))
d = ImageDraw.Draw(sheet)
d.text((10, 10), "PROD-003 - legibilidade: 64 / 48 / 32 px (tamanho real) e 32 px ampliado 3x", font=font(16, True), fill=(230, 230, 230))
for i, rec in enumerate(REPORT):
    cx, cy = (i % cols) * cell_w, (i // cols) * cell_h + 40
    img2048 = load(rec["base"], "2048")
    x = cx + 8
    d.text((x, cy + 4), f"{rec['n']:02d} {rec['key']}  [{leg[rec['base']]['verdict']}]", font=font(12), fill=(200, 200, 200))
    for bg in [(24, 26, 30), (236, 236, 236)]:
        xx = x
        y = cy + 22 + (0 if bg[0] < 100 else 0)
        for s in SMALL_SIZES[::-1]:
            pass
    # linha: fundo escuro 64 48 32 | fundo claro 32 | 32 ampliado
    xx = x
    y = cy + 24
    for s in [64, 48, 32]:
        sm = img2048.resize((s, s), Image.LANCZOS)
        sheet.paste(sm, (xx, y + (64 - s)), sm)
        xx += s + 8
    light = Image.new("RGB", (40, 40), (236, 236, 236))
    sm = img2048.resize((32, 32), Image.LANCZOS)
    light.paste(sm, (4, 4), sm)
    sheet.paste(light, (xx, y + 24))
    xx += 48
    zoom = Image.new("RGBA", (32, 32), (24, 26, 30, 255))
    zoom.alpha_composite(sm)
    zoom = zoom.resize((96, 96), Image.NEAREST)
    sheet.paste(zoom.convert("RGB"), (xx, y - 4))
sheet.save(CAT / "PROD-003_legibilidade.png", optimize=True)

# ---------------------------------------------------------------- catálogo
def catalog(bg, fg, path, title):
    tile = 300
    pad = 20
    head = 90
    w = 6 * tile + 2 * pad
    h = 5 * (tile + 70) + head + pad
    # painel original: 5 colunas x 6 linhas; o catálogo usa 6 x 5 para caber em paisagem
    W = 5 * tile + 2 * pad
    H = 6 * (tile + 86) + head + pad
    im = Image.new("RGB", (W, H), bg)
    dr = ImageDraw.Draw(im)
    dr.text((pad, 20), title, font=font(30, True), fill=fg)
    dr.text((pad, 58), "30 símbolos aprovados (ART-003) - vetorização PROD-003 - status: rascunho para auditoria", font=font(18), fill=fg)
    for i, rec in enumerate(REPORT):
        c, r = i % 5, i // 5
        x0, y0 = pad + c * tile, head + r * (tile + 86)
        box = (x0 + 10, y0 + 10, x0 + tile - 10, y0 + tile - 10)
        dr.rounded_rectangle(box, 16, outline=tuple(int(v * 0.6 + b * 0.4) for v, b in zip(fg, bg)), width=2)
        sym = load(rec["base"], "512").resize((tile - 60, tile - 60), Image.LANCZOS)
        im.paste(sym, (x0 + 30, y0 + 30), sym)
        dr.text((x0 + 16, y0 + 14), f"{rec['n']:02d}", font=font(26, True), fill=fg)
        dr.text((x0 + 12, y0 + tile - 6), rec['namePtBr'], font=font(17, True), fill=fg)
        dr.text((x0 + 12, y0 + tile + 15), rec['nameEn'], font=font(14), fill=fg)
        dr.text((x0 + 12, y0 + tile + 34), f"team_symbol:{rec['n']:02d}_{rec['key']}", font=font(13), fill=fg)
        dr.text((x0 + 12, y0 + tile + 52), f"família (painel): {rec['familyPanel']}", font=font(13), fill=fg)
    im.save(path, optimize=True)


catalog((22, 24, 28), (235, 235, 235), CAT / "PROD-003_catalogo_fundo_escuro.png", "Formula Empire Manager - Símbolos das equipes")
catalog((240, 240, 238), (30, 30, 34), CAT / "PROD-003_catalogo_fundo_claro.png", "Formula Empire Manager - Símbolos das equipes")

# ---------------------------------------------------------------- demonstração das máscaras
PALETTES = [
    ("original", None, None),
    ("A", (0, 166, 81), (255, 214, 0)),
    ("B", (233, 30, 99), (33, 150, 243)),
    ("C", (255, 255, 255), (20, 20, 20)),
]


def recolor(base, prim, sec):
    m = np.asarray(Image.open(OUT / base / f"{base}_mask_256.png").convert("RGBA")).astype(np.float32) / 255
    r, g, a = m[:, :, 0], m[:, :, 1], m[:, :, 3]
    out = np.zeros((256, 256, 4), np.float32)
    s = r + g
    s[s == 0] = 1
    for ch in range(3):
        out[:, :, ch] = (r * prim[ch] + g * sec[ch]) / s
    out[:, :, 3] = a * 255
    return Image.fromarray(out.clip(0, 255).astype(np.uint8), "RGBA")


ts = 128
W = 30 * 0 + 10 * (ts + 8) + 20
im = Image.new("RGB", (len(PALETTES) * 0 + 10 * (ts + 8) + 200, 3 * len(PALETTES) * (ts + 8) + 60), (40, 42, 48))
dr = ImageDraw.Draw(im)
dr.text((10, 10), "Máscaras R=primária, G=secundária, A=alfa - recoloração com 3 paletas de teste", font=font(18, True), fill=(235, 235, 235))
for pi, (pname, prim, sec) in enumerate(PALETTES):
    for i, rec in enumerate(REPORT):
        c = i % 10
        r = pi * 3 + i // 10
        x, y = 190 + c * (ts + 8), 50 + r * (ts + 8)
        if prim is None:
            sym = load(rec["base"], "256")
        else:
            sym = recolor(rec["base"], prim, sec)
        sym = sym.resize((ts, ts), Image.LANCZOS)
        im.paste(sym, (x, y), sym)
    dr.text((10, 50 + pi * 3 * (ts + 8) + 20), f"paleta {pname}", font=font(18, True), fill=(235, 235, 235))
    if prim is not None:
        dr.rectangle((10, 50 + pi * 3 * (ts + 8) + 50, 50, 50 + pi * 3 * (ts + 8) + 90), fill=prim)
        dr.rectangle((60, 50 + pi * 3 * (ts + 8) + 50, 100, 50 + pi * 3 * (ts + 8) + 90), fill=sec)
im.save(CAT / "PROD-003_demo_mascaras.png", optimize=True)

print(json.dumps({k: v["verdict"] for k, v in leg.items()}, indent=0))
for k, v in leg.items():
    print(k, v["opaqueAreaPct2048"], v["components2048"], {s: (v[s]["thinPct"], v[s]["componentsAtSize"]) for s in ["32", "48", "64"]})
