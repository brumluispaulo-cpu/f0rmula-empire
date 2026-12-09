#!/usr/bin/env python3
"""PROD-003 R1: legibilidade (24-64 px), contraste, revisão das máscaras e pranchas comparativas.

Uso: p6_r1_qc.py <out_oficial> <out_r1> <saida_pranchas>
Nada aqui altera os arquivos oficiais; só lê e gera relatórios e imagens de comparação.
"""
import json
import sys
from pathlib import Path

import numpy as np
from PIL import Image, ImageDraw, ImageFont
from scipy import ndimage

OFF, R1, BRD = (Path(a) for a in sys.argv[1:4])
BRD.mkdir(parents=True, exist_ok=True)
OFF_REPORT = json.loads((OFF / "vectorize_report.json").read_text())
R1_REPORT = json.loads((R1 / "r1_designs.json").read_text())
SIZES = [24, 32, 48, 64]
F = "/usr/share/fonts/truetype/dejavu/DejaVuSans.ttf"
FB = "/usr/share/fonts/truetype/dejavu/DejaVuSans-Bold.ttf"
DARK_BGS = {"BACKGROUND": "#111827", "SURFACE": "#1F2937", "SURFACE_ELEVATED": "#273449"}
LIGHT_BGS = {"BRANCO": "#FFFFFF", "CLARO_NEUTRO": "#F1F5F9"}
TXT = (226, 232, 240)
BG = (17, 24, 39)


def font(s, b=False):
    return ImageFont.truetype(FB if b else F, s)


def hex2rgb(h):
    h = h.lstrip("#")
    return tuple(int(h[i:i + 2], 16) for i in (0, 2, 4))


def lum(rgb):
    def ch(c):
        c = c / 255
        return c / 12.92 if c <= 0.03928 else ((c + 0.055) / 1.055) ** 2.4
    r, g, b = (ch(v) for v in rgb)
    return 0.2126 * r + 0.7152 * g + 0.0722 * b


def ratio(a, b):
    la, lb = lum(a), lum(b)
    return (max(la, lb) + 0.05) / (min(la, lb) + 0.05)


def path_of(base, suffix):
    d = OFF / base if (OFF / base).exists() else R1 / base
    return d / f"{base}_{suffix}.png"


def load(base, suffix):
    return Image.open(path_of(base, suffix)).convert("RGBA")


# ---------------------------------------------------------------- legibilidade
def _open(mask, r):
    """Abertura morfológica exata por disco euclidiano de raio r (via transformada de distância)."""
    er = ndimage.distance_transform_edt(mask) > r
    return ndimage.distance_transform_edt(~er) <= r


def legibility(base):
    """Fração da tinta (e dos vãos internos) em partes mais estreitas que 1 pixel no tamanho alvo.

    Medida por abertura morfológica (granulometria) na renderização 1024: uma parte com largura >= 1 px no
    tamanho S sobrevive à abertura por um disco de diâmetro 1024/S; o que some é traço (ou vão) fino.
    Corrige a medida da entrega original, que contava a faixa de borda de qualquer traço como fina.
    """
    img = load(base, "2048")
    a = np.asarray(img.resize((1024, 1024), Image.LANCZOS))[:, :, 3] > 127
    total = int(a.sum())
    lab, _ = ndimage.label(~a)
    border = np.unique(np.concatenate([lab[0], lab[-1], lab[:, 0], lab[:, -1]]))
    inner = ~a & ~np.isin(lab, border)
    res = {}
    for s in SIZES:
        r = 1024 / s / 2
        thin = a & ~_open(a, r)
        thin_gap = inner & ~_open(inner, r) if inner.any() else inner
        fill_in = ~_open(~a, r) & ~a  # vãos (abertos ou fechados) que se fecham no tamanho alvo
        small = np.asarray(img.resize((s, s), Image.LANCZOS))[:, :, 3] > 127
        res[str(s)] = {"thinPct": round(100 * thin.sum() / total, 1),
                       "thinGapPct": round(100 * thin_gap.sum() / max(int(inner.sum()), 1), 1),
                       "fillInPct": round(100 * fill_in.sum() / total, 1),
                       "components": int(ndimage.label(small)[1])}

    def v(x):
        return "ok" if x <= 15 else ("atencao" if x <= 30 else "risco_alto")
    res["verdictBySize"] = {s: v(max(res[s]["thinPct"], res[s]["fillInPct"])) for s in res}
    res["verdict"] = res["verdictBySize"]["32"]
    res["verdict24"] = res["verdictBySize"]["24"]
    return res


compare_bases = {}
for rec in OFF_REPORT:
    if rec["n"] in (3, 4, 20, 21, 16, 18):
        compare_bases[rec["n"]] = rec["base"]
leg = {}
for rec in OFF_REPORT:
    leg[rec["base"]] = legibility(rec["base"])
for rec in R1_REPORT:
    leg[rec["base"]] = legibility(rec["base"])
(BRD / "R1_legibilidade.json").write_text(json.dumps(leg, indent=2, ensure_ascii=False))


# ---------------------------------------------------------------- contraste
def slot_areas(base):
    m = np.asarray(load(base, "mask_256")).astype(np.float32) / 255
    r, g, a = m[..., 0], m[..., 1], m[..., 3]
    tot = (a > 0.5).sum()
    return {"primary": float(((r > g) & (a > 0.5)).sum() / tot), "secondary": float(((g >= r) & (g > 0.5) & (a > 0.5)).sum() / tot)}


contrast = {}
all_items = [(rec["base"], {s["slot"]: s["sourceColor"] for s in rec["slots"]}) for rec in OFF_REPORT]
all_items += [(rec["base"], rec["colors"]) for rec in R1_REPORT]
for base, colors in all_items:
    areas = slot_areas(base)
    entry = {"colors": colors, "areaShare": {k: round(areas[k], 3) for k in colors}, "bg": {}}
    for name, bgc in {**DARK_BGS, **LIGHT_BGS}.items():
        rs = {k: round(ratio(hex2rgb(c), hex2rgb(bgc)), 2) for k, c in colors.items()}
        main = max(colors, key=lambda k: areas[k])
        if all(v >= 3 for v in rs.values()):
            v = "ok"
        elif rs[main] >= 3:
            v = "parcial"
        else:
            v = "falha"
        entry["bg"][name] = {"ratios": rs, "verdict": v}
    if len(colors) == 2:
        entry["primaryVsSecondary"] = round(ratio(hex2rgb(colors["primary"]), hex2rgb(colors["secondary"])), 2)
    contrast[base] = entry
(BRD / "R1_contraste.json").write_text(json.dumps(contrast, indent=2, ensure_ascii=False))


# ---------------------------------------------------------------- máscaras
def recolor(base, prim, sec, size=256):
    m = np.asarray(load(base, f"mask_{size}")).astype(np.float32) / 255
    r, g, a = m[..., 0], m[..., 1], m[..., 3]
    s = r + g
    s[s == 0] = 1
    out = np.zeros(m.shape, np.float32)
    for c in range(3):
        out[..., c] = (r * prim[c] + g * sec[c]) / s
    out[..., 3] = a * 255
    return out


mask_review = {}
for base, colors in all_items:
    m = np.asarray(load(base, "mask_256")).astype(np.int32)
    col = np.asarray(load(base, "256")).astype(np.int32)
    A = m[..., 3]
    vis = A > 0
    solid = A >= 250
    prim = hex2rgb(colors["primary"])
    sec = hex2rgb(colors.get("secondary", colors["primary"]))
    rec = recolor(base, prim, sec)
    diff = np.abs(rec[..., :3] - col[..., :3])[solid]
    mask_review[base] = {
        "alphaMaxDiffVsColorPng": int(np.abs(A - col[..., 3]).max()),
        "blueChannelMax": int(m[..., 2][vis].max()) if vis.any() else 0,
        "greenUsed": bool((m[..., 1][vis] > 8).any()),
        "slotsDeclared": len(colors),
        "visiblePixelsWithoutSlot": int(((m[..., 0] + m[..., 1]) == 0)[vis].sum()),
        "reconstructMeanAbsErr": round(float(diff.mean()), 2) if diff.size else 0.0,
        "reconstructP99AbsErr": round(float(np.percentile(diff, 99)), 1) if diff.size else 0.0,
    }
    mr = mask_review[base]
    problems = []
    if mr["alphaMaxDiffVsColorPng"] > 2:
        problems.append("alfa da máscara difere do PNG colorido")
    if mr["blueChannelMax"] > 0:
        problems.append("canal B não vazio")
    if mr["greenUsed"] != (mr["slotsDeclared"] == 2):
        problems.append("uso do canal G não corresponde ao número de camadas")
    if mr["visiblePixelsWithoutSlot"] > 0:
        problems.append("pixels visíveis sem camada (R=G=0)")
    if mr["reconstructMeanAbsErr"] > 2.0:
        problems.append("recoloração com as cores de origem não reproduz o PNG")
    mr["problems"] = problems
(BRD / "R1_mascaras.json").write_text(json.dumps(mask_review, indent=2, ensure_ascii=False))


# ---------------------------------------------------------------- pranchas
def tile(base, size, bg, frame=None):
    t = Image.new("RGB", (size, size), bg)
    s = load(base, "2048" if size > 256 else ("256" if size > 64 else "2048")).resize((size, size), Image.LANCZOS)
    t.paste(s, (0, 0), s)
    return t


def strip(base, bg):
    """Faixa em tamanho real: 64, 48, 32, 24 lado a lado."""
    w = sum(SIZES) + 10 * len(SIZES)
    im = Image.new("RGB", (w, 64), bg)
    x = 0
    img = load(base, "2048")
    for s in sorted(SIZES, reverse=True):
        sm = img.resize((s, s), Image.LANCZOS)
        im.paste(sm, (x, 64 - s), sm)
        x += s + 10
    return im


def zoom24(base, bg):
    t = Image.new("RGBA", (24, 24), bg + (255,))
    t.alpha_composite(load(base, "2048").resize((24, 24), Image.LANCZOS))
    return t.convert("RGB").resize((96, 96), Image.NEAREST)


def name_of(base):
    for r in OFF_REPORT:
        if r["base"] == base:
            return f"{r['n']:02d} {r['namePtBr']} (oficial)"
    for r in R1_REPORT:
        if r["base"] == base:
            tag = base.rsplit("_", 1)[1].upper()
            return f"{r['of']:02d}-{tag} {r['namePtBr']} (proposta)"
    return base


ABBR = {"ok": "ok", "atencao": "atenção", "risco_alto": "risco"}


def row(d, im, y, base, light=(241, 245, 249)):
    d.text((20, y + 4), name_of(base), font=font(18, True), fill=TXT)
    lg = leg.get(base)
    if lg:
        d.text((20, y + 28), "fino/vão: " + " | ".join(f"{s}px {lg[str(s)]['thinPct']:.0f}/{lg[str(s)]['fillInPct']:.0f}% {ABBR[lg['verdictBySize'][str(s)]]}" for s in SIZES),
               font=font(13), fill=(148, 163, 184))
    big = tile(base, 220, BG)
    im.paste(big, (20, y + 56))
    im.paste(strip(base, BG), (260, y + 56))
    im.paste(strip(base, light), (260, y + 136))
    im.paste(zoom24(base, BG), (500, y + 56))
    im.paste(zoom24(base, light), (610, y + 56))
    d.text((260, y + 210), "64 / 48 / 32 / 24 px em tamanho real (escuro e claro); 24 px ampliado 4x", font=font(12), fill=(148, 163, 184))


def board_simplified():
    pairs = [(compare_bases[n], f"team_symbol_{compare_bases[n][12:]}_r1s") for n in (3, 4, 20, 21)]
    H = 80 + len(pairs) * 290
    im = Image.new("RGB", (1460, H), BG)
    d = ImageDraw.Draw(im)
    d.text((20, 20), "PROD-003 R1 - versões simplificadas propostas (não oficiais)", font=font(26, True), fill=TXT)
    for i, (a, b) in enumerate(pairs):
        y = 70 + i * 290
        d.line([(10, y - 6), (1450, y - 6)], fill=(51, 65, 85), width=2)
        sub = Image.new("RGB", (720, 280), BG)
        row(ImageDraw.Draw(sub), sub, 0, a)
        im.paste(sub, (0, y))
        sub = Image.new("RGB", (720, 280), BG)
        row(ImageDraw.Draw(sub), sub, 0, b)
        im.paste(sub, (730, y))
    im.save(BRD / "PROD-003-R1_prancha_simplificados.png", optimize=True)


def board_alts(n):
    bases = [compare_bases[n]] + [r["base"] for r in R1_REPORT if r["of"] == n]
    im = Image.new("RGB", (1460, 70 + 2 * 290), BG)
    d = ImageDraw.Draw(im)
    d.text((20, 20), f"PROD-003 R1 - símbolo {n:02d}: atual e três alternativas originais (não oficiais)", font=font(26, True), fill=TXT)
    for i, b in enumerate(bases):
        x, y = (i % 2) * 730, 70 + (i // 2) * 290
        sub = Image.new("RGB", (720, 280), BG)
        row(ImageDraw.Draw(sub), sub, 0, b)
        im.paste(sub, (x, y))
    im.save(BRD / f"PROD-003-R1_prancha_{n:02d}_alternativas.png", optimize=True)


FAMILIES = [
    ("Animais", [1, 2, 3, 4, 5, 6, 24]),
    ("Velocidade", [7, 8, 9, 10, 11, 12, 16]),
    ("Heráldicos", [19, 20, 21, 22, 23, 30]),
    ("Geométricos", [13, 14, 15, 17, 18, 28]),
    ("Tecnológicos", [25, 26, 27, 29]),
]
FAMILY_KEYS = {"Animais": "animals", "Velocidade": "speed", "Heráldicos": "heraldic",
               "Geométricos": "geometric", "Tecnológicos": "technological"}


def board_families():
    by_n = {r["n"]: r for r in OFF_REPORT}
    ts = 150
    im = Image.new("RGB", (40 + 7 * (ts + 16) + 200, 80 + len(FAMILIES) * (ts + 70)), BG)
    d = ImageDraw.Draw(im)
    d.text((20, 20), "PROD-003 R1 - proposta de famílias (IDs internos inalterados; * = muda de família)", font=font(26, True), fill=TXT)
    for i, (fam, ns) in enumerate(FAMILIES):
        y = 80 + i * (ts + 70)
        d.text((20, y + ts // 2 - 20), fam, font=font(22, True), fill=TXT)
        d.text((20, y + ts // 2 + 10), f"{FAMILY_KEYS[fam]} ({len(ns)})", font=font(14), fill=(148, 163, 184))
        for j, n in enumerate(ns):
            r = by_n[n]
            x = 220 + j * (ts + 16)
            t = tile(r["base"], ts, (31, 41, 55))
            im.paste(t, (x, y))
            changed = r["familyPanel"] != FAMILY_KEYS[fam]
            d.text((x + 4, y + ts + 4), f"{n:02d} {r['key']}", font=font(12), fill=TXT)
            d.text((x + 4, y + ts + 22), f"painel: {r['familyPanel']}" + (" *" if changed else ""), font=font(11),
                   fill=(251, 191, 36) if changed else (148, 163, 184))
    im.save(BRD / "PROD-003-R1_prancha_familias.png", optimize=True)


def outline(base, color, width_px, size):
    """Proposta de tratamento: contorno de contraste gerado no jogo a partir do alfa (não aplicado aos oficiais)."""
    img = load(base, "2048").resize((size, size), Image.LANCZOS)
    a = np.asarray(img)[..., 3] > 40
    yy, xx = np.ogrid[-width_px:width_px + 1, -width_px:width_px + 1]
    ring = ndimage.binary_dilation(a, structure=(xx * xx + yy * yy) <= width_px * width_px)
    o = np.zeros((size, size, 4), np.uint8)
    o[ring] = list(hex2rgb(color)) + [255]
    base_im = Image.fromarray(o, "RGBA").filter(__import__("PIL.ImageFilter").ImageFilter.GaussianBlur(0.6))
    base_im.alpha_composite(img)
    return base_im


def board_contrast():
    ts = 128
    bases = [r["base"] for r in OFF_REPORT]
    cols = 10
    rows_n = 3
    W = 40 + cols * (ts + 10)
    H = 90 + 3 * (rows_n * (ts + 34) + 50)
    im = Image.new("RGB", (W, H), BG)
    d = ImageDraw.Draw(im)
    d.text((20, 20), "PROD-003 R1 - contraste sobre fundo escuro (#111827), branco (#FFFFFF) e branco com contorno proposto",
           font=font(20, True), fill=TXT)
    d.text((20, 50), "Moldura vermelha: camada principal abaixo de 3:1 sobre o fundo. Amarela: só a camada secundária abaixo de 3:1.",
           font=font(14), fill=(148, 163, 184))
    sections = [("Fundo escuro BACKGROUND #111827", (17, 24, 39), "BACKGROUND", False),
                ("Fundo branco #FFFFFF", (255, 255, 255), "BRANCO", False),
                ("Fundo branco com contorno de contraste proposto (BACKGROUND, 2 px em 128)", (255, 255, 255), "BRANCO", True)]
    y0 = 90
    for title, bgc, key, use_outline in sections:
        d.text((20, y0), title, font=font(18, True), fill=TXT)
        y0 += 30
        for i, b in enumerate(bases):
            x = 20 + (i % cols) * (ts + 10)
            y = y0 + (i // cols) * (ts + 34)
            t = Image.new("RGB", (ts, ts), bgc)
            if use_outline and contrast[b]["bg"][key]["verdict"] != "ok":
                s = outline(b, "#111827", 2, ts)
            else:
                s = load(b, "256").resize((ts, ts), Image.LANCZOS)
            t.paste(s, (0, 0), s)
            im.paste(t, (x, y))
            v = contrast[b]["bg"][key]["verdict"]
            if v != "ok" and not use_outline:
                d.rectangle((x - 3, y - 3, x + ts + 2, y + ts + 2), outline=(220, 38, 38) if v == "falha" else (251, 191, 36), width=3)
            rs = contrast[b]["bg"][key]["ratios"]
            d.text((x, y + ts + 4), f"{b[12:14]} " + " / ".join(f"{v:.1f}" for v in rs.values()), font=font(12), fill=TXT)
        y0 += rows_n * (ts + 34) + 20
    im.save(BRD / "PROD-003-R1_prancha_contraste.png", optimize=True)


def board_masks():
    palettes = [
        ("cores de origem", None, None),
        ("verde/amarelo", (0, 166, 81), (255, 214, 0)),
        ("primária = secundária (vermelho)", (220, 38, 38), (220, 38, 38)),
        ("primária #111827 (some no fundo)", (17, 24, 39), (37, 99, 235)),
        ("mesma + contorno proposto", (17, 24, 39), (37, 99, 235)),
    ]
    bases = [r["base"] for r in OFF_REPORT if len({s["slot"] for s in r["slots"]}) == 2]
    ts = 96
    W = 330 + len(bases) * (ts + 6)
    im = Image.new("RGB", (W, 90 + len(palettes) * (ts + 20)), BG)
    d = ImageDraw.Draw(im)
    d.text((20, 20), "PROD-003 R1 - máscaras: 18 símbolos de duas camadas com paletas de teste e casos-limite", font=font(20, True), fill=TXT)
    for pi, (pname, p, s) in enumerate(palettes):
        y = 70 + pi * (ts + 20)
        d.text((20, y + ts // 2 - 8), pname, font=font(14, True), fill=TXT)
        for i, b in enumerate(bases):
            x = 330 + i * (ts + 6)
            if p is None:
                sym = load(b, "256")
            else:
                rgba = recolor(b, p, s).clip(0, 255).astype(np.uint8)
                sym = Image.fromarray(rgba, "RGBA")
                if "contorno" in pname:
                    a = np.asarray(sym)[..., 3] > 40
                    yy, xx = np.ogrid[-6:7, -6:7]
                    ring = ndimage.binary_dilation(a, structure=(xx * xx + yy * yy) <= 36)
                    o = np.zeros((256, 256, 4), np.uint8)
                    o[ring] = [226, 232, 240, 255]
                    oi = Image.fromarray(o, "RGBA")
                    oi.alpha_composite(sym)
                    sym = oi
            sym = sym.resize((ts, ts), Image.LANCZOS)
            t = Image.new("RGB", (ts, ts), BG)
            t.paste(sym, (0, 0), sym)
            im.paste(t, (x, y))
    im.save(BRD / "PROD-003-R1_prancha_mascaras.png", optimize=True)


board_simplified()
board_alts(16)
board_alts(18)
board_families()
board_contrast()
board_masks()

# resumo na saída padrão
print("LEGIBILIDADE")
for b, v in leg.items():
    print(f"  {b[12:]:36s} 24:{v['24']['thinPct']:5.1f} 32:{v['32']['thinPct']:5.1f} 48:{v['48']['thinPct']:5.1f} 64:{v['64']['thinPct']:5.1f}"
          f" fill24:{v['24']['fillInPct']:5.1f} fill32:{v['32']['fillInPct']:5.1f} comp24:{v['24']['components']:2d} -> " + " ".join(v['verdictBySize'].values()))
print("CONTRASTE (veredito por fundo)")
summ = {}
for b, e in contrast.items():
    for k, v in e["bg"].items():
        summ.setdefault(k, {}).setdefault(v["verdict"], []).append(b[12:14] + ("" if "_r1" not in b else b[-3:]))
for k, v in summ.items():
    print(" ", k, {kk: len(vv) for kk, vv in v.items()}, {kk: vv for kk, vv in v.items() if kk != "ok"})
print("PRIMARIA x SECUNDARIA < 3:1:", {b[12:]: e["primaryVsSecondary"] for b, e in contrast.items() if e.get("primaryVsSecondary", 99) < 3})
print("MASCARAS com problema:", {b: m["problems"] for b, m in mask_review.items() if m["problems"]})
print("MASCARAS erro médio máx:", max(m["reconstructMeanAbsErr"] for m in mask_review.values()))
