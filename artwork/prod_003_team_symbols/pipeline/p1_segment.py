"""PROD-003 etapa 1: recorta os 30 símbolos do painel ART-003, separa do fundo
e agrupa as cores em camadas (slots). Só lê o PNG de origem.
Uso: python3 -I p1_segment.py <painel.png> <saida_dir>
"""
import sys, json, colorsys
import numpy as np
from PIL import Image
from scipy import ndimage as ndi

SRC, OUT = sys.argv[1], sys.argv[2]
XS = [(340, 563), (575, 793), (805, 1027), (1038, 1270), (1281, 1514)]
YS = [(176, 292), (300, 410), (419, 526), (535, 642), (650, 757), (765, 871)]
INSET = 2           # recorte quase rente à moldura; a moldura é removida abaixo
RING = 4            # faixa da moldura retirada junto às bordas
CORNER = 20         # zona dos cantos arredondados
LABEL = (0, 0, 56, 40)  # caixa do número da célula (x0,y0,x1,y1) relativa ao recorte
T0, T1 = 18.0, 70.0      # rampa de opacidade sobre a distância ao fundo
# Ajuste por símbolo: no 27 o gradiente branco-azul claro das órbitas conta como neutro,
# e só o azul saturado do núcleo forma a segunda camada.
NEUTRAL_CHROMA = {27: 0.55}

img = np.asarray(Image.open(SRC).convert("RGB")).astype(np.float64)


def hue_group(rgb, neutral_chroma=0.22):
    r, g, b = rgb / 255.0
    h, l, s = colorsys.rgb_to_hls(r, g, b)
    chroma = max(r, g, b) - min(r, g, b)
    if chroma < neutral_chroma:
        return "neutral"
    hd = h * 360
    if hd < 18 or hd >= 330:
        return "red"
    if hd < 70:
        return "gold"
    if hd < 170:
        return "green"
    if hd < 260:
        return "blue"
    return "purple"


meta = []
for r, (y0, y1) in enumerate(YS):
    for c, (x0, x1) in enumerate(XS):
        n = r * 5 + c + 1
        cell = img[y0 + INSET:y1 - INSET, x0 + INSET:x1 - INSET]
        H, W, _ = cell.shape
        bg = np.median(np.concatenate([cell[:3].reshape(-1, 3), cell[-3:].reshape(-1, 3)]), axis=0)
        dist = np.abs(cell - bg).max(axis=2)
        strong = dist > 40
        ring = np.zeros_like(strong)
        ring[:RING] = ring[-RING:] = True
        ring[:, :RING] = ring[:, -RING:] = True
        strong &= ~ring
        chroma = cell.max(axis=2) - cell.min(axis=2)
        lab, k = ndi.label(strong)
        keep = np.zeros_like(strong)
        for i in range(1, k + 1):
            comp = lab == i
            ys_, xs_ = np.nonzero(comp)
            in_label = xs_.max() < LABEL[2] and ys_.max() < LABEL[3]
            near_x = xs_.max() < CORNER or xs_.min() > W - 1 - CORNER
            near_y = ys_.max() < CORNER or ys_.min() > H - 1 - CORNER
            frame_piece = (near_x or near_y) and chroma[comp].mean() < 30 and comp.sum() < 60
            if in_label or frame_piece or comp.sum() < 4:
                continue
            keep |= comp
        region = ndi.binary_dilation(keep, iterations=2) & ~ring
        alpha = np.clip((dist - T0) / (T1 - T0), 0, 1) * region
        a3 = np.maximum(alpha, 1e-6)[..., None]
        fg = np.clip((cell - (1 - a3) * bg) / a3, 0, 255)
        solid = alpha > 0.6
        groups = {}
        gmap = np.full((H, W), "", dtype=object)
        for yy, xx in zip(*np.nonzero(solid)):
            gname = hue_group(fg[yy, xx], NEUTRAL_CHROMA.get(n, 0.22))
            gmap[yy, xx] = gname
            groups.setdefault(gname, []).append(fg[yy, xx])
        total = sum(len(v) for v in groups.values())
        summary = {g: {"px": len(v), "pct": round(100 * len(v) / total, 1),
                       "median": [int(x) for x in np.median(np.array(v), axis=0)]}
                   for g, v in sorted(groups.items(), key=lambda kv: -len(kv[1]))}
        np.savez_compressed(f"{OUT}/cell_{n:02d}.npz", alpha=alpha, fg=fg,
                            gmap=np.array(gmap, dtype="U8"), bg=bg)
        ys_, xs_ = np.nonzero(alpha > 0.05)
        meta.append({"n": n, "cellBox": [x0 + INSET, y0 + INSET, x1 - INSET, y1 - INSET],
                     "bbox": [int(xs_.min()), int(ys_.min()), int(xs_.max()), int(ys_.max())],
                     "groups": summary})
        print(n, meta[-1]["bbox"], {g: (v["pct"], v["median"]) for g, v in summary.items()})
json.dump(meta, open(f"{OUT}/segment_meta.json", "w"), indent=1)
