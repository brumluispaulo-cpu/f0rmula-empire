#!/usr/bin/env python3
"""PROD-006: manifesto JSON da biblioteca de retratos, fundo padrão e guia de enquadramento.

Uso: p4_manifest.py <saida_dir> <repo_dir> [<calibracao.json> <similaridade.json>]

Lê `_plan.json` e `plan_stats.json` (p1_plan.py), grava em <repo_dir>:
  manifest.json, bg/portrait_bg_standard_{2048.png,512.webp}, guides/portrait_guide_framing_2048.png
"""
import hashlib
import json
import sys
from pathlib import Path

from PIL import Image, ImageDraw

sys.path.insert(0, str(Path(__file__).parent))
from portrait_lib import derive_android, load_spec, make_background  # noqa: E402

OUT, REPO = Path(sys.argv[1]), Path(sys.argv[2])
CAL = json.loads(Path(sys.argv[3]).read_text()) if len(sys.argv) > 3 else None
SIM = json.loads(Path(sys.argv[4]).read_text()) if len(sys.argv) > 4 else None
SPEC = load_spec()
PLAN = json.loads((OUT / "_plan.json").read_text())
STATS = json.loads((OUT / "plan_stats.json").read_text())


def sha(p):
    return hashlib.sha256(Path(p).read_bytes()).hexdigest()


def finfo(p):
    p = Path(p)
    return {"file": p.name, "bytes": p.stat().st_size, "sha256": sha(p)}


(REPO / "bg").mkdir(parents=True, exist_ok=True)
(REPO / "guides").mkdir(parents=True, exist_ok=True)
S = SPEC["master"]["size"]
bg = make_background(S, SPEC)
bg_png = REPO / "bg" / "portrait_bg_standard_2048.png"
bg.save(bg_png, optimize=True)
webp, _ = derive_android(bg, SPEC)
bg_webp = REPO / "bg" / "portrait_bg_standard_512.webp"
bg_webp.write_bytes(webp)

# guia de enquadramento (sobreposição RGBA para produção; não é arte de jogo)
fr = SPEC["framing"]
g = Image.new("RGBA", (S, S), (0, 0, 0, 0))
d = ImageDraw.Draw(g)
lw = 6


def hline(v, col, dash=False):
    y = v * S
    if dash:
        for x in range(0, S, 48):
            d.line([(x, y), (x + 28, y)], fill=col, width=lw)
    else:
        d.line([(0, y), (S, y)], fill=col, width=lw)


d.rectangle([fr["faceCenterX"][0] * S, fr["eyeLine"][0] * S, fr["faceCenterX"][1] * S, fr["eyeLine"][1] * S], outline=(0, 200, 255, 200), width=lw)
hline(fr["eyeLineTarget"], (0, 200, 255, 230))
hline(fr["headroomMin"], (255, 80, 80, 200), dash=True)
hline(fr["shoulderLine"], (255, 200, 0, 200), dash=True)
d.rectangle([0, fr["labelBand"]["v"][0] * S, S, S], fill=(255, 255, 255, 40), outline=(255, 255, 255, 160), width=lw)
d.line([(S / 2, 0), (S / 2, S)], fill=(255, 255, 255, 120), width=3)
ft, fh = fr["eyeLineTarget"] - 0.42 * fr["faceHeightTarget"], fr["faceHeightTarget"]
d.ellipse([S / 2 - 0.40 * fh * S, ft * S - 0.10 * fh * S, S / 2 + 0.40 * fh * S, (ft + fh) * S + 0.06 * fh * S], outline=(0, 255, 140, 220), width=lw)
cx, cy = fr["crops"]["avatarCircle"]["center"]
r = fr["crops"]["avatarCircle"]["radius"]
d.ellipse([(cx - r) * S, (cy - r) * S, (cx + r) * S, (cy + r) * S], outline=(200, 120, 255, 200), width=lw)
guide = REPO / "guides" / "portrait_guide_framing_2048.png"
g.save(guide, optimize=True)

# estimativa de armazenamento (bytes medidos no painel ART-006 em WebP q85: 0,194 B/px)
BPP = 0.194
px512 = 512 * 512
head_layer = int(BPP * px512 * 0.9)  # cabeça com alfa ocupa parte do quadro; margem para o canal alfa
baked = int(BPP * px512)
scen = {}
for n in (96, 192):
    stages = 2.2
    heads = int(n * stages * 1.15)  # +15% variantes com boné ou fone
    scen[str(n)] = {
        "identities": n, "avgStagesPerIdentity": stages, "headLayers": heads,
        "androidLayeredBytes": heads * head_layer + 5 * 2 * int(BPP * px512) + len(webp),
        "androidBakedPerRoleBytes": int(n * stages * 5 * baked),
        "masterLayeredBytesEstimate": heads * 5 * 2 ** 20,
    }

items_bodies = [{"id": f"portrait_body:{r}", "role": r, "uniformRef": SPEC["roles"][r]["body"], "masks": "P/S/T (PROD-005)",
                 "status": "planejado — depende do modelo do uniforme (PROD-005-P02)", "files": {}}
                for r in ("driver", "mechanic", "engineer", "director", "support")]
manifest = {
    "schemaVersion": 1,
    "delivery": "PROD-006",
    "title": "Formula Empire Manager - sistema de retratos dos personagens",
    "status": "especificação e pipeline; nenhum retrato produzido (sem ferramenta de geração de imagem na sessão)",
    "approvedReference": {"doc": "docs/ART-006-RETRATOS.md (branch art/006-retratos)",
                          "panel": {"file": "ART-006-retratos.png", "driveFileId": "1rpJmhAYgoXWq2jBVDaPUDlTicBZfR4sx",
                                    "drivePath": "01 - MASTER/00 - CONCEITOS APROVADOS/ART-006-retratos.png",
                                    "sha256": "681af023b9763d73243209ec2b38689abf070eda4c91f9851850e0572428f55d", "bytes": 2301415,
                                    "panelId": "23937079-0083-4548-9895-0d21d06b6262"}},
    "idFormats": {
        "identity": "face:NNNN (perfil visual fictício, sem nome; estável)",
        "headLayer": "face:NNNN:<estágio a|b|c|d>[:cap|:headset]",
        "body": "portrait_body:<driver|mechanic|engineer|director|support>",
        "background": "portrait_bg:standard",
        "pilot": "pilot:NN (lote piloto; aponta para uma camada de cabeça)",
        "assignment": "personagem → identidade por portrait_lib.assign_identity(ID estável do personagem), sem repetir no mesmo contexto",
    },
    "spec": "spec/portrait_spec.json",
    "diversityAxes": "spec/diversity_axes.json",
    "planStats": STATS,
    "calibration": {
        "framingOnPanel": None if CAL is None else {
            "portraits": CAL["count"],
            "framingPass": sum(1 for v in CAL["items"].values() if not v["issues"]),
            "lightRatioInRange": sum(1 for v in CAL["items"].values() if not any("razão de luz" in w for w in v["warnings"])),
            "proxyClosePairs": len(CAL["closePairs"])},
        "similarityProbe": SIM,
    },
    "storageEstimate": {"basis": "WebP q85 medido nos retratos do painel ART-006: 0,194 byte/pixel; MASTER PNG RGBA ~5 MB por camada (estimativa)",
                        "scenarios": scen},
    "components": {
        "background": {"id": "portrait_bg:standard", "master": finfo(bg_png), "android": finfo(bg_webp), "status": "rascunho"},
        "framingGuide": {"id": "portrait_guide:framing", "file": finfo(guide), "use": "sobreposição para produção e revisão; não vai ao jogo"},
        "bodies": items_bodies,
    },
    "pilotBatch": PLAN["pilot"],
    "agingDemo": {"faceId": PLAN["ageDemo"], "stages": ["A", "B", "C"], "prompts": [f"prompts/aging_{PLAN['ageDemo'][5:]}_{s}.json" for s in "ABC"]},
    "identities": PLAN["identities"],
}
(REPO / "manifest.json").write_text(json.dumps(manifest, indent=2, ensure_ascii=False) + "\n", encoding="utf-8")
print("manifest ok", len(PLAN["identities"]), "identidades", json.dumps(scen))
