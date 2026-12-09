#!/usr/bin/env python3
"""PROD-005: cinco tipos de uniforme em atlas 2D preliminar (sem malha nem UV aprovados).

Uso: p1_uniforms.py <saida_dir>

Atlas conceitual de vestimenta (MASTER 4096 x 4096; Android 1024 x 1024), em desenho técnico plano:
  metade esquerda  (x 0-1/2): vista frontal  u = 0 lado direito do usuário (esquerda da imagem) -> 1; v = 0 topo -> 1 pés
  metade direita   (x 1/2-1): vista de costas u = 0 lado esquerdo do usuário (esquerda da imagem) -> 1; v igual
A silhueta de cada peça define onde há tecido (`mask_shape`). Dentro dela, primary é a base e secondary e
tertiary são pintadas por cima. Fora da silhueta as máscaras de cor valem primary = 255 (sem efeito).
Botas, luvas, cinto, zíper, crachá, fones e boné ficam fora do atlas (acessórios dependem dos modelos 3D).
"""
import json
import subprocess
import sys
from pathlib import Path

import numpy as np

sys.path.insert(0, str(Path(__file__).parent))
from common import (MASK_COLORS, SLOTS, U, Frame, compose, coverage, downsample, downsample_alpha,  # noqa: E402
                    layers_svg, quantize, recolor, save_masks, svg_doc, to_path)

OUT = Path(sys.argv[1])
OUT.mkdir(parents=True, exist_ok=True)
S, R = 4096, 1024
VIEWS = ["front", "back"]
F = {"front": Frame(0, 0, S / 2, S), "back": Frame(S / 2, 0, S / 2, S)}


# ------------------------------------------------------------------ peças (silhuetas em u, v da vista)
def mir(f, g):
    return f.mirror_u(g)


def torso(f, hem=0.47):
    return f.poly((0.38, 0.050), (0.62, 0.050), (0.72, 0.090), (0.705, hem), (0.295, hem), (0.28, 0.090))


def sleeves(f, long=True):
    if long:
        s = f.poly((0.28, 0.090), (0.20, 0.200), (0.135, 0.435), (0.205, 0.445), (0.270, 0.240), (0.305, 0.165))
    else:
        s = f.poly((0.28, 0.090), (0.215, 0.165), (0.200, 0.205), (0.262, 0.215), (0.300, 0.165))
    return U(s, mir(f, s))


def legs(f, top=0.455):
    leg = f.poly((0.295, top), (0.500, top), (0.500, 0.525), (0.470, 0.965), (0.315, 0.965), (0.300, 0.700))
    return U(leg, mir(f, leg))


def collar(f, style):
    if style == "band":   # gola alta de macacão de competição
        return f.poly((0.405, 0.040), (0.595, 0.040), (0.610, 0.062), (0.390, 0.062))
    if style == "shirt":  # gola de camisa / polo
        c = f.poly((0.380, 0.046), (0.500, 0.060), (0.455, 0.085), (0.370, 0.064))
        return U(c, mir(f, c))
    return f.poly((0.395, 0.044), (0.605, 0.044), (0.600, 0.060), (0.400, 0.060))  # gola alta de jaqueta


def side_panel(f, u_in, u_out, v0, v1):
    p = f.poly((u_out, v0), (u_in, v0), (u_in, v1), (u_out, v1))
    return U(p, mir(f, p))


def outer_leg_stripe(f, w, v0=0.47, v1=0.965, shift=0.0):
    p = f.poly((0.297 + shift, v0), (0.297 + shift + w, v0), (0.316 + shift + w, v1), (0.316 + shift, v1))
    return U(p, mir(f, p))


def yoke(f, v1=0.115):
    return f.poly((0.28, 0.088), (0.38, 0.050), (0.62, 0.050), (0.72, 0.088), (0.716, v1), (0.284, v1))


def sleeve_stripe(f, w=0.022):
    """Faixa ao longo da borda externa da manga longa (do ombro ao punho)."""
    outer = [(0.28, 0.090), (0.20, 0.200), (0.135, 0.435)]
    inner = [(0.28 + w * 0.6, 0.100), (0.20 + w, 0.205), (0.135 + w, 0.438)]
    s = f.poly(*outer, *reversed(inner))
    return U(s, mir(f, s))


def cuffs(f, v0=0.425):
    c = f.poly((0.138, v0), (0.212, v0 + 0.006), (0.205, 0.445), (0.135, 0.435))
    return U(c, mir(f, c))


def ankle_band(f, v0=0.93, v1=0.965):
    a = f.poly((0.314, v0), (0.474, v0), (0.470, v1), (0.315, v1))
    return U(a, mir(f, a))


def knee_band(f, v0=0.70, v1=0.716):
    a = f.poly((0.302, v0), (0.488, v0), (0.487, v1), (0.303, v1))
    return U(a, mir(f, a))


def thigh_pocket(f):
    p = f.poly((0.300, 0.585), (0.338, 0.585), (0.340, 0.660), (0.302, 0.660))
    return U(p, mir(f, p))


def short_sleeve_hem(f):
    s = f.poly((0.205, 0.192), (0.266, 0.200), (0.262, 0.215), (0.200, 0.205))
    return U(s, mir(f, s))


def shoulder_piping(f, w=0.008):
    pts = [f.pt(0.29, 0.090), f.pt(0.39, 0.056), f.pt(0.61, 0.056), f.pt(0.71, 0.090)]
    from shapely.geometry import LineString
    return LineString(pts).buffer(w * f.w / 2, cap_style="flat", join_style="round")


# ------------------------------------------------------------------ uniformes
def u_driver(view):
    f = F[view]
    shape = U(torso(f, 0.47), sleeves(f, True), legs(f), collar(f, "band"))
    layers = [("secondary", U(side_panel(f, 0.335, 0.28, 0.12, 0.47), yoke(f, 0.105), sleeve_stripe(f, 0.03),
                              outer_leg_stripe(f, 0.040), collar(f, "band"))),
              ("tertiary", U(outer_leg_stripe(f, 0.012, shift=0.040), cuffs(f), ankle_band(f, 0.945)))]
    return shape, layers


def u_mechanic(view):
    f = F[view]
    shape = U(torso(f, 0.47), sleeves(f, True), legs(f), collar(f, "shirt"))
    layers = [("secondary", U(side_panel(f, 0.330, 0.28, 0.14, 0.47), yoke(f, 0.098), outer_leg_stripe(f, 0.026),
                              cuffs(f, 0.43))),
              ("tertiary", U(knee_band(f), knee_band(f, 0.725, 0.733)))]
    if view == "front":
        layers[1] = ("tertiary", U(layers[1][1], f.rect(0.497, 0.065, 0.503, 0.46)))  # carcela frontal
    return shape, layers


def u_engineer(view):
    f = F[view]
    shirt = U(torso(f, 0.468), sleeves(f, False), collar(f, "shirt"))
    trousers = legs(f, 0.452)
    shape = U(shirt, trousers)
    layers = [("tertiary", shirt),
              ("secondary", U(yoke(f, 0.108).intersection(shirt), side_panel(f, 0.330, 0.28, 0.13, 0.468),
                              short_sleeve_hem(f), collar(f, "shirt"))),
              ("secondary", thigh_pocket(f) if view == "front" else f.rect(0, 0, 0, 0))]
    return shape, layers


def u_director(view):
    f = F[view]
    polo = U(torso(f, 0.468), sleeves(f, False), collar(f, "shirt"))
    trousers = legs(f, 0.452)
    shape = U(polo, trousers)
    sec = U(shoulder_piping(f), side_panel(f, 0.318, 0.28, 0.14, 0.468), short_sleeve_hem(f))
    ter = f.rect(0.0, 0.0, 0.0, 0.0)
    if view == "front":
        ter = f.rect(0.493, 0.062, 0.507, 0.120)  # carcela do polo
        sec = U(sec, f.poly((0.380, 0.046), (0.400, 0.048), (0.392, 0.066), (0.372, 0.062)),
                mir(f, f.poly((0.380, 0.046), (0.400, 0.048), (0.392, 0.066), (0.372, 0.062))))
    return shape, [("secondary", sec), ("tertiary", ter)]


def u_support(view):
    f = F[view]
    jacket = U(torso(f, 0.470), sleeves(f, True), collar(f, "jacket"))
    trousers = legs(f, 0.452)
    shape = U(jacket, trousers)
    sec = U(yoke(f, 0.100), side_panel(f, 0.335, 0.28, 0.12, 0.47), sleeve_stripe(f, 0.022),
            thigh_pocket(f) if view == "front" else f.rect(0, 0, 0, 0))
    ter = f.rect(0.497, 0.044, 0.503, 0.47) if view == "front" else f.rect(0.40, 0.44, 0.60, 0.452)
    return shape, [("secondary", sec), ("tertiary", ter)]


# Zonas (u0, v0, u1, v1 normalizadas por vista). Frente: u < 0.5 é o lado direito do usuário.
Z_COMMON = {
    "front": {"team_symbol": (0.545, 0.105, 0.635, 0.150), "sponsor_chest": (0.355, 0.110, 0.460, 0.140),
              "sponsor_sleeve_r": (0.240, 0.125, 0.285, 0.160), "sponsor_sleeve_l": (0.715, 0.125, 0.760, 0.160)},
    "back": {"sponsor_back": (0.360, 0.120, 0.640, 0.185)},
}
UNIFORMS = [
    (1, "driver", "Piloto", "Driver", "macacão de competição", u_driver,
     {"front": {**Z_COMMON["front"], "sponsor_belt": (0.360, 0.430, 0.640, 0.458),
                "sponsor_leg_r": (0.330, 0.600, 0.440, 0.650), "sponsor_leg_l": (0.560, 0.600, 0.670, 0.650)},
      "back": {**Z_COMMON["back"], "sponsor_back_lower": (0.400, 0.380, 0.600, 0.420)}}),
    (2, "mechanic", "Mecânico", "Mechanic", "macacão operacional", u_mechanic,
     {"front": dict(Z_COMMON["front"]), "back": {**Z_COMMON["back"], "sponsor_back_lower": (0.400, 0.380, 0.600, 0.420)}}),
    (3, "engineer", "Engenheiro", "Engineer", "camisa técnica e calça", u_engineer,
     {"front": dict(Z_COMMON["front"]), "back": dict(Z_COMMON["back"])}),
    (4, "director", "Diretor", "Director", "polo institucional e calça", u_director,
     {"front": {"team_symbol": (0.545, 0.105, 0.635, 0.150), "sponsor_chest": (0.365, 0.115, 0.450, 0.137)},
      "back": {"sponsor_back": (0.400, 0.120, 0.600, 0.160)}}),
    (5, "support", "Equipe de apoio", "Support Crew", "uniforme operacional leve", u_support,
     {"front": {k: v for k, v in Z_COMMON["front"].items()}, "back": dict(Z_COMMON["back"])}),
]
# Cores de prévia do painel ART-005B (demonstrativas: azul, preto e branco)
PREVIEW = {"primary": "#15181D", "secondary": "#1F47D6", "tertiary": "#F2F2F2"}


def build(fn):
    shape_parts, layers = [], []
    for v in VIEWS:
        sh, ly = fn(v)
        shape_parts.append(sh)
        layers += [(s, g.intersection(sh)) for s, g in ly if not g.is_empty]
    shape = U(*shape_parts)
    merged = []
    for slot, g in layers:
        g = g.simplify(0.2)
        if g.is_empty:
            continue
        if merged and merged[-1][0] == slot:
            merged[-1] = (slot, U(merged[-1][1], g))
        else:
            merged.append((slot, g))
    return shape.simplify(0.2), merged


def zones_svg(zones, shape):
    fills = {"team_symbol": "#00FF00", "sponsor_chest": "#0000FF", "sponsor_back": "#00FFFF", "sponsor_back_lower": "#FF00FF",
             "sponsor_belt": "#FFFF00", "sponsor_leg_r": "#FF8000", "sponsor_leg_l": "#FF8000",
             "sponsor_sleeve_r": "#8000FF", "sponsor_sleeve_l": "#8000FF"}
    body = [f'<path id="shape" fill="#404040" fill-rule="evenodd" d="{to_path(shape)}"/>']
    for v in VIEWS:
        f = F[v]
        for z, (u0, v0, u1, v1) in zones[v].items():
            x0, y0 = f.pt(u0, v0)
            x1, y1 = f.pt(u1, v1)
            body.append(f'<rect id="{v}_{z}" x="{x0:.1f}" y="{y0:.1f}" width="{x1 - x0:.1f}" height="{y1 - y0:.1f}" fill="{fills[z]}"/>')
    return body


report = []
for n, key, pt_name, en_name, desc, fn, zones in UNIFORMS:
    base = f"uniform_{n:02d}_{key}"
    d = OUT / base
    d.mkdir(exist_ok=True)
    shape, layers = build(fn)
    title = f"Formula Empire Manager - uniforme {n:02d} {en_name} (atlas 2D preliminar)"
    (d / f"{base}.svg").write_text(layers_svg(S, title, layers, PREVIEW, shape=shape), encoding="utf-8")
    alpha = np.clip(np.rint(coverage(shape, S) * 255), 0, 255).astype(np.uint8)
    m = quantize(compose(layers, S))
    save_masks(d, base, m, S, alpha)
    r, _ = downsample(m, S // R)
    save_masks(d, base, r, R, downsample_alpha(alpha, S // R))
    recolor(m, PREVIEW, alpha).save(d / f"{base}_preview_{S}.png", optimize=True)
    a = alpha.astype(np.float64) / 255
    tot = a.sum()
    cov = {k: round(float((m[..., i].astype(np.float64) / 255 * a).sum() / tot * 100), 2) for i, k in enumerate(SLOTS)}
    zsvg = d / f"{base}_zones.svg"
    zsvg.write_text(svg_doc(S, f"Formula Empire Manager - zonas do uniforme {n:02d} (preliminar)", zones_svg(zones, shape)),
                    encoding="utf-8")
    for size in (S, R):
        subprocess.run(["rsvg-convert", "-w", str(size), "-h", str(size), "-o", str(d / f"{base}_zones_{size}.png"),
                        str(zsvg)], check=True)
    report.append({"n": n, "key": key, "base": base, "namePtBr": pt_name, "nameEn": en_name, "garment": desc,
                   "coveragePctOfGarment": cov, "garmentAreaPctOfAtlas": round(tot / (S * S) * 100, 2), "zones": zones})
    print(base, cov, flush=True)

(OUT / "p1_uniforms_report.json").write_text(json.dumps(
    {"uniforms": report, "views": VIEWS, "masterSize": S, "runtimeSize": R, "previewColors": PREVIEW,
     "maskColors": MASK_COLORS}, indent=2, ensure_ascii=False))
print("ok", len(report))
