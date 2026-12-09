#!/usr/bin/env python3
"""PROD-005: dez padrões de capacete em atlas 2D preliminar (sem malha nem UV aprovados).

Uso: p1_helmets.py <saida_dir>

Atlas conceitual do casco (MASTER 2048 x 2048; Android 512 x 512), três faixas horizontais de mesma altura,
na mesma convenção do atlas de pintura da PROD-004:
  faixa 0 (y 0-1/3):   lateral esquerda  u = 0 frente (viseira) -> 1 nuca; v = 0 topo -> 1 borda inferior
  faixa 1 (y 1/3-2/3): vista superior    u = 0 frente -> 1 nuca;          v = 0 lado esquerdo -> 1 lado direito
  faixa 2 (y 2/3-1):   lateral direita   mesmo sentido de u e v da lateral esquerda
A abertura da viseira (zona `visor_opening` das laterais) não é pintada no modelo; a viseira, a borracha
inferior e o forro ficam fora do atlas. As camadas são pintadas por cima da primária, na ordem listada.
"""
import json
import random
import sys
from pathlib import Path

import numpy as np

sys.path.insert(0, str(Path(__file__).parent))
from common import (MASK_COLORS, SLOTS, U, Frame, bez, compose, downsample, layers_svg, quantize, save_masks,  # noqa: E402
                    svg_doc)
from shapely import affinity  # noqa: E402
from shapely.geometry import Polygon, box  # noqa: E402

OUT = Path(sys.argv[1])
OUT.mkdir(parents=True, exist_ok=True)
S, R = 2048, 512
BANDS = ["left", "top", "right"]
F = {b: Frame(0, i * S / 3, S, S / 3) for i, b in enumerate(BANDS)}

# Zonas preliminares (u0, v0, u1, v1 normalizados por faixa), sujeitas à malha e ao UV reais.
ZONES = {
    "left": {"symbol": (0.60, 0.10, 0.74, 0.34), "sponsor_side": (0.62, 0.44, 0.92, 0.62),
             "sponsor_chin": (0.05, 0.80, 0.32, 0.95)},
    "top": {"symbol": (0.40, 0.36, 0.58, 0.64), "sponsor_top": (0.68, 0.38, 0.92, 0.62)},
    "right": {"symbol": (0.60, 0.10, 0.74, 0.34), "sponsor_side": (0.62, 0.44, 0.92, 0.62),
              "sponsor_chin": (0.05, 0.80, 0.32, 0.95)},
}
# abertura da viseira nas laterais (u, v), contorno ilustrativo
VISOR = [(round(u, 4), round(v, 4)) for u, v in
         bez((0.015, 0.40), (0.15, 0.34), (0.40, 0.33), (0.56, 0.38), 16)[:-1]
         + bez((0.56, 0.38), (0.60, 0.46), (0.60, 0.56), (0.56, 0.63), 8)[:-1]
         + bez((0.56, 0.63), (0.40, 0.66), (0.20, 0.68), (0.03, 0.72), 16)]


def side_and_top(side_fn, top_fn, right_fn=None):
    out = {}
    for b in BANDS:
        f = F[b]
        if b == "top":
            out[b] = top_fn(f)
        elif b == "right" and right_fn is not None:
            out[b] = right_fn(f)
        else:
            out[b] = side_fn(f)
    return out


def h01_classic():
    def side(f):
        lower = Polygon([f.pt(0, 1)] + f.curve((0, 0.74), (0.35, 0.70), (0.65, 0.62), (1, 0.58)) + [f.pt(1, 1)]).buffer(0)
        pin = f.stroke(f.curve((0, 0.37), (0.35, 0.34), (0.65, 0.31), (1, 0.29)), 0.035)
        crown = Polygon([f.pt(0, 0)] + f.curve((0, 0.28), (0.35, 0.25), (0.65, 0.22), (1, 0.20)) + [f.pt(1, 0)]).buffer(0)
        return [("secondary", U(lower, pin)), ("tertiary", crown)]

    def top(f):
        crown = f.rect(0.10, 0.20, 1.0, 0.80).buffer(f.h * 0.08).intersection(f.rect(0.04, 0.12, 1, 0.88))
        pin = U(f.rect(0.06, 0.10, 1, 0.135), f.rect(0.06, 0.865, 1, 0.90))
        return [("secondary", pin), ("tertiary", crown)]
    return side_and_top(side, top)


def h02_center_stripe():
    def side(f):
        front = f.poly((0, 0), (0.14, 0), (0.10, 0.30), (0, 0.33))
        swoosh = Polygon([f.pt(0.52, 1)] + f.curve((0.52, 1), (0.68, 0.76), (0.84, 0.62), (1, 0.58)) + [f.pt(1, 1)]).buffer(0)
        edge = f.stroke(f.curve((0.47, 1.02), (0.64, 0.74), (0.82, 0.57), (1, 0.52)), 0.035)
        return [("secondary", U(front, swoosh)), ("tertiary", edge)]

    def top(f):
        return [("secondary", f.rect(0, 0.36, 1, 0.64)),
                ("tertiary", U(f.rect(0, 0.31, 1, 0.34), f.rect(0, 0.66, 1, 0.69)))]
    return side_and_top(side, top)


def h03_double_stripe():
    def side(f):
        s1 = f.poly((0.50, 1), (0.78, 0.40), (0.88, 0.40), (0.62, 1))
        s2 = f.poly((0.70, 1), (0.95, 0.46), (1, 0.46), (1, 0.62), (0.82, 1))
        crown = U(f.rect(0.10, 0, 1, 0.07))
        line = f.stroke([f.pt(0.06, 0.88), f.pt(0.42, 0.86)], 0.03)
        return [("secondary", U(s1, s2, crown)), ("tertiary", line)]

    def top(f):
        return [("secondary", U(f.rect(0, 0.22, 1, 0.36), f.rect(0, 0.64, 1, 0.78))),
                ("tertiary", U(f.rect(0.85, 0.44, 1, 0.56)))]
    return side_and_top(side, top)


def h04_diagonal():
    def side(f):
        return [("secondary", f.poly((0.20, 1), (0.48, 0), (0.70, 0), (0.44, 1))),
                ("tertiary", f.poly((0.44, 1), (0.70, 0), (1, 0), (1, 1)))]

    def top(f):
        return [("secondary", f.poly((0.36, 0), (0.56, 0), (0.66, 1), (0.46, 1))),
                ("tertiary", f.poly((0.56, 0), (1, 0), (1, 1), (0.66, 1)))]
    return side_and_top(side, top)


def h05_arrow():
    def chevron(f, u0, w, depth, v0=0.0, v1=1.0, t=0.12):
        vm = (v0 + v1) / 2
        return f.poly((u0, vm), (u0 + depth, v0), (u0 + depth + t, v0), (u0 + t, vm), (u0 + depth + t, v1), (u0 + depth, v1))

    def side(f):
        a1 = chevron(f, 0.58, 0, 0.18, 0.05, 0.95, 0.09)
        a2 = chevron(f, 0.80, 0, 0.12, 0.22, 0.78, 0.06)
        chin = f.poly((0, 0.84), (0.40, 0.80), (0.42, 0.88), (0, 0.92))
        return [("secondary", U(a1, chin)), ("tertiary", a2)]

    def top(f):
        return [("secondary", chevron(f, 0.18, 0, 0.34, 0.04, 0.96, 0.12)),
                ("tertiary", chevron(f, 0.58, 0, 0.22, 0.20, 0.80, 0.07))]
    return side_and_top(side, top)


def h06_geometric():
    def side(f):
        sec = U(f.poly((0.50, 0), (0.84, 0), (0.62, 0.40)), f.poly((0.70, 0.46), (1, 0.30), (1, 0.74), (0.80, 0.70)),
                f.poly((0, 0.78), (0.36, 0.72), (0.26, 1), (0, 1)))
        ter = U(f.poly((0.84, 0), (1, 0), (1, 0.24)), f.poly((0.52, 0.72), (0.76, 0.76), (0.60, 1)),
                f.poly((0.30, 0.08), (0.40, 0.00), (0.48, 0.10), (0.38, 0.18)))
        return [("secondary", sec), ("tertiary", ter)]

    def top(f):
        tri = f.poly((0.18, 0), (0.48, 0), (0.33, 0.40))
        return [("secondary", U(tri, f.mirror_v(tri), f.poly((0.80, 0), (1, 0), (1, 1), (0.80, 1), (0.90, 0.5)))),
                ("tertiary", f.poly((0.48, 0.5), (0.62, 0.24), (0.76, 0.5), (0.62, 0.76)))]
    return side_and_top(side, top)


def h07_waves():
    def side(f):
        w = U(*[f.stroke(f.wave(v, 0.05, 1.5, ph), 0.09) for v, ph in ((0.18, 0.0), (0.40, 0.15), (0.62, 0.30))])
        low = Polygon([f.pt(0, 1)] + f.wave(0.86, 0.04, 1.5, 0.45) + [f.pt(1, 1)]).buffer(0)
        return [("secondary", w), ("tertiary", low)]

    def top(f):
        return [("secondary", U(*[f.stroke(f.wave(v, 0.04, 2.0, ph), 0.08) for v, ph in ((0.22, 0.0), (0.50, 0.2), (0.78, 0.4))])),
                ("tertiary", f.rect(0.94, 0, 1, 1))]
    return side_and_top(side, top)


def h08_asymmetric():
    def left(f):
        return [("secondary", f.poly((0, 0), (0.56, 0), (0.32, 1), (0, 1))),
                ("tertiary", f.poly((0.56, 0), (0.66, 0), (0.42, 1), (0.32, 1)))]

    def right(f):
        return [("secondary", f.poly((0.70, 0), (1, 0), (1, 1), (0.50, 1))),
                ("tertiary", f.poly((0.62, 0), (0.70, 0), (0.50, 1), (0.42, 1)))]

    def top(f):
        return [("secondary", U(f.poly((0, 0), (0.58, 0), (0.58, 0.5), (0, 0.5)), f.poly((0.62, 0.5), (1, 0.5), (1, 1), (0.62, 1)))),
                ("tertiary", U(f.rect(0, 0.47, 1, 0.53)))]
    return side_and_top(left, top, right)


def h09_digital():
    out = {}
    for bi, b in enumerate(BANDS):
        f = F[b]
        rnd = random.Random(5009 + bi)
        cs = 48  # célula de 48 px no MASTER 2048 (12 px no 512)
        keep = U(*[f.rect(*z).buffer(cs * 0.5) for z in ZONES[b].values()])
        nx, ny = int(f.w // cs), int(f.h // cs)
        ox, oy = (f.w - nx * cs) / 2, (f.h - ny * cs) / 2
        sec, ter = [], []
        for j in range(ny):
            for i in range(nx):
                u, v = (i + 0.5) / nx, (j + 0.5) / ny
                dens = max(0.0, min(1.0, (u - 0.30) / 0.6)) ** 1.1 * (0.55 + 0.45 * v) * 0.9
                r = rnd.random()
                g = 0.08 * cs
                sq = box(f.x0 + ox + i * cs + g, f.y0 + oy + j * cs + g, f.x0 + ox + (i + 1) * cs - g, f.y0 + oy + (j + 1) * cs - g)
                if sq.intersects(keep):
                    continue
                if r < dens:
                    sec.append(sq)
                elif r < dens + 0.06 * max(0.0, u - 0.4):
                    ter.append(sq)
        if b != "top":
            sec.append(f.poly((0.02, 0.86), (0.30, 0.82), (0.24, 0.90), (0.02, 0.94)))
        out[b] = [("secondary", U(*sec)), ("tertiary", U(*ter))]
    return out


def h10_minimal():
    def side(f):
        l1 = f.stroke(f.curve((0.04, 0.32), (0.35, 0.29), (0.70, 0.25), (1, 0.23)), 0.022)
        l2 = f.stroke(f.curve((0.52, 0.86), (0.70, 0.80), (0.86, 0.72), (1, 0.69)), 0.022)
        chin = f.poly((0, 0.80), (0.42, 0.78), (0.44, 1), (0, 1))
        return [("tertiary", chin), ("secondary", U(l1, l2))]

    def top(f):
        return [("secondary", U(f.rect(0.10, 0.28, 1, 0.30), f.rect(0.10, 0.70, 1, 0.72)))]
    return side_and_top(side, top)


# (n, chave, nome pt-BR, nome en, função, cores de prévia aproximadas do painel ART-005A)
PATTERNS = [
    (1, "classic", "Clássico", "Classic", h01_classic, {"primary": "#F2F2F2", "secondary": "#C8102E", "tertiary": "#14171B"}),
    (2, "center_stripe", "Faixa Central", "Center Stripe", h02_center_stripe, {"primary": "#1F3FA6", "secondary": "#F2F2F2", "tertiary": "#C8102E"}),
    (3, "double_stripe", "Dupla Faixa", "Double Stripe", h03_double_stripe, {"primary": "#14171B", "secondary": "#F5B800", "tertiary": "#F2F2F2"}),
    (4, "diagonal", "Diagonal", "Diagonal", h04_diagonal, {"primary": "#F2F2F2", "secondary": "#FF7A00", "tertiary": "#14171B"}),
    (5, "arrow", "Flecha", "Arrow", h05_arrow, {"primary": "#14171B", "secondary": "#D7F000", "tertiary": "#F2F2F2"}),
    (6, "geometric", "Geométrico", "Geometric", h06_geometric, {"primary": "#14171B", "secondary": "#1565FF", "tertiary": "#5CC8FF"}),
    (7, "waves", "Ondas", "Waves", h07_waves, {"primary": "#F2F2F2", "secondary": "#C8102E", "tertiary": "#14171B"}),
    (8, "asymmetric", "Assimétrico", "Asymmetric", h08_asymmetric, {"primary": "#14171B", "secondary": "#7B2FF7", "tertiary": "#F2F2F2"}),
    (9, "digital", "Digital", "Digital", h09_digital, {"primary": "#14171B", "secondary": "#19D3E6", "tertiary": "#F2F2F2"}),
    (10, "minimal", "Minimalista", "Minimal", h10_minimal, {"primary": "#14171B", "secondary": "#C9A227", "tertiary": "#2B3038"}),
]


def atlas_layers(pattern):
    """Camadas na ordem de pintura, já recortadas por faixa, no espaço do atlas MASTER."""
    layers = []
    for b in BANDS:
        clip = F[b].clip()
        for slot, g in pattern[b]:
            g = g.intersection(clip).simplify(0.2)
            if not g.is_empty:
                layers.append((slot, g))
    # funde camadas consecutivas do mesmo slot (menos rasterizações, mesmo resultado)
    merged = []
    for slot, g in layers:
        if merged and merged[-1][0] == slot:
            merged[-1] = (slot, U(merged[-1][1], g))
        else:
            merged.append((slot, g))
    return merged


def zones_svg():
    fills = {"symbol": "#00FF00", "sponsor_side": "#0000FF", "sponsor_chin": "#FFFF00", "sponsor_top": "#00FFFF"}
    body = []
    for b in BANDS:
        f = F[b]
        if b != "top":
            vp = Polygon([f.pt(u, v) for u, v in VISOR])
            from common import to_path
            body.append(f'<path id="{b}_visor_opening" fill="#FF0000" d="{to_path(vp)}"/>')
        for z, (u0, v0, u1, v1) in ZONES[b].items():
            x0, y0 = f.pt(u0, v0)
            x1, y1 = f.pt(u1, v1)
            body.append(f'<rect id="{b}_{z}" x="{x0:.1f}" y="{y0:.1f}" width="{x1 - x0:.1f}" height="{y1 - y0:.1f}" fill="{fills[z]}"/>')
    return svg_doc(S, "Formula Empire Manager - zonas do atlas de capacete (preliminar)", body)


report = []
for n, key, pt_name, en_name, fn, prev in PATTERNS:
    base = f"helmet_{n:02d}_{key}"
    d = OUT / base
    d.mkdir(exist_ok=True)
    layers = atlas_layers(fn())
    title = f"Formula Empire Manager - capacete {n:02d} {en_name} (atlas 2D preliminar)"
    (d / f"{base}.svg").write_text(layers_svg(S, title, layers, prev), encoding="utf-8")
    m = quantize(compose(layers, S))
    save_masks(d, base, m, S)
    r, _ = downsample(m, S // R)
    save_masks(d, base, r, R)
    from common import recolor
    recolor(m, prev).save(d / f"{base}_preview_{S}.png", optimize=True)
    cov = {k: round(float(m[..., i].astype(np.float64).sum() / (255 * S * S) * 100), 2) for i, k in enumerate(SLOTS)}
    report.append({"n": n, "key": key, "base": base, "namePtBr": pt_name, "nameEn": en_name, "previewColors": prev,
                   "coveragePct": cov})
    print(base, cov, flush=True)

(OUT / "helmet_atlas_zones.svg").write_text(zones_svg(), encoding="utf-8")
import subprocess  # noqa: E402
for size in (S, R):
    subprocess.run(["rsvg-convert", "-w", str(size), "-h", str(size), "-b", "#000000", "-o",
                    str(OUT / f"helmet_atlas_zones_{size}.png"), str(OUT / "helmet_atlas_zones.svg")], check=True)
(OUT / "p1_helmets_report.json").write_text(json.dumps(
    {"patterns": report, "zones": ZONES, "visorOpening": VISOR, "bands": BANDS, "masterSize": S, "runtimeSize": R,
     "maskColors": MASK_COLORS}, indent=2, ensure_ascii=False))
print("ok", len(report))
