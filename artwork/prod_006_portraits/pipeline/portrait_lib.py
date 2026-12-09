"""PROD-005/006: biblioteca do pipeline de retratos (Python 3, Pillow, NumPy e OpenCV 4.x headless).

Funções puras e determinísticas, usadas pelo validador, pela derivação Android, pela composição em camadas,
pela recoloração do uniforme e pelo controle de semelhança. Nada aqui gera rostos: a geração é feita fora,
por ferramenta de imagem aprovada pelo criador, e entra no pipeline como arquivo.
"""
import hashlib
import io
import json
from pathlib import Path

import numpy as np
from PIL import Image

SPEC_PATH = Path(__file__).resolve().parent.parent / "spec" / "portrait_spec.json"


def load_spec(path=SPEC_PATH):
    return json.loads(Path(path).read_text(encoding="utf-8"))


# ------------------------------------------------------------------ fundo padronizado
def hex2rgb(h):
    h = h.lstrip("#")
    return np.array([int(h[i:i + 2], 16) for i in (0, 2, 4)], np.float64)


def make_background(size, spec):
    """Fundo padrão gerado por código (não por IA): gradiente radial do centro-alto para as bordas,
    vinheta e ruído fino determinístico (anti-banding). Mesmo resultado para os mesmos parâmetros."""
    bg = spec["background"]
    inner, outer = hex2rgb(bg["innerColor"]), hex2rgb(bg["outerColor"])
    cx, cy = bg["centerUV"]
    yy, xx = np.mgrid[0:size, 0:size] / (size - 1)
    r = np.sqrt(((xx - cx) / bg["radiusUV"][0]) ** 2 + ((yy - cy) / bg["radiusUV"][1]) ** 2)
    t = np.clip(r, 0, 1) ** bg["falloff"]
    img = inner * (1 - t[..., None]) + outer * t[..., None]
    vig = 1 - bg["vignette"] * np.clip((np.sqrt((xx - 0.5) ** 2 + (yy - 0.5) ** 2) / 0.7071), 0, 1) ** 2
    img = img * vig[..., None]
    rng = np.random.default_rng(bg["noiseSeed"])
    img = img + rng.normal(0, bg["noiseSigma"], img.shape[:2])[..., None]
    return Image.fromarray(np.clip(np.rint(img), 0, 255).astype(np.uint8), "RGB")


# ------------------------------------------------------------------ composição em camadas
def composite(layers, size):
    """Compõe camadas RGBA na ordem dada (fundo primeiro). Cada camada é (Image RGBA, (x, y))."""
    out = Image.new("RGBA", (size, size), (0, 0, 0, 0))
    for im, pos in layers:
        out.alpha_composite(im.convert("RGBA"), pos)
    return out


def recolor_uniform(rgb, masks, colors, ref_grey=0.5):
    """Recoloração do uniforme que preserva o sombreado.

    rgb: imagem (H, W, 3) uint8 em que o uniforme foi pintado em cinza neutro (albedo `ref_grey`).
    masks: (H, W, 3) uint8 com primary/secondary/tertiary, mesma convenção da PROD-005 (P+S+T <= 255;
           onde a soma é 0 o pixel não é uniforme e fica intacto).
    colors: {"primary": "#RRGGBB", ...}.
    Saída: cor_do_slot × (luminância / ref_grey) dentro do uniforme; fora dele, o pixel original.
    """
    src = rgb.astype(np.float64) / 255.0
    lum = (0.2126 * src[..., 0] + 0.7152 * src[..., 1] + 0.0722 * src[..., 2])[..., None]
    shade = lum / ref_grey
    w = masks.astype(np.float64) / 255.0
    cover = np.clip(w.sum(-1, keepdims=True), 0, 1)
    tint = sum(w[..., i:i + 1] * (hex2rgb(colors[k]) / 255.0) for i, k in enumerate(("primary", "secondary", "tertiary")))
    tint = np.where(cover > 0, tint / np.maximum(cover, 1e-9), 0)
    out = src * (1 - cover) + np.clip(tint * shade, 0, 1) * cover
    return np.clip(np.rint(out * 255), 0, 255).astype(np.uint8)


# ------------------------------------------------------------------ derivação Android
def derive_android(master, spec):
    """MASTER 2048 → Android 512: redução Lanczos exata 4:1 e WebP com a qualidade do padrão.
    Devolve (bytes_webp, Image 512)."""
    a = spec["android"]
    im = master.convert("RGB")
    if im.size != (spec["master"]["size"], spec["master"]["size"]):
        raise ValueError(f"MASTER deve ter {spec['master']['size']} px, recebeu {im.size}")
    small = im.resize((a["size"], a["size"]), Image.LANCZOS)
    buf = io.BytesIO()
    small.save(buf, "WEBP", quality=a["webpQuality"], method=6)
    return buf.getvalue(), small


def psnr(a, b):
    a, b = np.asarray(a, np.float64), np.asarray(b, np.float64)
    mse = ((a - b) ** 2).mean()
    return float("inf") if mse == 0 else 10 * np.log10(255.0 ** 2 / mse)


# ------------------------------------------------------------------ detecção e enquadramento
def _cv2():
    import cv2
    return cv2


def face_box(img_bgr_or_pil):
    """Maior rosto frontal (Haar do OpenCV 4.x). Devolve (x, y, w, h) em pixels ou None."""
    cv2 = _cv2()
    im = img_bgr_or_pil
    if isinstance(im, Image.Image):
        im = cv2.cvtColor(np.asarray(im.convert("RGB")), cv2.COLOR_RGB2BGR)
    g = cv2.cvtColor(im, cv2.COLOR_BGR2GRAY)
    fc = cv2.CascadeClassifier(cv2.data.haarcascades + "haarcascade_frontalface_default.xml")
    m = max(24, min(g.shape) // 12)
    faces = fc.detectMultiScale(g, 1.05, 5, minSize=(m, m))
    if len(faces) == 0:
        return None
    return tuple(int(v) for v in max(faces, key=lambda f: f[2] * f[3]))


def framing_metrics(box, width, height):
    x, y, w, h = box
    return {"faceCx": (x + w / 2) / width, "faceTop": y / height, "faceH": h / height,
            "eyeLineEst": (y + 0.42 * h) / height}


def check_framing(metrics, spec):
    """Compara as métricas com as tolerâncias do padrão. Devolve lista de problemas (vazia = ok)."""
    fr = spec["framing"]
    issues = []
    for key, (lo, hi) in (("faceCx", fr["faceCenterX"]), ("faceH", fr["faceHeight"]), ("eyeLineEst", fr["eyeLine"])):
        v = metrics[key]
        if not lo <= v <= hi:
            issues.append(f"{key}={v:.3f} fora de [{lo}, {hi}]")
    return issues


def light_ratio(img_bgr, box):
    """Razão de luminância (L* do Lab) entre a metade esquerda e a direita da faixa central do rosto."""
    cv2 = _cv2()
    x, y, w, h = box
    L = cv2.cvtColor(img_bgr, cv2.COLOR_BGR2LAB)[..., 0].astype(np.float64)
    f = L[y + h // 4:y + 3 * h // 4, x:x + w]
    return float(f[:, :w // 2].mean() / max(f[:, w // 2:].mean(), 1e-9))


def check_background(img, spec):
    """Confere os cantos superiores contra o fundo padrão (ΔE aproximado em RGB)."""
    bg = make_background(img.width, spec)
    a = np.asarray(img.convert("RGB"), np.float64)
    b = np.asarray(bg, np.float64)
    k = max(8, img.width // 32)
    regions = [(slice(0, k), slice(0, k)), (slice(0, k), slice(img.width - k, img.width))]
    d = max(float(np.abs(a[r] - b[r]).mean()) for r in regions)
    return d, d <= spec["qc"]["backgroundMaxMeanAbs"]


# ------------------------------------------------------------------ semelhança
def dhash(gray, n=16):
    small = np.asarray(Image.fromarray(gray).resize((n + 1, n), Image.LANCZOS), np.int16)
    return (small[:, 1:] > small[:, :-1]).flatten()


def hamming(a, b):
    return int(np.count_nonzero(a != b))


def face_descriptor(img_bgr, box):
    """Descritor proxy de aparência do rosto: dHash 16×16, histograma HSV e HOG da face normalizada.
    Não é reconhecimento facial; serve para triagem de pares parecidos demais."""
    cv2 = _cv2()
    x, y, w, h = box
    pad = int(0.25 * w)
    H, W = img_bgr.shape[:2]
    crop = img_bgr[max(0, y - pad):min(H, y + h + pad), max(0, x - pad):min(W, x + w + pad)]
    crop = cv2.resize(crop, (128, 128), interpolation=cv2.INTER_AREA)
    gray = cv2.cvtColor(crop, cv2.COLOR_BGR2GRAY)
    dh = dhash(gray).astype(np.float64)
    hsv = cv2.cvtColor(crop, cv2.COLOR_BGR2HSV)
    hist = cv2.calcHist([hsv], [0, 1, 2], None, [8, 4, 4], [0, 180, 0, 256, 0, 256]).flatten()
    hist = hist / max(hist.sum(), 1)
    hog = cv2.HOGDescriptor((128, 128), (32, 32), (16, 16), (16, 16), 9).compute(gray).flatten()
    hog = hog / max(np.linalg.norm(hog), 1e-9)
    return {"dhash": dh, "hist": hist, "hog": hog}


def descriptor_distance(a, b):
    """Distância 0–1 (0 = idêntico): média de dHash (Hamming/256), Bhattacharyya do HSV e 1−cosseno do HOG."""
    cv2 = _cv2()
    d1 = float(np.mean(a["dhash"] != b["dhash"]))
    d2 = float(cv2.compareHist(a["hist"].astype(np.float32), b["hist"].astype(np.float32), cv2.HISTCMP_BHATTACHARYYA))
    d3 = float(1 - np.clip(np.dot(a["hog"], b["hog"]), -1, 1))
    return (d1 + d2 + d3) / 3


# ------------------------------------------------------------------ traços e distância de planejamento
def trait_distance(a, b, weights):
    """Distância ponderada entre dois perfis planejados (0 = iguais)."""
    tot = sum(weights.values())
    d = 0.0
    for k, w in weights.items():
        va, vb = a.get(k), b.get(k)
        if isinstance(va, (int, float)) and isinstance(vb, (int, float)):
            d += w * min(1.0, abs(va - vb) / 3.0)
        else:
            d += w * (0.0 if va == vb else 1.0)
    return d / tot


def stable_index(key, n):
    """Índice determinístico em [0, n) a partir de uma chave (ex.: ID estável do personagem + salt)."""
    h = hashlib.sha256(key.encode("utf-8")).digest()
    return int.from_bytes(h[:8], "big") % n


def assign_identity(person_id, candidates, taken, salt="portrait-v1"):
    """Atribui uma identidade de retrato a um personagem, de forma determinística e sem repetir identidades
    já usadas no mesmo contexto (`taken`, ex.: mesma equipe ou mesma lista visível). Sondagem linear."""
    if not candidates:
        raise ValueError("sem candidatos")
    n = len(candidates)
    start = stable_index(f"{salt}:{person_id}", n)
    for k in range(n):
        c = candidates[(start + k) % n]
        if c not in taken:
            return c
    return candidates[start]  # todas usadas: repete de forma determinística (registrar alerta)
