#!/usr/bin/env python3
"""PROD-005: pranchas demonstrativas e verificações automáticas.

Uso: p2_boards.py <out_dir> <ref_dir> <pranchas_dir>

As silhuetas de capacete e o desenho plano dos uniformes são ilustrações originais, só para demonstrar
os padrões. Não são malhas, não validam UV e não representam dimensões físicas.
"""
import json
import sys
from pathlib import Path

import numpy as np
from PIL import Image, ImageDraw, ImageFilter, ImageFont

sys.path.insert(0, str(Path(__file__).parent))
from common import SLOTS, bez, hexrgb, recolor  # noqa: E402

OUT, REF, BRD = (Path(a) for a in sys.argv[1:4])
BRD.mkdir(parents=True, exist_ok=True)
HR = json.loads((OUT / "helmets" / "p1_helmets_report.json").read_text())
UR = json.loads((OUT / "uniforms" / "p1_uniforms_report.json").read_text())
FONT = "/usr/share/fonts/truetype/dejavu/DejaVuSans.ttf"
FONTB = "/usr/share/fonts/truetype/dejavu/DejaVuSans-Bold.ttf"
BG, FG, MUTED, GOLD = "#101317", "#ECEFF3", "#8B93A1", "#D4A93A"
UBG = "#2A2F37"  # fundo das pranchas de uniforme (peças escuras precisam de contraste)
PALETTES = {  # paletas de teste (não são cores de equipes do jogo)
    "Rubro": {"primary": "#B3121F", "secondary": "#F2F2F2", "tertiary": "#14171B"},
    "Real": {"primary": "#123C8C", "secondary": "#F2C230", "tertiary": "#F2F2F2"},
    "Lima": {"primary": "#2E3338", "secondary": "#9BE000", "tertiary": "#F2F2F2"},
    "Laranja": {"primary": "#F2F2F2", "secondary": "#FF6A00", "tertiary": "#1C2A44"},
}
SYMBOL = Image.open(REF / "team_symbol_13_hex_c_256.png").convert("RGBA")


def font(sz, bold=False):
    return ImageFont.truetype(FONTB if bold else FONT, sz)


def load_m(d, base, size):
    return np.dstack([np.asarray(Image.open(d / f"{base}_mask_{k}_{size}.png")) for k in SLOTS])


def lum(rgb):
    c = np.asarray(rgb, np.float64) / 255
    c = np.where(c <= 0.04045, c / 12.92, ((c + 0.055) / 1.055) ** 2.4)
    return 0.2126 * c[0] + 0.7152 * c[1] + 0.0722 * c[2]


def contrast(a, b):
    la, lb = sorted((lum(a), lum(b)), reverse=True)
    return (la + 0.05) / (lb + 0.05)


def plate(img, box, label="PATROCÍNIO"):
    """Placa genérica de patrocinador; texto branco ou preto, o de maior contraste com o fundo médio."""
    x0, y0, x1, y1 = [int(round(v)) for v in box]
    if x1 - x0 < 6 or y1 - y0 < 4:
        return
    avg = np.asarray(img.convert("RGB").crop((x0, y0, x1, y1))).reshape(-1, 3).mean(0)
    col = "#FFFFFF" if contrast(avg, (255, 255, 255)) >= contrast(avg, (0, 0, 0)) else "#000000"
    d = ImageDraw.Draw(img)
    d.rectangle((x0, y0, x1, y1), outline=col, width=max(1, (y1 - y0) // 12))
    sz = max(6, int((y1 - y0) * 0.45))
    f = font(sz, True)
    while f.getlength(label) > (x1 - x0) * 0.9 and sz > 5:
        sz -= 1
        f = font(sz, True)
    d.text(((x0 + x1) / 2, (y0 + y1) / 2), label, fill=col, font=f, anchor="mm")


def put_symbol(img, box):
    x0, y0, x1, y1 = box
    s = int(min(x1 - x0, y1 - y0))
    if s < 4:
        return
    sym = SYMBOL.resize((s, s), Image.LANCZOS)
    img.alpha_composite(sym, (int((x0 + x1 - s) / 2), int((y0 + y1 - s) / 2))) if img.mode == "RGBA" else img.paste(
        sym, (int((x0 + x1 - s) / 2), int((y0 + y1 - s) / 2)), sym)


# ------------------------------------------------------------------ capacete ilustrativo
HELMET_OUTLINE = (bez((0.12, 0.97), (0.04, 0.96), (0.01, 0.86), (0.02, 0.70), 20)
                  + bez((0.02, 0.70), (0.03, 0.30), (0.22, 0.03), (0.52, 0.03), 24)
                  + bez((0.52, 0.03), (0.84, 0.03), (1.0, 0.28), (0.99, 0.55), 24)
                  + bez((0.99, 0.55), (0.98, 0.74), (0.93, 0.86), (0.85, 0.93), 16)
                  + bez((0.85, 0.93), (0.60, 0.90), (0.36, 0.97), (0.12, 0.97), 16))
TOP_OUTLINE = (bez((0.0, 0.5), (0.0, 0.12), (0.20, 0.0), (0.50, 0.0), 24) + bez((0.50, 0.0), (0.85, 0.0), (1.0, 0.18), (1.0, 0.5), 24)
               + bez((1.0, 0.5), (1.0, 0.82), (0.85, 1.0), (0.50, 1.0), 24) + bez((0.50, 1.0), (0.20, 1.0), (0.0, 0.88), (0.0, 0.5), 24))


def poly_mask(w, h, pts, ss=4):
    m = Image.new("L", (w * ss, h * ss), 0)
    ImageDraw.Draw(m).polygon([(u * w * ss, v * h * ss) for u, v in pts], fill=255)
    return m.resize((w, h), Image.LANCZOS)


def shade(img, w, h, light=(0.30, 0.25)):
    yy, xx = np.mgrid[0:h, 0:w]
    dx, dy = xx / w - light[0], yy / h - light[1]
    g = np.clip(1.15 - 0.55 * np.sqrt(dx * dx + dy * dy), 0.62, 1.12)
    a = np.asarray(img.convert("RGB"), np.float32) * g[..., None]
    return Image.fromarray(np.clip(a, 0, 255).astype(np.uint8))


def helmet_view(atlas_rgb, band, w, h, zones=None, decals=True, mirror=False):
    """Mapeia a faixa do atlas numa silhueta ilustrativa (frente à esquerda; com mirror, frente à direita)."""
    S = atlas_rgb.width
    bi = ["left", "top", "right"].index(band)
    crop = atlas_rgb.crop((0, int(bi * S / 3), S, int((bi + 1) * S / 3))).resize((w, h), Image.LANCZOS).convert("RGBA")
    out = Image.new("RGBA", (w, h), (0, 0, 0, 0))
    body = shade(crop, w, h)
    if band == "top":
        msk = poly_mask(w, h, TOP_OUTLINE)
        out.paste(body, (0, 0), msk)
        ImageDraw.Draw(out).line([(u * w, v * h) for u, v in TOP_OUTLINE], fill=(70, 78, 90, 255), width=max(1, w // 200))
    else:
        msk = poly_mask(w, h, HELMET_OUTLINE)
        out.paste(body, (0, 0), msk)
        vis = Image.fromarray(np.minimum(np.asarray(poly_mask(w, h, HR["visorOpening"])), np.asarray(msk)))
        glass = Image.new("RGBA", (w, h), (12, 14, 18, 255))
        gd = ImageDraw.Draw(glass)
        gd.polygon([(0.06 * w, 0.42 * h), (0.42 * w, 0.375 * h), (0.40 * w, 0.405 * h), (0.07 * w, 0.455 * h)], fill=(58, 64, 76, 255))
        out.paste(glass, (0, 0), vis)
        d = ImageDraw.Draw(out)
        d.ellipse((0.555 * w, 0.475 * h, 0.595 * w, 0.525 * h), fill=(60, 64, 72, 255))  # pivô da viseira (ilustrativo)
        rub = poly_mask(w, h, bez((0.12, 0.955), (0.40, 0.945), (0.65, 0.91), (0.86, 0.915), 24)
                        + bez((0.86, 0.915), (0.84, 0.94), (0.60, 0.92), (0.36, 0.985), 24) + [(0.12, 0.985)])
        out.paste(Image.new("RGBA", (w, h), (8, 9, 11, 255)), (0, 0), rub)
        ImageDraw.Draw(out).line([(u * w, v * h) for u, v in HELMET_OUTLINE], fill=(70, 78, 90, 255), width=max(1, w // 200))
    if mirror:
        out = out.transpose(Image.FLIP_LEFT_RIGHT)
    if decals and zones:
        for z, (u0, v0, u1, v1) in zones.items():
            if mirror:
                u0, u1 = 1 - u1, 1 - u0
            bx = (u0 * w, v0 * h, u1 * w, v1 * h)
            if z == "symbol":
                put_symbol(out, bx)
            else:
                plate(out, bx)
    return out


def ground(w, h):
    g = Image.new("RGBA", (w, h), (0, 0, 0, 0))
    ImageDraw.Draw(g).ellipse((w * 0.1, h * 0.86, w * 0.9, h * 1.0), fill=(0, 0, 0, 110))
    return g.filter(ImageFilter.GaussianBlur(h / 30))


def header(img, title, sub):
    d = ImageDraw.Draw(img)
    d.rectangle((0, 0, img.width, 92), fill="#0A0C0F")
    d.line((0, 92, img.width, 92), fill=GOLD, width=3)
    d.text((32, 16), title, fill=FG, font=font(36, True))
    d.text((32, 60), sub, fill=MUTED, font=font(18))


def footer(img, txt):
    d = ImageDraw.Draw(img)
    d.text((32, img.height - 34), txt, fill=MUTED, font=font(16))


def label(img, xy, txt, sz=18, col=FG, bold=False, anchor="la"):
    ImageDraw.Draw(img).text(xy, txt, fill=col, font=font(sz, bold), anchor=anchor)


def tile(img, im, x, y, w, h, cap=None, border=True):
    t = im.convert("RGB").resize((w, h), Image.LANCZOS)
    img.paste(t, (x, y))
    if border:
        ImageDraw.Draw(img).rectangle((x - 1, y - 1, x + w, y + h), outline="#2A3038")
    if cap:
        label(img, (x, y + h + 6), cap, 15, MUTED)


def zone_overlay(img_rgb, zones_by_band, S, visor=None, w=None):
    """Desenha zonas (contorno) sobre o atlas do capacete."""
    im = img_rgb.convert("RGB").copy()
    d = ImageDraw.Draw(im)
    cols = {"symbol": "#00FF66", "sponsor_side": "#33A0FF", "sponsor_chin": "#FFE000", "sponsor_top": "#00E5FF"}
    for bi, b in enumerate(["left", "top", "right"]):
        y0 = bi * S / 3
        for z, (u0, v0, u1, v1) in zones_by_band[b].items():
            d.rectangle((u0 * S, y0 + v0 * S / 3, u1 * S, y0 + v1 * S / 3), outline=cols[z], width=max(2, S // 200))
        if visor and b != "top":
            d.polygon([(u * S, y0 + v * S / 3) for u, v in visor], outline="#FF3030", width=max(2, S // 200))
        d.line((0, y0, S, y0), fill="#FFFFFF", width=max(1, S // 400))
    return im


NOTE_H = "Atlas 2D preliminar: não há malha nem UV aprovados. Silhuetas ilustrativas e originais; compatibilidade 3D NÃO validada."
NOTE_U = "Desenho técnico plano preliminar: não há malha nem UV aprovados. Ilustração original; compatibilidade 3D NÃO validada."

# ------------------------------------------------------------------ verificações
ver = {"helmets": {}, "uniforms": {}}


def check(base, d, S, R, alpha=False):
    M = load_m(d, base, S)
    r = load_m(d, base, R)
    sumM = M.astype(np.int32).sum(-1)
    sumR = r.astype(np.int32).sum(-1)
    f = M.astype(np.float64).reshape(R, S // R, R, S // R, 3).mean(axis=(1, 3))
    rgbM = np.asarray(Image.open(d / f"{base}_mask_rgb_{S}.png"))
    rgbR = np.asarray(Image.open(d / f"{base}_mask_rgb_{R}.png"))
    res = {"sumMasterMaxErr": int(np.abs(sumM - 255).max()), "sumRuntimeMaxErr": int(np.abs(sumR - 255).max()),
           "derivationMaxErr": float(round(np.abs(r - f).max(), 3)),
           "packedEqualsIndependent": bool((rgbM[..., :3] == M).all() and (rgbR[..., :3] == r).all()),
           "masterSize": list(M.shape[:2]), "runtimeSize": list(r.shape[:2])}
    if alpha:
        sh = np.asarray(Image.open(d / f"{base}_mask_shape_{S}.png"))
        res["shapeEqualsPackedAlpha"] = bool((rgbM[..., 3] == sh).all())
    return res, M


small = {}
for p in HR["patterns"]:
    res, M = check(p["base"], OUT / "helmets" / p["base"], HR["masterSize"], HR["runtimeSize"])
    ver["helmets"][p["base"]] = res
    small[p["base"]] = M.astype(np.float64).reshape(256, 8, 256, 8, 3).mean(axis=(1, 3))
usmall = {}
for u in UR["uniforms"]:
    res, M = check(u["base"], OUT / "uniforms" / u["base"], UR["masterSize"], UR["runtimeSize"], alpha=True)
    ver["uniforms"][u["base"]] = res
    usmall[u["base"]] = M.astype(np.float64).reshape(256, 16, 256, 16, 3).mean(axis=(1, 3))


def pairwise(sm):
    keys = sorted(sm)
    best = None
    for i in range(len(keys)):
        for j in range(i + 1, len(keys)):
            dd = float(np.abs(sm[keys[i]] - sm[keys[j]]).sum(-1).mean() / 2 / 255 * 100)
            if best is None or dd < best[2]:
                best = (keys[i], keys[j], round(dd, 2))
    return {"pair": best[:2], "meanDiffPct": best[2]}


ver["helmetsMinPairwise"] = pairwise(small)
ver["uniformsMinPairwise"] = pairwise(usmall)

# contraste dos decalques nas prévias de referência (zona cai sobre cores mistas?)
for p in HR["patterns"]:
    M = load_m(OUT / "helmets" / p["base"], p["base"], 512)
    zr = {}
    for bi, b in enumerate(["left", "top", "right"]):
        for z, (u0, v0, u1, v1) in HR["zones"][b].items():
            sub = M[int(bi * 512 / 3 + v0 * 512 / 3):int(bi * 512 / 3 + v1 * 512 / 3), int(u0 * 512):int(u1 * 512)]
            cov = sub.reshape(-1, 3).astype(np.float64).mean(0) / 255 * 100
            zr[f"{b}.{z}"] = {k: round(float(c), 1) for k, c in zip(SLOTS, cov)}
    ver["helmets"][p["base"]]["zoneSlotCoveragePct"] = zr
for u in UR["uniforms"]:
    M = load_m(OUT / "uniforms" / u["base"], u["base"], 1024)
    zr = {}
    for vi, v in enumerate(["front", "back"]):
        for z, (u0, v0, u1, v1) in u["zones"][v].items():
            sub = M[int(v0 * 1024):int(v1 * 1024), int(vi * 512 + u0 * 512):int(vi * 512 + u1 * 512)]
            cov = sub.reshape(-1, 3).astype(np.float64).mean(0) / 255 * 100
            zr[f"{v}.{z}"] = {k: round(float(c), 1) for k, c in zip(SLOTS, cov)}
    ver["uniforms"][u["base"]]["zoneSlotCoveragePct"] = zr
(BRD / "PROD-005_verificacoes.json").write_text(json.dumps(ver, indent=2, ensure_ascii=False) + "\n")

# ------------------------------------------------------------------ pranchas dos capacetes
HS = HR["masterSize"]
summary_views = []
for p in HR["patterns"]:
    base, d = p["base"], OUT / "helmets" / p["base"]
    M = load_m(d, base, HS)
    prev = p["previewColors"]
    atlas = recolor(M, prev)
    zones = HR["zones"]
    img = Image.new("RGB", (2400, 1500), BG)
    header(img, f"PROD-005 · Capacete {p['n']:02d} — {p['namePtBr']}  (helmet:{p['n']:02d}_{p['key']})",
           "Três cores personalizáveis (primária, secundária, terciária) · independente da equipe · Bronze, Silver e Gold")
    # vistas ilustrativas com decalques
    lv = helmet_view(atlas, "left", 520, 446, zones["left"])
    tv = helmet_view(atlas, "top", 470, 300, zones["top"])
    rv = helmet_view(atlas, "right", 520, 446, zones["right"], mirror=True)
    for im, (x, y) in ((lv, (40, 130)), (tv, (600, 210)), (rv, (1100, 130))):
        img.paste(ground(im.width, im.height + 40), (x, y + 20), ground(im.width, im.height + 40))
        img.paste(im, (x, y), im)
    label(img, (40, 590), "Lateral esquerda", 16, MUTED)
    label(img, (600, 590), "Vista superior", 16, MUTED)
    label(img, (1100, 590), "Lateral direita", 16, MUTED)
    label(img, (40, 615), "Prévia com cores próximas às do painel ART-005A; símbolo 13 (PROD-003) e placas genéricas de patrocínio.", 16, MUTED)
    # atlas com zonas
    zo = zone_overlay(atlas, zones, HS, HR["visorOpening"])
    tile(img, zo, 1700, 130, 640, 640, "Atlas 2048: faixas lateral E / topo / lateral D; zonas e abertura da viseira (vermelho)")
    # máscaras
    x = 40
    for i, k in enumerate(SLOTS):
        tile(img, Image.fromarray(M[..., i], "L"), x, 680, 300, 300, f"mask_{k}")
        x += 330
    tile(img, Image.fromarray(M, "RGB"), x, 680, 300, 300, "mask_rgb (R=P, G=S, B=T)")
    # paletas
    label(img, (40, 1030), "Recoloração com quatro paletas de teste (mesmas máscaras):", 18, FG, True)
    x = 40
    for name, pal in PALETTES.items():
        a = recolor(M, pal)
        v = helmet_view(a, "left", 300, 257, zones["left"])
        img.paste(ground(300, 300), (x, 1070), ground(300, 300))
        img.paste(v, (x, 1070), v)
        sw = ImageDraw.Draw(img)
        for j, k in enumerate(SLOTS):
            sw.rectangle((x + j * 34, 1345, x + j * 34 + 28, 1373), fill=pal[k], outline="#555")
        label(img, (x + 110, 1348), name, 18)
        x += 340
    # legenda das zonas e cobertura
    zx = 1700
    label(img, (zx, 820), "Zonas preliminares", 20, FG, True)
    rows = [("#00FF66", "symbol — símbolo (equipe ou pessoal, P05)"), ("#33A0FF", "sponsor_side — patrocinador lateral"),
            ("#FFE000", "sponsor_chin — queixeira"), ("#00E5FF", "sponsor_top — topo traseiro"),
            ("#FF3030", "visor_opening — não pintada")]
    for j, (c, t) in enumerate(rows):
        ImageDraw.Draw(img).rectangle((zx, 860 + j * 34, zx + 22, 882 + j * 34), outline=c, width=3)
        label(img, (zx + 34, 860 + j * 34), t, 16)
    cv = p["coveragePct"]
    label(img, (zx, 1050), "Cobertura no atlas (%)", 20, FG, True)
    label(img, (zx, 1085), f"P {cv['primary']:.1f}   S {cv['secondary']:.1f}   T {cv['tertiary']:.1f}", 18)
    vr = ver["helmets"][base]
    label(img, (zx, 1130), "Verificações", 20, FG, True)
    label(img, (zx, 1165), f"soma P+S+T = 255: erro máx. {vr['sumMasterMaxErr']} (2048) / {vr['sumRuntimeMaxErr']} (512)", 16)
    label(img, (zx, 1192), f"derivação 2048→512: erro máx. {vr['derivationMaxErr']}/255", 16)
    label(img, (zx, 1219), f"RGB compactada = máscaras independentes: {'sim' if vr['packedEqualsIndependent'] else 'NÃO'}", 16)
    footer(img, NOTE_H)
    img.save(BRD / f"PROD-005_capacete_{p['n']:02d}_{p['key']}.png", optimize=True)
    summary_views.append((p, helmet_view(atlas, "left", 400, 343, None, decals=False)))
    print(base, "prancha", flush=True)

img = Image.new("RGB", (2400, 1260), BG)
header(img, "PROD-005 · Capacetes dos pilotos — dez padrões (prévia 2D)",
       "Cores próximas às do painel aprovado ART-005A · três cores personalizáveis · independentes da equipe")
for i, (p, v) in enumerate(summary_views):
    x, y = 60 + (i % 5) * 460, 140 + (i // 5) * 520
    ImageDraw.Draw(img).polygon([(x, y), (x + 56, y), (x + 48, y + 34), (x - 8, y + 34)], fill=GOLD)
    label(img, (x + 24, y + 17), f"{p['n']:02d}", 22, "#111", True, "mm")
    label(img, (x + 66, y + 4), p["namePtBr"].upper(), 22, FG, True)
    img.paste(ground(400, 383), (x - 10, y + 70), ground(400, 383))
    img.paste(v, (x - 10, y + 60), v)
footer(img, NOTE_H)
img.save(BRD / "PROD-005_capacetes_resumo.png", optimize=True)

# convenção do atlas de capacete
zp = Image.open(OUT / "helmets" / "helmet_atlas_zones_2048.png").convert("RGB")
img = Image.new("RGB", (1800, 1100), BG)
header(img, "PROD-005 · Atlas conceitual do capacete (2048 × 2048 / 512 × 512)", "Mesma convenção de faixas do atlas de pintura PROD-004")
tile(img, zp, 40, 130, 900, 900)
for i, t in enumerate(["Faixa 0 — lateral esquerda: u 0 frente (viseira) → 1 nuca; v 0 topo → 1 borda inferior",
                       "Faixa 1 — vista superior: u 0 frente → 1 nuca; v 0 lado esquerdo → 1 lado direito",
                       "Faixa 2 — lateral direita: mesmo sentido de u e v da lateral esquerda",
                       "Vermelho: abertura da viseira (não pintada). Verde: símbolo.",
                       "Azul: patrocinador lateral. Amarelo: queixeira. Ciano: topo traseiro.",
                       "Fora do atlas: viseira, borracha inferior, forro, aerofólio, saídas de ar.",
                       "Quando houver UV aprovado, a geometria de p1_helmets.py é reamostrada no UV real."]):
    label(img, (980, 160 + i * 52), t, 17)
footer(img, NOTE_H)
img.save(BRD / "PROD-005_capacetes_atlas_zonas.png", optimize=True)

# ------------------------------------------------------------------ pranchas dos uniformes
US = UR["masterSize"]
uprev = UR["previewColors"]
summary_u = []
ZC = {"team_symbol": "#00FF66", "sponsor_chest": "#33A0FF", "sponsor_back": "#00E5FF", "sponsor_back_lower": "#FF55FF",
      "sponsor_belt": "#FFE000", "sponsor_leg_r": "#FF9020", "sponsor_leg_l": "#FF9020", "sponsor_sleeve_r": "#B070FF",
      "sponsor_sleeve_l": "#B070FF"}


def uniform_render(M, alpha, pal, zones, size, decals=True, bg=BG):
    small_m = M if M.shape[0] == size else np.asarray(Image.fromarray(M, "RGB").resize((size, size), Image.LANCZOS))
    a = alpha if alpha.shape[0] == size else np.asarray(Image.fromarray(alpha, "L").resize((size, size), Image.LANCZOS))
    im = recolor(small_m, pal, a, bg).convert("RGBA")
    al = Image.fromarray(a, "L")
    k = max(3, (size // 300) | 1)
    edge = np.asarray(al.filter(ImageFilter.MaxFilter(k))).astype(np.int16) - np.asarray(al.filter(ImageFilter.MinFilter(k)))
    ol = Image.new("RGBA", im.size, (120, 130, 145, 255))
    im.paste(ol, (0, 0), Image.fromarray(np.clip(edge, 0, 255).astype(np.uint8), "L"))
    if decals:
        for vi, v in enumerate(["front", "back"]):
            for z, (u0, v0, u1, v1) in zones[v].items():
                bx = ((vi * 0.5 + u0 * 0.5) * size, v0 * size, (vi * 0.5 + u1 * 0.5) * size, v1 * size)
                if z == "team_symbol":
                    put_symbol(im, bx)
                else:
                    plate(im, bx, "PATROC." if (bx[2] - bx[0]) < size * 0.04 else "PATROCÍNIO")
    return im.convert("RGB")


for u in UR["uniforms"]:
    base, d = u["base"], OUT / "uniforms" / u["base"]
    M = load_m(d, base, US)
    alpha = np.asarray(Image.open(d / f"{base}_mask_shape_{US}.png"))
    img = Image.new("RGB", (2400, 1500), BG)
    header(img, f"PROD-005 · Uniforme {u['n']:02d} — {u['namePtBr']}  (uniform:{u['n']:02d}_{u['key']})",
           f"{u['garment'].capitalize()} · cores vinculadas à equipe · compatível com Bronze, Silver e Gold")
    big = uniform_render(M, alpha, uprev, u["zones"], 1100, bg=UBG)
    img.paste(big, (40, 120))
    label(img, (40, 1225), "Frente", 16, MUTED)
    label(img, (590, 1225), "Costas", 16, MUTED)
    label(img, (40, 1250), "Prévia com o azul, preto e branco demonstrativos do painel ART-005B; símbolo 13 (PROD-003) e placas genéricas.", 16, MUTED)
    zp = Image.open(d / f"{base}_zones_1024.png").convert("RGB")
    zim = Image.new("RGB", zp.size, "#0B0D10")
    zim.paste(zp, (0, 0))
    dz = ImageDraw.Draw(zim)
    for vi, v in enumerate(["front", "back"]):
        for z, (u0, v0, u1, v1) in u["zones"][v].items():
            dz.rectangle(((vi * 0.5 + u0 * 0.5) * 1024, v0 * 1024, (vi * 0.5 + u1 * 0.5) * 1024, v1 * 1024), outline=ZC[z], width=3)
    tile(img, zim, 1180, 120, 520, 520, "Atlas 4096: frente | costas, silhueta e zonas")
    x = 1180
    for i, k in enumerate(SLOTS):
        tile(img, Image.fromarray(M[..., i], "L"), x, 690, 230, 230, f"mask_{k}")
        x += 250
    tile(img, Image.fromarray(M, "RGB"), x, 690, 230, 230, "mask_rgb")
    tile(img, Image.fromarray(alpha, "L"), 1730, 120, 230, 230, "mask_shape")
    zy = 130
    lx = 1990
    label(img, (lx, zy), "Zonas preliminares", 18, FG, True)
    seen = []
    for v in ("front", "back"):
        for z in u["zones"][v]:
            zz = z[:-2] if z.endswith(("_r", "_l")) else z
            if zz in seen:
                continue
            seen.append(zz)
            ImageDraw.Draw(img).rectangle((lx, zy + 36 + len(seen) * 30, lx + 18, zy + 54 + len(seen) * 30), outline=ZC[z], width=3)
            label(img, (lx + 28, zy + 36 + len(seen) * 30), zz, 14)
    label(img, (1180, 970), "Recoloração com quatro paletas de teste:", 18, FG, True)
    x = 1180
    for name, pal in PALETTES.items():
        r = uniform_render(M, alpha, pal, u["zones"], 400, decals=True, bg=UBG)
        tile(img, r.crop((0, 0, 200, 400)), x, 1010, 140, 280, None)
        sw = ImageDraw.Draw(img)
        for j, k in enumerate(SLOTS):
            sw.rectangle((x + j * 30, 1305, x + j * 30 + 24, 1329), fill=pal[k], outline="#555")
        label(img, (x, 1338), name, 16)
        x += 280
    cv = u["coveragePctOfGarment"]
    vr = ver["uniforms"][base]
    label(img, (1180, 1380), f"Cobertura na peça (%): P {cv['primary']:.1f} · S {cv['secondary']:.1f} · T {cv['tertiary']:.1f}", 16)
    label(img, (1180, 1405), f"Soma 255: erro máx. {vr['sumMasterMaxErr']} (4096) / {vr['sumRuntimeMaxErr']} (1024) · derivação: {vr['derivationMaxErr']}/255 · RGB = independentes: {'sim' if vr['packedEqualsIndependent'] else 'NÃO'}", 16)
    footer(img, NOTE_U)
    img.save(BRD / f"PROD-005_uniforme_{u['n']:02d}_{u['key']}.png", optimize=True)
    summary_u.append((u, uniform_render(M, alpha, uprev, u["zones"], 900, bg=UBG).crop((0, 0, 450, 900))))
    print(base, "prancha", flush=True)

img = Image.new("RGB", (2400, 1180), BG)
header(img, "PROD-005 · Uniformes das equipes — cinco tipos (prévia 2D, vista frontal)",
       "Cores vinculadas à equipe · azul, preto e branco apenas demonstrativos (ART-005B) · famílias de vestimenta não criam cargos")
for i, (u, im) in enumerate(summary_u):
    x = 50 + i * 470
    img.paste(im.resize((420, 840), Image.LANCZOS), (x, 120))
    ImageDraw.Draw(img).rectangle((x, 980, x + 420, 1060), outline=GOLD, width=2)
    label(img, (x + 18, 990), u["namePtBr"].upper(), 24, FG, True)
    label(img, (x + 18, 1026), u["garment"].capitalize(), 17, MUTED)
footer(img, NOTE_U)
img.save(BRD / "PROD-005_uniformes_resumo.png", optimize=True)
print("ok")
