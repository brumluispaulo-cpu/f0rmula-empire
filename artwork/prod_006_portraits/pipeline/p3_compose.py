#!/usr/bin/env python3
"""PROD-006: composição em camadas e derivação Android de um retrato.

Uso: p3_compose.py --cabeca head_2048.png --corpo body_2048.png --mascaras body_mask_rgb_2048.png
                   --cores '#123C8C,#F2C230,#F2F2F2' --saida <pasta> --id face:0001:b [--papel driver]

Camadas (todas 2048 × 2048, PNG RGBA): fundo padrão (gerado por código) → corpo da família de uniforme,
pintado em cinza neutro e recolorido pelas máscaras P/S/T com as cores da equipe → cabeça (identidade e,
quando houver, boné ou fone). Grava o MASTER composto (PNG) e o Android (WebP 512) com SHA-256.
O jogo pode, em vez disso, compor em tempo de execução (cabeça + corpo + máscaras), conforme o relatório.
"""
import argparse
import hashlib
import json
import sys
from pathlib import Path

import numpy as np
from PIL import Image

sys.path.insert(0, str(Path(__file__).parent))
from portrait_lib import composite, derive_android, load_spec, make_background, recolor_uniform  # noqa: E402


def compose(head, body, body_masks, colors, spec):
    size = spec["master"]["size"]
    for name, im in (("cabeça", head), ("corpo", body), ("máscaras", body_masks)):
        if im.size != (size, size):
            raise ValueError(f"{name}: {im.size}, esperado {size}×{size}")
    bg = make_background(size, spec).convert("RGBA")
    b = np.asarray(body.convert("RGBA"))
    m = np.asarray(body_masks.convert("RGB"))
    rgb = recolor_uniform(b[..., :3], m, colors)
    body_rec = Image.fromarray(np.dstack([rgb, b[..., 3]]), "RGBA")
    return composite([(bg, (0, 0)), (body_rec, (0, 0)), (head.convert("RGBA"), (0, 0))], size).convert("RGB")


def main():
    ap = argparse.ArgumentParser()
    ap.add_argument("--cabeca", required=True)
    ap.add_argument("--corpo", required=True)
    ap.add_argument("--mascaras", required=True)
    ap.add_argument("--cores", required=True)
    ap.add_argument("--saida", required=True)
    ap.add_argument("--id", required=True)
    a = ap.parse_args()
    spec = load_spec()
    p, s, t = a.cores.split(",")
    master = compose(Image.open(a.cabeca), Image.open(a.corpo), Image.open(a.mascaras),
                     {"primary": p, "secondary": s, "tertiary": t}, spec)
    out = Path(a.saida)
    out.mkdir(parents=True, exist_ok=True)
    stem = a.id.replace(":", "_")
    mp = out / f"{stem}_master_2048.png"
    master.save(mp, optimize=True)
    webp, _ = derive_android(master, spec)
    ap_ = out / f"{stem}_512.webp"
    ap_.write_bytes(webp)
    info = {"id": a.id, "master": {"file": mp.name, "sha256": hashlib.sha256(mp.read_bytes()).hexdigest(), "bytes": mp.stat().st_size},
            "android": {"file": ap_.name, "sha256": hashlib.sha256(webp).hexdigest(), "bytes": len(webp)}}
    print(json.dumps(info, indent=1))


if __name__ == "__main__":
    main()
