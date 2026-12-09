#!/usr/bin/env python3
"""PROD-003 R1: propostas de revisão (não oficiais).

- 03, 04, 20, 21: versões simplificadas redesenhadas em geometria limpa sobre o desenho aprovado.
- 16, 18: três alternativas originais para cada um.

Uso: p5_r1_designs.py <saida_dir>
Gera, para cada proposta, <saida>/<base>/<base>.svg, PNG 256/512/2048 e máscaras 256/512/2048.
Coordenadas de construção no espaço 1024 do símbolo oficial; a saída é normalizada como no oficial
(maior lado 860 unidades, centrado no quadro 1024).
"""
import json
import math
import subprocess
import sys
from pathlib import Path

from shapely import affinity
from shapely.geometry import MultiPolygon, Polygon, box
from shapely.ops import unary_union

OUT = Path(sys.argv[1])
CANVAS, CONTENT = 1024, 860
SIZES = [256, 512, 2048]
MASK = {"primary": "#FF0000", "secondary": "#00FF00"}


# ------------------------------------------------------------------ primitivas
def P(*pts):
    return Polygon(pts).buffer(0)


def soft(g, r=6):
    """Arredonda levemente os cantos côncavos e convexos (acabamento)."""
    return g.buffer(r, join_style="round").buffer(-2 * r, join_style="round").buffer(r, join_style="round")


def vesica(cx, cy, length, width, angle_deg, n=24):
    """Folha: dois arcos simétricos, pontas em (±length/2, 0), girada em angle_deg."""
    h = length / 2
    w = width / 2
    # círculo que passa pelas pontas e pelo ponto (0, w)
    R = (h * h + w * w) / (2 * w)
    pts = []
    for sgn in (1, -1):
        for i in range(n + 1):
            t = -h + 2 * h * i / n if sgn == 1 else h - 2 * h * i / n
            y = math.sqrt(max(R * R - t * t, 0)) - (R - w)
            pts.append((t, sgn * y))
    leaf = Polygon(pts).buffer(0)
    leaf = affinity.rotate(leaf, angle_deg, origin=(0, 0))
    return affinity.translate(leaf, cx, cy)


def star(cx, cy, R, r, rot=-90, n=5):
    pts = []
    for i in range(2 * n):
        a = math.radians(rot + i * 180 / n)
        rr = R if i % 2 == 0 else r
        pts.append((cx + rr * math.cos(a), cy + rr * math.sin(a)))
    return Polygon(pts)


def ngon(cx, cy, R, n, rot=-90):
    return Polygon([(cx + R * math.cos(math.radians(rot + 360 * i / n)),
                     cy + R * math.sin(math.radians(rot + 360 * i / n))) for i in range(n)])


def para(x, y, w, h, slant):
    """Paralelogramo: base inferior em (x, y+h) .. (x+w, y+h), topo deslocado slant para a direita."""
    return Polygon([(x, y + h), (x + w, y + h), (x + w + slant, y), (x + slant, y)])


def mirror_x(g, cx=512):
    return affinity.scale(g, xfact=-1, yfact=1, origin=(cx, 0))


# ------------------------------------------------------------------ 03 lobo simplificado
def wolf_s():
    head = P((672, 186), (654, 262), (642, 330), (705, 362), (792, 418), (818, 470), (872, 518),
             (938, 552), (982, 592), (958, 640), (902, 680), (822, 716), (742, 694), (668, 700),
             (628, 742), (672, 900), (590, 862), (520, 800), (476, 735), (468, 650), (512, 560),
             (548, 470), (532, 410), (470, 372), (380, 372), (228, 396), (330, 330), (440, 300),
             (560, 236))
    # crina: três pontas largas ligadas à cabeça (alto, meio, baixo), com entalhes em vez de peças soltas
    mid = P((540, 440), (520, 540), (420, 560), (300, 575), (125, 612), (250, 500), (400, 440))
    low = P((500, 600), (470, 700), (420, 760), (372, 842), (320, 760), (330, 680), (420, 610))
    solid = unary_union([head, mid, low])
    notch1 = P((548, 425), (300, 452), (250, 470), (520, 470))  # separa a ponta de cima da do meio
    notch2 = P((520, 585), (330, 600), (300, 625), (460, 625))  # separa a ponta do meio da de baixo
    eye = P((652, 450), (716, 450), (776, 476), (770, 520), (700, 512))
    mouth = P((772, 620), (914, 596), (902, 626), (852, 648), (790, 648))
    ear = P((624, 262), (602, 330), (568, 404), (548, 400), (592, 300))
    return {"primary": soft(solid.difference(unary_union([notch1, notch2, eye, mouth, ear])))}


# ------------------------------------------------------------------ 04 pantera simplificada
def panther_s():
    head = P((84, 628), (180, 500), (290, 420), (360, 398), (330, 330), (322, 270), (430, 262),
             (520, 288), (650, 288), (762, 318), (792, 360), (900, 402), (946, 446), (938, 488),
             (906, 528), (862, 548), (832, 606), (812, 552), (752, 528), (700, 572), (694, 632),
             (722, 672), (778, 664), (812, 622), (820, 690), (790, 750), (720, 800), (662, 790),
             (600, 712), (500, 662), (420, 644), (222, 646), (300, 604), (440, 600), (470, 560),
             (440, 470), (360, 470), (250, 540))
    eye = P((668, 410), (740, 414), (796, 432), (770, 462), (722, 458))
    ear = P((410, 342), (540, 372), (600, 364), (560, 406), (470, 412))
    return {"primary": soft(head.difference(unary_union([eye, ear])))}


# ------------------------------------------------------------------ 20 escudo alado simplificado
def winged_shield_s():
    outer = P((512, 282), (600, 336), (700, 362), (700, 560), (650, 650), (512, 742), (374, 650),
              (324, 560), (324, 362), (424, 336))
    inner = outer.buffer(-64, join_style="mitre")
    shield = outer.difference(inner)
    st = star(512, 522, 118, 48)
    wing_top = P((60, 398), (300, 398), (300, 470), (128, 470))
    wing_low = P((150, 514), (300, 514), (300, 584), (214, 584))
    wings = unary_union([wing_top, wing_low])
    solid = unary_union([shield, st, wings, mirror_x(wings)])
    return {"primary": soft(solid, 4)}


# ------------------------------------------------------------------ 21 louros com estrela simplificado
def laurel_s():
    from shapely.geometry import LineString
    st = star(512, 470, 190, 80)
    cx, cy, R = 512, 490, 350
    parts = []
    # ramo esquerdo cresce de baixo (ângulo 100°) para cima (ângulo 226°); tela com y para baixo
    stem_angles = [a / 2 for a in range(200, 454, 4)]
    stem = LineString([(cx + R * math.cos(math.radians(a)), cy + R * math.sin(math.radians(a)))
                       for a in stem_angles]).buffer(24, cap_style="round")
    parts.append(stem)
    for i, ang in enumerate([118, 144, 170, 196, 220]):
        a = math.radians(ang)
        tx, ty = -math.sin(a), math.cos(a)  # tangente no sentido do crescimento
        nx, ny = math.cos(a), math.sin(a)   # normal para fora
        side = 1 if i % 2 == 0 else -1
        off = 46 * side
        x, y = cx + R * nx + off * nx, cy + R * ny + off * ny
        theta = math.degrees(math.atan2(ty, tx)) + (-32 if side == 1 else 32)
        parts.append(vesica(x, y, 200, 66, theta, n=20))
    # folha terminal, na ponta do ramo
    a = math.radians(228)
    tx, ty = -math.sin(a), math.cos(a)
    parts.append(vesica(cx + R * math.cos(a) + 70 * tx, cy + R * math.sin(a) + 70 * ty,
                        180, 62, math.degrees(math.atan2(ty, tx)), n=20))
    branch = unary_union(parts)
    solid = unary_union([st, branch, mirror_x(branch)])
    return {"primary": soft(solid, 4)}


# ------------------------------------------------------------------ 16 alternativas
def bars_a():
    """16-A Barras em ascensão: três barras inclinadas de alturas crescentes; a última na cor secundária."""
    b1 = para(180, 560, 120, 240, 90)
    b2 = para(360, 420, 120, 380, 140)
    b3 = para(540, 230, 140, 570, 210)
    return {"primary": unary_union([b1, b2]), "secondary": b3}


def bars_b():
    """16-B Rastro em degraus: três barras inclinadas iguais deslocadas em diagonal; a da frente secundária."""
    bars = []
    for i, w in enumerate([110, 150, 190]):
        x = 150 + i * 230
        y = 520 - i * 140
        bars.append(para(x, y, w, 300, 150))
    return {"primary": unary_union(bars[:2]), "secondary": bars[2]}


def bars_c():
    """16-C Chevron duplo inclinado: dois chevrons espessos para a direita; o da frente secundário."""
    def chevron(x0):
        return P((x0, 250), (x0 + 150, 250), (x0 + 330, 512), (x0 + 150, 774), (x0, 774), (x0 + 180, 512))
    return {"primary": chevron(170), "secondary": chevron(450)}


# ------------------------------------------------------------------ 18 alternativas
def delta_a():
    """18-A Asa delta: planta de jato em delta; fuselagem central na cor secundária."""
    wing = P((512, 180), (880, 800), (680, 760), (512, 820), (344, 760), (144, 800))
    fus = P((512, 150), (566, 330), (566, 820), (512, 880), (458, 820), (458, 330))
    gap = fus.buffer(52, join_style="mitre")
    return {"primary": wing.difference(gap), "secondary": fus}


def delta_b():
    """18-B Delta em camadas: triângulo dividido em três faixas horizontais; a ponta na cor secundária."""
    tri = P((512, 170), (880, 830), (144, 830))
    top = tri.intersection(box(0, 0, 1024, 400))
    mid = tri.intersection(box(0, 460, 1024, 620))
    low = tri.intersection(box(0, 680, 1024, 830))
    return {"primary": unary_union([mid, low]), "secondary": top}


def delta_c():
    """18-C Hexágono com seta: anel hexagonal na cor primária, seta para cima na secundária."""
    hexo = ngon(512, 512, 380, 6, rot=-90)
    ring = hexo.difference(hexo.buffer(-70, join_style="mitre"))
    arrow = P((512, 250), (700, 500), (590, 500), (590, 760), (434, 760), (434, 500), (324, 500))
    return {"primary": ring, "secondary": arrow}


DESIGNS = [
    # base, função, metadados
    ("team_symbol_03_wolf_r1s", wolf_s, {"of": 3, "kind": "simplificada", "namePtBr": "Lobo (simplificado)", "colors": {"primary": "#A9BBCA"}}),
    ("team_symbol_04_panther_r1s", panther_s, {"of": 4, "kind": "simplificada", "namePtBr": "Pantera (simplificada)", "colors": {"primary": "#F42C2B"}}),
    ("team_symbol_20_winged_star_shield_r1s", winged_shield_s, {"of": 20, "kind": "simplificada", "namePtBr": "Escudo alado com estrela (simplificado)", "colors": {"primary": "#F5C337"}}),
    ("team_symbol_21_laurel_star_r1s", laurel_s, {"of": 21, "kind": "simplificada", "namePtBr": "Louros com estrela (simplificado)", "colors": {"primary": "#F2F2F1"}}),
    ("team_symbol_16_slanted_bars_r1a", bars_a, {"of": 16, "kind": "alternativa", "namePtBr": "Barras em ascensão", "colors": {"primary": "#F4F4F4", "secondary": "#F30303"}}),
    ("team_symbol_16_slanted_bars_r1b", bars_b, {"of": 16, "kind": "alternativa", "namePtBr": "Rastro em degraus", "colors": {"primary": "#F4F4F4", "secondary": "#F30303"}}),
    ("team_symbol_16_slanted_bars_r1c", bars_c, {"of": 16, "kind": "alternativa", "namePtBr": "Chevron duplo", "colors": {"primary": "#F4F4F4", "secondary": "#F30303"}}),
    ("team_symbol_18_delta_arrow_r1a", delta_a, {"of": 18, "kind": "alternativa", "namePtBr": "Asa delta", "colors": {"primary": "#E9E8E9", "secondary": "#01ACF8"}}),
    ("team_symbol_18_delta_arrow_r1b", delta_b, {"of": 18, "kind": "alternativa", "namePtBr": "Delta em camadas", "colors": {"primary": "#E9E8E9", "secondary": "#01ACF8"}}),
    ("team_symbol_18_delta_arrow_r1c", delta_c, {"of": 18, "kind": "alternativa", "namePtBr": "Hexágono com seta", "colors": {"primary": "#E9E8E9", "secondary": "#01ACF8"}}),
]


def to_path(g):
    polys = [g] if isinstance(g, Polygon) else list(g.geoms)
    parts = []
    for p in polys:
        for ring in [p.exterior, *p.interiors]:
            c = list(ring.coords)[:-1]
            parts.append("M" + " L".join(f"{x:.1f} {y:.1f}" for x, y in c) + " Z")
    return " ".join(parts)


def normalize(slots):
    allg = unary_union(list(slots.values()))
    x0, y0, x1, y1 = allg.bounds
    s = CONTENT / max(x1 - x0, y1 - y0)
    cx, cy = (x0 + x1) / 2, (y0 + y1) / 2
    out = {}
    for k, g in slots.items():
        g = affinity.translate(g, -cx, -cy)
        g = affinity.scale(g, s, s, origin=(0, 0))
        out[k] = affinity.translate(g, CANVAS / 2, CANVAS / 2).simplify(0.4)
    return out


def svg_text(base, title, slots, colors, mask=False):
    out = [f'<svg xmlns="http://www.w3.org/2000/svg" viewBox="0 0 {CANVAS} {CANVAS}" width="{CANVAS}" height="{CANVAS}">',
           f"<title>{title}</title>", '<g id="symbol">']
    for k in ("primary", "secondary"):
        if k in slots:
            fill = MASK[k] if mask else colors[k]
            out.append(f'<path id="slot_{k}" fill="{fill}" fill-rule="evenodd" d="{to_path(slots[k])}"/>')
    out.append("</g></svg>")
    return "\n".join(out) + "\n"


def render(svg_path, png_path, size):
    subprocess.run(["rsvg-convert", "-w", str(size), "-h", str(size), "-o", str(png_path), str(svg_path)], check=True)


report = []
for base, fn, meta in DESIGNS:
    slots = normalize(fn())
    d = OUT / base
    d.mkdir(parents=True, exist_ok=True)
    title = f"Formula Empire Manager - PROPOSTA R1 (nao oficial) - {meta['namePtBr']}"
    (d / f"{base}.svg").write_text(svg_text(base, title, slots, meta["colors"]), encoding="utf-8")
    msvg = d / f"_{base}_mask.svg"
    msvg.write_text(svg_text(base, title, slots, meta["colors"], mask=True), encoding="utf-8")
    for s in SIZES:
        render(d / f"{base}.svg", d / f"{base}_{s}.png", s)
        render(msvg, d / f"{base}_mask_{s}.png", s)
    msvg.unlink()
    report.append({"base": base, **meta, "slots": list(slots)})
(OUT / "r1_designs.json").write_text(json.dumps(report, indent=2, ensure_ascii=False), encoding="utf-8")
print("ok", len(report))
