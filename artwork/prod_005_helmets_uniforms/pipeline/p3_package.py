#!/usr/bin/env python3
"""PROD-005: manifestos JSON, MANIFEST.csv (TEC-003) e pacotes para GitHub, validação e Drive.

Uso: p3_package.py <out_dir> <pranchas_dir> <ref_dir> <dest_dir>
"""
import csv
import hashlib
import io
import json
import shutil
import sys
import zipfile
from pathlib import Path

from PIL import Image

OUT, BRD, REF, DEST = (Path(a) for a in sys.argv[1:5])
HR = json.loads((OUT / "helmets" / "p1_helmets_report.json").read_text())
UR = json.loads((OUT / "uniforms" / "p1_uniforms_report.json").read_text())
VER = json.loads((BRD / "PROD-005_verificacoes.json").read_text())
GOD = json.loads((BRD / "PROD-005_godot_shader.json").read_text())
SLOTS = ("primary", "secondary", "tertiary")
ROOT = "prod_005_helmets_uniforms"


def sha(p):
    return hashlib.sha256(Path(p).read_bytes()).hexdigest()


def info(p):
    p = Path(p)
    d = {"file": p.name, "bytes": p.stat().st_size, "sha256": sha(p)}
    if p.suffix == ".png":
        with Image.open(p) as im:
            d["width"], d["height"], d["mode"] = im.width, im.height, im.mode
    return d


repo = DEST / "repo" / "artwork" / ROOT
stage = DEST / "staging" / "assets"
drive = DEST / "drive"
for d in (repo, stage, drive):
    if d.exists():
        shutil.rmtree(d)
for sub in ("helmets/svg", "helmets/png_512", "uniforms/svg", "uniforms/png_1024", "pranchas", "pipeline"):
    (repo / sub).mkdir(parents=True)
for sub in ("helmets/svg", "helmets/png_512", "uniforms/svg", "uniforms/png_1024"):
    (stage / sub).mkdir(parents=True)
for sub in ("capacetes/svg", "capacetes/png_2048", "uniformes/svg", "uniformes/png_4096", "pranchas"):
    (drive / sub).mkdir(parents=True)

rows = []
ORIGIN_H = "PROD-005 padrao vetorial construido em codigo (p1_helmets.py) a partir do conceito ART-005A"
ORIGIN_U = "PROD-005 desenho plano construido em codigo (p1_uniforms.py) a partir do conceito ART-005B"
OBS = "atlas 2D preliminar; sem malha nem UV aprovados"


def row(path, rid, sha256, origin, obs=OBS):
    rows.append({"path": path, "id": rid, "versao": "1", "status": "rascunho", "origem": origin, "licenca": "propria",
                 "sha256": sha256, "fonte_externa_sha256": "", "substitui": "", "aprovacao": "", "observacao": obs})


refs = {}
for f, did, gen in (("ART-005A-capacetes.png", "1OiAOoDqOp9wsfgXnSvZFxo6HEcZWEr3V", "b46a04c4-2dfb-47e1-8c3d-4dbda8502d46"),
                    ("ART-005B-uniformes.png", "1D9q_v5goqYi9Gsl4hexemsivZVU2qAZ1", "6daf5d16-ac54-4c87-8562-d878a5f3de47")):
    refs[f] = {"driveFileId": did, "drivePath": f"01 - MASTER/00 - CONCEITOS APROVADOS/{f}", "sha256": sha(REF / f),
               "bytes": (REF / f).stat().st_size, "panelId": gen}
sym = {"file": "team_symbol_13_hex_c_256.png", "source": "PROD-003 (branch art/prod-003-simbolos-equipes), lido sem alteração",
       "sha256": sha(REF / "team_symbol_13_hex_c_256.png"), "use": "apenas nas pranchas demonstrativas"}

COMMON = {
    "maskEncoding": {
        "independent": "uma máscara cinza de 8 bits por cor (mask_primary, mask_secondary, mask_tertiary); as três somam 255 em cada pixel",
        "packed": "mask_rgb: R = primary, G = secondary, B = tertiary (mesmos valores das máscaras independentes)",
        "formula": "cor = (P*primary + S*secondary + T*tertiary) / 255",
        "layerOrder": "primary é a base; secondary e tertiary são camadas pintadas por cima, na ordem do SVG",
        "runtimeDerivation": "média de blocos do MASTER, arredondada; a primária fecha a soma em 255 (erro máximo 1/255)",
    },
    "categories": {
        "empire_bronze": {"category": "F3000", "compatibility": "conceitual", "validated3D": False},
        "empire_silver": {"category": "F2000", "compatibility": "conceitual", "validated3D": False},
        "empire_gold": {"category": "F1000", "compatibility": "conceitual", "validated3D": False},
        "note": "o mesmo atlas serve às três categorias; nenhuma variação por categoria foi aprovada",
    },
    "finishes": {"values": ["fosco", "brilhante", "metálico"],
                 "note": "acabamento é parâmetro de material em tempo de execução, fora das máscaras; pendente do material 3D"},
    "decalSymbolPreview": sym,
    "verification": {"godotShaderRecolor": GOD},
}

# ------------------------------------------------------------------ capacetes
items = []
for p in HR["patterns"]:
    base, n, key = p["base"], p["n"], p["key"]
    src = OUT / "helmets" / base
    master = {"svg": info(src / f"{base}.svg"), "maskRgb2048": info(src / f"{base}_mask_rgb_2048.png"),
              "preview2048": info(src / f"{base}_preview_2048.png")}
    runtime = {"maskRgb512": info(src / f"{base}_mask_rgb_512.png")}
    for k in SLOTS:
        master[f"mask_{k}_2048"] = info(src / f"{base}_mask_{k}_2048.png")
        runtime[f"mask_{k}_512"] = info(src / f"{base}_mask_{k}_512.png")
    for dst in (repo / "helmets" / "svg", stage / "helmets" / "svg", drive / "capacetes" / "svg"):
        shutil.copy2(src / f"{base}.svg", dst)
    for f in [f"{base}_mask_rgb_512.png"] + [f"{base}_mask_{k}_512.png" for k in SLOTS]:
        shutil.copy2(src / f, repo / "helmets" / "png_512")
        shutil.copy2(src / f, stage / "helmets" / "png_512")
    for f in [f"{base}_mask_rgb_2048.png", f"{base}_preview_2048.png"] + [f"{base}_mask_{k}_2048.png" for k in SLOTS]:
        shutil.copy2(src / f, drive / "capacetes" / "png_2048")
    v = VER["helmets"][base]
    iid = f"helmet:{n:02d}_{key}"
    items.append({"id": iid, "number": n, "key": key, "namePtBr": p["namePtBr"], "nameEn": p["nameEn"],
                  "colorSlots": list(SLOTS), "previewColorsFromPanel": p["previewColors"], "coveragePct": p["coveragePct"],
                  "master": master, "runtime": runtime, "zoneSlotCoveragePct": v["zoneSlotCoveragePct"],
                  "checks": {k: v[k] for k in ("sumMasterMaxErr", "sumRuntimeMaxErr", "derivationMaxErr", "packedEqualsIndependent")},
                  "status": "rascunho"})
    row(f"assets/helmets/svg/{base}.svg", f"{iid}:svg", master["svg"]["sha256"], ORIGIN_H)
    row(f"assets/helmets/png_512/{base}_mask_rgb_512.png", f"{iid}:mask_rgb", runtime["maskRgb512"]["sha256"], ORIGIN_H)
    for k in SLOTS:
        row(f"assets/helmets/png_512/{base}_mask_{k}_512.png", f"{iid}:mask_{k}", runtime[f"mask_{k}_512"]["sha256"], ORIGIN_H)

for f, dsts in (("helmet_atlas_zones.svg", ("svg",)), ("helmet_atlas_zones_512.png", ("png_512",))):
    for dd in dsts:
        shutil.copy2(OUT / "helmets" / f, repo / "helmets" / dd)
        shutil.copy2(OUT / "helmets" / f, stage / "helmets" / dd)
    row(f"assets/helmets/{dsts[0]}/{f}", f"helmet:atlas:{'zones_svg' if f.endswith('svg') else 'zones_png'}",
        sha(OUT / "helmets" / f), "PROD-005 zonas de aplicacao preliminares", "zonas sujeitas a malha e UV reais")
shutil.copy2(OUT / "helmets" / "helmet_atlas_zones.svg", drive / "capacetes" / "svg")
shutil.copy2(OUT / "helmets" / "helmet_atlas_zones_2048.png", drive / "capacetes" / "png_2048")

hman = {
    "schemaVersion": 1, "delivery": "PROD-005", "part": "capacetes",
    "title": "Formula Empire Manager - padrões de capacete dos pilotos", "status": "rascunho",
    "scope": "padrões e máscaras 2D preliminares; não há malha nem mapeamento UV aprovado; compatibilidade 3D NÃO validada",
    "idFormat": "helmet:NN_chave (estável; NN = número do padrão no painel ART-005A)",
    "approvedReference": {"doc": "docs/ART-005A-CAPACETES.md (branch art/005-capacetes-uniformes)", "panel": refs["ART-005A-capacetes.png"]},
    "ownership": "pintura do piloto, independente da equipe; preservar a identidade individual nas transferências (ART-005A)",
    "atlas": {
        "masterSize": HR["masterSize"], "runtimeSize": HR["runtimeSize"],
        "bands": [
            {"index": 0, "name": "left", "yRange": [0, 1 / 3], "u": "0 frente (viseira) -> 1 nuca", "v": "0 topo -> 1 borda inferior"},
            {"index": 1, "name": "top", "yRange": [1 / 3, 2 / 3], "u": "0 frente -> 1 nuca", "v": "0 lado esquerdo -> 1 lado direito"},
            {"index": 2, "name": "right", "yRange": [2 / 3, 1], "u": "0 frente (viseira) -> 1 nuca", "v": "0 topo -> 1 borda inferior"},
        ],
        "visorOpening": {"bands": ["left", "right"], "polygonUV": HR["visorOpening"], "painted": False},
        "outOfAtlas": ["viseira", "borracha inferior", "forro", "aerofólio e saídas de ar"],
        "remapPlan": "quando houver UV aprovado, reamostrar a geometria de p1_helmets.py no mapa UV real (sem redesenho)",
    },
    "decalZones": {"units": "normalizado por faixa: [u0, v0, u1, v1]", "zones": HR["zones"],
                   "types": {"symbol": "símbolo (da equipe ou pessoal do piloto: pendência PROD-005-P05)",
                             "sponsor_side": "patrocinador lateral", "sponsor_chin": "patrocinador da queixeira",
                             "sponsor_top": "patrocinador do topo traseiro"},
                   "outOfAtlasDecals": ["faixa superior da viseira (depende do modelo da viseira)"],
                   "note": "previsão preliminar; não substitui regras de contratos e patrocínios do GDD"},
    **COMMON,
    "verification": {**COMMON["verification"], "minPairwiseMaskDiffPct": VER["helmetsMinPairwise"]},
    "items": items,
}

# ------------------------------------------------------------------ uniformes
uitems = []
for u in UR["uniforms"]:
    base, n, key = u["base"], u["n"], u["key"]
    src = OUT / "uniforms" / base
    master = {"svg": info(src / f"{base}.svg"), "zonesSvg": info(src / f"{base}_zones.svg"),
              "maskRgba4096": info(src / f"{base}_mask_rgb_4096.png"), "maskShape4096": info(src / f"{base}_mask_shape_4096.png"),
              "preview4096": info(src / f"{base}_preview_4096.png"), "zones4096": info(src / f"{base}_zones_4096.png")}
    runtime = {"maskRgba1024": info(src / f"{base}_mask_rgb_1024.png"), "maskShape1024": info(src / f"{base}_mask_shape_1024.png"),
               "zones1024": info(src / f"{base}_zones_1024.png")}
    for k in SLOTS:
        master[f"mask_{k}_4096"] = info(src / f"{base}_mask_{k}_4096.png")
        runtime[f"mask_{k}_1024"] = info(src / f"{base}_mask_{k}_1024.png")
    for f in (f"{base}.svg", f"{base}_zones.svg"):
        for dst in (repo / "uniforms" / "svg", stage / "uniforms" / "svg", drive / "uniformes" / "svg"):
            shutil.copy2(src / f, dst)
    rt = [f"{base}_mask_rgb_1024.png", f"{base}_mask_shape_1024.png", f"{base}_zones_1024.png"] + [f"{base}_mask_{k}_1024.png" for k in SLOTS]
    for f in rt:
        shutil.copy2(src / f, repo / "uniforms" / "png_1024")
        shutil.copy2(src / f, stage / "uniforms" / "png_1024")
    for f in [f"{base}_mask_rgb_4096.png", f"{base}_mask_shape_4096.png", f"{base}_preview_4096.png", f"{base}_zones_4096.png"] + [
            f"{base}_mask_{k}_4096.png" for k in SLOTS]:
        shutil.copy2(src / f, drive / "uniformes" / "png_4096")
    v = VER["uniforms"][base]
    iid = f"uniform:{n:02d}_{key}"
    uitems.append({"id": iid, "number": n, "key": key, "namePtBr": u["namePtBr"], "nameEn": u["nameEn"], "garment": u["garment"],
                   "colorSlots": list(SLOTS), "coveragePctOfGarment": u["coveragePctOfGarment"],
                   "garmentAreaPctOfAtlas": u["garmentAreaPctOfAtlas"], "decalZones": u["zones"],
                   "master": master, "runtime": runtime, "zoneSlotCoveragePct": v["zoneSlotCoveragePct"],
                   "checks": {k: v[k] for k in ("sumMasterMaxErr", "sumRuntimeMaxErr", "derivationMaxErr", "packedEqualsIndependent",
                                                "shapeEqualsPackedAlpha")},
                   "status": "rascunho"})
    row(f"assets/uniforms/svg/{base}.svg", f"{iid}:svg", master["svg"]["sha256"], ORIGIN_U)
    row(f"assets/uniforms/svg/{base}_zones.svg", f"{iid}:zones_svg", master["zonesSvg"]["sha256"], ORIGIN_U, "zonas sujeitas a malha e UV reais")
    row(f"assets/uniforms/png_1024/{base}_mask_rgb_1024.png", f"{iid}:mask_rgba", runtime["maskRgba1024"]["sha256"], ORIGIN_U)
    row(f"assets/uniforms/png_1024/{base}_mask_shape_1024.png", f"{iid}:mask_shape", runtime["maskShape1024"]["sha256"], ORIGIN_U)
    row(f"assets/uniforms/png_1024/{base}_zones_1024.png", f"{iid}:zones_png", runtime["zones1024"]["sha256"], ORIGIN_U, "zonas sujeitas a malha e UV reais")
    for k in SLOTS:
        row(f"assets/uniforms/png_1024/{base}_mask_{k}_1024.png", f"{iid}:mask_{k}", runtime[f"mask_{k}_1024"]["sha256"], ORIGIN_U)

uman = {
    "schemaVersion": 1, "delivery": "PROD-005", "part": "uniformes",
    "title": "Formula Empire Manager - uniformes das equipes", "status": "rascunho",
    "scope": "desenho técnico plano e máscaras 2D preliminares; não há malha nem mapeamento UV aprovado; compatibilidade 3D NÃO validada",
    "idFormat": "uniform:NN_chave (estável; NN = ordem das famílias no painel ART-005B)",
    "approvedReference": {"doc": "docs/ART-005B-UNIFORMES.md (branch art/005-capacetes-uniformes)", "panel": refs["ART-005B-uniformes.png"]},
    "ownership": "cores vinculadas à equipe (primary/secondary/tertiary da equipe); capacetes são independentes; as famílias não criam cargos no GDD",
    "atlas": {
        "masterSize": UR["masterSize"], "runtimeSize": UR["runtimeSize"],
        "views": [
            {"index": 0, "name": "front", "xRange": [0, 0.5], "u": "0 lado direito do usuário (esquerda da imagem) -> 1", "v": "0 topo -> 1 pés"},
            {"index": 1, "name": "back", "xRange": [0.5, 1], "u": "0 lado esquerdo do usuário (esquerda da imagem) -> 1", "v": "0 topo -> 1 pés"},
        ],
        "shapeMask": "mask_shape (e o alfa da mask_rgb) marca onde há tecido; fora dele as máscaras de cor valem primary = 255 e não têm efeito",
        "outOfAtlas": ["botas", "luvas", "cinto e fivela", "zíper e botões", "crachá", "fones", "boné", "capacete (ver helmet:*)"],
        "remapPlan": "quando houver malha e UV aprovados, reamostrar as peças de p1_uniforms.py no UV real; costuras e caimento não foram modelados",
    },
    "decalZones": {"units": "normalizado por vista: [u0, v0, u1, v1]",
                   "types": {"team_symbol": "símbolo da equipe (PROD-003)", "sponsor_chest": "patrocinador do peito",
                             "sponsor_sleeve_r": "patrocinador da manga direita", "sponsor_sleeve_l": "patrocinador da manga esquerda",
                             "sponsor_belt": "patrocinador da cintura", "sponsor_leg_r": "patrocinador da coxa direita",
                             "sponsor_leg_l": "patrocinador da coxa esquerda", "sponsor_back": "patrocinador principal das costas",
                             "sponsor_back_lower": "patrocinador secundário das costas"},
                   "note": "zonas por item em items[].decalZones; previsão preliminar, não substitui regras de patrocínio do GDD"},
    **COMMON,
    "verification": {**COMMON["verification"], "minPairwiseMaskDiffPct": VER["uniformsMinPairwise"],
                     "pairwiseNote": "medida sobre o atlas inteiro; as silhuetas também diferem entre os tipos"},
    "items": uitems,
}

for name, man, sub, dsub in (("manifest.json", hman, "helmets", "capacetes"), ("manifest.json", uman, "uniforms", "uniformes")):
    txt = json.dumps(man, indent=2, ensure_ascii=False) + "\n"
    (repo / sub / name).write_text(txt, encoding="utf-8")
    (drive / dsub / name).write_text(txt, encoding="utf-8")
buf = io.StringIO()
w = csv.DictWriter(buf, fieldnames=list(rows[0]), lineterminator="\n")
w.writeheader()
w.writerows(rows)
(repo / "MANIFEST.csv").write_text(buf.getvalue(), encoding="utf-8")
(stage / "MANIFEST.csv").write_text(buf.getvalue(), encoding="utf-8")
(drive / "MANIFEST.csv").write_text(buf.getvalue(), encoding="utf-8")
(repo / ".gdignore").write_text("")

for f in sorted(BRD.iterdir()):
    shutil.copy2(f, drive / "pranchas")
    if f.suffix == ".png":
        with Image.open(f) as im:
            sc = min(1.0, 1200 / im.width)
            im.convert("RGB").resize((int(im.width * sc), int(im.height * sc)), Image.LANCZOS).save(repo / "pranchas" / f.name, optimize=True)
    else:
        shutil.copy2(f, repo / "pranchas")
for s in sorted(Path(__file__).parent.glob("*.py")):
    shutil.copy2(s, repo / "pipeline")

z = drive / "PROD-005_capacetes_uniformes_completo.zip"
with zipfile.ZipFile(z, "w", zipfile.ZIP_DEFLATED) as zz:
    for part in ("helmets", "uniforms"):
        for f in sorted((OUT / part).rglob("*")):
            if f.is_file():
                zz.write(f, f"{part}/{f.relative_to(OUT / part)}")
    zz.write(drive / "capacetes" / "manifest.json", "helmets/manifest.json")
    zz.write(drive / "uniformes" / "manifest.json", "uniforms/manifest.json")
    zz.write(repo / "MANIFEST.csv", "MANIFEST.csv")
    for f in sorted(BRD.iterdir()):
        zz.write(f, f"_pranchas/{f.name}")
    for s in sorted((repo / "pipeline").glob("*.py")):
        zz.write(s, f"_pipeline/{s.name}")
    for s in sorted((Path(__file__).parent.parent / "godot_test").glob("*")):
        zz.write(s, f"_godot_test/{s.name}")  # projeto temporário do teste de shader (fora do repositório)
print("capacetes", len(items), "uniformes", len(uitems), "linhas csv", len(rows), "zip", z.stat().st_size)
