# VIS-LAB-002 — Fonte editável dos monopostos experimentais (Blender/bpy 5.3).
#
# EXPERIMENTAL. Não é ativo de produção nem modelo definitivo. Geometria
# original, procedural e paramétrica, construída a partir das proporções e da
# hierarquia visual dos conceitos aprovados ART-004A (Bronze, Silver, Gold).
# Nenhuma malha, marca ou desenho de terceiros foi copiado.
#
# Uso (fora do Godot, com o módulo bpy do Blender 5.3):
#   python build_cars.py <saida_glb> <saida_blend> <saida_evidencias> <mascaras_prod004>
#
# Referencial de construção (antes da exportação): X para a frente (bico em +X),
# Y para a esquerda do piloto, Z para cima, metros, chão em z = 0, origem entre
# os eixos. Na exportação o carro é girado para a convenção glTF: bico em +Z,
# esquerda em +X, Y para cima.
#
# Três materiais por carro (poucas chamadas de desenho no Android):
#   car_livery  carroceria pintável; UV no atlas de 3 faixas da PROD-004
#   car_accent  peças de cor única da equipe (placas laterais, halo, espelhos)
#   car_trim    carbono, borracha, aro, etc.; UV em amostras de uma paleta 64x64
import json
import math
import os
import sys

import bpy  # precisa vir antes de bmesh
import bmesh
from mathutils import Matrix, Vector

# --------------------------------------------------------------------------
# Constantes
# --------------------------------------------------------------------------

MAT_LIVERY, MAT_ACCENT, MAT_TRIM = 0, 1, 2
MAT_NAMES = ["car_livery", "car_accent", "car_trim"]

# Paleta da peça "trim": 4 x 4 células de 16 px numa textura de 64 px.
# nome: (índice, cor sRGB, rugosidade, metálico)
TRIM = {
	"carbon": (0, (0.10, 0.10, 0.11), 0.45, 0.0),
	"rubber": (1, (0.05, 0.05, 0.05), 0.90, 0.0),
	"rim": (2, (0.58, 0.59, 0.61), 0.35, 1.0),
	"steel": (3, (0.36, 0.37, 0.39), 0.40, 1.0),
	"black": (4, (0.02, 0.02, 0.02), 0.60, 0.0),
	"helmet": (5, (0.92, 0.92, 0.92), 0.30, 0.0),
	"visor": (6, (0.03, 0.04, 0.06), 0.10, 0.2),
	"mirror": (7, (0.70, 0.75, 0.80), 0.05, 1.0),
}
TRIM_CELLS = 4
TRIM_SIZE = 64

# Códigos de UV por face (camada int do bmesh)
UV_LIVERY = -1
UV_ACCENT = -2
# >= 0: índice da amostra da paleta trim

BAND_LEFT, BAND_TOP, BAND_RIGHT = 0, 1, 2
BAND_NAMES = ["left", "top", "right"]


# --------------------------------------------------------------------------
# Especificação das categorias. Valores em "unidades Gold" (metros antes do
# fator visual s). s vem da escala visual do ART-004A revisado (PROD-004 §6):
# Bronze 0,83, Silver 0,93, Gold 1,0. Não são dimensões homologadas.
# --------------------------------------------------------------------------

def spec(category):
	if category == "bronze":
		return {
			"id": "empire_bronze", "label": "Empire Bronze", "game_category": "F3000",
			"s": 0.83, "nose_x": 2.40, "tail_x": -2.10, "xf": 1.62, "xr": -1.55,
			"track_f": 0.74, "track_r": 0.72,
			"tyre_f": (0.33, 0.27), "tyre_r": (0.345, 0.35), "rim_ratio": 0.52,
			"wheel_segments": 16,
			"mono_width": 1.04, "mono_round": 0.80, "nose_blunt": 1.35, "nose_lift": 0.04,
			"pod": {"style": "box", "under": 1.0, "p": 5.0, "x0": 0.75, "x1": -1.20,
					"yc": 0.47, "a": 0.16, "zt": 0.44, "zb": 0.09},
			"airbox": {"triangle": True, "x0": -0.24, "top": 1.00, "a": 0.085, "x1": -1.35},
			"tcam": False, "halo": False, "fin": False, "bargeboards": 0, "floor_fins": 0,
			"fwing": {"elements": 2, "span": 0.86, "stations": 3, "curl": 0.0, "sweep": 0.0,
					  "endplate": "flat"},
			"rwing": {"span": 0.46, "z": 0.84, "beam": False, "pylon": "straight",
					  "endplate": "tall_flat"},
			"strut": 0.024, "front_wing_nose_join": True,
		}
	if category == "silver":
		return {
			"id": "empire_silver", "label": "Empire Silver", "game_category": "F2000",
			"s": 0.93, "nose_x": 2.62, "tail_x": -2.25, "xf": 1.75, "xr": -1.72,
			"track_f": 0.78, "track_r": 0.76,
			"tyre_f": (0.35, 0.29), "tyre_r": (0.355, 0.38), "rim_ratio": 0.64,
			"wheel_segments": 18,
			"mono_width": 1.0, "mono_round": 0.90, "nose_blunt": 1.2, "nose_lift": 0.035,
			"pod": {"style": "undercut", "under": 0.72, "p": 3.2, "x0": 0.78, "x1": -1.38,
					"yc": 0.50, "a": 0.19, "zt": 0.52, "zb": 0.09},
			"airbox": {"triangle": False, "x0": -0.22, "top": 0.97, "a": 0.11, "x1": -1.55},
			"tcam": True, "halo": True, "fin": False, "bargeboards": 1, "floor_fins": 2,
			"fwing": {"elements": 3, "span": 0.92, "stations": 6, "curl": 0.012, "sweep": 0.05,
					  "endplate": "cut"},
			"rwing": {"span": 0.50, "z": 0.82, "beam": False, "pylon": "swan",
					  "endplate": "cut"},
			"strut": 0.019, "front_wing_nose_join": True,
		}
	if category == "gold":
		return {
			"id": "empire_gold", "label": "Empire Gold", "game_category": "F1000",
			"s": 1.0, "nose_x": 2.68, "tail_x": -2.30, "xf": 1.80, "xr": -1.80,
			"track_f": 0.80, "track_r": 0.78,
			"tyre_f": (0.36, 0.30), "tyre_r": (0.36, 0.40), "rim_ratio": 0.66,
			"wheel_segments": 20,
			"mono_width": 0.97, "mono_round": 1.1, "nose_blunt": 0.82, "nose_lift": -0.035,
			"pod": {"style": "undercut", "under": 0.36, "p": 3.0, "x0": 0.80, "x1": -1.42,
					"yc": 0.52, "a": 0.20, "zt": 0.55, "zb": 0.09},
			"airbox": {"triangle": False, "x0": -0.22, "top": 0.97, "a": 0.12, "x1": -1.62},
			"tcam": True, "halo": True, "fin": True, "bargeboards": 2, "floor_fins": 4,
			"fwing": {"elements": 4, "span": 0.95, "stations": 10, "curl": 0.022, "sweep": 0.11,
					  "endplate": "sculpted"},
			"rwing": {"span": 0.50, "z": 0.80, "beam": True, "pylon": "swan",
					  "endplate": "sculpted"},
			"strut": 0.017, "front_wing_nose_join": True,
		}
	raise ValueError(category)


# --------------------------------------------------------------------------
# Construtor de malha (bmesh no referencial de construção)
# --------------------------------------------------------------------------

class Part:
	"""Uma peça modular: bmesh próprio, material e código de UV por face."""

	def __init__(self, name):
		self.name = name
		self.bm = bmesh.new()
		self.uvcode = self.bm.faces.layers.int.new("uvcode")

	def vert(self, p):
		return self.bm.verts.new((p[0], p[1], p[2]))

	def face(self, verts, mat, uvcode):
		f = self.bm.faces.new(verts)
		f.material_index = mat
		f[self.uvcode] = uvcode
		return f


def code_for(mat, swatch=None):
	if mat == MAT_LIVERY:
		return UV_LIVERY
	if mat == MAT_ACCENT:
		return UV_ACCENT
	return TRIM[swatch][0]


def loft(part, rings, mat, swatch=None, wrap=False, cap_start=None, cap_end=None,
		 face_override=None):
	"""Liga anéis 3D (mesma contagem) com quadriláteros. cap_* = (mat, swatch) ou
	"point" (leque até o centroide). face_override(i_ring, j) -> (mat, swatch)."""
	vr = [[part.vert(p) for p in ring] for ring in rings]
	n = len(rings[0])
	count = len(rings) if wrap else len(rings) - 1
	for i in range(count):
		a, b = vr[i], vr[(i + 1) % len(rings)]
		for j in range(n):
			k = (j + 1) % n
			m, sw = mat, swatch
			if face_override is not None:
				ov = face_override(i, j)
				if ov is not None:
					m, sw = ov
			part.face([a[j], a[k], b[k], b[j]], m, code_for(m, sw))
	for ring_v, cap in ((vr[0], cap_start), (vr[-1], cap_end)):
		if cap is None:
			continue
		if cap == "point":
			c = Vector((0, 0, 0))
			for v in ring_v:
				c += v.co
			c /= len(ring_v)
			cv = part.vert(c)
			for j in range(n):
				part.face([ring_v[j], ring_v[(j + 1) % n], cv], mat, code_for(mat, swatch))
		else:
			m, sw = cap
			part.face(list(ring_v), m, code_for(m, sw))
	return vr


def sym_ring(x, a, zt, zb, zm, pt, pb, n, under=1.0, dip=0.0):
	"""Anel simétrico em X fixo: meia seção esquerda do topo ao fundo, espelhada.
	Superelipse com expoentes pt (topo) e pb (fundo). dip rebaixa o ponto do topo."""
	half = []
	for i in range(n + 1):
		t = math.pi / 2 - math.pi * i / n
		c, s = math.cos(t), math.sin(t)
		if s >= 0:
			y = a * abs(c) ** (2.0 / pt)
			z = zm + (zt - zm) * abs(s) ** (2.0 / pt)
		else:
			y = a * abs(c) ** (2.0 / pb) * under
			z = zm - (zm - zb) * abs(s) ** (2.0 / pb)
		half.append((y, z))
	if dip:
		y0, z0 = half[0]
		half[0] = (y0, z0 - dip)
	ring = [(x, y, z) for y, z in half]
	ring += [(x, -y, z) for y, z in reversed(half[1:-1])]
	return ring


def pod_ring(x, yc, a, zt, zb, zm, p, n, under):
	"""Anel do sidepod esquerdo (centrado em yc). under estreita o quadrante
	externo inferior (rebaixo, 'undercut')."""
	ring = []
	for i in range(2 * n):
		t = math.pi / 2 - 2 * math.pi * i / (2 * n)
		c, s = math.cos(t), math.sin(t)
		k = under if (c > 1e-6 and s < -1e-6) else 1.0
		y = yc + a * math.copysign(abs(c) ** (2.0 / p), c) * k
		if s >= 0:
			z = zm + (zt - zm) * abs(s) ** (2.0 / p)
		else:
			z = zm - (zm - zb) * abs(s) ** (2.0 / p)
		ring.append((x, y, z))
	return ring


def mirror_rings(rings):
	return [[(p[0], -p[1], p[2]) for p in r] for r in rings]


def prism_xz(part, poly, y0, thick, mat, swatch=None):
	"""Placa: polígono no plano XZ extrudado em Y (de y0 a y0+thick)."""
	r0 = [(x, y0, z) for x, z in poly]
	r1 = [(x, y0 + thick, z) for x, z in poly]
	loft(part, [r0, r1], mat, swatch, cap_start=(mat, swatch), cap_end=(mat, swatch))


def prism_xy(part, poly, z0, thick, mat, swatch=None):
	"""Placa horizontal: polígono no plano XY extrudado em Z."""
	r0 = [(x, y, z0) for x, y in poly]
	r1 = [(x, y, z0 + thick) for x, y in poly]
	loft(part, [r0, r1], mat, swatch, cap_start=(mat, swatch), cap_end=(mat, swatch))


def tube(part, path, radius, sides, mat, swatch=None, caps=True):
	"""Tubo ao longo de uma polilinha (moldura por transporte paralelo simples)."""
	rings = []
	prev_n = None
	for i, p in enumerate(path):
		p = Vector(p)
		if i == 0:
			t = Vector(path[1]) - p
		elif i == len(path) - 1:
			t = p - Vector(path[-2])
		else:
			t = Vector(path[i + 1]) - Vector(path[i - 1])
		t.normalize()
		if prev_n is None:
			ref = Vector((0, 0, 1)) if abs(t.z) < 0.9 else Vector((1, 0, 0))
			nrm = (ref - t * ref.dot(t)).normalized()
		else:
			nrm = (prev_n - t * prev_n.dot(t)).normalized()
		prev_n = nrm
		bin_ = t.cross(nrm)
		ring = []
		for k in range(sides):
			ang = 2 * math.pi * k / sides
			ring.append(tuple(p + radius * (math.cos(ang) * nrm + math.sin(ang) * bin_)))
		rings.append(ring)
	cap = (mat, swatch) if caps else None
	loft(part, rings, mat, swatch, cap_start=cap, cap_end=cap)


def airfoil_rings(stations, thick=0.10):
	"""Elemento de asa. stations: lista de (y, x_le, z_le, corda, ângulo_graus).
	Ângulo positivo: bordo de fuga acima do bordo de ataque (asa invertida)."""
	prof = [(0.0, 0.0), (0.12, 0.55), (0.45, 0.70), (1.0, 0.10), (1.0, -0.05),
			(0.45, -0.25), (0.12, -0.30)]
	rings = []
	for y, x_le, z_le, chord, ang in stations:
		a = math.radians(ang)
		ring = []
		for s_, t_ in prof:
			xs = s_ * chord
			zs = t_ * chord * thick
			x = x_le - xs * math.cos(a) + zs * math.sin(a)
			z = z_le + xs * math.sin(a) + zs * math.cos(a)
			ring.append((x, y, z))
		rings.append(ring)
	return rings


# --------------------------------------------------------------------------
# Peças
# --------------------------------------------------------------------------

def build_monocoque(P):
	"""Monocoque, bico e cobertura do motor numa só peça pintável."""
	part = Part("body_monocoque")
	xn, xt = P["nose_x"], P["tail_x"]
	w, rnd, blunt, lift = P["mono_width"], P["mono_round"], P["nose_blunt"], P["nose_lift"]
	# Gabarito normalizado: (t ao longo do carro 0 = bico .. 1 = cauda, meia largura,
	# z topo, z fundo, z da largura máxima, expoente topo, expoente fundo)
	tpl = [
		(0.000, 0.050, 0.26, 0.17, 0.21, 2.2, 2.2),
		(0.035, 0.080, 0.30, 0.16, 0.22, 2.5, 2.5),
		(0.095, 0.110, 0.37, 0.15, 0.24, 2.6, 2.6),
		(0.165, 0.150, 0.46, 0.13, 0.27, 2.8, 2.8),
		(0.245, 0.210, 0.55, 0.10, 0.30, 3.0, 3.0),
		(0.325, 0.270, 0.62, 0.07, 0.33, 3.2, 3.5),
		(0.405, 0.320, 0.66, 0.05, 0.33, 3.5, 4.0),
		(0.455, 0.340, 0.64, 0.05, 0.33, 3.5, 4.0),
		(0.525, 0.360, 0.62, 0.05, 0.33, 3.5, 4.0),
		(0.595, 0.380, 0.64, 0.05, 0.33, 3.5, 4.0),
		(0.675, 0.340, 0.66, 0.05, 0.34, 3.2, 4.0),
		(0.765, 0.270, 0.60, 0.06, 0.32, 3.0, 3.5),
		(0.855, 0.190, 0.50, 0.08, 0.29, 2.8, 3.0),
		(0.935, 0.130, 0.40, 0.12, 0.26, 2.6, 2.8),
		(1.000, 0.090, 0.32, 0.15, 0.24, 2.4, 2.4),
	]
	n = 7
	rings = []
	cockpit = (7, 9)  # anéis entre os quais fica a abertura do cockpit
	for i, (t, a, zt, zb, zm, pt, pb) in enumerate(tpl):
		x = xn + (xt - xn) * t
		nose_k = max(0.0, 1.0 - t / 0.3)  # influência no bico
		a2 = a * w * (1.0 + (blunt - 1.0) * nose_k)
		zt2 = zt + lift * nose_k
		dip = 0.07 if i == 8 else (0.03 if i in cockpit else 0.0)
		rings.append(sym_ring(x, a2, zt2, zb, zm, pt * rnd, pb * rnd, n, dip=dip))

	ring_len = 2 * n

	def override(i, j):
		# faces do topo (as duas que tocam o ponto central) entre os anéis do cockpit
		if cockpit[0] <= i < cockpit[1] and j in (0, ring_len - 1):
			return (MAT_TRIM, "black")
		return None

	loft(part, rings, MAT_LIVERY, cap_start="point", cap_end=(MAT_TRIM, "carbon"),
		 face_override=override)
	return part


def build_sidepods(P):
	parts = []
	pd = P["pod"]
	n = 6
	tpl = [  # (t de x0 a x1, fator yc, fator a, fator zt)
		(0.00, 1.00, 0.95, 1.00),
		(0.12, 1.02, 1.05, 1.00),
		(0.32, 1.00, 1.05, 0.95),
		(0.56, 0.92, 0.90, 0.86),
		(0.80, 0.77, 0.65, 0.74),
		(1.00, 0.60, 0.36, 0.60),
	]
	if pd["style"] == "box":  # Bronze: caixa longa e reta, pouco afunilamento
		tpl = [(0.00, 1.00, 1.0, 1.0), (0.10, 1.00, 1.0, 1.0), (0.55, 1.00, 1.0, 0.97),
			   (0.85, 0.90, 0.80, 0.85), (1.00, 0.78, 0.55, 0.72)]
	rings = []
	for t, kyc, ka, kzt in tpl:
		x = pd["x0"] + (pd["x1"] - pd["x0"]) * t
		zt = pd["zt"] * kzt
		zb = pd["zb"]
		zm = zb + (zt - zb) * 0.55
		rings.append(pod_ring(x, pd["yc"] * kyc, pd["a"] * ka, zt, zb, zm, pd["p"], n, pd["under"]))
	for side, rr in (("l", rings), ("r", mirror_rings(rings))):
		part = Part("body_sidepod_" + side)
		loft(part, rr, MAT_LIVERY, cap_start=(MAT_TRIM, "black"), cap_end=(MAT_LIVERY, None))
		parts.append(part)
	return parts


def build_airbox(P):
	ab = P["airbox"]
	part = Part("body_airbox")
	n = 5
	if ab["triangle"]:  # Bronze: arco de proteção alto e triangular
		tpl = [(0.0, 1.0, 1.00, 1.6), (0.10, 1.05, 1.0, 1.6), (0.40, 0.95, 0.88, 1.8),
			   (0.75, 0.70, 0.74, 2.0), (1.0, 0.45, 0.66, 2.0)]
	else:
		tpl = [(0.0, 0.85, 1.00, 2.5), (0.12, 1.0, 1.0, 2.5), (0.38, 1.0, 0.93, 2.5),
			   (0.68, 0.75, 0.80, 2.5), (1.0, 0.42, 0.64, 2.5)]
	rings = []
	for t, ka, kt, p in tpl:
		x = ab["x0"] + (ab["x1"] - ab["x0"]) * t
		zt = ab["top"] * kt
		rings.append(sym_ring(x, ab["a"] * ka, zt, 0.52, 0.52 + (zt - 0.52) * 0.45, p, 2.0, n))
	loft(part, rings, MAT_LIVERY, cap_start=(MAT_TRIM, "black"), cap_end="point")
	return part


def build_floor(P):
	part = Part("floor")
	xn, xt, xf = P["nose_x"], P["tail_x"], P["xf"]
	half = [(xf - 0.45, 0.28), (xf - 0.85, 0.62), (xf - 1.05, 0.70), (P["xr"] + 0.45, 0.70),
			(P["xr"] + 0.05, 0.55), (xt + 0.05, 0.48)]
	poly = half + [(x, -y) for x, y in reversed(half)]
	prism_xy(part, poly, 0.03, 0.025, MAT_TRIM, "carbon")
	for i in range(P["floor_fins"]):
		x = P["xr"] + 0.55 + 0.32 * i
		for sgn in (1, -1):
			prism_xz(part, [(x, 0.055), (x - 0.16, 0.055), (x - 0.16, 0.14), (x, 0.10)],
					 sgn * 0.70 - (0.012 if sgn > 0 else 0.0), 0.012, MAT_TRIM, "carbon")
	for i in range(P["bargeboards"]):
		y = 0.42 + 0.12 * i
		x0 = P["pod"]["x0"] + 0.28
		for sgn in (1, -1):
			prism_xz(part, [(x0, 0.055), (x0 - 0.30, 0.055), (x0 - 0.30, 0.30), (x0 - 0.05, 0.24)],
					 sgn * y - (0.012 if sgn > 0 else 0.0), 0.012, MAT_TRIM, "carbon")
	return part


def endplate_poly(style, x_front, x_back, z0, z1):
	L = x_front - x_back
	H = z1 - z0
	if style == "flat":
		return [(x_front, z0), (x_back, z0), (x_back, z0 + H * 0.92), (x_back + L * 0.45, z1),
				(x_front, z0 + H * 0.55)]
	if style == "cut":
		return [(x_front, z0), (x_back, z0), (x_back, z0 + H * 0.70), (x_back + L * 0.30, z1),
				(x_front - L * 0.30, z1), (x_front, z0 + H * 0.45)]
	if style == "tall_flat":
		return [(x_front, z0), (x_back, z0), (x_back, z1), (x_front, z1)]
	# sculpted
	return [(x_front, z0), (x_back + L * 0.15, z0), (x_back, z0 + H * 0.30), (x_back, z0 + H * 0.80),
			(x_back + L * 0.25, z1), (x_front - L * 0.35, z1), (x_front - L * 0.10, z0 + H * 0.80),
			(x_front, z0 + H * 0.40)]


def build_front_wing(P):
	fw = P["fwing"]
	part = Part("front_wing")
	S = fw["span"]
	x0 = P["nose_x"] + 0.14
	nst = fw["stations"]
	for e in range(fw["elements"]):
		st = []
		for k in range(nst + 1):
			y = -S + 2 * S * k / nst
			r = abs(y) / S
			chord = 0.17 - 0.018 * e
			x_le = x0 - 0.115 * e - fw["sweep"] * r ** 1.5 * (0.6 + 0.4 * e)
			z = 0.065 + 0.042 * e + fw["curl"] * r ** 2 * (1 + e)
			ang = 6 + 11 * e + 6 * fw["curl"] / 0.022 * r
			st.append((y, x_le, z, chord, ang))
		loft(part, airfoil_rings(st), MAT_TRIM, "carbon", cap_start=(MAT_TRIM, "carbon"),
			 cap_end=(MAT_TRIM, "carbon"))
	last = fw["elements"] - 1
	x_back = x0 - 0.115 * last - fw["sweep"] * (0.6 + 0.4 * last) - (0.17 - 0.018 * last) * 0.9 - 0.03
	z_top = 0.065 + 0.042 * last + fw["curl"] * (1 + last) + 0.08
	poly = endplate_poly(fw["endplate"], x0 + 0.03, x_back, 0.025, z_top)
	for sgn in (1, -1):
		prism_xz(part, poly, sgn * (S + 0.006) - (0.0 if sgn > 0 else 0.016), 0.016, MAT_ACCENT)
	return part


def build_rear_wing(P):
	rw = P["rwing"]
	part = Part("rear_wing")
	S = rw["span"]
	xt = P["tail_x"]
	z = rw["z"]
	nst = 4
	elements = [(xt + 0.10, z, 0.30, 12), (xt - 0.17, z + 0.085, 0.18, 34)]
	if rw["beam"]:
		elements.append((xt + 0.02, 0.36, 0.16, 14))
	for x_le, zz, chord, ang in elements:
		st = [(-S + 2 * S * k / nst, x_le, zz, chord, ang) for k in range(nst + 1)]
		loft(part, airfoil_rings(st, 0.12), MAT_TRIM, "carbon", cap_start=(MAT_TRIM, "carbon"),
			 cap_end=(MAT_TRIM, "carbon"))
	poly = endplate_poly(rw["endplate"], xt + 0.13, xt - 0.36, 0.33 if rw["beam"] else 0.50, z + 0.19)
	for sgn in (1, -1):
		prism_xz(part, poly, sgn * (S + 0.006) - (0.0 if sgn > 0 else 0.018), 0.018, MAT_ACCENT)
	if rw["pylon"] == "swan":
		neck = [(xt + 0.06, 0.26), (xt - 0.06, 0.26), (xt - 0.13, 0.78), (xt - 0.07, z + 0.10),
				(xt + 0.08, z + 0.10), (xt - 0.01, z + 0.02)]
		for sgn in (1, -1):
			prism_xz(part, neck, sgn * 0.05 - (0.0 if sgn > 0 else 0.012), 0.012, MAT_TRIM, "carbon")
	else:  # Bronze: pilar central reto sob o plano principal
		prism_xz(part, [(xt + 0.12, 0.26), (xt - 0.10, 0.26), (xt - 0.10, z - 0.01), (xt + 0.12, z - 0.01)],
				 -0.008, 0.016, MAT_TRIM, "carbon")
	return part


def build_wheel(P, front, left):
	R, w = P["tyre_f"] if front else P["tyre_r"]
	rr = R * P["rim_ratio"]
	x = P["xf"] if front else P["xr"]
	yc = (P["track_f"] if front else P["track_r"]) * (1 if left else -1)
	n = P["wheel_segments"]
	name = "wheel_" + ("f" if front else "r") + ("l" if left else "r")
	part = Part(name)
	sh = min(0.035, w * 0.12)
	# perfil (raio, deslocamento lateral para fora); fechado
	prof = [(rr, w / 2), (R - sh, w / 2), (R, w / 2 - sh), (R, -w / 2 + sh), (R - sh, -w / 2),
			(rr, -w / 2)]
	out = 1 if left else -1
	rings = []
	for k in range(n):
		a = 2 * math.pi * k / n
		rings.append([(x + r * math.cos(a), yc + out * dy, R + r * math.sin(a)) for r, dy in prof])

	def ov(i, j):
		return (MAT_TRIM, "rim") if j == len(prof) - 1 else None

	loft(part, rings, MAT_TRIM, "rubber", wrap=True, face_override=ov)
	# face do aro (côncava) + cubo
	ring_out = [(x + rr * math.cos(2 * math.pi * k / n), yc + out * (w / 2 - 0.004),
				 R + rr * math.sin(2 * math.pi * k / n)) for k in range(n)]
	ring_in = [(x + rr * 0.32 * math.cos(2 * math.pi * k / n), yc + out * (w / 2 - 0.05),
				R + rr * 0.32 * math.sin(2 * math.pi * k / n)) for k in range(n)]
	loft(part, [ring_out, ring_in], MAT_TRIM, "rim", cap_end=(MAT_TRIM, "steel"))
	# face interna do aro
	ring_back = [(x + rr * math.cos(2 * math.pi * k / n), yc - out * (w / 2 - 0.004),
				  R + rr * math.sin(2 * math.pi * k / n)) for k in range(n)]
	part.face([part.vert(p) for p in ring_back], MAT_TRIM, TRIM["rim"][0])
	return part


def build_suspension(P):
	part = Part("suspension")
	t = P["strut"]
	for front in (True, False):
		R = (P["tyre_f"] if front else P["tyre_r"])[0]
		x = P["xf"] if front else P["xr"]
		tr = P["track_f"] if front else P["track_r"]
		wy = tr - 0.13
		cy = 0.20 if front else 0.16
		d = 1 if front else -1
		for sgn in (1, -1):
			def p(xx, yy, zz):
				return (xx, sgn * yy, zz)
			arms = [
				(p(x + 0.22 * d, cy, 0.46), p(x, wy, R + 0.10)),
				(p(x - 0.26 * d, cy + 0.03, 0.44), p(x, wy, R + 0.10)),
				(p(x + 0.26 * d, cy, 0.20), p(x, wy, R - 0.12)),
				(p(x - 0.30 * d, cy + 0.03, 0.20), p(x, wy, R - 0.12)),
				(p(x, wy - 0.02, R - 0.10), p(x - 0.06 * d, cy + 0.05, 0.52)),
				(p(x + 0.11 * d, cy, 0.30), p(x + 0.11 * d, wy, R - 0.02)),
			]
			for a, b in arms:
				tube(part, [a, b], t, 4, MAT_TRIM, "carbon")
			# manga de eixo (oculta dentro do aro)
			tube(part, [p(x, wy + 0.02, R - 0.14), p(x, wy + 0.02, R + 0.12)], 0.04, 4, MAT_TRIM, "steel")
	return part


def build_halo(P):
	part = Part("halo")
	ring_pts = [(-0.30, 0.31, 0.60), (-0.20, 0.29, 0.79), (0.02, 0.26, 0.865), (0.26, 0.19, 0.885),
				(0.44, 0.09, 0.88), (0.52, 0.0, 0.875)]
	path = ring_pts + [(x, -y, z) for x, y, z in reversed(ring_pts[:-1])]
	tube(part, path, 0.028, 6, MAT_ACCENT)
	tube(part, [(0.52, 0.0, 0.875), (0.57, 0.0, 0.78), (0.62, 0.0, 0.64)], 0.026, 6, MAT_ACCENT)
	return part


def build_cockpit_details(P):
	part = Part("cockpit")
	# capacete (esfera baixa resolução) e viseira
	c = Vector((-0.04, 0.0, 0.70))
	r = 0.125
	nlo, nla = 10, 6
	rings = []
	for i in range(1, nla):
		th = math.pi * i / nla
		rings.append([tuple(c + r * Vector((math.sin(th) * math.cos(2 * math.pi * k / nlo),
											   math.sin(th) * math.sin(2 * math.pi * k / nlo),
											   math.cos(th)))) for k in range(nlo)])

	def visor(i, j):
		ang = 2 * math.pi * (j + 0.5) / nlo
		if i in (1, 2) and math.cos(ang) > 0.55:
			return (MAT_TRIM, "visor")
		return None

	vr = loft(part, rings, MAT_TRIM, "helmet", wrap=False, face_override=visor)
	top = part.vert(tuple(c + Vector((0, 0, r))))
	bot = part.vert(tuple(c - Vector((0, 0, r))))
	for k in range(nlo):
		part.face([vr[0][(k + 1) % nlo], vr[0][k], top], MAT_TRIM, TRIM["helmet"][0])
		part.face([vr[-1][k], vr[-1][(k + 1) % nlo], bot], MAT_TRIM, TRIM["helmet"][0])
	# espelhos: haste + carcaça
	for sgn in (1, -1):
		tube(part, [(0.52, sgn * 0.30, 0.60), (0.52, sgn * 0.42, 0.70)], 0.012, 4, MAT_TRIM, "carbon")
		box = [(0.55, 0.64), (0.49, 0.64), (0.49, 0.74), (0.55, 0.74)]
		prism_xz(part, box, sgn * 0.40 - (0.13 if sgn < 0 else 0.0), 0.13, MAT_ACCENT)
	if P["tcam"]:
		ab = P["airbox"]
		tube(part, [(ab["x0"] - 0.08, 0.0, ab["top"] - 0.02), (ab["x0"] - 0.08, 0.0, ab["top"] + 0.06)],
			 0.012, 4, MAT_TRIM, "carbon")
		prism_xz(part, [(ab["x0"] - 0.02, ab["top"] + 0.05), (ab["x0"] - 0.16, ab["top"] + 0.05),
						(ab["x0"] - 0.16, ab["top"] + 0.085), (ab["x0"] - 0.02, ab["top"] + 0.085)],
				 -0.09, 0.18, MAT_TRIM, "black")
	if P["fin"]:
		ab = P["airbox"]
		prism_xz(part, [(ab["x1"] + 0.55, 0.84), (P["tail_x"] + 0.10, 0.60), (P["tail_x"] + 0.10, 0.55),
						(ab["x1"] + 0.40, 0.66)], -0.006, 0.012, MAT_ACCENT)
	return part


def build_car(category):
	P = spec(category)
	livery = [build_monocoque(P)] + build_sidepods(P) + [build_airbox(P)]
	others = [build_floor(P), build_front_wing(P), build_rear_wing(P), build_suspension(P),
			  build_cockpit_details(P)]
	if P["halo"]:
		others.append(build_halo(P))
	for front in (True, False):
		for left in (True, False):
			others.append(build_wheel(P, front, left))
	parts = livery + others
	for part in parts:
		bmesh.ops.recalc_face_normals(part.bm, faces=part.bm.faces[:])
	return P, livery, parts


# --------------------------------------------------------------------------
# UV
# --------------------------------------------------------------------------

def livery_frame(livery_parts):
	xs, zs, ys = [], [], []
	for part in livery_parts:
		for v in part.bm.verts:
			xs.append(v.co.x)
			ys.append(abs(v.co.y))
			zs.append(v.co.z)
	return {"x_max": max(xs), "x_min": min(xs), "z_max": max(zs), "z_min": min(zs), "w": max(ys)}


# Limiar de |normal.z| acima do qual a face vai para a faixa do topo. Escolhido
# pela varredura registrada em blender_metrics.json ("band_threshold_sweep").
BAND_TOP_NZ_SWEEP = (0.4, 0.5, 0.6, 0.7, 0.8)
BAND_TOP_NZ = 0.5


def face_band(f):
	n = f.normal
	if n.z > BAND_TOP_NZ:
		return BAND_TOP
	if abs(n.y) > 1e-4:
		return BAND_LEFT if n.y > 0 else BAND_RIGHT
	return BAND_LEFT if f.calc_center_median().y >= 0 else BAND_RIGHT


def livery_uv(co, band, fr):
	"""UV no espaço da imagem (origem no canto superior esquerdo, convenção glTF)."""
	L = fr["x_max"] - fr["x_min"]
	H = fr["z_max"] - fr["z_min"]
	u = (fr["x_max"] - co.x) / L
	if band == BAND_TOP:
		vl = (fr["w"] - co.y) / (2 * fr["w"])
	else:
		vl = (fr["z_max"] - co.z) / H
	return u, (band + min(max(vl, 0.0), 1.0)) / 3.0


def swatch_uv(idx):
	cx = (idx % TRIM_CELLS + 0.5) / TRIM_CELLS
	cy = (idx // TRIM_CELLS + 0.5) / TRIM_CELLS
	return cx, cy


def assign_uvs(parts, fr):
	"""Grava UV (convenção de imagem) por canto de face; devolve dados para métricas."""
	records = []
	for part in parts:
		uvl = part.bm.loops.layers.uv.get("UVMap") or part.bm.loops.layers.uv.new("UVMap")
		for f in part.bm.faces:
			code = f[part.uvcode]
			band = None
			if code == UV_LIVERY:
				band = face_band(f)
			for loop in f.loops:
				if code == UV_LIVERY:
					u, v = livery_uv(loop.vert.co, band, fr)
				elif code == UV_ACCENT:
					u, v = 0.5, 0.5
				else:
					u, v = swatch_uv(code)
				loop[uvl].uv = (u, 1.0 - v)  # Blender: v para cima
			records.append((part, f, band))
	return records


# --------------------------------------------------------------------------
# Materiais e exportação
# --------------------------------------------------------------------------

def make_trim_images(out_dir):
	"""Gera as duas paletas como PNG (fonte editável) e as carrega embaladas no .blend."""
	from PIL import Image
	cell = TRIM_SIZE // TRIM_CELLS
	base = Image.new("RGB", (TRIM_SIZE, TRIM_SIZE), (128, 128, 128))
	orm = Image.new("RGB", (TRIM_SIZE, TRIM_SIZE), (255, 128, 0))
	for _name, (idx, rgb, rough, metal) in TRIM.items():
		cx, cy = idx % TRIM_CELLS, idx // TRIM_CELLS  # linha 0 no topo (convenção glTF)
		box = (cx * cell, cy * cell, (cx + 1) * cell, (cy + 1) * cell)
		base.paste(tuple(round(c * 255) for c in rgb), box)
		# glTF metallicRoughness: G = rugosidade, B = metálico
		orm.paste((255, round(rough * 255), round(metal * 255)), box)
	imgs = []
	for name, im, cs in (("car_trim_basecolor", base, "sRGB"), ("car_trim_orm", orm, "Non-Color")):
		path = os.path.join(out_dir, name + ".png")
		im.save(path)
		img = bpy.data.images.load(path)
		img.name = name
		img.colorspace_settings.name = cs
		img.pack()
		imgs.append(img)
	return imgs


def make_materials(out_dir):
	mats = []
	for name in MAT_NAMES:
		m = bpy.data.materials.get(name) or bpy.data.materials.new(name)
		m.use_nodes = True
		m.use_backface_culling = True  # malhas fechadas: glTF sem doubleSided
		nt = m.node_tree
		bsdf = nt.nodes.get("Principled BSDF")
		if name == "car_livery":
			bsdf.inputs["Base Color"].default_value = (0.55, 0.55, 0.55, 1)
			bsdf.inputs["Roughness"].default_value = 0.35
		elif name == "car_accent":
			bsdf.inputs["Base Color"].default_value = (0.75, 0.40, 0.12, 1)
			bsdf.inputs["Roughness"].default_value = 0.35
		else:
			base, orm = make_trim_images(out_dir)
			tb = nt.nodes.new("ShaderNodeTexImage")
			tb.image = base
			tb.interpolation = "Closest"
			to = nt.nodes.new("ShaderNodeTexImage")
			to.image = orm
			to.interpolation = "Closest"
			sep = nt.nodes.new("ShaderNodeSeparateColor")
			nt.links.new(tb.outputs["Color"], bsdf.inputs["Base Color"])
			nt.links.new(to.outputs["Color"], sep.inputs["Color"])
			nt.links.new(sep.outputs["Green"], bsdf.inputs["Roughness"])
			nt.links.new(sep.outputs["Blue"], bsdf.inputs["Metallic"])
		mats.append(m)
	return mats


EXPORT_ROT = Matrix.Rotation(-math.pi / 2, 4, "Z")  # bico +X -> -Y (Blender) -> +Z (glTF)


def to_objects(P, parts, mats, root_name):
	s = P["s"]
	root = bpy.data.objects.new(root_name, None)
	bpy.context.scene.collection.objects.link(root)
	objs = []
	xform = EXPORT_ROT @ Matrix.Scale(s, 4)
	for part in parts:
		me = bpy.data.meshes.new(part.name)
		bm = part.bm.copy()
		bm.transform(xform)
		bm.to_mesh(me)
		bm.free()
		for m in mats:
			me.materials.append(m)
		for poly in me.polygons:
			poly.use_smooth = True
		me.set_sharp_from_angle(angle=math.radians(38))
		ob = bpy.data.objects.new(part.name, me)
		bpy.context.scene.collection.objects.link(ob)
		ob.parent = root
		objs.append(ob)
	return root, objs


def strip_unused_slots(ob):
	me = ob.data
	used = sorted({p.material_index for p in me.polygons})
	if len(used) == len(me.materials):
		return
	remap = {old: new for new, old in enumerate(used)}
	mats = [me.materials[i] for i in used]
	idx = [remap[p.material_index] for p in me.polygons]
	me.materials.clear()  # no Blender 5 isso zera o material_index das faces
	for m in mats:
		me.materials.append(m)
	me.polygons.foreach_set("material_index", idx)
	me.update()


def export_glb(path, objs_root):
	bpy.ops.object.select_all(action="DESELECT")
	objs_root.select_set(True)
	for ch in objs_root.children_recursive:
		ch.select_set(True)
	bpy.context.view_layer.objects.active = objs_root
	bpy.ops.export_scene.gltf(
		filepath=path, export_format="GLB", use_selection=True, export_extras=True,
		export_yup=True, export_apply=True, export_texcoords=True, export_normals=True,
		export_tangents=False, export_materials="EXPORT", export_image_format="AUTO",
		export_animations=False, export_cameras=False, export_lights=False)


# --------------------------------------------------------------------------
# Métricas (no referencial de construção, antes da escala)
# --------------------------------------------------------------------------

def metrics(P, parts, records, fr, mask_dir):
	from PIL import Image, ImageDraw
	import numpy as np
	s = P["s"]
	out = {"id": P["id"], "label": P["label"], "game_category": P["game_category"], "scale_s": s}
	tris = {}
	for part in parts:
		tris[part.name] = sum(len(f.verts) - 2 for f in part.bm.faces)
	out["tris_by_part"] = tris
	out["tris_total"] = sum(tris.values())
	by_mat = [0, 0, 0]
	for part in parts:
		for f in part.bm.faces:
			by_mat[f.material_index] += len(f.verts) - 2
	out["tris_by_material"] = dict(zip(MAT_NAMES, by_mat))
	allv = [v.co for part in parts for v in part.bm.verts]
	out["dims_m"] = {
		"length": round((max(v.x for v in allv) - min(v.x for v in allv)) * s, 3),
		"width": round((max(v.y for v in allv) - min(v.y for v in allv)) * s, 3),
		"height": round((max(v.z for v in allv) - min(v.z for v in allv)) * s, 3),
		"wheelbase": round((P["xf"] - P["xr"]) * s, 3),
		"track_front": round(2 * P["track_f"] * s, 3),
		"tyre_diameter_front": round(2 * P["tyre_f"][0] * s, 3),
		"rim_diameter_front": round(2 * P["tyre_f"][0] * P["rim_ratio"] * s, 3),
	}
	out["features"] = {
		"halo": P["halo"], "front_wing_elements": P["fwing"]["elements"],
		"front_wing_span_stations": P["fwing"]["stations"], "rear_beam_wing": P["rwing"]["beam"],
		"rear_pylon": P["rwing"]["pylon"], "sidepod": P["pod"]["style"],
		"sidepod_undercut": P["pod"]["under"], "airbox_triangle": P["airbox"]["triangle"],
		"tcam": P["tcam"], "shark_fin": P["fin"], "bargeboards_per_side": P["bargeboards"],
		"floor_fins_per_side": P["floor_fins"], "wheel_segments": P["wheel_segments"],
	}
	Lm = (fr["x_max"] - fr["x_min"]) * s
	Hm = (fr["z_max"] - fr["z_min"]) * s
	Wm = 2 * fr["w"] * s
	out["livery_frame_m"] = {"L": round(Lm, 4), "H": round(Hm, 4), "W": round(Wm, 4),
							 "x_nose": round(fr["x_max"] * s, 4), "z_top": round(fr["z_max"] * s, 4)}
	band_px = 1024 / 3.0
	out["texel_density_px_per_m_nominal"] = {
		"side_u": round(1024 / Lm, 1), "side_v": round(band_px / Hm, 1),
		"top_u": round(1024 / Lm, 1), "top_v": round(band_px / Wm, 1),
	}
	# Rasterização das ilhas UV por faixa (1024 px) e densidade real por face
	size = 1024
	canvases = [Image.new("L", (size, size), 0) for _ in range(3)]
	draws = [ImageDraw.Draw(c) for c in canvases]
	dens = {0: [], 1: [], 2: []}
	area3d_band = [0.0, 0.0, 0.0]
	for part, f, band in records:
		if band is None:
			continue
		uvl = part.bm.loops.layers.uv["UVMap"]
		pts = [(l[uvl].uv.x * size, (1.0 - l[uvl].uv.y) * size) for l in f.loops]
		draws[band].polygon(pts, fill=255)
		a3 = f.calc_area() * s * s
		auv = 0.0
		for i in range(1, len(pts) - 1):
			(x0, y0), (x1, y1), (x2, y2) = pts[0], pts[i], pts[i + 1]
			auv += abs((x1 - x0) * (y2 - y0) - (x2 - x0) * (y1 - y0)) / 2
		area3d_band[band] += a3
		if a3 > 1e-6:
			dens[band].append((math.sqrt(auv / a3), a3))
	cov = [np.asarray(c, dtype=np.float32) / 255.0 for c in canvases]
	usage = {}
	for b in range(3):
		y0, y1 = int(round(b * band_px)), int(round((b + 1) * band_px))
		usage[BAND_NAMES[b]] = round(float(cov[b][y0:y1].mean()), 4)
	out["uv_band_usage_fraction"] = usage
	stats = {}
	for b in range(3):
		vals = sorted(dens[b])
		if not vals:
			continue
		tot = sum(w for _, w in vals)
		acc, med = 0.0, vals[0][0]
		for d, w in vals:
			acc += w
			if acc >= tot / 2:
				med = d
				break
		lo = [d for d, w in vals]
		p10 = lo[int(0.1 * (len(lo) - 1))]
		p90 = lo[int(0.9 * (len(lo) - 1))]
		stats[BAND_NAMES[b]] = {"median_px_per_m": round(med, 1), "p10": round(p10, 1),
								"p90": round(p90, 1), "faces": len(vals),
								"area_m2": round(area3d_band[b], 4)}
	out["uv_texel_density_px_per_m"] = stats
	# Zonas de decalque PROD-004: cobertura pela malha e tamanho físico aproximado
	man = json.load(open(os.path.join(mask_dir, "manifest_prod004.json")))
	zones = man["decalZones"]["zones"]
	zout = {}
	for bname, zz in zones.items():
		b = BAND_NAMES.index(bname)
		for zname, (u0, v0, u1, v1) in zz.items():
			px0, px1 = int(u0 * size), int(math.ceil(u1 * size))
			py0 = int((b + v0) / 3 * size)
			py1 = int(math.ceil((b + v1) / 3 * size))
			c = float(cov[b][py0:py1, px0:px1].mean())
			wm = (u1 - u0) * Lm
			hm = (v1 - v0) * (Wm if b == BAND_TOP else Hm)
			zout[bname + "." + zname] = {"coverage": round(c, 3), "width_m": round(wm, 3),
										 "height_m": round(hm, 3)}
	out["decal_zones"] = zout
	# Continuidade nas costuras entre faixas: para cada aresta entre duas faces
	# pintáveis de faixas diferentes, compara o canal dominante da máscara dos
	# dois lados (ponto médio da aresta), ponderado pelo comprimento.
	masks = {}
	for fn in sorted(os.listdir(mask_dir)):
		if fn.endswith("_mask_rgb_1024.png"):
			masks[fn.split("_mask")[0]] = np.asarray(Image.open(os.path.join(mask_dir, fn)).convert("RGB"))
	seam = {k: [0.0, 0.0] for k in masks}
	seam_len = 0.0
	for part in parts:
		uvl = part.bm.loops.layers.uv["UVMap"]
		for e in part.bm.edges:
			lf = e.link_faces
			if len(lf) != 2:
				continue
			fa, fb = lf
			if fa[part.uvcode] != UV_LIVERY or fb[part.uvcode] != UV_LIVERY:
				continue
			if face_band(fa) == face_band(fb):
				continue

			def mid(face):
				uv = [l[uvl].uv for l in face.loops if l.vert in e.verts]
				return ((uv[0].x + uv[1].x) / 2, 1.0 - (uv[0].y + uv[1].y) / 2)
			ua, ub = mid(fa), mid(fb)
			ln = e.calc_length() * s
			seam_len += ln
			for k, img in masks.items():
				def dom(uv):
					x = min(size - 1, max(0, int(uv[0] * size)))
					y = min(size - 1, max(0, int(uv[1] * size)))
					return int(np.argmax(img[y, x]))
				seam[k][1] += ln
				if dom(ua) != dom(ub):
					seam[k][0] += ln
	out["seam_length_m"] = round(seam_len, 3)
	out["seam_mismatch_fraction"] = {k: round(v[0] / v[1], 4) if v[1] else 0.0 for k, v in seam.items()}
	return out, canvases


# --------------------------------------------------------------------------
# Imagens auxiliares: layout UV e aramado ortográfico
# --------------------------------------------------------------------------

def draw_uv_layout(path, records, mask_dir, P):
	from PIL import Image, ImageDraw
	size = 1024
	base = Image.open(os.path.join(mask_dir, "livery_01_classic_mask_rgb_1024.png")).convert("RGB")
	base = Image.blend(base, Image.new("RGB", base.size, (20, 20, 20)), 0.6)
	d = ImageDraw.Draw(base)
	for part, f, band in records:
		if band is None:
			continue
		uvl = part.bm.loops.layers.uv["UVMap"]
		pts = [(l[uvl].uv.x * size, (1.0 - l[uvl].uv.y) * size) for l in f.loops]
		d.polygon(pts, outline=(255, 255, 255))
	man = json.load(open(os.path.join(mask_dir, "manifest_prod004.json")))
	for bname, zz in man["decalZones"]["zones"].items():
		b = BAND_NAMES.index(bname)
		for zname, (u0, v0, u1, v1) in zz.items():
			col = {"number": (255, 230, 0), "team_symbol": (0, 220, 255), "sponsor_main": (255, 80, 200),
				   "sponsor_nose": (120, 255, 120)}[zname]
			d.rectangle([u0 * size, (b + v0) / 3 * size, u1 * size, (b + v1) / 3 * size], outline=col, width=3)
	for b in (1, 2):
		d.line([(0, b * size / 3), (size, b * size / 3)], fill=(255, 0, 0), width=2)
	d.text((8, 4), P["label"] + " - UV car_livery sobre PROD-004 01 classic (escurecido)", fill=(255, 255, 255))
	base.save(path)


def draw_wireframes(path, cars):
	"""Aramado ortográfico lateral, superior e frontal, na mesma escala para os três."""
	from PIL import Image, ImageDraw
	ppm = 160  # pixels por metro
	views = [("lateral", lambda v: (v.x, v.z)), ("superior", lambda v: (v.x, v.y)),
			 ("frontal", lambda v: (v.y, v.z))]
	W, Hh = int(6.0 * ppm) * 2 + int(2.4 * ppm) + 80, len(cars) * int(2.4 * ppm) + 40
	img = Image.new("RGB", (W, Hh), (14, 23, 38))
	d = ImageDraw.Draw(img)
	colors = {MAT_LIVERY: (240, 240, 240), MAT_ACCENT: (255, 170, 60), MAT_TRIM: (110, 130, 150)}
	for row, (P, parts) in enumerate(cars):
		s = P["s"]
		oy = 20 + row * int(2.4 * ppm)
		ox = 20
		for vi, (vname, proj) in enumerate(views):
			span = 6.0 if vi < 2 else 2.4
			cx = ox + span * ppm / 2
			cy = oy + (2.0 * ppm if vi != 1 else 1.1 * ppm)
			for part in parts:
				for e in part.bm.edges:
					f = e.link_faces[0] if e.link_faces else None
					col = colors[f.material_index] if f else (90, 90, 90)
					a, b = (proj(v.co * s) for v in e.verts)
					d.line([(cx - a[0] * ppm, cy - a[1] * ppm), (cx - b[0] * ppm, cy - b[1] * ppm)],
						   fill=col, width=1)
			d.text((ox + 4, oy + 2), f"{P['label']} - {vname}", fill=(255, 255, 255))
			ox += int(span * ppm) + 20
	d.text((20, Hh - 16), f"aramado ortografico, mesma escala ({ppm} px/m); branco = car_livery, laranja = car_accent, cinza = car_trim",
		   fill=(200, 200, 200))
	img.save(path)


# --------------------------------------------------------------------------

def main(argv):
	out_glb, out_blend, out_ev, mask_dir = argv
	for d in (out_glb, out_blend, out_ev):
		os.makedirs(d, exist_ok=True)
	report = {"generator": "build_cars.py", "blender": bpy.app.version_string, "cars": {}}
	wires = []
	for cat in ("bronze", "silver", "gold"):
		bpy.ops.wm.read_factory_settings(use_empty=True)
		P, livery, parts = build_car(cat)
		fr = livery_frame(livery)
		global BAND_TOP_NZ
		chosen = BAND_TOP_NZ
		sweep = {}
		for thr in BAND_TOP_NZ_SWEEP:
			BAND_TOP_NZ = thr
			records = assign_uvs(parts, fr)
			ms, _ = metrics(P, parts, records, fr, mask_dir)
			sweep[str(thr)] = {"decal_zones": ms["decal_zones"], "seam_mismatch_fraction": ms["seam_mismatch_fraction"],
							   "uv_texel_density_px_per_m": ms["uv_texel_density_px_per_m"],
							   "seam_length_m": ms["seam_length_m"]}
		BAND_TOP_NZ = chosen
		records = assign_uvs(parts, fr)
		m, _ = metrics(P, parts, records, fr, mask_dir)
		m["band_top_threshold_nz"] = BAND_TOP_NZ
		m["band_threshold_sweep"] = sweep
		draw_uv_layout(os.path.join(out_ev, f"uv_layout_{cat}.png"), records, mask_dir, P)
		wires.append((P, parts))
		mats = make_materials(out_blend)
		root, objs = to_objects(P, parts, mats, P["id"] + "_lab")
		root["vis_lab"] = "VIS-LAB-002"
		root["status"] = "experimental"
		root["category_id"] = P["id"]
		root["game_category"] = P["game_category"]
		root["scale_s"] = P["s"]
		root["livery_frame_m"] = json.dumps(m["livery_frame_m"])
		for ob in objs:
			strip_unused_slots(ob)
		export_glb(os.path.join(out_glb, f"{P['id']}_lab_modular.glb"), root)
		# variante unificada: uma malha com até 3 superfícies
		bpy.ops.object.select_all(action="DESELECT")
		dup = []
		for ob in objs:
			c = ob.copy()
			c.data = ob.data.copy()
			bpy.context.scene.collection.objects.link(c)
			c.parent = None
			c.matrix_world = ob.matrix_world
			dup.append(c)
		for c in dup:
			c.select_set(True)
		bpy.context.view_layer.objects.active = dup[0]
		bpy.ops.object.join()  # o join unifica os slots pelo material
		merged = bpy.context.view_layer.objects.active
		merged.name = P["id"] + "_body_merged"
		root2 = bpy.data.objects.new(P["id"] + "_lab_merged", None)
		bpy.context.scene.collection.objects.link(root2)
		for k in ("vis_lab", "status", "category_id", "game_category", "scale_s", "livery_frame_m"):
			root2[k] = root[k]
		merged.parent = root2
		export_glb(os.path.join(out_glb, f"{P['id']}_lab_merged.glb"), root2)
		# a fonte editável guarda as duas variantes
		bpy.ops.wm.save_as_mainfile(filepath=os.path.join(out_blend, f"{P['id']}_lab.blend"), compress=True)
		report["cars"][cat] = m
		print(f"[build] {cat}: {m['tris_total']} triângulos; dims {m['dims_m']}")
	draw_wireframes(os.path.join(out_ev, "wire_compare.png"), wires)
	with open(os.path.join(out_ev, "blender_metrics.json"), "w") as fh:
		json.dump(report, fh, indent=1, ensure_ascii=False)
	print("[build] OK")


if __name__ == "__main__":
	args = sys.argv[sys.argv.index("--") + 1:] if "--" in sys.argv else sys.argv[1:]
	main(args)
