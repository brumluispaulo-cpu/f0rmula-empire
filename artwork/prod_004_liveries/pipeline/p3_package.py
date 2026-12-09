#!/usr/bin/env python3
"""PROD-004: manifesto, MANIFEST.csv (TEC-003) e pacotes para GitHub, validação e Drive.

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
REP = json.loads((OUT / "p1_report.json").read_text())
VER = json.loads((BRD / "PROD-004_verificacoes.json").read_text())
GOD = json.loads((BRD / "PROD-004_godot_shader.json").read_text())
SLOTS = ("primary", "secondary", "tertiary")


def sha(p):
    return hashlib.sha256(Path(p).read_bytes()).hexdigest()


def info(p):
    p = Path(p)
    d = {"file": p.name, "bytes": p.stat().st_size, "sha256": sha(p)}
    if p.suffix == ".png":
        with Image.open(p) as im:
            d["width"], d["height"], d["mode"] = im.width, im.height, im.mode
    return d


repo = DEST / "repo" / "artwork" / "prod_004_liveries"
stage = DEST / "staging" / "assets" / "liveries"
drive = DEST / "drive"
for d in (repo, stage, drive):
    if d.exists():
        shutil.rmtree(d)
for sub in ("svg", "png_1024", "pranchas", "pipeline"):
    (repo / sub).mkdir(parents=True)
for sub in ("svg", "png_1024"):
    (stage / sub).mkdir(parents=True)
for sub in ("svg", "png_4096", "pranchas"):
    (drive / sub).mkdir(parents=True)

items, rows = [], []
NOTES = {
    "digital": "quadrados de 96 px no atlas 4096 (24 px em 1024); área livre sob as zonas de número e símbolo",
    "asymmetric": "laterais esquerda e direita diferentes de propósito",
    "tricolor": "três blocos com cobertura equilibrada (cerca de 1/3 cada)",
}
for p in REP["patterns"]:
    base, n, key = p["base"], p["n"], p["key"]
    src = OUT / base
    master = {"svg": info(src / f"{base}.svg"), "maskRgb4096": info(src / f"{base}_mask_rgb_4096.png"),
              "preview4096": info(src / f"{base}_preview_4096.png")}
    runtime = {"maskRgb1024": info(src / f"{base}_mask_rgb_1024.png")}
    for k in SLOTS:
        master[f"mask_{k}_4096"] = info(src / f"{base}_mask_{k}_4096.png")
        runtime[f"mask_{k}_1024"] = info(src / f"{base}_mask_{k}_1024.png")
    shutil.copy2(src / f"{base}.svg", repo / "svg")
    shutil.copy2(src / f"{base}.svg", stage / "svg")
    shutil.copy2(src / f"{base}.svg", drive / "svg")
    for f in [f"{base}_mask_rgb_1024.png"] + [f"{base}_mask_{k}_1024.png" for k in SLOTS]:
        shutil.copy2(src / f, repo / "png_1024")
        shutil.copy2(src / f, stage / "png_1024")
    for f in [f"{base}_mask_rgb_4096.png", f"{base}_preview_4096.png"] + [f"{base}_mask_{k}_4096.png" for k in SLOTS]:
        shutil.copy2(src / f, drive / "png_4096")
    v = VER["patterns"][base]
    items.append({
        "id": f"livery:{n:02d}_{key}", "number": n, "key": key, "namePtBr": p["namePtBr"], "nameEn": p["nameEn"],
        "colorSlots": list(SLOTS), "coveragePct": v["coveragePct"],
        "master": master, "runtime": runtime,
        "zoneSlotCoveragePct": VER["zoneSlotCoverage"][base],
        "note": NOTES.get(key, ""), "status": "rascunho",
    })
    for kind, path, finfo in ([("svg", f"svg/{base}.svg", master["svg"]), ("mask_rgb", f"png_1024/{base}_mask_rgb_1024.png", runtime["maskRgb1024"])]
                              + [(f"mask_{k}", f"png_1024/{base}_mask_{k}_1024.png", runtime[f"mask_{k}_1024"]) for k in SLOTS]):
        rows.append({"path": f"assets/liveries/{path}", "id": f"livery:{n:02d}_{key}:{kind}", "versao": "1", "status": "rascunho",
                     "origem": "PROD-004 padrao vetorial construido em codigo (p1_liveries.py) a partir do conceito ART-004B",
                     "licenca": "propria", "sha256": finfo["sha256"], "fonte_externa_sha256": "", "substitui": "",
                     "aprovacao": "", "observacao": "atlas 2D preliminar; sem modelo 3D nem UV aprovados"})

for f, dst in (("livery_atlas_zones_1024.png", "png_1024"), ("livery_atlas_zones.svg", "svg")):
    shutil.copy2(OUT / f, repo / dst)
    shutil.copy2(OUT / f, stage / dst)
shutil.copy2(OUT / "livery_atlas_zones_4096.png", drive / "png_4096")
shutil.copy2(OUT / "livery_atlas_zones.svg", drive / "svg")
for f, k in (("livery_atlas_zones_1024.png", "zones_png"), ("livery_atlas_zones.svg", "zones_svg")):
    rows.append({"path": f"assets/liveries/{'png_1024' if f.endswith('png') else 'svg'}/{f}", "id": f"livery:atlas:{k}",
                 "versao": "1", "status": "rascunho", "origem": "PROD-004 zonas de aplicacao preliminares", "licenca": "propria",
                 "sha256": sha(OUT / f), "fonte_externa_sha256": "", "substitui": "", "aprovacao": "", "observacao": "zonas sujeitas ao UV real"})

refs = {}
for f, did, gen in (("ART-004B-pinturas.png", "1IxH22ittmE3EE7cCsK9lOo7QsvvC9m8-", "d46c4d87-f7ae-4789-be09-270360e36c17"),
                    ("ART-004A-escala-revisada.png", "1QrB2Pzaec2WWetihqHU-hgI7KwyzQ9R7", "084dc09c-eacd-4dee-b05d-e9c70d21b823")):
    refs[f] = {"driveFileId": did, "drivePath": f"01 - MASTER/00 - CONCEITOS APROVADOS/{f}", "sha256": sha(REF / f),
               "bytes": (REF / f).stat().st_size, "generationId": gen}

manifest = {
    "schemaVersion": 1,
    "delivery": "PROD-004",
    "title": "Formula Empire Manager - padrões de pintura dos carros",
    "status": "rascunho",
    "scope": "padrões e máscaras 2D preliminares; não há modelo 3D nem mapeamento UV aprovado, compatibilidade 3D NÃO validada",
    "idFormat": "livery:NN_chave (estável; NN = número do padrão no painel ART-004B)",
    "atlas": {
        "masterSize": 4096, "runtimeSize": 1024,
        "bands": [
            {"index": 0, "name": "left", "yRange": [0, 1 / 3], "u": "0 bico -> 1 traseira", "v": "0 topo -> 1 assoalho"},
            {"index": 1, "name": "top", "yRange": [1 / 3, 2 / 3], "u": "0 bico -> 1 traseira", "v": "0 lado esquerdo -> 1 lado direito"},
            {"index": 2, "name": "right", "yRange": [2 / 3, 1], "u": "0 bico -> 1 traseira", "v": "0 topo -> 1 assoalho"},
        ],
        "outOfAtlas": ["asa dianteira", "asa traseira e placas laterais", "rodas", "halo", "capacete", "espelhos"],
        "remapPlan": "quando houver UV aprovado, reamostrar a geometria de p1_liveries.py no mapa UV real (sem redesenho)",
    },
    "maskEncoding": {
        "independent": "uma máscara cinza de 8 bits por cor (mask_primary, mask_secondary, mask_tertiary); as três somam 255 em cada pixel",
        "packed": "mask_rgb: R = primary, G = secondary, B = tertiary (mesmos valores das máscaras independentes)",
        "formula": "cor = (P*primary + S*secondary + T*tertiary) / (P + S + T)",
        "layerOrder": "primary é a base de toda a carroceria; secondary e tertiary pintadas por cima, nessa ordem",
    },
    "finishes": {"values": ["fosco", "brilhante", "metálico"],
                 "note": "acabamento é parâmetro de material em tempo de execução, não está nas máscaras; definição pendente do material 3D"},
    "categories": {
        "empire_bronze": {"category": "F3000", "compatibility": "conceitual", "validated3D": False},
        "empire_silver": {"category": "F2000", "compatibility": "conceitual", "validated3D": False},
        "empire_gold": {"category": "F1000", "compatibility": "conceitual", "validated3D": False},
        "note": "o mesmo atlas e as mesmas zonas servem às três categorias; tamanhos físicos dos decalques dependem dos modelos 3D",
    },
    "decalZones": {"units": "normalizado por faixa: [u0, v0, u1, v1]", "zones": REP["zones"],
                   "types": {"number": "número do piloto (01-99, regras do GDD)", "team_symbol": "símbolo da equipe (PROD-003)",
                             "sponsor_main": "patrocinador principal", "sponsor_nose": "patrocinador secundário"},
                   "note": "previsão preliminar; não substitui regras de numeração e contratos do GDD"},
    "references": refs,
    "verification": {"godotShaderRecolor": GOD, "minPairwiseMaskDiffPct": VER["minPairwise"]},
    "items": items,
}
txt = json.dumps(manifest, indent=2, ensure_ascii=False) + "\n"
(repo / "manifest.json").write_text(txt, encoding="utf-8")
(drive / "manifest.json").write_text(txt, encoding="utf-8")
buf = io.StringIO()
w = csv.DictWriter(buf, fieldnames=list(rows[0]), lineterminator="\n")
w.writeheader()
w.writerows(rows)
(repo / "MANIFEST.csv").write_text(buf.getvalue(), encoding="utf-8")
(stage.parent / "MANIFEST.csv").write_text(buf.getvalue(), encoding="utf-8")
(repo / ".gdignore").write_text("")

for f in sorted(BRD.iterdir()):
    shutil.copy2(f, drive / "pranchas")
    if f.suffix == ".png":
        with Image.open(f) as im:
            sc = min(1.0, 1200 / im.width)
            im.convert("RGB").resize((int(im.width * sc), int(im.height * sc)), Image.LANCZOS).save(repo / "pranchas" / f.name, optimize=True)
    else:
        shutil.copy2(f, repo / "pranchas")
for s in sorted(Path(__file__).parent.glob("p[1-3]_*.py")):
    shutil.copy2(s, repo / "pipeline")

z = drive / "PROD-004_pinturas_completo.zip"
with zipfile.ZipFile(z, "w", zipfile.ZIP_DEFLATED) as zz:
    for p in REP["patterns"]:
        for f in sorted((OUT / p["base"]).iterdir()):
            zz.write(f, f"{p['base']}/{f.name}")
    for f in ("livery_atlas_zones.svg", "livery_atlas_zones_4096.png", "livery_atlas_zones_1024.png"):
        zz.write(OUT / f, f"_atlas/{f}")
    zz.write(drive / "manifest.json", "manifest.json")
    zz.write(repo / "MANIFEST.csv", "MANIFEST.csv")
    for f in sorted(BRD.iterdir()):
        zz.write(f, f"_pranchas/{f.name}")
    for s in sorted((repo / "pipeline").glob("*.py")):
        zz.write(s, f"_pipeline/{s.name}")
print("itens", len(items), "linhas csv", len(rows), "zip", z.stat().st_size)
