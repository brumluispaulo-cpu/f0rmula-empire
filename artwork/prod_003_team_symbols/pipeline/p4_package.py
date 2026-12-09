#!/usr/bin/env python3
"""PROD-003 etapa 4: manifesto JSON, MANIFEST.csv (formato TEC-003), pacotes GitHub e Drive.

Uso: p4_package.py <out_dir> <work_dir> <dest_dir>
Cria em <dest_dir>:
  repo/artwork/prod_003_team_symbols/   (arquivos para o GitHub: SVG, PNG 256 cor e máscara, manifestos)
  staging/assets/team_symbols/...       (cópia no layout de assets/ para rodar validate_art.py)
  drive/                                (arquivos para o Drive: SVG, 2048, catálogo, manifesto, zip completo)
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

OUT, WORK, DEST = (Path(a) for a in sys.argv[1:4])
REPORT = json.loads((OUT / "vectorize_report.json").read_text())
LEG = json.loads((WORK / "legibility.json").read_text())
SEG = {m["n"]: m for m in json.loads((WORK / "seg" / "segment_meta.json").read_text())}

SOURCE = {
    "artId": "ART-003",
    "file": "ART-003-simbolos.png",
    "driveFileId": "1P2wmxZMGx6BXRY2-i7CaNVblut0sXZEo",
    "drivePath": "01 - MASTER/00 - CONCEITOS APROVADOS/ART-003-simbolos.png",
    "sha256": "65813df23f5d1969edb96074fe404e4bb0b7a9f3f48489df18936caf4b31f1a4",
    "bytes": 1695632,
    "size": [1536, 1024],
    "generationId": "c28cb7a4-fa0c-44e8-a516-c0f13d0695a2",
    "origin": "imagem gerada por IA e aprovada pelo criador (ART-003)",
}

# Proposta de reclassificação: NÃO adotada. A família oficial continua sendo a da linha do painel.
FAMILY_SUGGESTED = {6: "animals", 16: "speed", 17: "geometric", 18: "geometric", 21: "heraldic",
                    22: "heraldic", 23: "heraldic", 24: "animals", 26: "technological",
                    27: "technological", 28: "geometric"}

# Semelhança visual com marcas conhecidas: avaliação visual do executor, sem busca em bases de marcas.
ORIGINALITY = {
    16: ("medio_alto", "barras inclinadas brancas e vermelhas lembram o estilo do logotipo da Fórmula 1 (2018)"),
    18: ("medio_alto", "a flecha em A sobre chevron lembra o logotipo da Alpine"),
    27: ("baixo_medio", "átomo com órbitas elípticas lembra o logotipo do React e outros ícones de átomo"),
    5: ("baixo_medio", "cabeça de touro frontal associa-se a Red Bull e Lamborghini, embora o desenho seja diferente"),
    1: ("baixo_medio", "leão de perfil dourado pode lembrar a Peugeot; desenho distinto"),
    10: ("baixo", "raio é motivo genérico; associação fraca com a Opel"),
    20: ("baixo", "escudo alado com estrela é motivo militar e de aviação genérico"),
    30: ("baixo", "asas estilizadas são motivo genérico em marcas automotivas"),
}


def sha(p):
    return hashlib.sha256(Path(p).read_bytes()).hexdigest()


def info(p):
    p = Path(p)
    d = {"file": p.name, "bytes": p.stat().st_size, "sha256": sha(p)}
    if p.suffix == ".png":
        with Image.open(p) as im:
            d["width"], d["height"], d["mode"] = im.width, im.height, im.mode
    return d


repo = DEST / "repo" / "artwork" / "prod_003_team_symbols"
stage = DEST / "staging" / "assets" / "team_symbols"
drive = DEST / "drive"
for d in (repo, stage, drive):
    if d.exists():
        shutil.rmtree(d)
for sub in ("svg", "png_256"):
    (repo / sub).mkdir(parents=True)
    (stage / sub).mkdir(parents=True)
for sub in ("svg", "png_2048", "catalogo"):
    (drive / sub).mkdir(parents=True)

items, csv_rows = [], []
for rec in REPORT:
    n, base = rec["n"], rec["base"]
    src = OUT / base
    files = {
        "svg": info(src / f"{base}.svg"),
        "png256": info(src / f"{base}_256.png"),
        "png512": info(src / f"{base}_512.png"),
        "png2048": info(src / f"{base}_2048.png"),
        "mask256": info(src / f"{base}_mask_256.png"),
        "mask512": info(src / f"{base}_mask_512.png"),
        "mask2048": info(src / f"{base}_mask_2048.png"),
    }
    # GitHub: matriz SVG e o conjunto Android (256 cor + máscara 256)
    shutil.copy2(src / f"{base}.svg", repo / "svg")
    shutil.copy2(src / f"{base}_256.png", repo / "png_256")
    shutil.copy2(src / f"{base}_mask_256.png", repo / "png_256")
    shutil.copy2(src / f"{base}.svg", stage / "svg")
    shutil.copy2(src / f"{base}_256.png", stage / "png_256")
    shutil.copy2(src / f"{base}_mask_256.png", stage / "png_256")
    # Drive: matriz SVG e alta resolução
    shutil.copy2(src / f"{base}.svg", drive / "svg")
    shutil.copy2(src / f"{base}_2048.png", drive / "png_2048")

    risk, note = ORIGINALITY.get(n, ("baixo", "motivo genérico; nenhuma semelhança marcante identificada na inspeção visual"))
    leg = LEG[base]
    sid = f"team_symbol:{n:02d}_{rec['key']}"
    items.append({
        "id": sid,
        "number": n,
        "key": rec["key"],
        "namePtBr": rec["namePtBr"],
        "nameEn": rec["nameEn"],
        "familyPanel": rec["familyPanel"],
        "familySuggested": FAMILY_SUGGESTED.get(n, rec["familyPanel"]),
        "familySuggestedStatus": "proposta_nao_adotada" if n in FAMILY_SUGGESTED else "igual_ao_painel",
        "colorSlots": [s["slot"] for s in rec["slots"]],
        "slots": [{"slot": s["slot"], "sourceColor": s["sourceColor"], "maskChannel": "R" if s["slot"] == "primary" else "G"}
                  for s in rec["slots"]],
        "files": files,
        "source": {"cellBoxPx": SEG[n]["cellBox"], "symbolBoxInCellPx": rec["sourceBoxPx"],
                   "sourceMaxSidePx": rec["sourceMaxSidePx"]},
        "legibility": {"verdict": leg["verdict"],
                       "thinPct": {s: leg[s]["thinPct"] for s in ("32", "48", "64")},
                       "componentsAtSize": {s: leg[s]["componentsAtSize"] for s in ("32", "48", "64")}},
        "originality": {"similarityRisk": risk, "note": note},
        "status": "rascunho",
    })
    for kind, path in (("svg", f"svg/{base}.svg"), ("png256", f"png_256/{base}_256.png"),
                       ("mask256", f"png_256/{base}_mask_256.png")):
        csv_rows.append({
            "path": f"assets/team_symbols/{path}",
            "id": f"{sid}:{kind}",
            "versao": "1",
            "status": "rascunho",
            "origem": f"ART-003 geracao {SOURCE['generationId']} vetorizado PROD-003 (potrace)",
            "licenca": "propria",
            "sha256": files[kind]["sha256"],
            "fonte_externa_sha256": SOURCE["sha256"],
            "substitui": "",
            "aprovacao": "",
            "observacao": f"simbolo {n:02d} {rec['key']}; aguardando auditoria",
        })

manifest = {
    "schemaVersion": 1,
    "delivery": "PROD-003",
    "title": "Formula Empire Manager - símbolos das equipes",
    "status": "rascunho",
    "count": len(items),
    "idFormat": "team_symbol:NN_key (estável; NN = posição no painel ART-003)",
    "canvas": {"viewBox": [0, 0, 1024, 1024], "contentMaxSide": 860, "marginPct": 8.0, "alignment": "centro da caixa do desenho"},
    "maskEncoding": {"R": "primary", "G": "secondary", "B": "não usado", "A": "alfa (cobertura)",
                     "note": "cor final = (R*primary + G*secondary)/(R+G), alfa = A; símbolos de uma camada só têm R"},
    "pngSizes": [256, 512, 2048],
    "source": SOURCE,
    "tools": {"segmentation": "Python 3 + numpy/scipy (p1_segment.py)", "tracing": "potrace 1.16",
              "render": "rsvg-convert (librsvg)", "catalog": "Pillow"},
    "limitations": [
        "fonte com cerca de 85 a 163 px no maior lado por símbolo; o vetor é traçado automático, não redesenho manual",
        "PNG 512 e 2048 são renderizações do vetor; não acrescentam detalhe que não existia na fonte",
        "gradientes da fonte foram achatados para uma cor por camada (necessário para máscara de cor)",
        "regiões internas escuras viraram espaço negativo transparente",
        "detalhes de cor menores que 3% da área foram incorporados à camada mais próxima (exceção: núcleo azul do 27)",
        "família oficial mantida como no painel; familySuggested é proposta não adotada",
        "originalidade avaliada só visualmente, sem busca em bases de marcas; não é parecer jurídico",
    ],
    "items": items,
}
mjson = json.dumps(manifest, indent=2, ensure_ascii=False) + "\n"
for d in (repo, drive):
    (d / "manifest.json").write_text(mjson, encoding="utf-8")

buf = io.StringIO()
w = csv.DictWriter(buf, fieldnames=["path", "id", "versao", "status", "origem", "licenca", "sha256",
                                    "fonte_externa_sha256", "substitui", "aprovacao", "observacao"], lineterminator="\n")
w.writeheader()
w.writerows(csv_rows)
(repo / "MANIFEST.csv").write_text(buf.getvalue(), encoding="utf-8")
(stage.parent / "MANIFEST.csv").write_text(buf.getvalue(), encoding="utf-8")

(repo / ".gdignore").write_text("")
shutil.copy2(OUT / "_catalog" / "PROD-003_catalogo_fundo_escuro.png", repo / "catalogo_previa.png")
# prévia reduzida para o repositório (menor peso)
with Image.open(repo / "catalogo_previa.png") as im:
    im.resize((im.width // 2, im.height // 2), Image.LANCZOS).save(repo / "catalogo_previa.png", optimize=True)
scripts = repo / "pipeline"
scripts.mkdir()
for s in sorted((Path(__file__).parent).glob("p[1-4]_*.py")):
    shutil.copy2(s, scripts)

for f in sorted((OUT / "_catalog").glob("*.png")):
    shutil.copy2(f, drive / "catalogo")
shutil.copy2(WORK / "legibility.json", drive / "catalogo" / "PROD-003_legibilidade.json")

zpath = drive / "PROD-003_simbolos_equipes_completo.zip"
with zipfile.ZipFile(zpath, "w", zipfile.ZIP_DEFLATED) as z:
    for rec in REPORT:
        for f in sorted((OUT / rec["base"]).iterdir()):
            z.write(f, f"{rec['base']}/{f.name}")
    z.write(drive / "manifest.json", "manifest.json")
    z.write(repo / "MANIFEST.csv", "MANIFEST.csv")
    for f in sorted((OUT / "_catalog").glob("*.png")):
        z.write(f, f"_catalogo/{f.name}")
    for s in sorted(scripts.glob("*.py")):
        z.write(s, f"_pipeline/{s.name}")

print("itens", len(items), "linhas csv", len(csv_rows))
print("zip", zpath.stat().st_size, sha(zpath))
