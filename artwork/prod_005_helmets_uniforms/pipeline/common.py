"""PROD-005: utilidades comuns (geometria, SVG, rasterização e máscaras exclusivas).

As máscaras são calculadas por composição de camadas: o pixel começa 100% na cor primária e cada camada
(slot, geometria) é pintada por cima com a cobertura antisserrilhada dada pelo rsvg-convert.
O resultado é quantizado para 8 bits de modo que primary + secondary + tertiary = 255 em todo pixel.
"""
import subprocess
import tempfile
from pathlib import Path

import numpy as np
from PIL import Image
from shapely import affinity
from shapely.geometry import LineString, Polygon, box
from shapely.ops import unary_union

SLOTS = ("primary", "secondary", "tertiary")
MASK_COLORS = {"primary": "#FF0000", "secondary": "#00FF00", "tertiary": "#0000FF"}


class Frame:
    """Sistema de coordenadas normalizado (u, v) de uma região retangular do atlas, em pixels do MASTER."""

    def __init__(self, x0, y0, w, h):
        self.x0, self.y0, self.w, self.h = x0, y0, w, h

    def pt(self, u, v):
        return (self.x0 + u * self.w, self.y0 + v * self.h)

    def poly(self, *uv):
        return Polygon([self.pt(u, v) for u, v in uv]).buffer(0)

    def rect(self, u0, v0, u1, v1):
        a, b = self.pt(u0, v0)
        c, d = self.pt(u1, v1)
        return box(a, b, c, d)

    def curve(self, *ctrl, n=64):
        return [self.pt(u, v) for u, v in bez(*ctrl, n=n)]

    def stroke(self, pts_px, width_frac_h):
        return LineString(pts_px).buffer(width_frac_h * self.h / 2, cap_style="flat", join_style="round")

    def wave(self, v0, amp, cycles, phase=0.0, u0=0.0, u1=1.0, n=160):
        return [self.pt(u0 + (u1 - u0) * i / n,
                        v0 + amp * np.sin(2 * np.pi * (cycles * i / n + phase))) for i in range(n + 1)]

    def clip(self):
        return box(self.x0, self.y0, self.x0 + self.w, self.y0 + self.h)

    def mirror_u(self, g):
        cx = self.x0 + self.w / 2
        return affinity.scale(g, xfact=-1, yfact=1, origin=(cx, 0))

    def mirror_v(self, g):
        cy = self.y0 + self.h / 2
        return affinity.scale(g, xfact=1, yfact=-1, origin=(0, cy))


def bez(p0, p1, p2, p3, n=64):
    out = []
    for i in range(n + 1):
        t = i / n
        a, b, c, d = (1 - t) ** 3, 3 * (1 - t) ** 2 * t, 3 * (1 - t) * t * t, t ** 3
        out.append((a * p0[0] + b * p1[0] + c * p2[0] + d * p3[0], a * p0[1] + b * p1[1] + c * p2[1] + d * p3[1]))
    return out


def U(*gs):
    gs = [g for g in gs if g is not None and not g.is_empty]
    return unary_union(gs) if gs else Polygon()


def to_path(g):
    if g is None or g.is_empty:
        return ""
    polys = [g] if g.geom_type == "Polygon" else [p for p in getattr(g, "geoms", []) if p.geom_type == "Polygon"]
    parts = []
    for p in polys:
        for ring in [p.exterior, *p.interiors]:
            c = list(ring.coords)[:-1]
            parts.append("M" + " L".join(f"{x:.1f} {y:.1f}" for x, y in c) + " Z")
    return " ".join(parts)


def svg_doc(size, title, body):
    return (f'<svg xmlns="http://www.w3.org/2000/svg" viewBox="0 0 {size} {size}" width="{size}" height="{size}">\n'
            f"<title>{title}</title>\n" + "\n".join(body) + "\n</svg>\n")


def layers_svg(size, title, layers, colors, shape=None):
    """SVG editável: base primária (atlas inteiro ou silhueta) e camadas na ordem de pintura."""
    body = ['<g id="pattern">']
    base = shape if shape is not None else box(0, 0, size, size)
    body.append(f'<path id="base_primary" fill="{colors["primary"]}" fill-rule="evenodd" d="{to_path(base)}"/>')
    for i, (slot, g) in enumerate(layers):
        d = to_path(g)
        if d:
            body.append(f'<path id="layer_{i:02d}_{slot}" fill="{colors[slot]}" fill-rule="evenodd" d="{d}"/>')
    body.append("</g>")
    return svg_doc(size, title, body)


def coverage(g, size):
    """Cobertura antisserrilhada (0..1, float32) da geometria, rasterizada pelo rsvg-convert."""
    if g is None or g.is_empty:
        return np.zeros((size, size), np.float32)
    with tempfile.TemporaryDirectory() as td:
        sv, pn = Path(td) / "c.svg", Path(td) / "c.png"
        sv.write_text(svg_doc(size, "cov", [f'<rect width="{size}" height="{size}" fill="#000"/>',
                                            f'<path fill="#FFF" fill-rule="evenodd" d="{to_path(g)}"/>']))
        subprocess.run(["rsvg-convert", "-w", str(size), "-h", str(size), "-o", str(pn), str(sv)], check=True)
        with Image.open(pn) as im:
            return np.asarray(im.convert("L"), dtype=np.float32) / 255.0


def compose(layers, size):
    """Pesos (H, W, 3) de primary/secondary/tertiary; soma 1 em cada pixel."""
    w = np.zeros((size, size, 3), np.float32)
    w[..., 0] = 1.0
    for slot, g in layers:
        a = coverage(g, size)[..., None]
        one = np.zeros(3, np.float32)
        one[SLOTS.index(slot)] = 1.0
        w = w * (1 - a) + a * one
    return w


def quantize(w):
    """Quantiza pesos para máscaras de 8 bits que somam exatamente 255 (a primária fecha a soma)."""
    s = np.clip(np.rint(w[..., 1] * 255), 0, 255).astype(np.int32)
    t = np.clip(np.rint(w[..., 2] * 255), 0, 255).astype(np.int32)
    over = np.maximum(s + t - 255, 0)
    s = s - over
    p = 255 - s - t
    return np.stack([p, s, t], -1).astype(np.uint8)


def downsample(m, factor):
    """Deriva o runtime do MASTER: média de blocos factor x factor, arredondada; a primária fecha a soma em 255."""
    h, w, _ = m.shape
    f = m.astype(np.float64).reshape(h // factor, factor, w // factor, factor, 3).mean(axis=(1, 3))
    s = np.clip(np.rint(f[..., 1]), 0, 255).astype(np.int32)
    t = np.clip(np.rint(f[..., 2]), 0, 255).astype(np.int32)
    over = np.maximum(s + t - 255, 0)
    s = s - over
    p = 255 - s - t
    return np.stack([p, s, t], -1).astype(np.uint8), f


def downsample_alpha(a, factor):
    h, w = a.shape
    return np.clip(np.rint(a.astype(np.float64).reshape(h // factor, factor, w // factor, factor).mean(axis=(1, 3))),
                   0, 255).astype(np.uint8)


def hexrgb(h):
    h = h.lstrip("#")
    return np.array([int(h[i:i + 2], 16) for i in (0, 2, 4)], np.float32)


def recolor(m, colors, alpha=None, bg=None):
    """cor = (P*primary + S*secondary + T*tertiary) / 255. Com alpha, compõe sobre bg (ou devolve RGBA)."""
    w = m.astype(np.float32) / 255.0
    rgb = sum(w[..., i:i + 1] * hexrgb(colors[k]) for i, k in enumerate(SLOTS))
    if alpha is None:
        return Image.fromarray(np.clip(np.rint(rgb), 0, 255).astype(np.uint8), "RGB")
    a = alpha.astype(np.float32)[..., None] / 255.0
    if bg is None:
        return Image.fromarray(np.dstack([np.clip(np.rint(rgb), 0, 255), alpha]).astype(np.uint8), "RGBA")
    out = rgb * a + hexrgb(bg) * (1 - a)
    return Image.fromarray(np.clip(np.rint(out), 0, 255).astype(np.uint8), "RGB")


def save_masks(d, base, m, size, alpha=None):
    """Grava as três máscaras independentes (L) e a compactada (RGB, ou RGBA com a silhueta em A)."""
    for i, k in enumerate(SLOTS):
        Image.fromarray(m[..., i], "L").save(d / f"{base}_mask_{k}_{size}.png", optimize=True)
    if alpha is None:
        Image.fromarray(m, "RGB").save(d / f"{base}_mask_rgb_{size}.png", optimize=True)
    else:
        Image.fromarray(np.dstack([m, alpha]), "RGBA").save(d / f"{base}_mask_rgb_{size}.png", optimize=True)
        Image.fromarray(alpha, "L").save(d / f"{base}_mask_shape_{size}.png", optimize=True)
