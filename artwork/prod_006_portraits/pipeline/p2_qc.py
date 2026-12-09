#!/usr/bin/env python3
"""PROD-006: controle de qualidade de retratos produzidos (MASTER compostos, 2048 × 2048).

Uso: p2_qc.py <pasta_com_png> <relatorio.json> [--banco descritores.json] [--sem-fundo]

Para cada `*.png` da pasta: dimensão e modo, detecção do rosto, enquadramento (centro, altura do rosto,
linha dos olhos estimada), razão de luz esquerda/direita, fundo padrão nos cantos superiores e semelhança
com todos os outros retratos da pasta e do banco (descritor proxy). Saída 0 sem impedimentos, 1 com
impedimentos, 2 erro operacional. Só lê as imagens.
"""
import argparse
import itertools
import json
import sys
from pathlib import Path

import numpy as np
from PIL import Image

sys.path.insert(0, str(Path(__file__).parent))
from portrait_lib import (check_background, check_framing, descriptor_distance, face_box, face_descriptor,  # noqa: E402
                          framing_metrics, light_ratio, load_spec)


def to_bgr(im):
    a = np.asarray(im.convert("RGB"))
    return a[..., ::-1].copy()


def main():
    ap = argparse.ArgumentParser()
    ap.add_argument("pasta")
    ap.add_argument("relatorio")
    ap.add_argument("--banco", help="JSON com descritores de retratos já aprovados")
    ap.add_argument("--sem-fundo", action="store_true", help="não conferir o fundo padrão (ex.: calibração com o painel)")
    ap.add_argument("--tamanho", type=int, default=None, help="tamanho esperado (padrão: MASTER do spec)")
    a = ap.parse_args()
    spec = load_spec()
    size = a.tamanho or spec["master"]["size"]
    files = sorted(Path(a.pasta).glob("*.png"))
    if not files:
        print("nenhum PNG", file=sys.stderr)
        sys.exit(2)
    items, desc = {}, {}
    blocking = 0
    lo, hi = spec["lighting"]["keyToShadowRatio"]
    for f in files:
        im = Image.open(f)
        r = {"issues": [], "warnings": []}
        if im.size != (size, size):
            r["issues"].append(f"dimensão {im.size}, esperado {size}×{size}")
        if im.mode not in ("RGB", "RGBA"):
            r["issues"].append(f"modo {im.mode}")
        bgr = to_bgr(im)
        box = face_box(bgr)
        if box is None:
            r["issues"].append("rosto não detectado")
        else:
            m = framing_metrics(box, im.width, im.height)
            r["framing"] = {k: round(v, 3) for k, v in m.items()}
            r["issues"] += check_framing(m, spec)
            lr = light_ratio(bgr, box)
            r["lightRatio"] = round(lr, 3)
            if not lo <= lr <= hi:
                r["warnings"].append(f"razão de luz {lr:.2f} fora de [{lo}, {hi}]")
            desc[f.name] = face_descriptor(bgr, box)
        if not a.sem_fundo:
            d, ok = check_background(im, spec)
            r["backgroundMeanAbs"] = round(d, 2)
            if not ok:
                r["issues"].append(f"fundo difere do padrão (média {d:.1f})")
        blocking += len(r["issues"])
        items[f.name] = r
    thr = spec["qc"]["similarityProxyMin"]
    pairs = []
    for x, y in itertools.combinations(sorted(desc), 2):
        d = descriptor_distance(desc[x], desc[y])
        pairs.append((x, y, round(d, 3)))
    bank_pairs = []
    if a.banco and Path(a.banco).exists():
        bank = json.loads(Path(a.banco).read_text())
        for name, dsc in bank.items():
            dsc = {k: np.array(v) for k, v in dsc.items()}
            for x in desc:
                bank_pairs.append((x, name, round(descriptor_distance(desc[x], dsc), 3)))
    close = [p for p in pairs + bank_pairs if p[2] < thr]
    for x, y, d in close:
        items[x]["warnings"].append(f"parecido com {y} (distância {d} < {thr}): revisão humana")
    rep = {"spec": "PROD-006 portrait_spec.json", "size": size, "count": len(files), "blockingIssues": blocking,
           "similarityThreshold": thr, "closePairs": close,
           "pairDistance": {"min": min((p[2] for p in pairs), default=None), "median": float(np.median([p[2] for p in pairs])) if pairs else None},
           "items": items, "result": "SEM_IMPEDIMENTOS" if blocking == 0 else "COM_IMPEDIMENTOS"}
    Path(a.relatorio).write_text(json.dumps(rep, indent=2, ensure_ascii=False) + "\n", encoding="utf-8")
    print(rep["result"], f"{len(files)} arquivo(s), {blocking} impedimento(s), {len(close)} par(es) parecido(s)")
    sys.exit(0 if blocking == 0 else 1)


if __name__ == "__main__":
    main()
