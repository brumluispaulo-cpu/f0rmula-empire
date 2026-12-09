#!/usr/bin/env python3
"""PROD-005: compara a saída do shader de recoloração no Godot 4.7.2 com a referência numérica.

Uso: p4_godot_compare.py <godot_out_dir> <runtime_masks_dir> <saida_json> <saida_png>
Referência: cor = P*primary + S*secondary + T*tertiary (máscaras/255), composta sobre o fundo pela silhueta.
"""
import json
import sys
from pathlib import Path

import numpy as np
from PIL import Image, ImageDraw, ImageFont

GD, MD, OJ, OP = (Path(a) for a in sys.argv[1:5])
CASES = [("helmet_01_classic", 512, False, ["#B3121F", "#F2F2F2", "#14171B"]),
         ("helmet_05_arrow", 512, False, ["#123C8C", "#F2C230", "#F2F2F2"]),
         ("helmet_09_digital", 512, False, ["#2E3338", "#9BE000", "#F2F2F2"]),
         ("uniform_01_driver", 1024, True, ["#123C8C", "#F2C230", "#F2F2F2"]),
         ("uniform_03_engineer", 1024, True, ["#B3121F", "#F2F2F2", "#14171B"])]
BG = "#2A2F37"


def h(c):
    return np.array([int(c[i:i + 2], 16) for i in (1, 3, 5)], np.float64)


res, tiles = {}, []
for base, n, shp, cols in CASES:
    m = [np.asarray(Image.open(MD / f"{base}_mask_{k}_{n}.png"), np.float64) / 255 for k in ("primary", "secondary", "tertiary")]
    ref = sum(mm[..., None] * h(c) for mm, c in zip(m, cols))
    if shp:
        a = np.asarray(Image.open(MD / f"{base}_mask_shape_{n}.png"), np.float64)[..., None] / 255
        ref = ref * a + h(BG) * (1 - a)
    got = np.asarray(Image.open(GD / f"out_{base}.png").convert("RGB"), np.float64)
    d = np.abs(got - ref)
    res[base] = {"size": n, "meanAbs": round(float(d.mean()), 3), "p99": round(float(np.percentile(d, 99)), 2),
                 "max": round(float(d.max()), 2)}
    tiles.append((base, Image.open(GD / f"out_{base}.png").convert("RGB").resize((360, 360))))
OJ.write_text(json.dumps({"engine": "Godot 4.7.2-stable, renderizador Compatibility (OpenGL3), Xvfb/llvmpipe",
                          "unit": "níveis de 8 bits (0-255)", "cases": res}, indent=2, ensure_ascii=False) + "\n")
W = Image.new("RGB", (len(tiles) * 380 + 20, 470), "#101317")
dr = ImageDraw.Draw(W)
f = ImageFont.truetype("/usr/share/fonts/truetype/dejavu/DejaVuSans.ttf", 15)
fb = ImageFont.truetype("/usr/share/fonts/truetype/dejavu/DejaVuSans-Bold.ttf", 20)
dr.text((20, 12), "PROD-005 · saída real do shader de recoloração (Godot 4.7.2, Compatibility)", fill="#ECEFF3", font=fb)
for i, (b, t) in enumerate(tiles):
    W.paste(t, (20 + i * 380, 50))
    r = res[b]
    dr.text((20 + i * 380, 418), b, fill="#ECEFF3", font=f)
    dr.text((20 + i * 380, 440), f"erro médio {r['meanAbs']}/255 · máx. {r['max']}/255", fill="#8B93A1", font=f)
W.save(OP, optimize=True)
print(json.dumps(res, indent=1))
