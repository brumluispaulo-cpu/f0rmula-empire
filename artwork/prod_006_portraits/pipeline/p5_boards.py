#!/usr/bin/env python3
"""PROD-006: pranchas de proposta (análise do padrão; nenhuma arte de personagem é gerada).

Uso: p5_boards.py <out_dir> <repo_dir> <analysis_dir> <pranchas_dir>

Pranchas com recortes do painel aprovado ART-006 (marcadas `_painel`) ficam só no Drive: o painel não vai
ao GitHub (mesma regra do ART-005A). As demais (esquemas, tabelas e gráficos) vão aos dois lugares.
"""
import json
import sys
from pathlib import Path

import numpy as np
from PIL import Image, ImageDraw, ImageFont

sys.path.insert(0, str(Path(__file__).parent))
from portrait_lib import load_spec, make_background  # noqa: E402

OUT, REPO, AN, BRD = (Path(a) for a in sys.argv[1:5])
BRD.mkdir(parents=True, exist_ok=True)
SPEC = load_spec()
PLAN = json.loads((OUT / "_plan.json").read_text())
STATS = json.loads((OUT / "plan_stats.json").read_text())
CAL = json.loads((AN / "qc_calibracao_painel.json").read_text())
SIM = json.loads((AN / "similarity_probe.json").read_text())
F, FB = "/usr/share/fonts/truetype/dejavu/DejaVuSans.ttf", "/usr/share/fonts/truetype/dejavu/DejaVuSans-Bold.ttf"
BG, FG, MUTED, GOLD = "#101317", "#ECEFF3", "#8B93A1", "#D4A93A"
MST = {1: ("#F6EDE4", "#F3E7DB"), 2: ("#F7EAD0", "#EADABA"), 3: ("#D7BD96", "#A07E56"), 4: ("#825C43", "#604134"), 5: ("#3A312A", "#292420")}
ROLE_PT = {"driver": "Piloto", "mechanic": "Mecânico", "engineer": "Engenheiro", "director": "Diretor", "support": "Apoio"}


def font(s, b=False):
    return ImageFont.truetype(FB if b else F, s)


def header(img, t, s):
    d = ImageDraw.Draw(img)
    d.rectangle((0, 0, img.width, 92), fill="#0A0C0F")
    d.line((0, 92, img.width, 92), fill=GOLD, width=3)
    d.text((32, 14), t, fill=FG, font=font(34, True))
    d.text((32, 58), s, fill=MUTED, font=font(18))


def text(img, xy, t, s=17, c=FG, b=False, anchor="la"):
    ImageDraw.Draw(img).text(xy, t, fill=c, font=font(s, b), anchor=anchor)


def footer(img, t):
    text(img, (32, img.height - 34), t, 15, MUTED)


guide = Image.open(REPO / "guides" / "portrait_guide_framing_2048.png")

# ---------------------------------------------------------------- 1. padrão de enquadramento (sem rostos)
img = Image.new("RGB", (2000, 1150), BG)
header(img, "PROD-006 · Padrão de enquadramento, proporção e fundo", "Quadrado 1:1 · MASTER 2048 × 2048 · Android 512 × 512 (redução exata 4:1) · fundo gerado por código")
bgm = make_background(2048, SPEC).convert("RGBA")
bgm.alpha_composite(guide)
img.paste(bgm.resize((960, 960), Image.LANCZOS).convert("RGB"), (40, 130))
fr = SPEC["framing"]
rows = [("#00C8FF", f"Linha dos olhos: alvo {fr['eyeLineTarget']}, aceitável {fr['eyeLine'][0]}–{fr['eyeLine'][1]} da altura"),
        ("#00FF8C", f"Rosto: altura alvo {fr['faceHeightTarget']} (aceitável {fr['faceHeight'][0]}–{fr['faceHeight'][1]}), centro x 0,50"),
        ("#FF5050", f"Margem mínima acima da cabeça: {fr['headroomMin']}"),
        ("#FFC800", f"Linha dos ombros: ~{fr['shoulderLine']}"),
        ("#FFFFFF", "Faixa 0,76–1,00: reservada a nome e função na interface"),
        ("#C878FF", "Círculo do avatar compacto: centro (0,50; 0,33), raio 0,30")]
y = 150
text(img, (1040, y), "Guias (valores relativos ao quadro)", 22, FG, True)
for c, t in rows:
    y += 46
    ImageDraw.Draw(img).rectangle((1040, y + 4, 1064, y + 24), outline=c, width=4)
    text(img, (1080, y + 2), t, 17)
y += 70
text(img, (1040, y), "Calibração no painel aprovado ART-006", 22, FG, True)
cal_items = CAL["items"].values()
npass = sum(1 for v in cal_items if not v["issues"])
for t in [f"{npass} de {CAL['count']} retratos do painel passam no padrão de enquadramento.",
          "O que falha (12, calvo, cabeça quase no topo) é o caso que o padrão quer evitar.",
          "Medido no painel: rosto 0,29–0,37; olhos 0,20–0,23; centro 0,53–0,58.",
          "",
          "Fundo: gradiente radial #1C2430 → #0A0D11, vinheta 25%,",
          "ruído fino com semente fixa. Os cantos (10, 13, 17) reproduzem os do painel.",
          "O fundo do painel varia de retrato para retrato; aqui ele é idêntico",
          "em todos, porque é gerado por código e composto por baixo do recorte."]:
    y += 32
    text(img, (1040, y), t, 17, MUTED if not t else FG)
footer(img, "Proposta técnica. Nenhum rosto foi gerado nesta entrega.")
img.save(BRD / "PROD-006_padrao_enquadramento.png", optimize=True)

# ---------------------------------------------------------------- 1b. calibração sobre o painel (Drive)
img = Image.new("RGB", (2000, 1130), BG)
header(img, "PROD-006 · Calibração do padrão sobre o painel ART-006", "Recortes do painel aprovado (referência preservada) com o guia de enquadramento sobreposto · só no Drive")
for i in range(12):
    c = Image.open(AN / "calib" / f"panel_card_{i + 1:02d}.png").convert("RGBA").resize((300, 300), Image.LANCZOS)
    c.alpha_composite(guide.resize((300, 300), Image.LANCZOS))
    x, y = 40 + (i % 6) * 320, 130 + (i // 6) * 470
    img.paste(c.convert("RGB"), (x, y))
    v = CAL["items"][f"panel_card_{i + 1:02d}.png"]
    ok = not v["issues"]
    text(img, (x, y + 310), f"#{i + 1:02d} {'OK' if ok else 'FORA'}", 18, "#4ADE80" if ok else "#F87171", True)
    fm = v.get("framing", {})
    text(img, (x, y + 336), f"rosto {fm.get('faceH', 0):.2f} · olhos {fm.get('eyeLineEst', 0):.2f}", 15, MUTED)
    text(img, (x, y + 358), f"centro {fm.get('faceCx', 0):.2f} · luz E/D {v.get('lightRatio', 0):.2f}", 15, MUTED)
footer(img, "Luz E/D: razão de luminância entre as metades do rosto. O padrão pede 1,10–1,45 com a luz principal à esquerda; o painel varia de 0,90 a 1,71.")
img.save(BRD / "PROD-006_calibracao_painel.png", optimize=True)

# ---------------------------------------------------------------- 2. sistema em camadas (esquema)
img = Image.new("RGB", (2000, 1100), BG)
header(img, "PROD-006 · Sistema híbrido em camadas", "Cabeça semirrealista (identidade) + corpo da família de uniforme recolorido + fundo padrão gerado por código")
d = ImageDraw.Draw(img)
boxes = [("1. Fundo padrão", "gerado por código · idêntico para todos\nportrait_bg:standard", "#1C2430"),
         ("2. Corpo (uniforme)", "5 famílias (ART-005B) em cinza 50%\n+ máscaras P/S/T (PROD-005)\nportrait_body:<família>", "#3A4250"),
         ("3. Cabeça", "identidade semirrealista com alfa\nestágios de idade A/B/C/D\nboné ou fone quando a família pede\nface:NNNN:<estágio>[:cap|:headset]", "#5A4636"),
         ("4. Composição", "no jogo, por shader\n(como PROD-005 e VIS-LAB-001)\nou pré-composta no pipeline\n(p3_compose.py)", "#2B5A3A")]
for i, (t, s, c) in enumerate(boxes):
    x = 40 + i * 485
    d.rounded_rectangle((x, 150, x + 440, 520), 18, fill=c, outline=GOLD, width=3)
    text(img, (x + 24, 172), t, 26, FG, True)
    for j, line in enumerate(s.split("\n")):
        text(img, (x + 24, 230 + j * 34), line, 18)
    if i < 3:
        d.polygon([(x + 452, 320), (x + 476, 335), (x + 452, 350)], fill=GOLD)
text(img, (40, 560), "Recoloração do uniforme (preserva dobras e sombras)", 24, FG, True)
text(img, (40, 600), "cor = cor_do_slot_da_equipe × (luminância do cinza / 0,5) dentro do uniforme; fora dele, o pixel original fica intacto.", 19)
for k, (name, col) in enumerate((("Primária", "#123C8C"), ("Secundária", "#F2C230"), ("Terciária", "#F2F2F2"))):
    x = 40 + k * 260
    grad = np.tile(np.linspace(0.35, 0.65, 220), (90, 1))
    rgb = np.array([int(col[i:i + 2], 16) for i in (1, 3, 5)]) / 255.0
    tile = np.clip(grad[..., None] / 0.5 * rgb, 0, 1)
    img.paste(Image.fromarray((tile * 255).astype(np.uint8)), (x, 650))
    g = np.repeat((grad * 255).astype(np.uint8)[..., None], 3, -1)
    img.paste(Image.fromarray(g), (x, 750))
    text(img, (x, 850), f"{name}: cinza → cor", 16, MUTED)
sc = json.loads((REPO / "manifest.json").read_text())["storageEstimate"]["scenarios"]
text(img, (900, 650), "Por que camadas", 24, FG, True)
for j, t in enumerate([
        f"96 identidades: ~{sc['96']['headLayers']} camadas de cabeça ≈ {sc['96']['androidLayeredBytes'] / 1e6:.0f} MB no Android",
        f"Pré-compor por família: ≈ {sc['96']['androidBakedPerRoleBytes'] / 1e6:.0f} MB (cerca de 5×)",
        "As cores escolhidas pelo jogador são livres: assar por equipe é inviável",
        "O mesmo rosto troca de uniforme ao mudar de função ou de equipe",
        "Risco: emenda no pescoço e luz de cabeça × corpo; o padrão de luz e a",
        "gola sobreposta reduzem o risco, mas só o lote piloto vai confirmar."]):
    text(img, (900, 700 + j * 34), t, 18, FG if j < 4 else MUTED)
footer(img, "Esquema técnico. Os retratos semirrealistas virão da ferramenta de geração aprovada pelo criador, seguindo os prompts do pipeline.")
img.save(BRD / "PROD-006_sistema_camadas.png", optimize=True)

# ---------------------------------------------------------------- 3. diversidade e lote piloto
img = Image.new("RGB", (2000, 1250), BG)
header(img, "PROD-006 · Diversidade: biblioteca planejada e lote piloto de 12",
       f"Planejador determinístico (semente {PLAN['seed']}) · perfis fictícios sem nome · distância mínima entre perfis maximizada")
cols = ["ID", "Família", "Estágio", "Apresentação", "Tom de pele", "Rosto", "Cabelo", "Pelos faciais", "Óculos"]
xs = [40, 190, 360, 470, 640, 860, 1000, 1480, 1700]
y = 130
for x, c in zip(xs, cols):
    text(img, (x, y), c, 18, GOLD, True)
traits = {p["id"]: p["traits"] for p in PLAN["identities"]}
for k, p in enumerate(PLAN["pilot"]):
    t = traits[p["faceId"]]
    y = 170 + k * 52
    if k % 2 == 0:
        ImageDraw.Draw(img).rectangle((30, y - 8, 1970, y + 40), fill="#161B22")
    vals = [p["faceId"], ROLE_PT[p["role"]], p["stage"], t["presentation"], "", t["faceShape"],
            f"{t['hairTexture']}, {t['hairStyle']}, {t['hairColor']}", t["facialHair"], t["eyewear"].replace("óculos de armação ", "")]
    for x, v in zip(xs, vals):
        text(img, (x, y), str(v), 17)
    c1, c2 = MST[t["skinTone"]]
    ImageDraw.Draw(img).rectangle((640, y - 2, 672, y + 28), fill=c1)
    ImageDraw.Draw(img).rectangle((672, y - 2, 704, y + 28), fill=c2)
    text(img, (716, y), f"faixa {t['skinTone']}", 17)
y = 820
text(img, (40, y), "Biblioteca planejada (fase 1)", 24, FG, True)
for j, t in enumerate([
        f"{STATS['identities']} identidades: {STATS['presentation']['feminina']} femininas e {STATS['presentation']['masculina']} masculinas",
        "Tom de pele (Monk Skin Tone, 5 faixas): " + ", ".join(f"{k}: {v}" for k, v in STATS["skinToneBand"].items()),
        "Estágio de idade inicial: " + ", ".join(f"{k}: {v}" for k, v in STATS["baseStage"].items()),
        "Textura do cabelo: " + ", ".join(f"{k}: {v}" for k, v in STATS["hairTexture"].items()),
        f"Distância mínima entre dois perfis: {STATS['minPairwiseTraitDistance']} (limiar {SPEC['qc']['traitDistanceMin']}); no lote piloto: {STATS['pilotMinPairwiseTraitDistance']}"]):
    text(img, (40, y + 44 + j * 34), t, 18)
text(img, (1100, y), "Lote piloto", 24, FG, True)
for j, t in enumerate([
        "Mesma distribuição de famílias do painel: 4 pilotos, 2 mecânicos,",
        "2 engenheiros, 2 diretores, 2 apoio.",
        "6 femininas e 6 masculinas; as 5 faixas de tom de pele, cada uma 2 ou 3 vezes;",
        "estágios A/B para pilotos, C/D para diretores.",
        "Prompts prontos em pt-BR e inglês em prompts/pilot_NN_<família>.json.",
        "Status: planejado. Sem ferramenta de geração na sessão, nenhuma imagem foi feita."]):
    text(img, (1100, y + 44 + j * 34), t, 18, FG if j < 4 else MUTED)
footer(img, "Amostras de tom: escala Monk Skin Tone (Google, CC BY 4.0), dois tons por faixa. Nenhum eixo é ligado a nacionalidade, cargo ou desempenho.")
img.save(BRD / "PROD-006_diversidade_lote_piloto.png", optimize=True)

# ---------------------------------------------------------------- 4. envelhecimento (Drive: usa o trio do painel)
img = Image.new("RGB", (2000, 1050), BG)
header(img, "PROD-006 · Viabilidade do envelhecimento visual", "Trio do painel ART-006 (referência preservada) · estágios por faixa de idade · sem alterar regras do GDD")
for i in range(3):
    c = Image.open(AN / f"age_{i + 1}.png").convert("RGB")
    c = c.crop((0, 0, c.width, c.height - 30)).resize((420, int(420 * (c.height - 30) / c.width)), Image.LANCZOS)
    img.paste(c, (40 + i * 460, 130))
    text(img, (40 + i * 460, 130 + c.height + 10), ["painel: 20 anos", "painel: 35 anos", "painel: 55 anos"][i], 18, MUTED)
st = SPEC["ageStages"]
y = 520
text(img, (40, y), "Estágios propostos", 24, FG, True)
for j, (k, v) in enumerate((k, v) for k, v in st.items() if k in "ABCD"):
    text(img, (40, y + 44 + j * 34), f"{k}: {v['ages'][0]}–{v['ages'][1]} anos" + (f" ({v['note']})" if "note" in v else ""), 18)
text(img, (40, y + 200), "Troca de estágio só na abertura da temporada, junto com o envelhecimento do GDD.", 18, MUTED)
text(img, (40, y + 234), "Pilotos usam sobretudo A–C (aposentadoria provável após 35); funcionários, B–D.", 18, MUTED)
text(img, (1000, y), "Avaliação", 24, FG, True)
tp = SIM["sameIdentityAgeTrio"]["pairs"]
for j, t in enumerate([
        "Viável, com duas condições:",
        "1) ferramenta que mantenha a identidade (referência facial ou img2img",
        "   sobre o estágio anterior, mesma semente) e revisão humana;",
        "2) custo: ~2,2 camadas de cabeça por identidade em média.",
        "",
        f"Descritor proxy no trio do painel: distâncias {tp[0]}, {tp[1]}, {tp[2]}.",
        f"Entre pessoas diferentes do painel: mínimo {SIM['differentPeople']['min']}, mediana {SIM['differentPeople']['median']}.",
        "Ou seja, o proxy não separa identidade de aparência: a coerência entre",
        "estágios precisa de revisão humana ou de modelo facial local (P06)."]):
    text(img, (1000, y + 44 + j * 34), t, 18, FG if j < 4 else MUTED)
footer(img, "Imagens do painel usadas só como análise; nenhuma nova imagem de personagem foi gerada.")
img.save(BRD / "PROD-006_envelhecimento_painel.png", optimize=True)

# ---------------------------------------------------------------- 5. semelhança (Drive: miniaturas do painel)
import itertools  # noqa: E402
import cv2  # noqa: E402
from portrait_lib import descriptor_distance, face_box, face_descriptor  # noqa: E402
ims = [cv2.imread(str(AN / f"card_{i:02d}.png")) for i in range(1, 13)]
D = [face_descriptor(im, face_box(im)) for im in ims]
M = np.zeros((12, 12))
for i, j in itertools.combinations(range(12), 2):
    M[i, j] = M[j, i] = descriptor_distance(D[i], D[j])
img = Image.new("RGB", (1900, 1250), BG)
header(img, "PROD-006 · Prevenção de personagens parecidos demais", "Matriz do descritor proxy nos 12 retratos do painel ART-006 · vermelho: abaixo do limiar de revisão")
cell, x0, y0 = 64, 200, 230
thr = SPEC["qc"]["similarityProxyMin"]
for i in range(12):
    th = Image.open(AN / f"card_{i + 1:02d}.png").convert("RGB").crop((60, 0, 196, 136)).resize((56, 56))
    img.paste(th, (x0 + i * cell + 4, y0 - 64))
    img.paste(th, (x0 - 64, y0 + i * cell + 4))
    for j in range(12):
        v = M[i, j]
        if i == j:
            col = (40, 44, 52)
        else:
            t = np.clip((v - 0.1) / 0.3, 0, 1)
            col = (200, 60, 60) if v < thr else (int(30 + 40 * t), int(60 + 120 * t), int(90 + 60 * t))
        ImageDraw.Draw(img).rectangle((x0 + j * cell, y0 + i * cell, x0 + (j + 1) * cell - 2, y0 + (i + 1) * cell - 2), fill=col)
        if i != j:
            text(img, (x0 + j * cell + cell // 2, y0 + i * cell + cell // 2), f"{v:.2f}", 13, FG, anchor="mm")
x = 1040
text(img, (x, 230), "Três camadas de prevenção", 24, FG, True)
for j, t in enumerate([
        "1) No planejamento: perfis com distância mínima garantida",
        f"   (eixos ponderados; mínimo {STATS['minPairwiseTraitDistance']} na biblioteca de 96).",
        "2) No controle de qualidade: descritor de aparência do rosto;",
        f"   pares abaixo de {thr} vão para revisão humana (p2_qc.py).",
        "3) Na atribuição: mesma identidade nunca se repete na mesma",
        "   equipe nem na mesma lista visível (assign_identity, determinístico).",
        "",
        f"Marcados para revisão: {int((M[np.triu_indices(12, 1)] < thr).sum())} pares nesta matriz (recortes originais)",
        f"e {len(CAL['closePairs'])} na calibração (quadrados ampliados a 2048).",
        "Ele não é reconhecimento facial: no trio de idade (mesma pessoa)",
        f"deu distâncias de {min(tp)} a {max(tp)}, na faixa de pessoas diferentes.",
        "Para decidir identidade é preciso modelo facial local (P06); o",
        "download do modelo do OpenCV Zoo foi bloqueado nesta sessão."]):
    text(img, (x, 280 + j * 34), t, 18, FG if j < 6 else MUTED)
footer(img, "Miniaturas recortadas do painel aprovado, só para análise (não vão ao GitHub).")
img.save(BRD / "PROD-006_semelhanca_painel.png", optimize=True)
print("ok")
