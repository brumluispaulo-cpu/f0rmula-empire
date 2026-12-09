#!/usr/bin/env python3
"""PROD-006: planejador determinístico da biblioteca de identidades e do lote piloto.

Uso: p1_plan.py <saida_dir> [--n 96] [--seed 6006]

Gera perfis visuais fictícios (sem nomes) equilibrados nos eixos de `spec/diversity_axes.json`,
maximizando a distância mínima entre perfis (escolha gulosa entre candidatos sorteados com semente fixa).
Seleciona um lote piloto de 12 perfis com a mesma distribuição de famílias do painel ART-006
(4 pilotos, 2 mecânicos, 2 engenheiros, 2 diretores, 2 apoio), escreve o manifesto e os prompts.
Nenhuma imagem é gerada aqui.
"""
import argparse
import json
import random
import sys
from collections import Counter
from pathlib import Path

sys.path.insert(0, str(Path(__file__).parent))
from portrait_lib import load_spec, trait_distance  # noqa: E402

ROOT = Path(__file__).resolve().parent.parent
AX = json.loads((ROOT / "spec" / "diversity_axes.json").read_text(encoding="utf-8"))
SPEC = load_spec()
W = AX["weights"]
A = AX["axes"]


def pick(rnd, values, target=None):
    return rnd.choices(values, weights=target)[0] if target else rnd.choice(values)


def sample(rnd, quota):
    """Sorteia um perfil respeitando as regras de coerência dos eixos e favorecendo cotas em falta."""
    pres = min(A["presentation"]["values"], key=lambda v: (quota["presentation"][v], rnd.random()))
    band = min(range(1, 6), key=lambda b: (quota["skinTone"][b], rnd.random()))
    stage = pick(rnd, A["baseStage"]["values"], A["baseStage"]["target"])
    tex = pick(rnd, A["hairTexture"]["values"])
    style_opts = A["hairStyle"]["values"]
    if pres == "masculina":
        style = pick(rnd, style_opts, [0.25, 0.45, 0.15, 0.05, 0.04, 0.06])
    else:
        style = pick(rnd, style_opts, [0.04, 0.16, 0.25, 0.25, 0.20, 0.10])
    if style == "tranças" and tex == "liso":
        tex = pick(rnd, ["ondulado", "cacheado", "crespo"])
    grey_w = {"A": 0.0, "B": 0.03, "C": 0.30, "D": 0.70}[stage]
    rest = (1 - grey_w) / 5
    color = pick(rnd, A["hairColor"]["values"], [rest] * 5 + [grey_w])
    if style == "raspado ou calvo":
        tex = "não se aplica"
    if style == "raspado ou calvo" and stage in ("A", "B"):
        color = pick(rnd, ["preto", "castanho-escuro", "castanho-claro", "loiro"])
    if pres == "masculina":
        fh_w = [0.55, 0.2, 0.05, 0.1, 0.05, 0.05] if stage == "A" else [0.25, 0.2, 0.1, 0.2, 0.15, 0.1]
        facial = pick(rnd, A["facialHair"]["values"], fh_w)
    else:
        facial = "nenhuma"
    return {
        "presentation": pres, "skinTone": band, "baseStage": stage,
        "faceShape": min(A["faceShape"]["values"], key=lambda v: (quota["faceShape"][v], rnd.random())), "hairTexture": tex, "hairStyle": style,
        "hairColor": color, "facialHair": facial,
        "eyewear": pick(rnd, A["eyewear"]["values"], A["eyewear"]["target"]),
        "build": pick(rnd, A["build"]["values"]),
        "distinguishing": pick(rnd, A["distinguishing"]["values"], A["distinguishing"]["target"]),
    }


def plan(n, seed, k=160):
    rnd = random.Random(seed)
    quota = {"presentation": Counter({v: 0 for v in A["presentation"]["values"]}), "skinTone": Counter({b: 0 for b in range(1, 6)}),
             "faceShape": Counter({v: 0 for v in A["faceShape"]["values"]})}
    lib = []
    for _ in range(n):
        best, best_d = None, -1.0
        for _c in range(k):
            cand = sample(rnd, quota)
            d = min((trait_distance(cand, p, W) for p in lib), default=1.0)
            if d > best_d:
                best, best_d = cand, d
        best["_minDist"] = round(best_d, 3)
        lib.append(best)
        quota["presentation"][best["presentation"]] += 1
        quota["skinTone"][best["skinTone"]] += 1
        quota["faceShape"][best["faceShape"]] += 1
    return lib


ROLE_STAGES = {"driver": ("A", "B"), "mechanic": ("A", "B", "C", "D"), "engineer": ("B", "C", "D"),
               "director": ("C", "D"), "support": ("A", "B", "C", "D")}
PILOT_ROLES = ["driver"] * 4 + ["mechanic"] * 2 + ["engineer"] * 2 + ["director"] * 2 + ["support"] * 2


def pick_pilot(lib, seed):
    """Escolhe 12 perfis para o lote piloto: estágios compatíveis com a família, equilíbrio de apresentação
    (6/6) e de faixas de tom de pele (cada faixa ao menos 2 vezes), maximizando a distância mínima."""
    rnd = random.Random(seed + 1)
    best, best_score = None, -1
    idx = list(range(len(lib)))
    for _ in range(4000):
        chosen, used = [], set()
        ok = True
        for role in PILOT_ROLES:
            opts = [i for i in idx if i not in used and lib[i]["baseStage"] in ROLE_STAGES[role]]
            if not opts:
                ok = False
                break
            i = rnd.choice(opts)
            used.add(i)
            chosen.append((role, i))
        if not ok:
            continue
        pres = Counter(lib[i]["presentation"] for _, i in chosen)
        bands = Counter(lib[i]["skinTone"] for _, i in chosen)
        if pres["feminina"] != 6 or min(bands.get(b, 0) for b in range(1, 6)) < 2:
            continue
        stages = Counter(lib[i]["baseStage"] for _, i in chosen)
        if min(stages.get(s, 0) for s in "ABCD") < 2:
            continue
        md = min(trait_distance(lib[a], lib[b], W) for (_, a) in chosen for (_, b) in chosen if a < b)
        if md > best_score:
            best, best_score = chosen, md
    return best, best_score


HEADWEAR = {"driver": "nenhum", "mechanic": "boné da equipe", "engineer": "fone de ouvido apoiado no pescoço",
            "director": "nenhum", "support": "nenhum"}
HEAD_SUFFIX = {"driver": "", "mechanic": ":cap", "engineer": ":headset", "director": "", "support": ""}
STAGE_AGE = {"A": "cerca de 22 anos", "B": "cerca de 30 anos", "C": "cerca de 43 anos", "D": "cerca de 58 anos"}
MST = {1: "pele muito clara (MST 1–2)", 2: "pele clara (MST 3–4)", 3: "pele morena média (MST 5–6)",
       4: "pele morena escura (MST 7–8)", 5: "pele muito escura (MST 9–10)"}


def prompt_for(p, role, stage=None):
    stage = stage or p["baseStage"]
    pres = "uma mulher fictícia" if p["presentation"] == "feminina" else "um homem fictício"
    parts = [
        f"retrato semirrealista em pintura digital de {pres}, {STAGE_AGE[stage]}",
        MST[p["skinTone"]], f"rosto {p['faceShape']}", (f"cabeça raspada ou calva, {p['hairColor']}" if p["hairStyle"] == "raspado ou calvo" else f"cabelo {p['hairTexture']} {p['hairStyle']}, {p['hairColor']}"),
    ]
    if p["facialHair"] != "nenhuma":
        parts.append(p["facialHair"])
    if p["eyewear"] != "nenhum":
        parts.append(p["eyewear"])
    if p["distinguishing"] != "nenhuma":
        parts.append(p["distinguishing"])
    parts += [f"porte {p['build']}", f"acessório de cabeça: {HEADWEAR[role]}",
              "enquadramento do peito para cima, de frente, olhar para a câmera, expressão neutra e confiante",
              "luz principal suave à esquerda da imagem a 45° e 30° acima, preenchimento frontal suave, contraluz fria discreta à direita",
              "vestindo camiseta lisa de gola alta em cinza neutro 50%, sem logotipos",
              "fundo liso cinza médio uniforme (#808080) para recorte", "proporção 1:1, 2048 × 2048"]
    neg = ["pessoa real", "celebridade", "semelhança com pessoa conhecida", "fotografia", "logotipo", "texto", "marca-d'água",
           "fundo com cenário", "acessórios não pedidos", "maquiagem exagerada", "estilo cartum", "distorção anatômica"]
    return {"positive": ", ".join(parts), "negative": ", ".join(neg), "positiveEn": prompt_en(p, role, stage),
            "negativeEn": "real person, celebrity, resemblance to a known person, photograph, logo, text, watermark, "
                          "scenic background, unrequested accessories, heavy makeup, cartoon style, anatomical distortion"}


EN = {"oval": "oval", "redondo": "round", "quadrado": "square", "alongado": "long", "coração": "heart-shaped", "diamante": "diamond-shaped",
      "liso": "straight", "ondulado": "wavy", "cacheado": "curly", "crespo": "coily",
      "raspado ou calvo": "shaved or bald", "curto": "short", "médio": "medium-length", "longo solto": "long loose",
      "longo preso": "long tied back", "tranças": "braided",
      "preto": "black", "castanho-escuro": "dark brown", "castanho-claro": "light brown", "loiro": "blond", "ruivo": "red", "grisalho": "grey",
      "barba por fazer": "stubble", "cavanhaque": "goatee", "barba curta": "short beard", "barba cheia": "full beard", "bigode": "moustache",
      "óculos de armação fina": "thin-framed glasses", "óculos de armação grossa": "thick-framed glasses",
      "sardas": "freckles", "pinta": "a small mole", "cicatriz discreta na sobrancelha": "a subtle eyebrow scar", "covinha no queixo": "a cleft chin",
      "esguio": "slim", "médio_b": "average", "robusto": "sturdy"}
HEAD_EN = {"driver": "none", "mechanic": "team cap", "engineer": "headphones resting around the neck", "director": "none", "support": "none"}
AGE_EN = {"A": "about 22 years old", "B": "about 30 years old", "C": "about 43 years old", "D": "about 58 years old"}
MST_EN = {1: "very light skin (MST 1-2)", 2: "light skin (MST 3-4)", 3: "medium brown skin (MST 5-6)", 4: "dark brown skin (MST 7-8)",
          5: "very dark skin (MST 9-10)"}


def prompt_en(p, role, stage):
    who = "a fictional woman" if p["presentation"] == "feminina" else "a fictional man"
    hair = (f"shaved or bald head, {EN[p['hairColor']]}" if p["hairStyle"] == "raspado ou calvo"
            else f"{EN[p['hairColor']]} {EN[p['hairTexture']]} hair, {EN[p['hairStyle']]}")
    parts = [f"semi-realistic digital painting portrait of {who}, {AGE_EN[stage]}", MST_EN[p["skinTone"]], f"{EN[p['faceShape']]} face", hair]
    for k in ("facialHair", "eyewear", "distinguishing"):
        if p[k] not in ("nenhuma", "nenhum"):
            parts.append(EN[p[k]])
    parts += [f"{EN['médio_b'] if p['build'] == 'médio' else EN[p['build']]} build", f"headwear: {HEAD_EN[role]}",
              "chest-up framing, facing camera, eyes to camera, neutral confident expression",
              "soft key light from image left at 45 degrees and 30 degrees above, soft frontal fill, subtle cool rim light from image right",
              "wearing a plain neutral 50% grey crew-neck top with no logos", "flat uniform mid-grey (#808080) background for matting",
              "1:1 aspect ratio, 2048 x 2048"]
    return ", ".join(parts)


def main():
    ap = argparse.ArgumentParser()
    ap.add_argument("out")
    ap.add_argument("--n", type=int, default=96)
    ap.add_argument("--seed", type=int, default=6006)
    a = ap.parse_args()
    out = Path(a.out)
    (out / "prompts").mkdir(parents=True, exist_ok=True)
    lib = plan(a.n, a.seed)
    pilot, md = pick_pilot(lib, a.seed)
    identities = []
    for i, p in enumerate(lib, 1):
        stages = sorted({p["baseStage"]} | ({"B", "C"} if p["baseStage"] == "A" else set()))
        identities.append({"id": f"face:{i:04d}", "traits": {k: v for k, v in p.items() if not k.startswith("_")},
                           "minTraitDistanceAtCreation": p["_minDist"], "plannedStages": stages,
                           "status": "planejado", "files": {}})
    pilot_items = []
    for n, (role, i) in enumerate(pilot, 1):
        fid = f"face:{i + 1:04d}"
        stage = lib[i]["baseStage"]
        pid = f"pilot:{n:02d}"
        pr = prompt_for(lib[i], role, stage)
        pf = out / "prompts" / f"pilot_{n:02d}_{role}.json"
        pf.write_text(json.dumps({"pilotId": pid, "faceId": fid, "role": role, "stage": stage, **pr}, indent=2, ensure_ascii=False) + "\n",
                      encoding="utf-8")
        pilot_items.append({"pilotId": pid, "faceId": fid, "role": role, "stage": stage, "headLayerId": f"{fid}:{stage.lower()}" + HEAD_SUFFIX[role],
                            "bodyLayerId": f"portrait_body:{role}",
                            "headwear": HEADWEAR[role] + (" (gerado junto com a cabeça)" if HEADWEAR[role] != "nenhum" else ""),
                            "prompt": f"prompts/{pf.name}", "status": "planejado — sem imagem (ferramenta de geração indisponível)",
                            "files": {}})
    # envelhecimento: um exemplo de identidade com A, B, C (como no painel)
    age_demo = next(x for x in identities if x["traits"]["baseStage"] == "A" and x["traits"]["presentation"] == "masculina")
    for st in ("A", "B", "C"):
        pr = prompt_for(lib[int(age_demo["id"][5:]) - 1], "driver", st)
        (out / "prompts" / f"aging_{age_demo['id'][5:]}_{st}.json").write_text(
            json.dumps({"faceId": age_demo["id"], "stage": st, **pr,
                        "identityLock": "usar a imagem do estágio anterior como referência de identidade (img2img ou referência facial), mesma semente"},
                       indent=2, ensure_ascii=False) + "\n", encoding="utf-8")
    stats = {
        "identities": len(lib),
        "presentation": dict(Counter(p["presentation"] for p in lib)),
        "skinToneBand": {str(k): v for k, v in sorted(Counter(p["skinTone"] for p in lib).items())},
        "baseStage": dict(sorted(Counter(p["baseStage"] for p in lib).items())),
        "hairTexture": dict(Counter(p["hairTexture"] for p in lib)),
        "minPairwiseTraitDistance": round(min(trait_distance(lib[i], lib[j], W) for i in range(len(lib)) for j in range(i + 1, len(lib))), 3),
        "pilotMinPairwiseTraitDistance": round(md, 3),
        "pilotPresentation": dict(Counter(lib[i]["presentation"] for _, i in pilot)),
        "pilotSkinToneBand": {str(k): v for k, v in sorted(Counter(lib[i]["skinTone"] for _, i in pilot).items())},
        "pilotStages": dict(sorted(Counter(lib[i]["baseStage"] for _, i in pilot).items())),
    }
    (out / "plan_stats.json").write_text(json.dumps(stats, indent=2, ensure_ascii=False) + "\n", encoding="utf-8")
    (out / "_plan.json").write_text(json.dumps({"identities": identities, "pilot": pilot_items, "ageDemo": age_demo["id"], "seed": a.seed},
                                               indent=2, ensure_ascii=False) + "\n", encoding="utf-8")
    print(json.dumps(stats, indent=1, ensure_ascii=False))


if __name__ == "__main__":
    main()
