# PROD-004: padrões de pintura dos carros (produção técnica preliminar)

Revisão 1.0 | 09/12/2026 | Executor: FEM-CCH (Claude Chat) | Status: **rascunho para auditoria**.

## 1. Escopo e verificação prévia

Antes de produzir, foi verificado se existiam modelos 3D e mapeamentos UV aprovados:

- **Repositório:** as 91 branches remotas foram buscadas. Nenhum arquivo `.glb`, `.gltf`, `.blend`, `.obj`, `.fbx` ou `.dae`, nem mapa UV.
- **Drive:** o projeto foi pesquisado. Só há imagens conceituais em `00 - CONCEITOS APROVADOS`.
- **Documentação:** o `ART-004` (branch `art/004-modelos-carros`, commit `debf2d1`) registra que "modelos 3D reais, UV, materiais, máscaras, LOD e validação Android ainda pendentes".

**Conclusão:** como manda o comando, esta entrega tem **apenas padrões e máscaras bidimensionais preliminares**. Compatibilidade 3D **não** foi validada nem é declarada.

Documentos consultados:

- `CLAUDE.md`;
- `AGENTS.md` (presente só nas branches `docs/design-consolidacao-2026-12-08` e `docs/instrucoes-chatgpt-codex`, PRs nº 44 e 46; não está na `main`);
- `ART-004` e `ART-004B` (branch `art/004-modelos-carros`);
- `ART-010` (branch `art/010-padronizacao-ativos`).

Do ART-010 valem para esta entrega:

- pinturas com máscaras de cor sem perdas;
- texturas de carros com MASTER em 4096 e Android em 1024;
- MASTER separado do runtime;
- registro de SHA-256 e origem.

Nada foi integrado ao jogo. A PROD-003 não foi tocada: esta branch parte da `main` (`1cff3aa`).

## 2. Referências aprovadas

| Referência | Drive | SHA-256 | Uso |
| --- | --- | --- | --- |
| `ART-004B-pinturas.png` (painel `d46c4d87-…`) | `1IxH22ittmE3EE7cCsK9lOo7QsvvC9m8-` | `a061d21448c83d3e5c82167bb25c45d460d4181c1b5905c16202eef6534a990a` | Nomes, ordem e caráter visual dos 10 padrões; três cores, número, símbolo, patrocinadores |
| `ART-004A-escala-revisada.png` (`084dc09c-…`) | `1QrB2Pzaec2WWetihqHU-hgI7KwyzQ9R7` | `69f3a5c2bf21b17e9878a42622dae8850eea9eb56e016e1a418a44a6eba4d1ed` | Ordem de tamanho Bronze < Silver < Gold; halo em Silver e Gold |

Os padrões foram **redesenhados** como geometria vetorial original, a partir da ideia de cada um no painel. O painel não foi copiado nem decalcado: suas imagens são renderizações 3D geradas por IA e não podem servir de máscara.

## 3. Atlas conceitual de pintura

Sem UV, os padrões foram definidos num atlas 2D com três faixas de mesma altura:

| Faixa | Conteúdo | u | v |
| --- | --- | --- | --- |
| 0 (topo) | lateral esquerda | 0 bico → 1 traseira | 0 topo → 1 assoalho |
| 1 (meio) | vista superior | 0 bico → 1 traseira | 0 lado esquerdo → 1 lado direito |
| 2 (base) | lateral direita | 0 bico → 1 traseira | 0 topo → 1 assoalho |

- **Fora do atlas** (dependem dos modelos 3D): asas e placas laterais, rodas, halo, capacete e espelhos.
- **Quando houver UV aprovado:** a geometria de `pipeline/p1_liveries.py` está em coordenadas normalizadas e pode ser reamostrada no UV real sem redesenho. Isso ainda **não** foi feito nem testado.

## 4. Os dez padrões

Paleta neutra de prévia: primária #1B1F24, secundária #C8102E, terciária #F2F2F2.

| ID | Padrão | Construção | Cobertura (P / S / T, %) |
| --- | --- | --- | --- |
| `livery:01_classic` | Clássico | Bico na terciária, parte baixa da frente na secundária, filete terciário na cobertura do motor | 68,0 / 19,1 / 12,8 |
| `livery:02_stripes` | Faixas | Duas faixas longitudinais secundárias no topo e uma na lateral, com filetes terciários | 82,7 / 14,0 / 3,3 |
| `livery:03_asymmetric` | Assimétrico | Lado esquerdo com onda curva; lado direito com bloco traseiro inclinado; topo dividido no eixo | 60,8 / 36,7 / 2,5 |
| `livery:04_geometric` | Geométrico | Polígonos angulares (trapézios, triângulos, losango) | 62,8 / 27,7 / 9,5 |
| `livery:05_diagonal` | Diagonal | Divisão diagonal frente/traseira com faixa terciária paralela | 43,3 / 52,7 / 4,0 |
| `livery:06_horizon` | Horizonte | Linha de horizonte curva: base inferior secundária, linha terciária; topo com bordas terciárias | 61,3 / 30,7 / 8,0 |
| `livery:07_tricolor` | Tricolor | Três blocos inclinados ao longo do carro, cerca de 1/3 cada | 34,0 / 32,0 / 34,0 |
| `livery:08_vector` | Vetor | Chevrons apontando para o bico no topo e cunha lateral | 85,0 / 11,8 / 3,2 |
| `livery:09_digital` | Digital | Quadrados que se adensam do meio para a traseira (célula de 24 px em 1024), com área livre sob número e símbolo | 81,0 / 17,5 / 1,5 |
| `livery:10_evolution` | Evolução | Curvas varrendo do assoalho dianteiro para o topo traseiro, com traço terciário | 66,9 / 28,5 / 4,6 |

A cor primária é a base de toda a carroceria. Por isso nenhum padrão tem cobertura zero numa das três cores.

## 5. Arquivos

| Onde | Conteúdo |
| --- | --- |
| Drive `01 - MASTER/04 - Carros e pinturas/PROD-004/` | MASTER 4096 × 4096 de cada padrão: SVG editável, máscara compactada RGB, três máscaras independentes e prévia colorida. Mais zonas em 4096 e SVG, 12 pranchas em tamanho cheio, `manifest.json`, este relatório e o zip completo |
| GitHub `artwork/prod_004_liveries/svg/` | 10 SVG e `livery_atlas_zones.svg` |
| GitHub `.../png_1024/` | Versões Android 1024 × 1024: por padrão, máscara RGB e as três máscaras independentes (40 PNG), mais `livery_atlas_zones_1024.png` |
| GitHub `.../` | `manifest.json`, `MANIFEST.csv` (formato TEC-003), `pranchas/` (reduzidas), `pipeline/` (p1, p2, p3), `.gdignore` |

Nomes:

- `livery_NN_chave_mask_{primary|secondary|tertiary|rgb}_{4096|1024}.png`;
- IDs estáveis no formato `livery:NN_chave`.

A pasta foi chamada `png_1024/`, e não `android/`, porque o `.gitignore` do projeto ignora qualquer pasta `android/`; esse problema foi encontrado na PROD-003.

### 5.1 Máscaras

- **Independentes:** uma máscara cinza de 8 bits por cor (`mask_primary`, `mask_secondary`, `mask_tertiary`). As três somam 255 em cada pixel.
- **Compactada:** `mask_rgb`, com R = primária, G = secundária e B = terciária, para quem preferir uma textura só.
- **Fórmula:** cor = (P·primária + S·secundária + T·terciária) / (P + S + T).
- **Derivação do 1024:** média de blocos 4 × 4 do MASTER. Depois do arredondamento, o canal terciário fecha a soma em 255, com erro máximo de 1/255.

### 5.2 Zonas de aplicação

As zonas são preliminares, em coordenadas normalizadas por faixa e registradas no manifesto:

- **Laterais:** número (cobertura do motor), símbolo da equipe (tomada de ar), patrocinador principal (sidepod) e patrocinador secundário (atrás da roda dianteira).
- **Topo:** número no bico, símbolo na cobertura do motor e patrocinador principal.

Regras de numeração e contratos continuam com o GDD.

### 5.3 Categorias e acabamentos

- **Categorias:** Bronze, Silver e Gold usam o mesmo atlas e as mesmas zonas. A compatibilidade é **conceitual** (`validated3D: false` no manifesto).
- **Acabamentos:** fosco, brilhante e metálico, previstos no ART-004B. São parâmetro de material em tempo de execução e ficam fora das máscaras. A definição depende do material 3D (pendência P05).

## 6. Pranchas

As pranchas estão no Drive em tamanho cheio e no GitHub reduzidas.

- **`PROD-004_prancha_resumo.png`:** os 10 padrões com cores próximas às do painel, em silhueta lateral e superior, mais o atlas.
- **`PROD-004_prancha_NN_chave.png`** (10 pranchas), cada uma com:
  - atlas com zonas sobrepostas;
  - as três máscaras e a compactada;
  - as três categorias com quatro paletas (Rubro, Real, Lima, Laranja);
  - vista superior com número, símbolo e patrocinador.
- **`PROD-004_prancha_atlas_zonas.png`:** convenção do atlas e zonas.
- **`PROD-004_godot_recoloracao.png`:** saída real do shader de teste no Godot.

As silhuetas de carro das pranchas são **desenhos ilustrativos e originais**, feitos só para demonstrar o padrão. Não são os modelos 3D, que não existem, não validam UV e não representam dimensões físicas. A escala entre categorias (Bronze 0,83, Silver 0,93, Gold 1,0) é só visual.

O símbolo usado nas prévias é o 13 da PROD-003, lido sem alteração. Os patrocinadores são placas genéricas ("PATROCÍNIO"), sem marcas reais.

## 7. Testes e verificações

| Verificação | Resultado |
| --- | --- |
| Soma das três máscaras = 255 | MASTER 4096: erro máximo 0. Runtime 1024: erro máximo 1 (arredondamento) |
| Derivação 4096 → 1024 | Erro máximo de 1/255 em relação à média exata |
| Distinção entre padrões (diferença média das máscaras em 256 px) | Menor par: Faixas × Vetor, 15,5%. Todos os padrões são distintos |
| Validador TEC-003 (`--raiz` numa cópia `assets/liveries/` com `MANIFEST.csv`, 52 arquivos) | `SEM_IMPEDIMENTOS`: 0 erro, 0 aviso |
| Importação no Godot 4.7.2 (projeto temporário fora do repositório) | 41 de 41 PNG de 1024 carregados com 1024 × 1024; 0 erro no log |
| Shader de recoloração com três máscaras independentes no Godot 4.7.2 (Compatibility, Xvfb; padrões 01, 05, 09 e 10) | Igual à referência numérica: erro médio ≤ 0,009/255, máximo 0,7/255 |
| `tools/run_tests.sh` na branch | SUCESSO (ver PR) |
| Zonas sobre cores mistas | Em vários padrões, número, símbolo ou patrocinador caem sobre duas cores (detalhe em `PROD-004_verificacoes.json`). As prévias escolhem branco ou preto pelo maior contraste. Proposta na P04 |

O shader de teste e o projeto Godot temporário ficaram fora do repositório.

## 8. Limitações

1. **Não há modelo 3D nem UV aprovado.** O atlas é uma convenção provisória: costuras, distorções e áreas reais de pintura só podem ser validadas com a malha.
2. **As silhuetas das pranchas são ilustrativas.** Não demonstram como a pintura fica no 3D.
3. **O que fica fora do atlas** (asas, placas laterais, halo, capacete) não tem máscara. As cores dessas peças nas pranchas são só ilustração.
4. **Os padrões foram redesenhados a partir da ideia do painel**, não copiados. Podem diferir em detalhe dos carros do painel.
5. **Originalidade:** os padrões são formas genéricas (faixas, diagonais, chevrons, blocos, pixels). A avaliação foi só visual, sem busca em bases de marcas, e não é parecer jurídico.
6. **Revisão complementar CCGS não aplicada:** o zip do pacote não está disponível nesta sessão (mesma pendência PROD-003-P06). Os scripts são Python de produção, fora do Godot, e não há GDScript no repositório.

## 9. Pendências para decisão do criador

| ID | Pendência |
| --- | --- |
| PROD-004-P01 | Aprovar ou não os 10 padrões 2D (status: `rascunho`) |
| PROD-004-P02 | Produzir os modelos 3D e o UV (ART-004) e reamostrar os padrões no UV real; só então validar compatibilidade 3D |
| PROD-004-P03 | Definir máscaras para asas, placas laterais e halo, depois dos modelos |
| PROD-004-P04 | Legibilidade dos decalques sobre cores mistas: placa de fundo para número e símbolo, contorno automático, ou áreas livres em todos os padrões, como já feito no Digital |
| PROD-004-P05 | Material e acabamentos (fosco, brilhante, metálico) no Godot, com teste em aparelho Android |
| PROD-004-P06 | Integração em `assets/` e catálogo (entrega própria); não usar pasta chamada `android/` |
| PROD-004-P07 | Refazer a revisão complementar CCGS quando o zip estiver disponível |
