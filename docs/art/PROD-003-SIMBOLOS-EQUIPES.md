# PROD-003: símbolos das equipes (produção definitiva)

Revisão 1.0 | 09/12/2026 | Executor: FEM-CCH (Claude Chat) | Status: **rascunho para auditoria**. Nada aqui foi aprovado nem integrado ao jogo.

Rodada de revisão R1 (propostas, sem alterar os oficiais): [`PROD-003-R1-REVISAO.md`](PROD-003-R1-REVISAO.md).

Observação de protocolo: o comando da PROD-003 veio sem o campo DESTINATÁRIO. Foi executado pelo FEM-CCH, que recebeu o comando diretamente.

## 1. Resumo

- **Quantidade:** 30 símbolos, os mesmos do painel aprovado ART-003, na mesma ordem.
- **Por símbolo:**
  - 1 SVG vetorial editável;
  - PNG transparente em 256, 512 e 2048 px;
  - máscara de cor em 256, 512 e 2048 px.
- **Catálogo:**
  - catálogo numerado (fundo escuro e fundo claro);
  - folha de legibilidade;
  - demonstração de recoloração pelas máscaras.
- **Manifestos:**
  - `manifest.json` com IDs estáveis, famílias, arquivos, SHA-256, dimensões e metadados;
  - `MANIFEST.csv` no formato do validador TEC-003, para a integração futura.
- **Interface, motor, regras, `assets/`:** nada alterado. Os arquivos ficam em `artwork/prod_003_team_symbols/`, com `.gdignore`, fora da importação e do APK.

## 2. Fonte

| Campo | Valor |
| --- | --- |
| Arquivo | `ART-003-simbolos.png` (Drive: `01 - MASTER/00 - CONCEITOS APROVADOS`, ID `1P2wmxZMGx6BXRY2-i7CaNVblut0sXZEo`) |
| SHA-256 | `65813df23f5d1969edb96074fe404e4bb0b7a9f3f48489df18936caf4b31f1a4` |
| Tamanho | 1536 × 1024 px, 1 695 632 bytes |
| Geração | `c28cb7a4-fa0c-44e8-a516-c0f13d0695a2` (imagem gerada por IA, aprovada pelo criador) |
| Resolução útil por símbolo | 85 a 163 px no maior lado |

O original no Drive não foi alterado, movido nem substituído.

## 3. Processo (reprodutível)

Os scripts estão em `artwork/prod_003_team_symbols/pipeline/`. Ferramentas:

- Python 3 com numpy, scipy e Pillow;
- potrace 1.16;
- rsvg-convert (librsvg).

1. **`p1_segment.py`: separa cada célula do painel 5 × 6.**
   - Estima o fundo pela mediana das bordas.
   - Calcula a opacidade pela distância de cor ao fundo.
   - Remove a moldura da célula e o número impresso.
   - Agrupa as cores por matiz.
2. **`p2_vectorize.py`: traça cada camada de cor.**
   - Cada símbolo tem no máximo 2 camadas: as de cor com 3% ou mais da área.
   - Pixels de cores menores vão para a camada de cor mais próxima.
   - Cada camada é ampliada 16×, suavizada (σ = 0,5 px da fonte) e traçada com potrace.
   - A camada de baixo é expandida 3 px sob a de cima para não abrir fresta.
   - O desenho é normalizado num `viewBox` de 1024 × 1024: maior lado do desenho com 860 unidades, margem de cerca de 8% e centro geométrico da caixa.
   - O mesmo passo renderiza os PNG e as máscaras.
3. **`p3_qc_catalog.py`:** testes de legibilidade, catálogos e demonstração das máscaras.
4. **`p4_package.py`:** manifestos, cópia para validação e pacotes.

Ajustes pontuais, todos registrados no código:

- **Símbolo 27:** o gradiente branco-azulado das órbitas conta como uma cor só. O núcleo azul é mantido como segunda camada, embora ocupe menos de 3% da área.
- **Moldura da célula:** a remoção passou a cortar só um anel da borda. A versão anterior removia tudo o que tocava a borda e apagava o símbolo 10.

## 4. Arquivos e resoluções

| Onde | Conteúdo |
| --- | --- |
| GitHub `artwork/prod_003_team_symbols/svg/` | 30 SVG (matriz editável, `viewBox` 0 0 1024 1024, camadas `slot_primary` e `slot_secondary`) |
| GitHub `artwork/prod_003_team_symbols/png_256/` | 30 PNG 256 × 256 RGBA e 30 máscaras 256 × 256 (ver errata no fim) |
| GitHub `artwork/prod_003_team_symbols/` | `manifest.json`, `MANIFEST.csv`, `catalogo_previa.png`, `pipeline/`, `.gdignore` |
| Drive `01 - MASTER/03 - Símbolos das equipes/PROD-003/` | 30 SVG, 30 PNG 2048, catálogos, folha de legibilidade, demonstração das máscaras, `manifest.json`, `PROD-003_legibilidade.json`, este relatório e o zip completo |
| Zip completo (Drive) | Para cada símbolo: SVG, PNG 256/512/2048, máscaras 256/512/2048. Mais catálogos, manifestos e scripts |

Nomes: `team_symbol_NN_chave[_mascara]_TAMANHO.png`, em ASCII minúsculo, conforme TEC-003. IDs estáveis: `team_symbol:NN_chave`, em que `NN` é a posição no painel ART-003.

### 4.1 Máscaras

A máscara usa os canais assim:

| Canal | Uso |
| --- | --- |
| R | `primary` |
| G | `secondary` |
| B | não usado |
| A | alfa |

Cor final = (R·primary + G·secondary) / (R + G), com alfa = A. Os slots seguem `colorSlots: ["primary","secondary"]` de `data/catalogs/v1/identity_symbols.json`.

Doze símbolos têm uma camada só (`primary`) e ignoram a cor secundária: 01, 03, 04, 05, 10, 11, 17, 20, 21, 22, 23 e 26. A demonstração recolore os 30 com três paletas de teste.

## 5. Tabela dos 30

A família oficial é a da linha do painel ART-003 e não foi mudada. A coluna "Sugestão" é só proposta, não adotada, para decisão do criador.

| Nº | ID | Nome | Família (painel) | Sugestão | Camadas (cor de origem) | Legibilidade | Semelhança |
| --- | --- | --- | --- | --- | --- | --- | --- |
| 01 | `team_symbol:01_lion` | Leão / Lion | animals | — | P #F1B730 | atenção | baixo-médio |
| 02 | `team_symbol:02_eagle` | Águia / Eagle | animals | — | P #F8F6F5, S #F10409 | atenção | baixo |
| 03 | `team_symbol:03_wolf` | Lobo / Wolf | animals | — | P #A9BBCA | risco alto | baixo |
| 04 | `team_symbol:04_panther` | Pantera / Panther | animals | — | P #F42C2B | risco alto | baixo |
| 05 | `team_symbol:05_bull` | Touro / Bull | animals | — | P #F8F7F8 | ok | baixo-médio |
| 06 | `team_symbol:06_cobra` | Cobra / Cobra | speed | animals | P #5CDF01, S #CDCCCD | atenção | baixo |
| 07 | `team_symbol:07_checkered_flag` | Bandeira quadriculada / Checkered flag | speed | — | P #F9F9F9, S #F91302 | ok | baixo |
| 08 | `team_symbol:08_speedometer` | Velocímetro / Speedometer | speed | — | P #F8F7F7, S #F00302 | atenção | baixo |
| 09 | `team_symbol:09_stylized_s` | S estilizado / Stylized S | speed | — | P #F9F9F9, S #F91602 | ok | baixo |
| 10 | `team_symbol:10_lightning` | Raio / Lightning bolt | speed | — | P #F6BD29 | ok | baixo |
| 11 | `team_symbol:11_speed_lines` | Linhas de velocidade / Speed lines | geometric | — | P #F8F8F7 | atenção | baixo |
| 12 | `team_symbol:12_arrow_blade` | Lâmina em flecha / Arrow blade | geometric | — | P #F80605, S #FAFAFA | atenção | baixo |
| 13 | `team_symbol:13_hex_c` | Hexágono C / Hex C | geometric | — | P #F0EFEF, S #F70201 | ok | baixo |
| 14 | `team_symbol:14_twin_peaks` | Picos gêmeos / Twin peaks | geometric | — | P #EFEEED, S #0198F6 | ok | baixo |
| 15 | `team_symbol:15_cube` | Cubo / Cube | geometric | — | P #B9C3CD, S #0081F0 | ok | baixo |
| 16 | `team_symbol:16_slanted_bars` | Barras inclinadas / Slanted bars | heraldic | speed | P #F4F4F4, S #F30303 | ok | **médio-alto** |
| 17 | `team_symbol:17_hex_ring` | Anel hexagonal / Hex ring | heraldic | geometric | P #F4B72F | ok | baixo |
| 18 | `team_symbol:18_delta_arrow` | Flecha delta / Delta arrow | heraldic | geometric | P #E9E8E9, S #01ACF8 | ok | **médio-alto** |
| 19 | `team_symbol:19_checkered_shield` | Escudo quadriculado / Checkered shield | heraldic | — | P #F10707, S #EDEBEA | ok | baixo |
| 20 | `team_symbol:20_winged_star_shield` | Escudo alado com estrela / Winged star shield | heraldic | — | P #F5C337 | risco alto | baixo |
| 21 | `team_symbol:21_laurel_star` | Louros com estrela / Laurel star | technological | heraldic | P #F2F2F1 | risco alto | baixo |
| 22 | `team_symbol:22_crown` | Coroa / Crown | technological | heraldic | P #F6BD30 | ok | baixo |
| 23 | `team_symbol:23_tower_shield` | Escudo torre / Tower shield | technological | heraldic | P #EDEDED | ok | baixo |
| 24 | `team_symbol:24_dragon` | Dragão / Dragon | technological | animals | P #EF0506, S #E2E0DF | ok | baixo |
| 25 | `team_symbol:25_gear_wing` | Engrenagem alada / Winged gear | technological | — | P #F0EFEF, S #01B1F6 | atenção | baixo |
| 26 | `team_symbol:26_chip` | Chip / Chip | abstract | technological | P #01A4F3 | ok | baixo |
| 27 | `team_symbol:27_atom` | Átomo / Atom | abstract | technological | P #DCECF2, S #07C1F4 | atenção | baixo-médio |
| 28 | `team_symbol:28_hex_cluster` | Colmeia hexagonal / Hex cluster | abstract | geometric | P #02A3F4, S #F1F3F5 | ok | baixo |
| 29 | `team_symbol:29_orbit_a` | A orbital / Orbital A | abstract | — | P #01B4F6, S #EFEEEE | atenção | baixo |
| 30 | `team_symbol:30_wings` | Asas / Wings | abstract | — | P #F7F8F8, S #04AFF6 | atenção | baixo |

## 6. Testes e verificações

| Verificação | Resultado |
| --- | --- |
| Inspeção visual original × vetor, 30 símbolos (folhas de revisão) | Formas e proporções preservadas. Desvios listados no §7 |
| Validador TEC-003 (`tools/art/validate_art.py --raiz <cópia>`) sobre os 90 arquivos de GitHub no layout `assets/team_symbols/` com `MANIFEST.csv` | `SEM_IMPEDIMENTOS`, saída 0. 0 erro, 0 aviso, 30 itens "renderização no Godot não verificada" (o validador não executa o Godot) |
| Importação no Godot 4.7.2 (projeto temporário fora do repositório, renderizador Compatibility, `--headless --import`) | 90 de 90 arquivos carregados como `Texture2D`. SVG em 1024 px, PNG em 256 px. Cantos transparentes. 0 erro no log |
| SVG no Godot (ThorVG) × rsvg-convert, 1024 px | Diferença média de alfa ≤ 0,05/255. Nenhum pixel com diferença de alfa > 64. Diferença de cor só na borda entre camadas (máx. 33/255) |
| `tools/run_tests.sh` na branch (Godot 4.7.2) | SUCESSO. `artwork/` não gera `.import` nem entra no PCK |
| Legibilidade em 32, 48 e 64 px (fração da área com traço mais fino que 1 px no tamanho alvo, e fragmentação) | 15 ok, 11 atenção, 4 risco alto (03, 04, 20, 21). Detalhes em `PROD-003_legibilidade.json` |
| Máscaras | Recoloração correta dos 30 com 3 paletas. Sem fresta visível entre camadas |

Critério de legibilidade (proposto pelo executor, não normativo):

- **risco alto:** 45% ou mais da área é traço fino a 48 px;
- **atenção:** 45% ou mais a 32 px, ou 30% ou mais a 48 px;
- **ok:** os demais.

Os símbolos marcados continuam reconhecíveis a 48 e 64 px. A 32 px, os detalhes internos se perdem (juba, pelos, folhas dos louros, raios das asas).

## 7. Limitações (não omitir na auditoria)

1. **Resolução da fonte.** Cada símbolo tem de 85 a 163 px na imagem aprovada.
   - Os vetores são traçado automático (potrace) dessa fonte, não redesenho manual.
   - Bordas finas podem ter leve irregularidade herdada da fonte.
   - Os PNG 512 e 2048 são renderizações do vetor e **não acrescentam detalhe** que não existisse na fonte.
2. **Gradientes achatados.** Cada camada tem uma cor só (mediana das cores sólidas), condição para a máscara de cor funcionar. Afeta o brilho do leão, lobo, raio, cubo, anel hexagonal e coroa.
3. **Espaço negativo.** Regiões internas escuras viraram transparência: quadros escuros do escudo 19, boca da cobra, face do touro. Sobre fundo claro, o efeito muda (ver o catálogo de fundo claro). Símbolos brancos ficam quase invisíveis em fundo claro.
4. **Detalhes de cor pequenos incorporados.** Detalhes com menos de 3% da área entraram na camada de cor mais próxima. Exemplo: o bico rosado da águia virou branco.
5. **Classificação.** As famílias do painel têm incoerências (cobra em "speed", louros e coroa em "technological", chip e átomo em "abstract"). Foram mantidas. A sugestão está no manifesto (`familySuggested`) como proposta não adotada.
6. **Integração.** Nada foi integrado ao jogo.
   - O `MANIFEST.csv` já aponta para os caminhos futuros `assets/team_symbols/...`.
   - A integração exige outra entrega: mudar a lista de `test_t11_scope_regression` e ligar os símbolos a `identity_symbols.json`.
7. **Revisão complementar CCGS.** O zip do Claude Code Game Studios 1.3.0 não estava disponível nesta sessão, e os recursos `code-review` e `ux-review` não foram aplicados.
   - Os scripts são ferramentas de produção fora do jogo; nenhum GDScript foi criado ou alterado no repositório.
   - Os scripts de teste do Godot usados na verificação ficaram fora do repositório.

## 8. Originalidade e licenciamento

| Nº | Risco | Observação |
| --- | --- | --- |
| 16 | médio-alto | As barras inclinadas brancas e vermelhas lembram o estilo do logotipo da Fórmula 1 (2018) |
| 18 | médio-alto | O conjunto de "A" sobre chevron lembra o logotipo da Alpine |
| 01 | baixo-médio | Leão dourado de perfil; associação possível com a Peugeot |
| 05 | baixo-médio | Cabeça de touro frontal; associação possível com Red Bull e Lamborghini |
| 27 | baixo-médio | Átomo com órbitas elípticas; lembra o logotipo do React |
| 10, 20, 30 | baixo | Raio, escudo alado e asas são motivos genéricos |
| Demais | baixo | Nenhuma semelhança marcante identificada na inspeção visual |

Recomendação: antes do lançamento, o criador decide sobre 16 e 18. As opções são busca de marcas por profissional ou substituição em outra entrega. Esta entrega não redesenhou nada.

Limitações desta análise:

- foi só inspeção visual;
- não houve busca em bases de marcas (INPI, EUIPO, USPTO);
- não é parecer jurídico.

A fonte é gerada por IA. A proteção autoral de material gerado por IA varia por jurisdição. Licença declarada no `MANIFEST.csv`: `propria` (arte do projeto), sujeita a essa ressalva.

## 9. Pendências para decisão do criador

| ID | Pendência |
| --- | --- |
| PROD-003-P01 | Aprovar ou não os 30 vetores (status atual: `rascunho`) |
| PROD-003-P02 | Decidir a reclassificação de famílias (`familySuggested`) |
| PROD-003-P03 | Decidir sobre os símbolos 16 e 18 (semelhança médio-alta com marcas) |
| PROD-003-P04 | Símbolos com risco de legibilidade a 32 px (03, 04, 20, 21): aceitar, usar só a partir de 48 px, ou pedir versão simplificada (seria redesenho; exige autorização) |
| PROD-003-P05 | Integração em `assets/` e no catálogo `identity_symbols.json` (entrega própria) |
| PROD-003-P06 | Refazer a revisão complementar CCGS quando o zip estiver disponível |

## Errata (09/12/2026, rodada R1)

O commit `5e26677` **não continha** os 60 PNG de 256 px (cor e máscara), embora este relatório os listasse. A pasta se chamava `android/`, e o `.gitignore` do projeto ignora qualquer pasta com esse nome; a regra existe para o projeto Gradle. O erro foi encontrado na rodada R1.

Correção:

- A pasta passou a se chamar `png_256/`, e os 60 arquivos foram versionados. São os mesmos arquivos, com o mesmo SHA-256 do `manifest.json`, que não mudou.
- O `MANIFEST.csv` passou a apontar para `assets/team_symbols/png_256/...`. Na integração futura, nenhuma pasta de ativos deve se chamar `android/`.
- O `.gitignore`, compartilhado com outras entregas, não foi alterado.

