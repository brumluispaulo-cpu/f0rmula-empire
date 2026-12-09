"""PROD-003 etapa 2: vetoriza cada símbolo por camada de cor (potrace), normaliza
em tela 1024x1024 e gera PNG coloridos e máscaras RG (R = primary, G = secondary).
Uso: python3 -I p2_vectorize.py <seg_dir> <saida_dir>
Requer: potrace 1.16 e rsvg-convert no PATH. Determinístico para a mesma entrada.
"""
import sys, os, re, json, subprocess, tempfile
import numpy as np
from PIL import Image
from scipy import ndimage as ndi

SEG, OUT = sys.argv[1], sys.argv[2]
U = 16              # fator de ampliação antes do traçado
CANVAS = 1024       # unidades do viewBox
CONTENT = 860       # maior dimensão do símbolo dentro da tela (margem de 82 unidades, ~8%)
SMOOTH_SIGMA = 0.5  # suavização (em pixels da fonte) antes do limiar: remove o serrilhado da ampliação
MIN_GROUP_PCT = 3.0  # grupos menores são incorporados ao grupo de cor mais próximo
MIN_PCT_OVERRIDE = {27: 0.5}  # núcleo azul do átomo é pequeno, mas é cor própria do desenho
POTRACE = ["potrace", "-s", "--flat", "-t", "200", "-a", "1.0", "-O", "0.4", "-u", "10"]
SIZES = [256, 512, 2048]
SLOT_NAMES = ["primary", "secondary"]
MASK_FILL = {"primary": "#FF0000", "secondary": "#00FF00"}

NAMES = [
    ("lion", "Leão", "Lion"), ("eagle", "Águia", "Eagle"), ("wolf", "Lobo", "Wolf"),
    ("panther", "Pantera", "Panther"), ("bull", "Touro", "Bull"),
    ("cobra", "Cobra", "Cobra"), ("checkered_flag", "Bandeira quadriculada", "Checkered flag"),
    ("speedometer", "Velocímetro", "Speedometer"), ("stylized_s", "S estilizado", "Stylized S"),
    ("lightning", "Raio", "Lightning bolt"),
    ("speed_lines", "Linhas de velocidade", "Speed lines"), ("arrow_blade", "Lâmina em flecha", "Arrow blade"),
    ("hex_c", "Hexágono C", "Hex C"), ("twin_peaks", "Picos gêmeos", "Twin peaks"), ("cube", "Cubo", "Cube"),
    ("slanted_bars", "Barras inclinadas", "Slanted bars"), ("hex_ring", "Anel hexagonal", "Hex ring"),
    ("delta_arrow", "Flecha delta", "Delta arrow"), ("checkered_shield", "Escudo quadriculado", "Checkered shield"),
    ("winged_star_shield", "Escudo alado com estrela", "Winged star shield"),
    ("laurel_star", "Louros com estrela", "Laurel star"), ("crown", "Coroa", "Crown"),
    ("tower_shield", "Escudo torre", "Tower shield"), ("dragon", "Dragão", "Dragon"),
    ("gear_wing", "Engrenagem alada", "Winged gear"),
    ("chip", "Chip", "Chip"), ("atom", "Átomo", "Atom"), ("hex_cluster", "Colmeia hexagonal", "Hex cluster"),
    ("orbit_a", "A orbital", "Orbital A"), ("wings", "Asas", "Wings"),
]
FAMILIES = ["animals", "speed", "geometric", "heraldic", "technological", "abstract"]

meta = json.load(open(f"{SEG}/segment_meta.json"))
os.makedirs(OUT, exist_ok=True)
report = []


def hexc(rgb):
    return "#%02X%02X%02X" % tuple(int(round(v)) for v in rgb)


def trace(mask_hi):
    """Traça uma máscara binária ampliada; devolve o conteúdo SVG interno e a transformação do potrace."""
    with tempfile.TemporaryDirectory() as td:
        pbm, svg = os.path.join(td, "m.pbm"), os.path.join(td, "m.svg")
        Image.fromarray(np.where(mask_hi, 0, 255).astype(np.uint8)).convert("1").save(pbm)
        subprocess.run(POTRACE + ["-o", svg, pbm], check=True)
        txt = open(svg).read()
    g = re.search(r'<g transform="([^"]+)"[^>]*>(.*?)</g>', txt, re.S)
    paths = re.findall(r'<path d="([^"]+)"', g.group(2))
    return g.group(1), paths


for m in meta:
    n = m["n"]
    key, name_pt, name_en = NAMES[n - 1]
    d = np.load(f"{SEG}/cell_{n:02d}.npz")
    alpha, fg, gmap = d["alpha"], d["fg"], d["gmap"]
    groups = [(g, v) for g, v in m["groups"].items()]
    major = [g for g, v in groups if v["pct"] >= MIN_PCT_OVERRIDE.get(n, MIN_GROUP_PCT)][:2]
    medians = {g: np.array(m["groups"][g]["median"], float) for g in major}
    # rótulo por pixel sólido: grupo principal ou o mais próximo em cor
    H, W = alpha.shape
    lab = np.full((H, W), -1, int)
    solid = alpha > 0.6
    for yy, xx in zip(*np.nonzero(solid)):
        g = gmap[yy, xx]
        if g in major:
            lab[yy, xx] = major.index(g)
        else:
            dists = [np.linalg.norm(fg[yy, xx] - medians[k]) for k in major]
            lab[yy, xx] = int(np.argmin(dists))
    # pixels de borda (semitransparentes) herdam o rótulo do sólido mais próximo
    _, (iy, ix) = ndi.distance_transform_edt(lab < 0, return_indices=True)
    lab_full = lab[iy, ix]
    # cor de cada camada = mediana das cores sólidas do grupo (sem gradiente)
    fills = [hexc(np.median(fg[(lab == k) & solid], axis=0)) for k in range(len(major))]
    # caixa do conteúdo e normalização
    ys_, xs_ = np.nonzero(alpha > 0.5)
    bx0, by0, bx1, by1 = xs_.min(), ys_.min(), xs_.max() + 1, ys_.max() + 1
    s = CONTENT / (max(bx1 - bx0, by1 - by0) * U)
    cx, cy = (bx0 + bx1) / 2 * U, (by0 + by1) / 2 * U
    ox, oy = CANVAS / 2 - s * cx, CANVAS / 2 - s * cy
    def up(arr):
        hi = np.asarray(Image.fromarray(arr.astype(np.float32), "F").resize((W * U, H * U), Image.BICUBIC))
        return ndi.gaussian_filter(hi, SMOOTH_SIGMA * U)

    a_hi = up(alpha)
    lab_hi = np.asarray(Image.fromarray(lab_full.astype(np.int32)).resize((W * U, H * U), Image.NEAREST))
    layers = []
    for k in range(len(major)):
        cov = up(alpha * (lab_full == k)) > 0.5
        cov &= a_hi > 0.5
        if k == 0 and len(major) > 1:
            # camada de baixo levemente expandida sob a de cima: evita fresta entre cores
            other = up(alpha * (lab_full == 1)) > 0.5
            cov |= ndi.binary_dilation(cov, iterations=3) & ndi.binary_dilation(other, iterations=3)
        tr, paths = trace(cov)
        layers.append((SLOT_NAMES[k], fills[k], tr, paths))

    def svg_doc(fill_map, title=True):
        out = [f'<svg xmlns="http://www.w3.org/2000/svg" viewBox="0 0 {CANVAS} {CANVAS}" '
               f'width="{CANVAS}" height="{CANVAS}">']
        if title:
            out.append(f"<title>Formula Empire Manager - team symbol {n:02d} ({name_en})</title>")
        out.append(f'<g id="symbol" transform="translate({ox:.4f} {oy:.4f}) scale({s:.8f})">')
        for slot, fill, tr, paths in layers:
            out.append(f'<g id="slot_{slot}" fill="{fill_map.get(slot, fill)}" transform="{tr}">')
            out.extend(f'<path d="{p}"/>' for p in paths)
            out.append("</g>")
        out.append("</g></svg>\n")
        return "\n".join(out)

    base = f"team_symbol_{n:02d}_{key}"
    sd = os.path.join(OUT, base)
    os.makedirs(sd, exist_ok=True)
    open(f"{sd}/{base}.svg", "w").write(svg_doc({}))
    mask_svg = f"{sd}/.mask.svg"
    open(mask_svg, "w").write(svg_doc(MASK_FILL, title=False))
    for size in SIZES:
        subprocess.run(["rsvg-convert", "-w", str(size), "-h", str(size), "-f", "png",
                        "-o", f"{sd}/{base}_{size}.png", f"{sd}/{base}.svg"], check=True)
        subprocess.run(["rsvg-convert", "-w", str(size), "-h", str(size), "-f", "png",
                        "-o", f"{sd}/{base}_mask_{size}.png", mask_svg], check=True)
    os.remove(mask_svg)
    report.append({"n": n, "key": key, "namePtBr": name_pt, "nameEn": name_en,
                   "familyPanel": FAMILIES[(n - 1) // 5], "base": base,
                   "slots": [{"slot": sl, "sourceColor": f, "pathCount": len(p)} for sl, f, _, p in layers],
                   "sourceBoxPx": [int(bx0), int(by0), int(bx1), int(by1)],
                   "sourceMaxSidePx": int(max(bx1 - bx0, by1 - by0))})
    print(n, base, [(l[0], l[1], len(l[3])) for l in layers], "srcmax", report[-1]["sourceMaxSidePx"])
json.dump(report, open(f"{OUT}/vectorize_report.json", "w"), indent=1, ensure_ascii=False)
