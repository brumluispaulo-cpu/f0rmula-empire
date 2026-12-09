# VIS-LAB-002 — Protótipo de geometria 3D e mapeamento UV dos monopostos

Revisão 1.0 | 09/12/2026 | Executor: FEM-CC (Claude Code) | Status: **experimental, fora da produção, modelos não definitivos, merge proibido**.

Branch exclusiva `lab/vis-002-car-models`, criada a partir da `main` (`1cff3aa`). Godot 4.7.2-stable (binário oficial, SHA-512 conferido), renderizador Compatibility (`gl_compatibility`). Blender 5.3.1 como módulo Python (`bpy`).

## 1. Resumo

| Objetivo do comando | Resultado | Evidência |
| --- | --- | --- |
| 1. Ferramentas de modelagem 3D | Blender 5.3.1 (`bpy`, sem interface) para modelar, mapear UV e exportar. Godot 4.7.2 para importar e renderizar. **O render do Blender não funciona** neste contêiner (sem `libEGL`), então todas as imagens vêm do Godot | §2 |
| 2. Três modelos low-poly | Empire Bronze, Silver e Gold, procedurais e paramétricos (`build_cars.py`): 2.588, 3.250 e 3.878 triângulos | §4, `01`–`03_angulos_*.png` |
| 3. Diferenças entre categorias | Escala visual 0,83 / 0,93 / 1,00. Bronze: sem halo, sidepod em caixa, airbox triangular, asa de 2 elementos. Silver: halo, *undercut*, 3 elementos, pilone *swan-neck*. Gold: *undercut* profundo, 4 elementos com *sweep*, *beam wing*, barbatana, 2 *bargeboards* e 4 aletas por lado | §4, `04_comparativo_escala.png`, teste t06 |
| 4. UV preliminar | Projeção em 3 faixas compatível com o atlas da PROD-004 (lateral esquerda, topo, lateral direita), na carroceria. Peças secundárias em paleta 4 × 4 | §5, `08_grade_uv.png`, `uv_layout_*.png` |
| 5. Máscaras da PROD-004 | 4 máscaras 1024² aplicadas sem alteração (01, 05, 07, 10). Zonas: número e patrocinador visíveis; **símbolo lateral sem cobertura** (0% nas 3 categorias) | §6, `05_pinturas_prod004.png`, `09_zonas_prod004.png` |
| 6. Números, símbolos e patrocinadores | Decalques no shader, nas zonas da PROD-004, com proporção física preservada. Orientação legível nas laterais e no topo (verificação na GPU, com controle negativo) | §7, `07_decalques.png` |
| 7. Fosco, brilhante e metálico | PBR do Compatibility; os três distinguíveis e medidos nas 3 categorias | §8, `06_acabamentos.png` |
| 8. GLB e fontes editáveis | 6 GLB (modular e mesclado por categoria, 113–178 KB) + 3 `.blend` + script gerador | §4, `glb/`, `source/` |
| 9. Importação no Godot 4.7.2 (Compatibility) | Importação do editor em projeto temporário: 6 de 6 iguais à leitura direta do GLB; 0 aviso. LOD automático gerado | §9 |
| 10. Polígonos, memória e desempenho | Contagens por peça e material; tamanhos em disco e importados; 3 execuções de medição (desktop, rasterizador de software). Android **não avaliado** | §10 |

Nada foi integrado ao jogo. O laboratório vive em `tests/experiments/vis_car_models/`, que os dois presets excluem (`exclude_filter`). Não foi gerado APK.

## 2. Verificação prévia, ferramentas e restrições

### 2.1 Ferramentas

| Ferramenta | Situação | Uso |
| --- | --- | --- |
| Godot 4.7.2-stable (oficial) | Disponível; SHA-512 conferido com o publicado | Importação, shader, capturas, medições, testes |
| Blender 5.3.1 como módulo Python (`bpy`, PyPI) | Disponível, sem interface gráfica | Modelagem (`bmesh`), UV, materiais, exportação glTF 2.0 e `.blend` |
| Render do Blender (EEVEE, Workbench, Cycles) | **Indisponível**: falta `libEGL` no contêiner | Substituído por render no Godot (§11) |
| Pillow, numpy | Disponíveis | Paleta, decalques de teste, diagrama de UV, métricas |
| Mesa llvmpipe + Xvfb | Disponíveis (OpenGL 4.5 core por software) | GPU para o Godot; **não representa um aparelho Android** |
| Aparelho Android | **Indisponível** | — (§11) |
| Pacote CCGS 1.3.0 (REF-001) | **Indisponível** (zip ausente na sessão e no Drive) | §14 |

### 2.2 Restrições cumpridas

- **Tarefa não duplicada:** não havia branch, PR nem documento VIS-LAB-002.
- **Fontes lidas:** `CLAUDE.md`, `AGENTS.md` (branch `docs/design-consolidacao-2026-12-08`), `ART-004-MODELOS-CARROS.md` e `ART-004B-PINTURAS.md` (branch `art/004-modelos-carros`, `debf2d1`), `ART-010-PADRONIZACAO-ATIVOS.md` (branch `art/010-padronizacao-ativos`, `cf2c073`), PR nº 67 (PROD-004, `0c3c14b`) e PR nº 68 (VIS-LAB-001, `4fa8505`).
- **Drive, pasta "04 - Carros e pinturas":** `ART-004A-bronze.png`, `ART-004A-silver.png`, `ART-004A-gold.png`, `ART-004A-escala-revisada.png` e `ART-004B-pinturas.png`, consultados como referência visual. Não foram copiados ao repositório nem alterados.
- **Referências originais não modificadas:** ativos da PROD-003 e da PROD-004 copiados sem alteração e conferidos por SHA-256 (§3). Nenhum arquivo do Drive foi alterado.
- **Código de produção:** nenhum arquivo fora de `tests/experiments/vis_car_models/` e `docs/` foi criado ou alterado (teste t11, §12).

## 3. Fontes e ativos

| Pasta | Conteúdo | Origem | Conferência |
| --- | --- | --- | --- |
| `prod004/` | `livery_01_classic`, `05_diagonal`, `07_tricolor`, `10_evolution` (`_mask_rgb_1024.png`), `livery_atlas_zones_1024.png`, `manifest_prod004.json` | `art/prod-004-pinturas`, `0c3c14b`, PR nº 67 (rascunho) | SHA-256 = manifesto (`PROVENIENCIA.csv`, teste t01) |
| `prod003/` | `team_symbol_01_lion_256.png`, `team_symbol_07_checkered_flag_256.png` | `art/prod-003-simbolos-equipes`, `6eccee6`, PR nº 63 (rascunho) | SHA-256 = manifesto (`PROVENIENCIA.csv`, teste t01) |
| `decals/` | Números 07, 36 e 88; patrocinador genérico "PATROCÍNIO"; decalque de orientação (vermelho/verde/azul) | Gerados por `source/make_decals.py` (DejaVu Sans Bold) | **Fixtures de teste**: não há fonte de numeração nem patrocinadores aprovados |

As paletas (`teste_*`) são de **teste** e não representam cores oficiais de equipes. As 4 máscaras cobrem os casos que interessam ao UV: faixas horizontais (01), diagonais que cruzam a costura (05), três blocos (07) e o padrão com maior descontinuidade na costura (10).

## 4. Os modelos

### 4.1 Construção

Os modelos são **originais**, gerados por `source/build_cars.py` com `bmesh`: seções superelípticas interpoladas ao longo do comprimento (monocoque, nariz, sidepods, airbox), perfis aerodinâmicos para as asas, tubos para suspensão e halo, prismas para placas. Nenhuma malha de terceiros foi usada. As proporções seguem as pranchas ART-004A (Drive) e as diferenças descritas no ART-004; a escala relativa segue `ART-004A-escala-revisada.png`.

Cada categoria é um conjunto de parâmetros (`spec()`); mudar a forma é mudar números e rodar o script de novo:

```sh
python -m venv /caminho/bvenv && /caminho/bvenv/bin/pip install bpy==5.3.1 pillow numpy
cd tests/experiments/vis_car_models
/caminho/bvenv/bin/python -I source/make_decals.py decals
/caminho/bvenv/bin/python -I source/build_cars.py glb source evidence prod004
```

### 4.2 Diferenças entre categorias

| Item | Empire Bronze (F3000) | Empire Silver (F2000) | Empire Gold (F1000) |
| --- | --- | --- | --- |
| Escala visual | 0,83 | 0,93 | 1,00 |
| Comprimento × largura × altura (m) | 4,175 × 1,486 × 0,855 | 5,022 × 1,767 × 0,976 | 5,510 × 1,960 × 1,055 |
| Entre-eixos (m) | 2,631 | 3,227 | 3,600 |
| Pneu dianteiro / aro (m) | 0,548 / 0,285 | 0,651 / 0,417 | 0,720 / 0,475 |
| Halo | não | sim | sim |
| Sidepod | caixa | *undercut* (0,72) | *undercut* profundo (0,36) |
| Airbox | triangular | arredondada + T-cam | arredondada + T-cam + barbatana |
| Asa dianteira | 2 elementos, retos | 3 elementos, leve curvatura | 4 elementos, curvatura e *sweep* |
| Asa traseira | placas altas e planas, pilone reto | placas recortadas, *swan-neck* | placas esculpidas, *swan-neck*, *beam wing* |
| *Bargeboards* / aletas do assoalho por lado | 0 / 0 | 1 / 2 | 2 / 4 |
| Segmentos da roda | 16 | 18 | 20 |
| Triângulos | **2.588** | **3.250** | **3.878** |

O halo segue o ART-004 (Silver com halo) e a nota da PROD-004 ("halo em Silver e Gold"). A prancha de escala mostra um halo no Bronze, mas a prancha individual do Bronze não; a divergência fica registrada (P04).

### 4.3 Estrutura, materiais e arquivos

- **Eixos no GLB:** nariz em +Z, esquerda do carro em +X, Y para cima, pneus apoiados em y = 0 (teste t05).
- **Três materiais por carro:**
  - `car_livery`: carroceria pintável, UV no atlas da PROD-004 (§5);
  - `car_accent`: asas, halo, placas e aletas na cor de destaque da equipe (cor única);
  - `car_trim`: pneus, aros, suspensão, cockpit, piloto, carbono e metais, numa textura de paleta de 64 × 64 (16 células de 16 px, cor + ORM). As duas texturas da paleta somam 412 bytes em PNG.
- **Duas variantes por categoria:**
  - `*_modular.glb`: peças nomeadas (`body_monocoque`, `body_sidepod_l`, `front_wing`, `wheel_fl`…), 20–21 superfícies. Serve para trocar peças e animar rodas;
  - `*_merged.glb`: uma malha com 3 superfícies (uma por material). Serve para desenhar o carro com o mínimo de chamadas.
- **Metadados glTF (`extras`):** `vis_lab`, `status = experimental`, `category_id`, `game_category`, `scale_s` e o quadro da pintura (`livery_frame_m`), lidos pelo Godot como `meta("extras")`.
- **Fontes editáveis:** `source/empire_*_lab.blend` (com as texturas de paleta embutidas), `build_cars.py` e `make_decals.py`.

| Categoria | Livery / accent / trim (tri) | GLB modular | GLB mesclado | `.blend` |
| --- | --- | --- | --- | --- |
| Bronze | 700 / 80 / 1.808 | 123.976 B | 112.660 B | 144.623 B |
| Silver | 748 / 264 / 2.238 | 151.472 B | 141.040 B | 157.130 B |
| Gold | 748 / 308 / 2.822 | 177.840 B | 165.828 B | 167.603 B |

As rodas (252–316 triângulos cada) e a suspensão (336) são a maior parte do `car_trim`. A asa dianteira do Gold (656) é a peça mais cara.

## 5. Mapeamento UV

### 5.1 Carroceria: projeção nas três faixas da PROD-004

O atlas da PROD-004 é 2D, em três faixas horizontais. Este laboratório testa a projeção mais simples compatível com ele:

| Faixa do atlas | v no atlas | Faces | u | v dentro da faixa |
| --- | --- | --- | --- | --- |
| Lateral esquerda | 0 – 1/3 | normal com n_z ≤ 0,5 e n_y > 0 | nariz (0) → traseira (1) | topo → assoalho |
| Topo | 1/3 – 2/3 | normal com n_z > 0,5 | nariz (0) → traseira (1) | esquerda → direita |
| Lateral direita | 2/3 – 1 | normal com n_z ≤ 0,5 e n_y < 0 | nariz (0) → traseira (1) | topo → assoalho |

- **Normalização:** pelo quadro da carroceria pintável (L × H × W, em `livery_frame_m`), o mesmo nas três faixas. Assim, as zonas do manifesto caem na mesma posição relativa em todas as categorias.
- **Nenhum triângulo atravessa faixas,** e todos os UV ficam em [0, 1] (teste t04).
- **Limiar do topo:** varredura de n_z de 0,4 a 0,8 (`band_threshold_sweep` em `blender_metrics.json`). Entre 0,4 e 0,7 a cobertura das zonas muda pouco; em 0,8 a zona do número no topo perde cobertura. Mantido 0,5.

| Medida (mediana / p10, px/m) | Bronze | Silver | Gold |
| --- | --- | --- | --- |
| Densidade nominal lateral (u × v) | 274 × 433 | 226 × 399 | 206 × 371 |
| Densidade real, laterais | 328 / 96 | 288 / 78 | 267 / 63 |
| Densidade real, topo | 292 / 252 | 237 / 202 | 214 / 182 |
| Fração da faixa usada (esq. / topo / dir.) | 0,47 / 0,48 / 0,47 | 0,50 / 0,43 / 0,50 | 0,50 / 0,41 / 0,50 |

**Leitura:**

- Com textura de 1024², a carroceria tem cerca de 2–3 texels por centímetro. É suficiente para a câmera de corrida e fraco para close.
- O p10 baixo das laterais (63–96 px/m) mostra faces esticadas: as faces do assoalho e da frente dos sidepods recebem projeção quase de lado (P05).
- Metade de cada faixa fica sem uso: a silhueta lateral não preenche o retângulo L × H.

### 5.2 Peças secundárias

`car_trim` usa uma paleta: cada face aponta para o centro de uma célula de 16 px. Não há UV único, nem para pintura nem para *bake* (P07). As cores e o ORM da paleta (teste t09) dão borracha fosca, carbono, metal e viseira.

### 5.3 Imagens

- `uv_layout_{bronze,silver,gold}.png`: diagrama do UV da carroceria sobre o atlas de zonas da PROD-004 (Blender, desenhado com Pillow).
- `08_grade_uv.png`: grade de checagem no Godot. Os quadrados ficam regulares na carroceria e esticados no assoalho e nas frentes dos sidepods.
- `wire_compare.png`: arame das três categorias lado a lado.

## 6. Máscaras de pintura da PROD-004

- **Sem adaptação dos arquivos:** as 4 máscaras são usadas como estão. O shader (`car_paint.gdshader`) mistura as três cores com a convenção da PROD-004 e do VIS-LAB-001: cor = (R·c1 + G·c2 + B·c3) / (R + G + B).
- **O que funciona:** faixas horizontais (01) e blocos (07) aparecem como desenhados, nas três categorias (`05_pinturas_prod004.png`).
- **Costura:** onde a faixa lateral encontra a faixa do topo, o padrão de um lado não continua no outro. Fração da costura com cor diferente nos dois lados:

| Máscara | Bronze | Silver | Gold |
| --- | --- | --- | --- |
| 01 classic | 18,3% | 15,2% | 15,2% |
| 05 diagonal | 9,4% | 9,2% | 10,0% |
| 07 tricolor | 5,1% | 2,8% | 2,8% |
| 10 evolution | 35,6% | 37,7% | 35,9% |

O atlas 2D foi desenhado sem malha; a costura é a consequência visível (P02).

### 6.1 Zonas de decalque da PROD-004 no carro

Medidas por duas vias independentes:

- **Cobertura UV (Blender):** fração da zona do manifesto que cai sobre faces da faixa certa.
- **Cobertura visível (Godot):** vista ortográfica pura com a zona pintada de branco e o resto de preto. É a fração dos pixels brancos sobre a área esperada (`09_zonas_prod004.png`).

| Zona (cobertura visível) | Bronze | Silver | Gold |
| --- | --- | --- | --- |
| Lateral, número | 0,81 | 0,83 | 0,84 |
| Lateral, símbolo da equipe | **0,00** | **0,00** | **0,00** |
| Lateral, patrocinador principal | 0,88 | 0,99 | 1,00 |
| Lateral, patrocinador do nariz | 0,99 | 0,69 | 0,71 |
| Topo, número | 1,00 | 0,97 | 0,85 |
| Topo, símbolo | 0,84 | 0,86 | 0,82 |
| Topo, patrocinador principal | 0,44 | 0,38 | 0,38 |
| Lateral, símbolo, **zona proposta pelo laboratório** [0,61; 0,10; 0,68; 0,38] | 0,92 | 0,94 | 0,95 |

**Leitura:**

- **Símbolo lateral:** no atlas, a zona está acima da linha da carroceria em todas as categorias. Nenhuma face a recebe, então o símbolo da equipe não aparece na lateral. A zona alternativa do laboratório (sobre a tampa do motor) chega a 92–95% (P01). **A zona do manifesto não foi alterada:** a proposta só existe no código do laboratório, identificada como `team_symbol_proposta_lab`.
- **Patrocinador principal no topo:** só 38–44%, porque a zona abrange os sidepods e o vão entre eles e o monocoque.
- **Patrocinador do nariz (Silver e Gold):** 69–71%, porque os *bargeboards* cobrem parte dele.

## 7. Números, símbolos e patrocinadores

- **Como são aplicados:** decalques no shader, desenhados dentro das zonas da PROD-004. Cada decalque é encaixado na zona com a proporção física da superfície (`fit_rect`, conferido à mão no teste t07), para não esticar no carro.
- **Orientação:**
  - lateral esquerda: lida da esquerda para a direita, com o nariz à esquerda;
  - lateral direita: u espelhado, para o número não sair invertido;
  - topo: girado, para ser lido de frente para o carro, como nas pranchas ART-004A.
- **Verificação na GPU:** com o decalque de orientação (vermelho à esquerda, verde à direita, azul em cima), mede-se onde cai o centróide de cada cor. Legível nas 3 zonas × 3 categorias. O **controle negativo** (lateral direita sem espelhamento) é detectado como ilegível nas 3 categorias.
- **O que aparece em `07_decalques.png`:** número 36, símbolo 01 lion (PROD-003) recolorido e patrocinador genérico. O símbolo aparece no topo e não na lateral (§6.1).
- **Legibilidade:** o número lateral do Gold é cortado pela faixa branca do padrão 01 em algumas paletas. É o mesmo achado do VIS-LAB-001-P03 (cor do número fixa), agora no carro.

## 8. Acabamentos

| Acabamento | metallic | roughness | specular |
| --- | --- | --- | --- |
| Fosco | 0 | 0,85 | 0,25 |
| Brilhante | 0 | 0,15 | 0,65 |
| Metálico | 0,90 | 0,28 | 0,50 |

Luminância medida na carroceria (máscara por identificação, fundo preto), no pico (p99,5) / média:

| Categoria | Fosco | Brilhante | Metálico |
| --- | --- | --- | --- |
| Bronze | 0,923 / 0,493 | 1,000 / 0,539 | 0,740 / 0,290 |
| Silver | 0,920 / 0,477 | 1,000 / 0,523 | 0,744 / 0,286 |
| Gold | 0,924 / 0,475 | 1,000 / 0,525 | 0,744 / 0,298 |

**Leitura:**

- **Brilhante:** mostra reflexo especular saturado.
- **Metálico:** perde o difuso e escurece. A média cai cerca de 40%. Sem *reflection probe* e sem reflexos em espaço de tela (indisponíveis no Compatibility), o metal reflete só o céu e pode ficar escuro demais em pista. Os parâmetros são experimentais (P08).
- **Pintura:** os acabamentos valem para a carroceria. Asas e halo (`car_accent`) seguem o mesmo acabamento; `car_trim` tem o seu, fixo.

## 9. Importação no Godot 4.7.2 (Compatibility)

**Duas vias:**

1. **Leitura direta (`GLTFDocument`):** usada pelo laboratório, sem `.import` no projeto do jogo. Testes t02–t06 e protótipo.
2. **Importação do editor (`import_check.sh`):** os GLB vão para um projeto **temporário** fora do repositório, com `gl_compatibility`. O editor roda em modo *headless* (`--editor --import`), e a cena importada é comparada com a leitura direta.

| Arquivo | Triângulos | Superfícies | LOD mais baixo gerado (tri) | `.scn` importado | Resultado |
| --- | --- | --- | --- | --- | --- |
| bronze modular | 2.588 | 20 | 836 | 69.540 B | PASS |
| bronze mesclado | 2.588 | 3 | 90 | 68.591 B | PASS |
| silver modular | 3.250 | 21 | 958 | 86.765 B | PASS |
| silver mesclado | 3.250 | 3 | 120 | 88.740 B | PASS |
| gold modular | 3.878 | 21 | 1.088 | 101.625 B | PASS |
| gold mesclado | 3.878 | 3 | 138 | 100.502 B | PASS |

**Resultado:**

- Triângulos, superfícies e os 3 materiais iguais nas duas vias; 0 erro e 0 aviso do importador (`import_check.log`, `import_check.json`).
- O importador extrai as duas texturas da paleta de cada GLB como `.ctex` (754 e 626 B).
- **LOD:** o editor gera LOD automaticamente. O nível mais baixo do mesclado (90–138 triângulos) deforma demais para uso próximo. A troca de LOD em tempo de execução no Compatibility **não foi testada** (P09).

## 10. Medições

### 10.1 Polígonos e arquivos

Ver §4.2 e §4.3. Os três modelos ficam abaixo de **6.000 triângulos**, teto adotado **só neste laboratório** (teste t03). O ART-010 manda definir o orçamento de polígonos e materiais "após protótipo em aparelho real", e isso não foi feito (P06).

### 10.2 Desempenho e memória

**Ambiente:**

- Xeon 2,1 GHz, Mesa llvmpipe (rasterizador de **software**), janela de 1280 × 720, céu procedural, sol com sombras, chão, V-Sync desligado.
- 30 quadros de aquecimento e 300 medidos por cenário, 3 execuções.
- A tabela mostra a **mediana** das 3 execuções (`bench_r1..3.csv`, `bench_mediana.csv`).
- Pinturas, paletas e acabamentos variam entre os carros de um cenário.

**Os números comparam alternativas entre si e não preveem o Android** (P10).

| Cenário | Quadro, mediana (faixa) ms | p95 ms | 1º quadro ms | Montagem ms | Chamadas de desenho | Primitivas* | Textura MiB** | Buffer MiB | Memória estática MiB |
| --- | --- | --- | --- | --- | --- | --- | --- | --- | --- |
| Vazio (referência) | 72,7 (48,5–75,9) | 82,3 | 197 | 0 | 5 | 10 | 35,48 | 6,11 | 34,8 |
| 1 Bronze, modular | 81,0 (60,9–85,0) | 93,6 | 146 | 5,3 | 57 | 6.870 | 35,51 | 6,17 | 35,1 |
| 1 Bronze, mesclado | 78,2 (54,7–86,2) | 90,5 | 152 | 4,9 | 14 | 7.774 | 35,51 | 6,17 | 35,0 |
| 1 Silver, modular | 72,7 (56,2–88,9) | 86,1 | 132 | 6,6 | 61 | 8.538 | 35,51 | 6,19 | 35,1 |
| 1 Silver, mesclado | 56,0 (55,7–84,1) | 63,3 | 139 | 5,8 | 14 | 9.760 | 35,51 | 6,19 | 35,0 |
| 1 Gold, modular | 55,9 (54,0–93,7) | 60,0 | 115 | 6,1 | 63 | 10.196 | 35,51 | 6,20 | 35,1 |
| 1 Gold, mesclado | 56,0 (54,4–89,0) | 59,0 | 115 | 5,5 | 14 | 11.644 | 35,51 | 6,20 | 35,0 |
| 8 Gold, modular | 69,0 (66,0–102,8) | 78,2 | 158 | 29,6 | 386 | 70.312 | 35,73 | 6,82 | 36,1 |
| 8 Gold, mesclado | 77,1 (68,5–100,2) | 86,2 | 134 | 28,8 | 65 | 77.570 | 35,73 | 6,82 | 35,7 |
| 24 mistos, modular | 93,2 (79,6–126,4) | 109,8 | 153 | 81,5 | 1.186 | 184.042 | 36,23 | 7,89 | 38,4 |
| 24 mistos, mesclado | 84,3 (81,7–109,7) | 94,8 | 144 | 63,3 | 185 | 194.330 | 36,23 | 7,89 | 36,4 |

\* Primitivas desenhadas no quadro, incluindo a passada de sombra. O mesclado conta 5–14% mais primitivas que o modular com o mesmo número de triângulos; a causa não foi investigada.
\*\* `RENDER_TEXTURE_MEM_USED` no fim do cenário. A base (35,48 MiB) inclui as texturas que o laboratório já tinha carregado antes da medição (máscaras PROD-004, decalques) e o céu; a divisão entre elas não foi medida. "Montagem" = carregar o GLB (`GLTFDocument`), criar os materiais e pôr na cena.

**Leitura:**

- **Tempo de quadro inconclusivo neste ambiente.** O rasterizador de software num hospedeiro compartilhado variou muito: o quadro vazio custou 75,9, 72,7 e 48,5 ms nas três execuções. A segunda execução mudou de patamar no meio, por isso as faixas da Silver e da Gold vão de cerca de 55 a 90 ms. Medido contra o vazio da mesma execução, o acréscimo mediano é de cerca de 5–9 ms para 1 carro, 18–20 ms para 8 Gold e 31–34 ms para 24 carros. Nenhuma diferença de tempo entre modular e mesclado sai do ruído.
- **Chamadas de desenho (determinístico):** com 24 carros, o mesclado desenha com **185 chamadas contra 1.186** do modular (6,4 vezes menos). Cada carro mesclado custa 3 chamadas mais a sombra; o modular, 20–21 superfícies mais a sombra. No Android, onde o custo por chamada pesa mais que no desktop, esta é a diferença que importa (P10).
- **Memória:** 24 carros acrescentam 0,75 MiB de textura (paletas extraídas e materiais), 1,78 MiB de buffers de malha e 1,6–3,6 MiB de memória estática (mais no modular, por ter mais nós). As máscaras de pintura são compartilhadas: o custo por equipe é só de uniforms (como no VIS-LAB-001-P06).
- **Montagem:** carregar o GLB e montar um carro custa 5–7 ms; 24 carros, 63–82 ms. No jogo, o carregamento seria por importação (`.scn`), não por `GLTFDocument`.
- **Primeiro quadro:** 115–200 ms com o shader de pintura (compilação e envio de texturas). No Android, a compilação de shader na abertura precisa ser medida (P10).

## 11. Limitações

1. **Modelos não definitivos.** São protótipos procedurais para testar proporção, UV, pintura e custo. Dependem de aprovação visual do criador. Formas, detalhes e silhueta não substituem a modelagem de produção.
2. **Render do Blender indisponível** (sem `libEGL`). Todas as imagens vêm do Godot, que é o alvo. O diagrama de UV foi desenhado com Pillow a partir dos dados do Blender.
3. **Android não avaliado.** Desempenho, memória, aparência e LOD foram medidos em desktop com rasterizador de software. O custo do quadro vazio (cena com céu e sombras) já domina a medida.
4. **Pacote CCGS indisponível** (§14).
5. **Ativos de teste:** números, patrocinador e paletas são fixtures. PROD-003 e PROD-004 são rascunhos: se mudarem, os SHA-256 do teste t01 mudam e a cópia precisa ser refeita.
6. **UV não único** na carroceria (faixas de projeção) e nas peças de paleta: não serve para *bake* de oclusão ou *lightmap* sem um segundo canal (P07).
7. **Medições ruidosas.** A variação entre execuções aparece nas faixas da §10.2.

## 12. Testes, regressão e isolamento

### 12.1 Testes do laboratório

**CPU (`run_lab.gd`, headless): 11 testes, 251 asserções, 0 falhas.**

| Teste | O que confere |
| --- | --- |
| t01 | SHA-256 dos ativos copiados contra os manifestos da PROD-003 e da PROD-004 |
| t02 | Os 6 GLB carregam, têm as peças e os `extras` esperados; halo só no Silver e no Gold |
| t03 | Triângulos por material iguais aos do Blender (`blender_metrics.json`); mesclado com 3 superfícies; Bronze < Silver < Gold < 6.000 |
| t04 | UV da carroceria em [0, 1]; nenhum triângulo atravessa faixas |
| t05 | Eixos (nariz +Z, esquerda +X, y mín. = 0) e proporções entre categorias |
| t06 | Itens próprios de cada categoria (§4.2) |
| t07 | `fit_rect` contra valores calculados à mão |
| t08 | Cobertura UV das zonas e simetria esquerda/direita |
| t09 | Cores e ORM da paleta `car_trim` |
| t10 | Tamanhos dos arquivos (GLB ≤ 250 KiB); `.blend` e script presentes |
| t11 | Isolamento: nenhuma referência ao laboratório nos diretórios de produção; `.gdignore` e nenhum `.import` nas pastas de ativos; os dois presets excluem `tests/*` |

**GPU (`proto.tscn -- --check`): 22 verificações, 0 falhas, 0 erro do motor.** Orientação dos decalques (12, com controle negativo), modular × mesclado (3: diferença média ≤ 0,005/255; 0,01% dos pixels acima de 4/255, só em bordas de sombra), acabamentos (3), cobertura visível das zonas (3) e renderizador `gl_compatibility` (1). Ver `gpu_check.log` e `gpu_check.json`.

**Importação (`import_check.sh`): 6 de 6 PASS** (§9).

### 12.2 Execução

```sh
GODOT=/caminho/Godot_v4.7.2-stable_linux.x86_64
$GODOT --headless --path . --script res://tests/experiments/vis_car_models/run_lab.gd
xvfb-run -a -s "-screen 0 1920x1080x24" $GODOT --path . --rendering-driver opengl3 --resolution 1280x720 \
  res://tests/experiments/vis_car_models/proto.tscn -- --check=<dir>     # ou --capture=<dir>, --bench=<dir>
GODOT=$GODOT tests/experiments/vis_car_models/import_check.sh saida.json
# vitrine giratória: o mesmo comando do proto.tscn, sem argumentos depois de "--"
```

### 12.3 Regressão e isolamento

- **`tools/run_tests.sh`** (importação, smoke, testes unitários e de integração, catálogos e catálogos no PCK): **SUCESSO**. 72 arquivos, 424 testes, 424 aprovados, 8.551 asserções, 0 erros fora de testes, 0 avisos; controle negativo do PCK detectado (`regressao_run_tests.log`). O runner só descobre testes em `tests/unit` e `tests/integration`, então os testes do laboratório não entram na suíte e não a alteram.
- **PCK sem APK:** exportado com os dois presets Android, de uma cópia do projeto com o laboratório, numa pasta temporária fora do repositório.
  - Os dois PCKs (325.572 bytes) não contêm `vis_car_models`, `empire_*_lab` nem `res://tests/`. O controle positivo `ui/` aparece.
  - Sem a pasta do laboratório, o PCK tem o mesmo tamanho (325.572 bytes).
  - A pasta temporária foi apagada.
- **Sem importação no projeto do jogo:** todas as pastas de ativos do laboratório (`glb/`, `source/`, `prod003/`, `prod004/`, `decals/`, `evidence/`) têm `.gdignore`; nenhum `.import` foi criado (teste t11). A importação do editor foi testada só no projeto temporário (§9).

## 13. Achados e pendências para decisão do criador

| ID | Achado | Proposta (não aplicada) |
| --- | --- | --- |
| VIS-LAB-002-P01 | A zona `team_symbol` lateral da PROD-004 cai fora da carroceria nas 3 categorias: cobertura 0% (§6.1) | Mover a zona para a tampa do motor, por exemplo [0,61; 0,10; 0,68; 0,38], que chega a 92–95%. Decisão da PROD-004; o manifesto não foi alterado |
| VIS-LAB-002-P02 | O padrão não continua entre a faixa lateral e a do topo: 3–38% da costura com cor diferente, conforme a máscara (§6) | Desenhar as máscaras com a costura conhecida (faixas que terminam ou mudam na linha da costura) ou pintar sobre o UV real depois que a malha for aprovada |
| VIS-LAB-002-P03 | Convenções que o atlas não define: v do topo da esquerda para a direita, espelhamento da faixa direita, número do topo lido de frente (§5.1, §7) | Registrar as convenções no manifesto da PROD-004 ou no ART-004 |
| VIS-LAB-002-P04 | `ART-004A-escala-revisada.png` mostra halo no Bronze; a prancha individual do Bronze e o ART-004 não | Confirmar se o Bronze tem halo. O laboratório seguiu o ART-004 (sem halo) |
| VIS-LAB-002-P05 | Faces do assoalho e da frente dos sidepods esticadas na projeção lateral (p10 de 63–96 px/m, §5.1) | Na malha de produção, faixas extras ou UV desdobrado na carroceria, mantendo a compatibilidade com o atlas |
| VIS-LAB-002-P06 | O ART-010 não define orçamento de triângulos; o teto de 6.000 é só do laboratório | Definir o orçamento por categoria depois da medição em Android, como manda o ART-010 |
| VIS-LAB-002-P07 | UV de projeção e de paleta não é único; não serve para *bake* | Segundo canal UV (UV2) se houver oclusão ou *lightmap* pré-calculado |
| VIS-LAB-002-P08 | Asas, halo e capacete não têm máscara no atlas; o metálico escurece sem *reflection probe* | Decidir se as asas entram no atlas ou ficam na cor de destaque; avaliar *reflection probe* ou ajuste dos parâmetros no aparelho |
| VIS-LAB-002-P09 | LOD automático gerado pelo importador, sem teste de troca em tempo de execução no Compatibility | Testar no aparelho; considerar LOD manual para o mesclado, cujo menor nível automático deforma |
| VIS-LAB-002-P10 | Desempenho, memória e aparência no Android pendentes | Repetir `--bench` e `--check` em aparelho real quando houver APK de laboratório autorizado |

## 14. Revisão complementar

- **Pacote CCGS 1.3.0 (REF-001):** o zip não estava disponível nesta sessão efêmera nem na pasta do Drive informada. Nenhum arquivo do pacote foi lido, e nenhum hook ou script dele foi executado, conforme o `CLAUDE.md`. Fica registrada a limitação.
- **Como a revisão foi feita:** pelo executor, nos eixos de `code-review`, `godot-gdscript-specialist` e `engine-reference/godot`. Os pontos de motor foram verificados no binário 4.7.2 e no Blender 5.3.1.

**`code-review` (problemas encontrados e corrigidos durante o laboratório):**

- **Rotação do perfil das asas:** a fórmula estava errada e torcia os elementos. Foi corrigida e conferida nas capturas.
- **Índices de material zerados:** no Blender 5, `materials.clear()` zera `material_index`. Os índices agora são salvos e restaurados com `foreach_set`.
- **Paleta preta no GLB:** a imagem era empacotada antes de receber os pixels. Agora é gravada em PNG e só depois carregada.
- **Faces de dois lados:** todos os materiais saíam com as duas faces visíveis. Agora usam `use_backface_culling`, e o GLB não tem `doubleSided`.
- **Máscaras contaminadas pelo céu:** a cobertura e os acabamentos eram medidos sobre o céu claro. Passaram a usar fundo preto.
- **Falsos negativos de orientação:** a zona do topo saía do enquadramento e a lateral direita ficava na sombra. Agora o quadro ortográfico usa L × 1,15 e a cor é lida sem luz (`debug_mode` 4).
- **Vazamento de textura ao sair:** as máscaras e os decalques em cache agora são liberados antes de `quit()`.
- **Revisão visual:** as placas laterais estavam grandes demais e o número do nariz ficava de lado. As placas foram redimensionadas, o número foi girado e a diferença entre Silver e Gold foi aumentada.

**`godot-gdscript-specialist`:**

- Tipagem explícita onde a inferência falha (comparação atribuída com `:=`, `Array[Color]` vindo de arrays sem tipo).
- `RefCounted` sem `class_name` para o laboratório não registrar classes globais no projeto.
- `Image.load_from_file` para ler ativos de pastas `.gdignore`, sem importação.
- Uma `SubViewport` com `own_world_3d` para cada render, com leitura depois de `RenderingServer.frame_post_draw`.

**`engine-reference/godot`, verificado no 4.7.2:**

- `GLTFDocument` em tempo de execução lê `extras` como `meta("extras")` nos nós.
- O importador do editor gera LOD por superfície. O nível é lido por `RenderingServer.mesh_get_surface(...)["lods"]`.
- O importador extrai as imagens embutidas do GLB como `.ctex`.
- `textureGrad` funciona no Compatibility e evita o serrilhado de mipmap nas bordas dos decalques.
- `window_set_vsync_mode` não tem efeito no GLX do Xvfb (aviso do motor; `Engine.max_fps = 0` mantido).

**Recomendações fora do escopo:** viraram as pendências P01 a P10 e não foram implementadas.

## 15. Imagens e evidências

Todas em `tests/experiments/vis_car_models/evidence/`, geradas no Godot 4.7.2 (Compatibility), salvo indicação:

| Arquivo | Conteúdo |
| --- | --- |
| `01_angulos_bronze.png`, `02_angulos_silver.png`, `03_angulos_gold.png` | 6 ângulos por categoria (frente 3/4, traseira 3/4, laterais, superior, frontal), pintura PROD-004 |
| `04_comparativo_escala.png` | As 3 categorias na mesma escala: lateral, superior e frontal |
| `05_pinturas_prod004.png` | 4 máscaras PROD-004 × 3 categorias |
| `06_acabamentos.png` | Fosco, brilhante e metálico × 3 categorias |
| `07_decalques.png` | Número, símbolo PROD-003 e patrocinador: lateral esquerda, topo, lateral direita |
| `08_grade_uv.png` | Grade de checagem do UV, com a cor de cada faixa |
| `09_zonas_prod004.png` | Zonas do manifesto projetadas no carro |
| `10_variantes_glb.png` | Modular e mesclado lado a lado |
| `uv_layout_*.png`, `wire_compare.png` | Diagrama do UV e arame (Blender + Pillow) |
| `blender_metrics.json` | Triângulos, dimensões, UV, zonas, costura, varredura do limiar |
| `gpu_check.json`, `import_check.json` | Resultados estruturados |

Logs: `cpu_tests.log`, `gpu_check.log`, `capture.log`, `import_check.log`, `bench_r1..3.log` e `regressao_run_tests.log`. Caminhos absolutos do contêiner foram trocados por caminhos relativos ou `<temporário>`.

## 16. Entrega

- **Branch:** `lab/vis-002-car-models`.
- **Commit e PR:** ver o comentário de entrega no PR.
- Sem merge, sem APK e nenhuma outra etapa iniciada.
