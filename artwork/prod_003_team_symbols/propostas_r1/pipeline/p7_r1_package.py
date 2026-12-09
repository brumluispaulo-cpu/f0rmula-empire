#!/usr/bin/env python3
"""PROD-003 R1: manifesto das propostas e pacotes (GitHub, cópia para validação e Drive).

Uso: p7_r1_package.py <out_r1> <pranchas> <dest>
Não toca nos arquivos oficiais.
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

R1, BRD, DEST = (Path(a) for a in sys.argv[1:4])
designs = json.loads((R1 / "r1_designs.json").read_text())
leg = json.loads((BRD / "R1_legibilidade.json").read_text())
con = json.loads((BRD / "R1_contraste.json").read_text())
msk = json.loads((BRD / "R1_mascaras.json").read_text())

NOTES = {
    "r1s": "versão simplificada redesenhada em geometria limpa sobre o desenho aprovado; preserva pose, silhueta e elementos principais",
    "16_slanted_bars_r1a": "barras inclinadas de alturas crescentes; associação possível com ícone genérico de intensidade de sinal",
    "16_slanted_bars_r1b": "três barras inclinadas em degraus diagonais; parentesco de tema com 11 (linhas de velocidade)",
    "16_slanted_bars_r1c": "dois chevrons espessos; forma genérica, lembra o ícone de avanço rápido de players",
    "18_delta_arrow_r1a": "planta de jato em delta com fuselagem central; sem letra A",
    "18_delta_arrow_r1b": "triângulo dividido em três faixas horizontais com a ponta destacada; sem letra A",
    "18_delta_arrow_r1c": "seta para cima dentro de anel hexagonal; parentesco de forma com 17 (anel hexagonal) e com ícones genéricos de atualização",
}


def sha(p):
    return hashlib.sha256(Path(p).read_bytes()).hexdigest()


def info(p):
    d = {"file": p.name, "bytes": p.stat().st_size, "sha256": sha(p)}
    if p.suffix == ".png":
        with Image.open(p) as im:
            d["width"], d["height"] = im.size
    return d


repo = DEST / "repo" / "artwork" / "prod_003_team_symbols" / "propostas_r1"
stage = DEST / "staging" / "assets" / "team_symbols_r1"
drive = DEST / "drive"
for d in (repo, stage, drive):
    if d.exists():
        shutil.rmtree(d)
for sub in ("svg", "png_256", "pranchas", "pipeline", "qc"):
    (repo / sub).mkdir(parents=True)
for sub in ("svg", "png_256"):
    (stage / sub).mkdir(parents=True)
for sub in ("svg", "png_2048", "pranchas"):
    (drive / sub).mkdir(parents=True)

items, rows = [], []
for dsg in designs:
    base = dsg["base"]
    src = R1 / base
    tag = base.rsplit("_", 1)[1]
    official_id = "team_symbol:" + base[len("team_symbol_"):base.rfind("_")]
    pid = f"{official_id}@{tag}"
    files = {k: info(src / f"{base}{suf}") for k, suf in
             [("svg", ".svg"), ("png256", "_256.png"), ("png512", "_512.png"), ("png2048", "_2048.png"),
              ("mask256", "_mask_256.png"), ("mask512", "_mask_512.png"), ("mask2048", "_mask_2048.png")]}
    for f in (f"{base}.svg",):
        shutil.copy2(src / f, repo / "svg")
        shutil.copy2(src / f, stage / "svg")
        shutil.copy2(src / f, drive / "svg")
    for f in (f"{base}_256.png", f"{base}_mask_256.png"):
        shutil.copy2(src / f, repo / "png_256")
        shutil.copy2(src / f, stage / "png_256")
    shutil.copy2(src / f"{base}_2048.png", drive / "png_2048")
    items.append({
        "proposalId": pid,
        "replacesOfficialId": official_id,
        "kind": dsg["kind"],
        "namePtBr": dsg["namePtBr"],
        "colorSlots": dsg["slots"],
        "slots": [{"slot": k, "sourceColor": v, "maskChannel": "R" if k == "primary" else "G"} for k, v in dsg["colors"].items()],
        "files": files,
        "legibility": {"verdictBySize": leg[base]["verdictBySize"],
                       "thinPct": {s: leg[base][s]["thinPct"] for s in ("24", "32", "48", "64")},
                       "fillInPct": {s: leg[base][s]["fillInPct"] for s in ("24", "32", "48", "64")}},
        "contrast": {k: v["verdict"] for k, v in con[base]["bg"].items()},
        "maskProblems": msk[base]["problems"],
        "note": NOTES.get(base[len("team_symbol_"):], NOTES["r1s"] if tag == "r1s" else ""),
        "status": "proposta_nao_aprovada",
    })
    for kind, path in (("svg", f"svg/{base}.svg"), ("png256", f"png_256/{base}_256.png"), ("mask256", f"png_256/{base}_mask_256.png")):
        rows.append({"path": f"assets/team_symbols_r1/{path}", "id": f"{pid}:{kind}", "versao": "1", "status": "rascunho",
                     "origem": "PROD-003 R1 desenho vetorial construido em codigo (p5_r1_designs.py)",
                     "licenca": "propria", "sha256": files[kind]["sha256"], "fonte_externa_sha256": "", "substitui": "",
                     "aprovacao": "", "observacao": "proposta R1 nao aprovada; nao integrar"})

manifest = {
    "schemaVersion": 1,
    "delivery": "PROD-003 R1",
    "status": "proposta_nao_aprovada",
    "note": "Propostas separadas dos símbolos oficiais. Os arquivos oficiais e o manifest.json da PROD-003 não foram alterados.",
    "idFormat": "team_symbol:NN_chave@r1s|r1a|r1b|r1c (s = simplificada; a, b, c = alternativas)",
    "canvas": {"viewBox": [0, 0, 1024, 1024], "contentMaxSide": 860},
    "maskEncoding": {"R": "primary", "G": "secondary", "B": "não usado", "A": "alfa"},
    "familiesProposal": {
        "status": "proposta_nao_adotada",
        "families": {
            "animals": [1, 2, 3, 4, 5, 6, 24],
            "speed": [7, 8, 9, 10, 11, 12, 16],
            "heraldic": [19, 20, 21, 22, 23, 30],
            "geometric": [13, 14, 15, 17, 18, 28],
            "technological": [25, 26, 27, 29],
        },
    },
    "items": items,
}
txt = json.dumps(manifest, indent=2, ensure_ascii=False) + "\n"
(repo / "manifest_r1.json").write_text(txt, encoding="utf-8")
(drive / "manifest_r1.json").write_text(txt, encoding="utf-8")
buf = io.StringIO()
w = csv.DictWriter(buf, fieldnames=list(rows[0]), lineterminator="\n")
w.writeheader()
w.writerows(rows)
(repo / "MANIFEST_R1.csv").write_text(buf.getvalue(), encoding="utf-8")
(stage.parent / "MANIFEST.csv").write_text(buf.getvalue().replace("assets/team_symbols_r1/", "assets/team_symbols_r1/"), encoding="utf-8")

for f in sorted(BRD.glob("*.json")):
    shutil.copy2(f, repo / "qc")
    shutil.copy2(f, drive / "pranchas")
for f in sorted(BRD.glob("*.png")):
    shutil.copy2(f, drive / "pranchas")
    with Image.open(f) as im:
        scale = min(1.0, 1100 / im.width)
        im.convert("RGB").resize((int(im.width * scale), int(im.height * scale)), Image.LANCZOS).save(repo / "pranchas" / f.name, optimize=True)
for s in sorted(Path(__file__).parent.glob("p[567]_*.py")):
    shutil.copy2(s, repo / "pipeline")

z = drive / "PROD-003-R1_propostas_completo.zip"
with zipfile.ZipFile(z, "w", zipfile.ZIP_DEFLATED) as zz:
    for dsg in designs:
        for f in sorted((R1 / dsg["base"]).iterdir()):
            zz.write(f, f"{dsg['base']}/{f.name}")
    zz.write(drive / "manifest_r1.json", "manifest_r1.json")
    zz.write(repo / "MANIFEST_R1.csv", "MANIFEST_R1.csv")
    for f in sorted(BRD.iterdir()):
        zz.write(f, f"_pranchas/{f.name}")
    for s in sorted((repo / "pipeline").glob("*.py")):
        zz.write(s, f"_pipeline/{s.name}")
print("itens", len(items), "zip", z.stat().st_size, sha(z))
