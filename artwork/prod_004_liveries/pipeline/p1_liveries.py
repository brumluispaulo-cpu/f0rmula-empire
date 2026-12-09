#!/usr/bin/env python3
"""PROD-004: padrões de pintura dos carros em atlas 2D preliminar (sem modelo 3D nem UV aprovados).

Uso: p1_liveries.py <saida_dir>

Atlas conceitual de pintura (4096 x 4096), dividido em três faixas horizontais de mesma altura:
  faixa 0 (y 0-1/3):   lateral esquerda   u = 0 no bico, 1 na traseira; v = 0 topo, 1 assoalho
  faixa 1 (y 1/3-2/3): vista superior     u = 0 no bico, 1 na traseira; v = 0 lado esquerdo, 1 lado direito
  faixa 2 (y 2/3-1):   lateral direita    mesmo sentido de u e v da lateral esquerda
Asas, rodas, halo e capacete ficam fora do atlas (dependem dos modelos 3D).

Cada padrão é geometria vetorial em coordenadas normalizadas por faixa; quando houver UV aprovado, o mesmo
código pode ser reamostrado para o mapa UV real. As camadas: primary (base, toda a carroceria), secondary e
tertiary (pintadas por cima, nessa ordem). As máscaras são exclusivas e somam 255 em cada pixel.
"""
import json
import math
import random
import subprocess
import sys
from pathlib import Path

from shapely import affinity
from shapely.geometry import LineString, Polygon, box
from shapely.ops import unary_union

OUT = Path(sys.argv[1])
OUT.mkdir(parents=True, exist_ok=True)
S = 4096
BW, BH = S, S / 3  # largura e altura de cada faixa, em pixels do atlas 4096
BANDS = ["left", "top", "right"]
MASK_COLORS = {"primary": "#FF0000", "secondary": "#00FF00", "tertiary": "#0000FF"}
PREVIEW = {"primary": "#1B1F24", "secondary": "#C8102E", "tertiary": "#F2F2F2"}


# ------------------------------------------------------------------ geometria (pixels locais da faixa)
def pt(u, v):
    return (u * BW, v * BH)


def poly(*uv):
    return Polygon([pt(u, v) for u, v in uv]).buffer(0)


def rect(u0, v0, u1, v1):
    return box(u0 * BW, v0 * BH, u1 * BW, v1 * BH)


def bez(p0, p1, p2, p3, n=64):
    out = []
    for i in range(n + 1):
        t = i / n
        a = (1 - t) ** 3
        b = 3 * (1 - t) ** 2 * t
        c = 3 * (1 - t) * t * t
        d = t ** 3
        out.append((a * p0[0] + b * p1[0] + c * p2[0] + d * p3[0], a * p0[1] + b * p1[1] + c * p2[1] + d * p3[1]))
    return out


def curve(*ctrl, n=64):
    return [pt(u, v) for u, v in bez(*ctrl, n=n)]


def stroke(points_px, width_frac_h):
    return LineString(points_px).buffer(width_frac_h * BH / 2, cap_style="flat", join_style="round")


def mirror_v(g):
    """Espelha na direção v (lado esquerdo <-> direito da vista superior)."""
    return affinity.scale(g, xfact=1, yfact=-1, origin=(0, BH / 2))


# ------------------------------------------------------------------ padrões
def p01_classic():
    side = {"secondary": poly((0, 0.62), (0.55, 0.62), (0.62, 1), (0, 1)),
            "tertiary": unary_union([poly((0, 0), (0.10, 0), (0.13, 1), (0, 1)),
                                     stroke([pt(0.45, 0.33), pt(1, 0.33)], 0.036)])}
    top = {"secondary": unary_union([rect(0.2, 0, 1, 0.14), rect(0.2, 0.86, 1, 1)]),
           "tertiary": poly((0, 0), (0.10, 0), (0.13, 1), (0, 1))}
    return {"left": side, "top": top, "right": side}


def p02_stripes():
    side = {"secondary": rect(0, 0.38, 1, 0.50), "tertiary": rect(0, 0.53, 1, 0.56)}
    top = {"secondary": unary_union([rect(0, 0.36, 1, 0.45), rect(0, 0.55, 1, 0.64)]),
           "tertiary": unary_union([rect(0, 0.32, 1, 0.34), rect(0, 0.66, 1, 0.68)])}
    return {"left": side, "top": top, "right": side}


def p03_asymmetric():
    edge = curve((0, 0.85), (0.4, 0.8), (0.6, 0.1), (1.0, 0.0))
    left = {"secondary": Polygon([pt(0, 1)] + edge + [pt(1, 1)]).buffer(0),
            "tertiary": stroke(curve((0, 0.74), (0.38, 0.69), (0.56, 0.0), (0.86, -0.08)), 0.04)}
    right = {"secondary": poly((0.55, 1), (0.68, 0.45), (1, 0.45), (1, 1)),
             "tertiary": poly((0.47, 1), (0.60, 0.45), (0.64, 0.45), (0.51, 1))}
    top = {"secondary": poly((0.25, 0.5), (0.4, 0), (1, 0), (1, 0.5)),
           "tertiary": rect(0.30, 0.485, 1, 0.515)}
    return {"left": left, "top": top, "right": right}


def p04_geometric():
    side = {"secondary": unary_union([poly((0.05, 1), (0.2, 0.45), (0.38, 0.45), (0.3, 1)),
                                      poly((0.62, 0), (0.9, 0), (1, 0.6), (0.75, 0.6))]),
            "tertiary": unary_union([poly((0.36, 1), (0.46, 0.38), (0.58, 0.38), (0.50, 1)),
                                     poly((0.86, 1), (1, 0.72), (1, 1))])}
    tri = poly((0.15, 0), (0.45, 0), (0.30, 0.42))
    top = {"secondary": unary_union([tri, mirror_v(tri), poly((0.8, 0), (1, 0), (1, 1), (0.8, 1), (0.9, 0.5))]),
           "tertiary": poly((0.45, 0.5), (0.6, 0.22), (0.75, 0.5), (0.6, 0.78))}
    return {"left": side, "top": top, "right": side}


def p05_diagonal():
    side = {"secondary": poly((0.30, 1), (0.62, 0), (1, 0), (1, 1)),
            "tertiary": poly((0.22, 1), (0.54, 0), (0.58, 0), (0.26, 1))}
    top = {"secondary": poly((0.40, 0), (1, 0), (1, 1), (0.60, 1)),
           "tertiary": poly((0.32, 0), (0.36, 0), (0.56, 1), (0.52, 1))}
    return {"left": side, "top": top, "right": side}


def p06_horizon():
    line = curve((0, 0.60), (0.35, 0.60), (0.65, 0.44), (1, 0.40))
    side = {"secondary": Polygon([pt(0, 1)] + line + [pt(1, 1)]).buffer(0),
            "tertiary": stroke(line, 0.06)}
    top = {"tertiary": unary_union([rect(0, 0, 1, 0.06), rect(0, 0.94, 1, 1)])}
    return {"left": side, "top": top, "right": side}


def p07_tricolor():
    band = {"secondary": poly((0.30, 1), (0.38, 0), (0.70, 0), (0.62, 1)),
            "tertiary": poly((0.62, 1), (0.70, 0), (1, 0), (1, 1))}
    return {"left": band, "top": band, "right": band}


def p08_vector():
    outer = poly((0.12, 0.5), (0.62, 0), (0.74, 0), (0.24, 0.5), (0.74, 1), (0.62, 1))
    inner = poly((0.32, 0.5), (0.70, 0.12), (0.76, 0.12), (0.38, 0.5), (0.76, 0.88), (0.70, 0.88))
    side = {"secondary": poly((0.04, 0.58), (0.72, 0.18), (0.72, 0.40), (0.20, 0.66)),
            "tertiary": stroke([pt(0.08, 0.72), pt(0.72, 0.50)], 0.04)}
    return {"left": side, "top": {"secondary": outer, "tertiary": inner}, "right": side}


def p09_digital():
    out = {}
    cs = 96  # célula de 96 px no atlas 4096 (24 px no 1024)
    for bi, b in enumerate(BANDS):
        rnd = random.Random(9000 + bi)
        sec, ter = [], []
        # área livre: não há quadrados sob as zonas de número e símbolo (legibilidade dos decalques)
        keep = unary_union([rect(*ZONES[b][z]).buffer(cs * 0.5) for z in ("number", "team_symbol") if z in ZONES[b]])
        nx, ny = int(BW // cs), int(BH // cs)
        ox, oy = (BW - nx * cs) / 2, (BH - ny * cs) / 2
        for j in range(ny):
            for i in range(nx):
                u = (i + 0.5) / nx
                p = max(0.0, min(1.0, (u - 0.32) / 0.6)) ** 1.2 * 0.85
                r = rnd.random()
                g = 0.07 * cs
                sq = box(ox + i * cs + g, oy + j * cs + g, ox + (i + 1) * cs - g, oy + (j + 1) * cs - g)
                if sq.intersects(keep):
                    continue
                if r < p:
                    sec.append(sq)
                elif r < p + 0.10 * max(0.0, u - 0.25):
                    ter.append(sq)
        out[b] = {"secondary": unary_union(sec), "tertiary": unary_union(ter)}
    return out


def p10_evolution():
    a = curve((0, 1.0), (0.45, 1.0), (0.55, 0.2), (1, 0.0))
    b = curve((1, 0.48), (0.65, 0.62), (0.45, 1.0), (0.18, 1.0))
    side = {"secondary": Polygon(a + b).buffer(0),
            "tertiary": stroke(curve((0.30, 1.04), (0.55, 1.0), (0.70, 0.70), (1, 0.62)), 0.05)}
    up = curve((0.08, 0.0), (0.4, 0.05), (0.6, 0.30), (1, 0.36))
    sec_l = Polygon(up + [pt(1, 0)]).buffer(0)
    ter_l = stroke(curve((0.22, 0.10), (0.5, 0.16), (0.7, 0.40), (1, 0.45)), 0.05)
    top = {"secondary": unary_union([sec_l, mirror_v(sec_l)]), "tertiary": unary_union([ter_l, mirror_v(ter_l)])}
    return {"left": side, "top": top, "right": side}


PATTERNS = [
    (1, "classic", "Clássico", "Classic", p01_classic),
    (2, "stripes", "Faixas", "Stripes", p02_stripes),
    (3, "asymmetric", "Assimétrico", "Asymmetric", p03_asymmetric),
    (4, "geometric", "Geométrico", "Geometric", p04_geometric),
    (5, "diagonal", "Diagonal", "Diagonal", p05_diagonal),
    (6, "horizon", "Horizonte", "Horizon", p06_horizon),
    (7, "tricolor", "Tricolor", "Tricolor", p07_tricolor),
    (8, "vector", "Vetor", "Vector", p08_vector),
    (9, "digital", "Digital", "Digital", p09_digital),
    (10, "evolution", "Evolução", "Evolution", p10_evolution),
]

# Zonas de aplicação (u0, v0, u1, v1 normalizados na faixa). Previsão preliminar, sujeita ao UV real.
ZONES = {
    "left": {"number": (0.62, 0.42, 0.74, 0.90), "team_symbol": (0.51, 0.12, 0.58, 0.42),
             "sponsor_main": (0.42, 0.60, 0.59, 0.92), "sponsor_nose": (0.27, 0.70, 0.37, 0.92)},
    "top": {"number": (0.08, 0.42, 0.20, 0.58), "team_symbol": (0.70, 0.38, 0.80, 0.62),
            "sponsor_main": (0.48, 0.30, 0.66, 0.70)},
    "right": {"number": (0.62, 0.42, 0.74, 0.90), "team_symbol": (0.51, 0.12, 0.58, 0.42),
              "sponsor_main": (0.42, 0.60, 0.59, 0.92), "sponsor_nose": (0.27, 0.70, 0.37, 0.92)},
}


def to_path(g):
    if g.is_empty:
        return ""
    polys = [g] if g.geom_type == "Polygon" else [p for p in getattr(g, "geoms", []) if p.geom_type == "Polygon"]
    parts = []
    for p in polys:
        for ring in [p.exterior, *p.interiors]:
            c = list(ring.coords)[:-1]
            parts.append("M" + " L".join(f"{x:.1f} {y:.1f}" for x, y in c) + " Z")
    return " ".join(parts)


def atlas_layers(pattern):
    """Devolve, por camada, a geometria no espaço do atlas 4096 (faixas empilhadas e recortadas)."""
    layers = {"primary": [], "secondary": [], "tertiary": []}
    for bi, b in enumerate(BANDS):
        clip = box(0, 0, BW, BH)
        layers["primary"].append(affinity.translate(clip, 0, bi * BH))
        for k in ("secondary", "tertiary"):
            g = pattern[b].get(k)
            if g is not None and not g.is_empty:
                layers[k].append(affinity.translate(g.intersection(clip), 0, bi * BH))
    return {k: unary_union(v).simplify(0.25) for k, v in layers.items()}


def svg_text(title, layers, colors):
    out = [f'<svg xmlns="http://www.w3.org/2000/svg" viewBox="0 0 {S} {S}" width="{S}" height="{S}">',
           f"<title>{title}</title>", '<g id="livery">']
    for k in ("primary", "secondary", "tertiary"):
        d = to_path(layers[k])
        if d:
            out.append(f'<path id="slot_{k}" fill="{colors[k]}" fill-rule="evenodd" d="{d}"/>')
    out.append("</g></svg>")
    return "\n".join(out) + "\n"


def zones_svg(width=S):
    out = [f'<svg xmlns="http://www.w3.org/2000/svg" viewBox="0 0 {S} {S}" width="{S}" height="{S}">',
           "<title>Formula Empire Manager - zonas de aplicacao do atlas de pintura (preliminar)</title>"]
    fills = {"number": "#FF0000", "team_symbol": "#00FF00", "sponsor_main": "#0000FF", "sponsor_nose": "#FFFF00"}
    for bi, b in enumerate(BANDS):
        for z, (u0, v0, u1, v1) in ZONES[b].items():
            x0, y0, x1, y1 = u0 * BW, bi * BH + v0 * BH, u1 * BW, bi * BH + v1 * BH
            out.append(f'<rect id="{b}_{z}" x="{x0:.1f}" y="{y0:.1f}" width="{x1 - x0:.1f}" height="{y1 - y0:.1f}" fill="{fills[z]}"/>')
    out.append("</svg>")
    return "\n".join(out) + "\n"


def render(svg, png, size):
    subprocess.run(["rsvg-convert", "-w", str(size), "-h", str(size), "-o", str(png), str(svg)], check=True)


report = []
for n, key, pt_name, en_name, fn in PATTERNS:
    base = f"livery_{n:02d}_{key}"
    d = OUT / base
    d.mkdir(exist_ok=True)
    layers = atlas_layers(fn())
    title = f"Formula Empire Manager - pintura {n:02d} {en_name} (atlas 2D preliminar)"
    (d / f"{base}.svg").write_text(svg_text(title, layers, PREVIEW), encoding="utf-8")
    msvg = d / f"_{base}_mask.svg"
    msvg.write_text(svg_text(title, layers, MASK_COLORS), encoding="utf-8")
    render(msvg, d / f"{base}_mask_rgb_4096.png", 4096)
    render(d / f"{base}.svg", d / f"{base}_preview_4096.png", 4096)
    msvg.unlink()
    cover = {k: round(layers[k].area / (S * S) * 100, 2) for k in ("secondary", "tertiary")}
    report.append({"n": n, "key": key, "base": base, "namePtBr": pt_name, "nameEn": en_name, "coveragePctRaw": cover})
(OUT / "livery_atlas_zones.svg").write_text(zones_svg(), encoding="utf-8")
render(OUT / "livery_atlas_zones.svg", OUT / "livery_atlas_zones_4096.png", 4096)
(OUT / "p1_report.json").write_text(json.dumps({"patterns": report, "zones": ZONES, "bands": BANDS,
                                                 "previewColors": PREVIEW}, indent=2, ensure_ascii=False))
print("ok", len(report))
