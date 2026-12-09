# PROD-006: sistema de produção de retratos dos personagens

Revisão 1.0 | 09/12/2026 | Executor: FEM-CCH (Claude Chat) | Status: **rascunho para auditoria**.

## 1. Resumo

- **Lote piloto não produzido.** Esta sessão não tem ferramenta de geração de imagens. Como manda o comando, entrego a especificação técnica e o pipeline de produção, sem substituir os retratos semirrealistas por desenhos geométricos ou por imagens de outro estilo. Nenhuma fotografia de pessoa real foi usada.
- **Lote pronto para gerar:** os 12 retratos estão planejados, com perfis, prompts em pt-BR e inglês e IDs estáveis.
- **Padrão derivado do painel aprovado:** enquadramento, iluminação, proporção e fundo foram medidos no painel ART-006 e calibrados contra ele. O padrão aceita 11 dos 12 retratos do painel.
- **Sistema proposto:** híbrido em camadas. A cabeça semirrealista traz a identidade; o corpo é a família de uniforme da PROD-005, recolorida com as cores da equipe; o fundo é padronizado e gerado por código.
- **Sem integração:** nada foi integrado ao jogo e nenhuma regra de gestão de pessoas foi alterada. Branch exclusiva, a partir da `main` (`1cff3aa`).

## 2. Verificação prévia e documentos consultados

**Ferramentas:**

- A busca por ferramentas de geração de imagem não encontrou nenhuma.
- A busca de imagens na web não serve: traria fotografias de pessoas reais, o que o comando proíbe.

**Referência aprovada:**

| Arquivo | Drive | SHA-256 | Observação |
| --- | --- | --- | --- |
| `ART-006-retratos.png` (painel `23937079-…`) | `1rpJmhAYgoXWq2jBVDaPUDlTicBZfR4sx`, em `00 - CONCEITOS APROVADOS` | `681af023b9763d73243209ec2b38689abf070eda4c91f9851850e0572428f55d` | 2.301.415 bytes; 12 retratos e o trio de envelhecimento (20, 35 e 55 anos). Preservado sem alteração |

**Documentos:**

- `CLAUDE.md` e `AGENTS.md` (este só nas branches `docs/design-consolidacao-2026-12-08` e `docs/instrucoes-chatgpt-codex`).
- **ART-006** (branch `art/006-retratos`): retratos semirrealistas, enquadramento do peito para cima, diversidade de perfis, uniformes vinculados à equipe. O envelhecimento é proposta sujeita a validação; quantidade e método de geração estavam indefinidos.
- **ART-005B** (cinco famílias de vestimenta) e **ART-010** (retratos com MASTER 2048 e Android 512, WebP no Android; MASTER separado do runtime).
- **PROD-005, PR nº 70:** máscaras P/S/T dos uniformes e IDs `uniform:NN_chave`. Não há pareceres no PR até esta entrega.
- **GDD-CONSOLIDADO e REGISTRO-DE-DECISOES:**
  - 027.16: retratos estilizados e reutilizáveis de pilotos e funcionários;
  - 030.08: originais, sem pessoas reais identificáveis;
  - nomes gerados por bibliotecas de nacionalidades;
  - academia de 16 a 23 anos e mínimo de 18 anos na categoria principal;
  - declínio a partir de 33 anos e aposentadoria provável após 35, sem idade máxima;
  - funções: engenheiro, engenheiro de corrida, mecânico, técnico de fabricação, administrativo, comercial e desenvolvimento de pilotos.

## 3. Sistema híbrido proposto

| Camada | O que é | Como é produzida | ID |
| --- | --- | --- | --- |
| 1. Fundo | Gradiente radial com vinheta e ruído fino; igual para todos | Código (`portrait_lib.make_background`), nunca IA | `portrait_bg:standard` |
| 2. Corpo | Uma por família (piloto, mecânico, engenheiro, diretor, apoio), em cinza neutro 50% | Pintado ou renderizado a partir dos uniformes PROD-005, com máscaras P/S/T | `portrait_body:<família>` |
| 3. Cabeça | Identidade semirrealista, com alfa; boné ou fone quando a família pede | Ferramenta de geração aprovada pelo criador, mais recorte e revisão humana | `face:NNNN:<estágio>[:cap\|:headset]` |
| 4. Composição | Fundo, depois corpo recolorido, depois cabeça | No jogo (shader com máscaras, como na PROD-005 e no VIS-LAB-001) ou pré-composta (`p3_compose.py`) | — |

**Por que "híbrido":**

- A parte que exige estilo semirrealista e diversidade (o rosto) é gerada por ferramenta de imagem e curada por pessoa.
- O que precisa ser idêntico e controlável (fundo, uniforme, cores da equipe, enquadramento) é feito por código e por máscaras.
- Isso segue a direção híbrida aprovada no ART-006.

**Riscos do sistema em camadas** (só o lote piloto pode confirmar):

- emenda entre pescoço e gola;
- diferença de luz entre cabeça e corpo;
- cabelo longo sobre os ombros.

**Mitigações:**

- padrão de luz único;
- gola alta do corpo sobreposta à base do pescoço;
- máscara de cabelo na cabeça;
- quando falhar, retrato pré-composto por família como alternativa.

## 4. Padrão visual

O padrão completo está em `artwork/prod_006_portraits/spec/portrait_spec.json`.

### 4.1 Estilo

- **Estilo:** pintura digital semirrealista, como no painel; expressão neutra e confiante, olhar para a câmera.
- **Proibido:**
  - fotografia ou semelhança com pessoa real;
  - nomes de pessoas reais nos prompts;
  - logotipos e texto;
  - cenário gerado por IA.

### 4.2 Enquadramento e proporção (medidos no painel)

| Medida | Painel ART-006 (12 retratos) | Padrão |
| --- | --- | --- |
| Proporção | cartões ~0,92:1 | **1:1**, MASTER 2048 e Android 512 (redução exata 4:1) |
| Altura do rosto | 0,29–0,37 | alvo 0,33; aceitável 0,28–0,38 |
| Linha dos olhos | 0,20–0,23 | alvo 0,23; aceitável 0,19–0,27 |
| Centro horizontal do rosto | 0,53–0,58 | alvo 0,50; aceitável 0,44–0,58 |
| Margem acima da cabeça | às vezes zero | mínimo 0,02 |
| Faixa inferior | rótulo de nome e função | 0,76–1,00 reservada à interface |
| Recorte compacto | — | círculo de centro (0,50; 0,33) e raio 0,30 |

O guia está em `guides/portrait_guide_framing_2048.png`: uma sobreposição RGBA usada na produção e na revisão. Não é arte de jogo.

### 4.3 Iluminação

- **Luz principal:** suave, à esquerda da imagem, 45° na horizontal e 30° acima, 5200 K.
- **Preenchimento:** frontal suave.
- **Contraluz:** fria e discreta, à direita.
- **Razão de luminância** entre o lado iluminado e o de sombra do rosto: **1,10–1,45**.
- **No painel**, essa razão varia de 0,90 a 1,71 (a luz troca de lado entre os retratos). O padrão fixa o lado da luz para que a biblioteca fique homogênea.

### 4.4 Fundo

- Gradiente radial de `#1C2430` (centro-alto) para `#0A0D11`, com vinheta de 25% e ruído fino com semente fixa.
- Os cantos reproduzem os do painel, RGB (10, 13, 17).
- No painel, o brilho lateral varia entre retratos. Aqui o fundo é idêntico em todos, porque é composto por baixo do recorte.
- Entregue em `bg/portrait_bg_standard_512.webp` (GitHub). O MASTER 2048 está no Drive e pode ser regenerado pelo código.

## 5. Diversidade

### 5.1 Eixos

Definidos em `spec/diversity_axes.json`:

- **Apresentação:** feminina ou masculina.
- **Tom de pele:** escala Monk Skin Tone (10 tons, em 5 faixas).
- **Estágio de idade:** A, B, C ou D.
- **Rosto:** formato do rosto e porte.
- **Cabelo:** textura, estilo e cor (grisalho mais provável nos estágios C e D).
- **Detalhes:** pelos faciais, óculos e sinais discretos.

Nenhum eixo é ligado a nacionalidade, cargo ou desempenho.

### 5.2 Biblioteca planejada (fase 1)

`p1_plan.py`, semente 6006:

| Item | Resultado |
| --- | --- |
| Identidades | 96 (48 femininas, 48 masculinas) |
| Tom de pele (5 faixas) | 19 / 19 / 19 / 20 / 19 |
| Estágio inicial | A 26, B 25, C 25, D 20 |
| Textura do cabelo | lisos, ondulados, cacheados e crespos equilibrados; "não se aplica" nos raspados ou calvos |
| Distância mínima entre dois perfis | 0,375 (limiar 0,30); no lote piloto, 0,50 |

### 5.3 Lote piloto de 12

Mesma distribuição de famílias do painel: 4 pilotos, 2 mecânicos, 2 engenheiros, 2 diretores e 2 apoio.

- 6 femininas e 6 masculinas.
- As 5 faixas de tom de pele, cada uma 2 a 4 vezes.
- Estágios: A ou B para pilotos, C ou D para diretores.

Os prompts estão em `prompts/pilot_NN_<família>.json`, em pt-BR e inglês, com prompt negativo. Status no manifesto: `planejado — sem imagem`.

## 6. Funções e uniformes

### 6.1 Mapeamento das funções

O mapeamento é só visual e não cria nem altera cargos do GDD:

| Família | Funções do GDD |
| --- | --- |
| Piloto | pilotos |
| Mecânico | mecânico, técnico de fabricação |
| Engenheiro | engenheiro, engenheiro de corrida |
| Diretor | jogador e diretores rivais |
| Apoio | administrativo, comercial, desenvolvimento de pilotos |

### 6.2 Personalização do uniforme

- **Opção avaliada e recomendada:** corpo pintado em cinza neutro, recolorido por máscara.
  - Fórmula: cor = cor da equipe × (luminância / 0,5).
  - Dobras e sombras ficam preservadas; fora do uniforme, o pixel não muda.
  - Testado em `tests/` (T02 e T07).
  - É o mesmo mecanismo de shader já validado no Godot pela PROD-005 e pelo VIS-LAB-001.
  - O boné do mecânico e do apoio também precisa de máscara de cor (pendência P07).
- **Descartada:** pré-compor por equipe. As cores são livres para o jogador, e o custo seria cerca de 5 vezes maior (§8).

## 7. Envelhecimento visual

- **Estágios:** A (16–25), B (26–35), C (36–50) e D (51–75).
- **Escolha:** pela idade do personagem. A troca acontece só na abertura da temporada, junto com o envelhecimento do GDD, e nenhuma regra de idade, evolução ou aposentadoria muda.
- **Viabilidade:** sim, com duas condições:
  1. ferramenta que preserve a identidade (referência facial ou img2img sobre o estágio anterior, mesma semente), mais revisão humana;
  2. custo de ~2,2 camadas de cabeça por identidade em média. Pilotos usam sobretudo A a C; funcionários, B a D.
- **Exemplo pronto:** prompts de três estágios para `face:0002` em `prompts/aging_0002_{A,B,C}.json`.
- **Medição no trio do painel:** o descritor proxy deu distâncias de 0,165 a 0,235 entre os estágios da mesma pessoa. Entre pessoas diferentes, o mínimo foi 0,136 e a mediana 0,286. O proxy, portanto, **não** garante a coerência de identidade entre estágios (§9).

## 8. Armazenamento

Base: WebP q85 medido nos retratos do painel, 0,194 byte/pixel, cerca de 51 KB por retrato de 512.

| Cenário | Camadas de cabeça | Android em camadas | Android pré-composto por família | MASTER no Drive |
| --- | ---: | ---: | ---: | ---: |
| 96 identidades | ~242 | ≈ 12 MB | ≈ 54 MB | ≈ 1,3 GB (estimativa) |
| 192 identidades | ~485 | ≈ 23 MB | ≈ 107 MB | ≈ 2,5 GB (estimativa) |

- **Memória de vídeo:** cada textura 512 RGBA ocupa 1 MiB descomprimida. Listas longas devem usar miniaturas por mipmap e cache limitado. Isso não foi medido em Android.
- **Reutilização:** o GDD tem milhares de profissionais (garagem até 60, fábrica até 30 por equipe), então os retratos são reutilizáveis (decisão 027.16). A regra é nunca repetir identidade dentro da mesma equipe ou da mesma lista visível. A atribuição é determinística pelo ID estável do personagem (`assign_identity`).

## 9. Prevenção de personagens parecidos demais

1. **Planejamento:** perfis com distância mínima garantida (0,375 na biblioteca de 96).
2. **Controle de qualidade** (`p2_qc.py`): descritor de aparência do rosto (dHash, histograma HSV e HOG). Pares abaixo de 0,18 vão para revisão humana.
   - No painel, marcou de 5 a 6 pares, todos entre homens morenos de barba ou entre as duas mulheres de cabelo castanho preso: uma triagem útil.
   - Ele **não** é reconhecimento facial. O modelo facial local (SFace, do OpenCV Zoo) não pôde ser baixado nesta sessão (pendência P06).
3. **Atribuição:** sem repetição no mesmo contexto, com sondagem determinística.

## 10. Arquivos

| Onde | Conteúdo |
| --- | --- |
| GitHub `artwork/prod_006_portraits/` (com `.gdignore`, fora do APK) | `manifest.json` (IDs estáveis, 96 identidades planejadas, lote piloto, componentes, estimativas); `spec/` (padrão e eixos); `pipeline/` (p1 planejador, p2 controle de qualidade, p3 composição e derivação, p4 manifesto, p5 pranchas, `portrait_lib.py`); `tests/` (14 testes); `prompts/` (12 do lote e 3 de envelhecimento); `bg/` (fundo 512 WebP); `guides/` (guia 2048); `pranchas/` (3 pranchas sem rostos, reduzidas) |
| GitHub `docs/art/evidencias/PROD-006/` | Calibração do controle de qualidade no painel, sonda de semelhança e estatísticas do planejamento |
| Drive `01 - MASTER/06 - Retratos/PROD-006 (propostas)/` | 6 pranchas em tamanho cheio (3 com recortes do painel, só no Drive), fundo MASTER 2048, manifesto, padrão e este relatório. A referência original ficou intacta em `00 - CONCEITOS APROVADOS` |

O painel e os recortes dele não foram para o GitHub, seguindo a mesma regra do ART-005A.

## 11. Testes e verificações

| Verificação | Resultado |
| --- | --- |
| Testes do pipeline (`python3 -B -m unittest discover -s tests`) | 14 de 14 aprovados: fundo determinístico e cantos do painel; recoloração (fora intacto, cor exata no cinza 50%, sombreado preservado); derivação 2048 → 512 WebP (PSNR > 38 dB); enquadramento; atribuição sem repetição; planejador determinístico e equilibrado; composição em camadas |
| Calibração do enquadramento no painel (12 retratos em quadrado 2048, `p2_qc.py --sem-fundo`) | 11 de 12 dentro do padrão. O nº 12 tem a cabeça quase no topo |
| Razão de luz no painel | 4 de 12 dentro de 1,10–1,45, o que confirma a variação do painel |
| Validador TEC-003 (fundo 512 com `MANIFEST.csv`) | `SEM_IMPEDIMENTOS` |
| `tools/run_tests.sh` | ver PR |

## 12. Limitações

1. **Nenhum retrato produzido:** a sessão não tem ferramenta de geração de imagens. O lote piloto está só planejado.
2. **Camadas de corpo não produzidas:** dependem dos uniformes 3D ou de pintura no estilo semirrealista (PROD-005-P02).
3. **Descritor de semelhança proxy:** serve para triagem, não decide identidade (P06).
4. **Detector de rosto clássico** (Haar do OpenCV 4.x): bom para enquadramento frontal; pode falhar em perfis de 3/4 fortes, cabelo sobre o rosto ou óculos escuros.
5. **Estimativas, não medições:** o tamanho do MASTER e o consumo de memória em Android não foram medidos com retratos reais.
6. **Painel como referência:** é renderização gerada por IA. Os nomes e idades dos cartões não são cadastro (ART-010).
7. **Revisão CCGS não aplicada:** o zip não está disponível. Há só código Python fora do Godot; nenhum GDScript foi alterado.

## 13. Pendências para decisão do criador

| ID | Pendência |
| --- | --- |
| PROD-006-P01 | Aprovar ou não o padrão (enquadramento, luz, fundo) e o sistema em camadas |
| PROD-006-P02 | Indicar a ferramenta de geração de imagens, a licença de uso comercial e quem faz a curadoria; então produzir o lote piloto com os prompts prontos |
| PROD-006-P03 | Tamanho da biblioteca: 96 identidades na fase 1, ou 192 |
| PROD-006-P04 | Coerência entre aparência e a nacionalidade do nome: independente, ou pesos amplos por região (decisão de design, com cuidado para não estereotipar) |
| PROD-006-P05 | O modelo de dados do personagem precisa guardar a identidade de retrato e, se adotado, a apresentação. Hoje o GDD prevê nome, idade, salário e atributos; não alterei regras de gestão de pessoas |
| PROD-006-P06 | Modelo facial local (ex.: SFace do OpenCV Zoo, licença a verificar) para o controle de semelhança e para a coerência entre estágios de idade |
| PROD-006-P07 | Máscaras de cor para boné e fone e produção das 5 camadas de corpo |
| PROD-006-P08 | Validar em aparelho Android a composição em tempo real, a memória e as miniaturas |
| PROD-006-P09 | Refazer a revisão complementar CCGS quando o zip estiver disponível |
