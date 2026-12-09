# TEC-SETORES-VARIAVEIS — Compatibilidade de circuitos com três e cinco setores

Revisão 1.1 | 09/12/2026 | Base: `main` `1cff3aa` | Branch `docs/variable-track-sectors` | PR nº 61 | Executor: FEM-CCD (Claude Code)

**Histórico:** 1.0 (`0980d40`) análise inicial; 1.1 alinha a especificação à regra reenviada pelo criador (49 circuitos, Empire Speedway com três setores, oval inspirado em Indianápolis) e à decisão registrada em `docs/setores-configuraveis` (§1.1), e acrescenta velocidades 1x/2x/4x/8x (§11.1), boxes (TSV-M05), saves existentes (TSV-D07), benchmarks anteriores (§15.1) e PRs concorrentes (§1.2).

**Situação: análise técnica e especificação.** Este documento:
- não altera o motor, os laboratórios, os catálogos, os presets nem as regras;
- não implementa funcionalidade, não integra laboratório e não gera APK;
- não autoriza implementação nem merge.

## 0. Identificação

A tarefa chegou como "TEC-003", mas esse identificador já está ocupado. O TEC-003 é a ferramenta de validação dos recursos gráficos (`docs/tech/TEC-003.md`, PR nº 33, integrado em `8fb8409`), e o TEC-004 aparece reservado como a etapa seguinte dele (`docs/tech/TEC-003.md`, linha 22). Para não colidir, este documento usa o identificador documental exclusivo **TEC-SETORES-VARIAVEIS** (abreviado **TSV** nos itens abaixo), no mesmo padrão do TEC-ANDROID-READY. Nenhum `TEC-00N` existente foi reaproveitado.

**Reexecução (rev. 1.1).** A tarefa foi reenviada como "TEC-003" em 09/12/2026. A verificação confirmou: (a) TEC-003 continua ocupado (`docs/tech/TEC-003.md` na `main`, PR nº 33); (b) a tarefa já tinha sido executada neste mesmo documento, nesta branch, com o PR nº 61 aberto, sem parecer de auditoria e com CI `smoke` aprovado em `0980d40`. Para não criar PR duplicado nem um segundo identificador, a reexecução foi feita como **revisão 1.1 deste documento, no mesmo PR exclusivo**.

## 1. Regra nova e conflito normativo

**Regra nova aprovada pelo criador** (enunciado da tarefa, 09/12/2026):
- o motor deve aceitar circuitos de **três** e de **cinco** setores, definidos individualmente no catálogo;
- a quantidade de setores não pode ser uma constante fixa do motor.

**Conflito.** A regra vigente diz o contrário. A decisão **014.08** fixou "cinco setores visíveis, sem trechos/subdivisões internos em todos os circuitos" e declarou **superada** a opção anterior de três setores (`REGISTRO-DE-DECISOES.md`, linha 160). Pelo `CLAUDE.md`, divergência não se resolve em silêncio. Esta especificação **não edita** os documentos normativos: ela lista o que precisa mudar e pede o registro formal (DS-01, §16).

| Documento | Ponto | Texto atual | Mudança necessária |
| --- | --- | --- | --- |
| `REGISTRO-DE-DECISOES.md` | Tabela-resumo, linha 17 | "Setores: Cinco sem subdivisões (014.08)" | "Três ou cinco, por circuito, sem subdivisões" |
| `REGISTRO-DE-DECISOES.md` | 014.08 | Cinco setores em todos os circuitos | Nova decisão que substitui a quantidade e **mantém** "sem trechos/subdivisões internos" |
| `REGISTRO-DE-DECISOES.md` | 021.27 | "relatórios de voltas, cinco setores…" | "…setores do circuito…" |
| `REGISTRO-DE-DECISOES.md` | 022.02 | "cada um dos cinco setores tem exigências técnicas próprias" | "cada setor…" |
| `REGISTRO-DE-DECISOES.md` | 022.33 | "mostrar cinco setores, boxes…" | "mostrar os setores do circuito…" |
| `REGISTRO-DE-DECISOES.md` | 026.06 | "telemetria por volta e cinco setores" | "por volta e por setor" |
| `REGISTRO-DE-DECISOES.md` | 029E.2.02 | "cada um dos cinco setores de cada circuito recebe distribuição própria de 100 pontos" | "cada setor de cada circuito…" (a distribuição de 100 pontos se mantém) |
| `REGISTRO-DE-DECISOES.md` | 032A.16 | "percursos 2D com cinco setores" | "com os setores do circuito" |
| `GDD-CONSOLIDADO.md` | Linha 10 | "Cada pista tem cinco setores, sem subdivisões internas" | Três ou cinco por pista |
| `ARQUITETURA-TECNICA.md` | Linha 14 | "percurso 2D vetorial 5 setores" | "percurso 2D vetorial com os setores do catálogo" |
| `GDD-MESTRE.md` | 014.08, linha 1703, 032A.16 e histórico de versões | Cinco setores | Não se reescreve (íntegra histórica). A decisão nova entra no registro e prevalece por ser mais recente |
| `CATALOGOS.md` | Linha 171 (circuitos, "Pendente") | Sem esquema | Esquema do §13.2 quando o catálogo de circuitos for especificado |
| `REGISTRO-DE-DECISOES.md` | 014.03 | "48 circuitos no universo inicial" | 49 (rev. 1.1) |
| `REGISTRO-DE-DECISOES.md` | 017.19 | "cada um dos 48 circuitos permanentes" | "cada circuito permanente" |
| `REGISTRO-DE-DECISOES.md` | 030.11, 030.14 | "48 circuitos fictícios"; "compartilhando alguns dos 48" | 49, com o oval 049 |
| `REGISTRO-DE-DECISOES.md` | 030.15 | "manter permanentemente os 48 circuitos iniciais" | 49 iniciais. A proibição de criar pistas **durante a carreira** se mantém: o 049 entra no universo inicial |
| `GDD-CONSOLIDADO.md` | Linha 10 | "48 circuitos permanentes fictícios" | 49 |

**Continua válido e não muda:**
- sem subdivisões internas (014.08);
- água global, sem água por setor (023.28);
- ultrapassagem possível em qualquer setor (022.15);
- distribuição de 100 pontos por setor entre cinco **dimensões técnicas** (029E.2.02).

As cinco dimensões técnicas (potência/velocidade, aceleração, aerodinâmica, frenagem, aderência mecânica) **não são setores**. Não devem ser confundidas com a quantidade de setores.

### 1.1 Regra reenviada e decisão do criador (rev. 1.1)

**Regra do enunciado (09/12/2026):**
- o motor aceita circuitos de três ou cinco setores, definidos individualmente no catálogo;
- o **Empire Speedway** tem três setores;
- o catálogo comporta **49 circuitos**, incluindo um oval inspirado em Indianápolis.

**Decisão registrada pelo criador** em `docs/DECISAO-SETORES-3-5.md`, branch `docs/setores-configuraveis` (`f167c75`, 08/12/2026, **sem PR e fora da `main`**). Ela responde parte das decisões que a rev. 1.0 deixava em aberto:

| Ponto | Conteúdo aprovado | Efeito nesta especificação |
| --- | --- | --- |
| Valores permitidos | Exclusivamente 3 ou 5 | Responde DS-06: `ALLOWED_SECTOR_COUNTS = {3, 5}` (V01) |
| Distribuição | 49 circuitos: **10 com três setores** (IDs 005, 007, 008, 009, 010, 013, 014, 018, 023, 049) e **39 com cinco** | Responde DS-02. Conferido: 10 + 39 = 49 |
| Critério | Até 4,50 km: três; 4,51–5,00 km: pela complexidade; acima de 5 km: cinco. Nordvik (028, 4,67 km) é exceção de cinco | Regra de autoria, não do motor. Extensões são referências das artes, sujeitas à validação geométrica |
| Oval | 049 Empire Speedway, 4,02 km, três setores, **sentido anti-horário, quatro curvas**; regras especiais de competição **pendentes** | Responde em parte DS-03 (§9). Vácuo e ar sujo continuam DS-03 |
| Setores | Não precisam ter a mesma extensão | Confirma V02–V04 (limites livres, sem divisão uniforme) |
| Natureza | Todos autódromos permanentes | Sem efeito técnico |
| Fora do escopo | Sessões esportivas e calendário de 24 provas por categoria não mudam | Nenhum efeito no LAB-005 |

A decisão ainda precisa entrar no `REGISTRO-DE-DECISOES.md` da `main` (DS-01, DS-08). Até lá, a `main` diz "cinco setores" e "48 circuitos".

### 1.2 Documentos e PRs concorrentes que repetem a regra antiga (rev. 1.1)

Verificação por diferença contra a `main` em todas as branches remotas (busca de setor, oval, 48 e 49). Esta especificação **não edita** nenhum deles:

| Local | Texto | Situação |
| --- | --- | --- |
| PR nº 44, `docs/design-consolidacao-2026-12-08` | "Manter CINCO setores por circuito… Nenhuma refatoração para três setores"; REG-D01 "cinco setores em circuitos, motor, mapas, telemetria e histórico"; mapa e análises "com cinco setores" | **Contraria a regra nova.** Revisar antes do merge do PR nº 44 (DS-09) |
| PR nº 46, `docs/instrucoes-chatgpt-codex` | "Cinco setores por circuito enquanto a decisão vigente não…" | Condicional; fica correto quando DS-01 for registrada. Revisar o texto (DS-09) |
| Branch `art/002-identidade-categorias` (sem PR) | "Preservar… cinco setores" | Revisar na próxima rodada de artes (DS-09) |
| Branch `art/010-padronizacao-ativos` (sem PR) | "49 IDs, 10 circuitos de 3 setores e 39 de 5" | **Já alinhada** |
| PR nº 60, `docs/v020-development-plan` | I09 e I10 apontam os mesmos conflitos (setores e 48→49); D-SECT e D-OVAL sem impacto na 0.2.0 | **Já alinhado**; confirma que nada da 0.2.0 fixa a quantidade |
| PR nº 12, LAB-002 relatório | "030.11–15 definem o catálogo permanente de 48 circuitos" | Revisão documental do laboratório (§15) |
| PR nº 42, LAB-018 relatório | "A integração deve fornecer os cinco setores" | Revisão documental do laboratório (§15) |

## 2. Método

Levantamento estático. Foi feito sem executar código novo nem alterar nada:
- **`main` `1cff3aa`:** busca de "setor" e "sector" em código, dados, cenas e scripts; leitura do esquema de catálogos (`core/domain/catalogs/`, `persistence/catalogs/`).
- **18 laboratórios:** branches `lab/001` a `lab/018`, todos com PR aberto e **nenhum integrado** (PRs nº 10, 12, 13, 16, 18, 22, 24–26, 28, 29, 31, 32, 34, 37, 38, 40, 42). Para cada um, diferença contra a `main`, busca de setor e de unidades (volta, metro, tick) e leitura dos arquivos relevantes.
- **Documentos normativos:** `REGISTRO-DE-DECISOES.md`, `GDD-CONSOLIDADO.md`, `GDD-MESTRE.md`, `ARQUITETURA-TECNICA.md` e `CATALOGOS.md`.

As referências de linha valem para os SHAs das branches em 09/12/2026.

## 3. Objetivo 1 — Dependências da quantidade fixa de cinco setores

### 3.1 Na `main`

**Nenhuma.** A busca de "setor" e "sector" na `main` não encontrou ocorrência em código, dados, cenas, scripts de ferramenta ou testes. O motor de corrida, o catálogo de circuitos, a telemetria e as telas de corrida **ainda não existem** na `main`. A dependência hoje está só:
- nas regras (§1);
- em três laboratórios não integrados (§3.2).

É o melhor momento para a mudança: nada em produção precisa ser migrado.

### 3.2 Nos laboratórios

| ID | Local | Dependência | Tipo |
| --- | --- | --- | --- |
| D01 | LAB-001 `race_engine.gd` l. 12–14 | `TEST_SECTOR_ENDS_MM` com cinco limites fixos na constante | Dados embutidos no código |
| D02 | LAB-001 `race_engine.gd` l. 79–87 | `progress_at` percorre o vetor de forma genérica (`.size()`) | **Já genérico** (só depende de D01) |
| D03 | LAB-001 `test_race_engine.gd` l. 32–56 | Limites literais e `% 5` em "setor no limite" e "sequência de setores" | Teste com contagem fixa |
| D04 | LAB-002 `circuit_geometry.gd` l. 11 | `const SECTOR_COUNT := 5` | **Constante do motor**, que a regra proíbe |
| D05 | LAB-002 `circuit_geometry.gd` l. 155–156 | Comprimento mínimo comparado a `SECTOR_COUNT`, com a mensagem "cinco setores" | Validação |
| D06 | LAB-002 `circuit_geometry.gd` l. 160–176 | Recálculo uniforme em `SECTOR_COUNT` partes e erro "exatamente cinco limites de setor são exigidos" | Validação e autoria |
| D07 | LAB-002 `circuit_geometry.gd` l. 313–318 | `sector_at` itera `range(SECTOR_COUNT)` | Consulta |
| D08 | LAB-002 `circuit_map.gd` l. 4, 89, 125–126 | `SECTOR_COLORS` com cinco cores, rótulos `S%d` | Apresentação |
| D09 | LAB-002 `designer.gd` l. 108–116, 217 | Cinco linhas de limites e botão "Recalcular 5 setores" | Interface de autoria |
| D10 | LAB-002 `test_circuit.gd` l. 31–41, 84, 127–139 | `ends.size() == 5`, `% 5`, `pop_back` de cinco limites | Testes |
| D11 | LAB-002 `circuits/*.json` | Três circuitos de exemplo, cada um com cinco `sector_ends_mm` | Dados (o **formato já é lista**) |
| D12 | LAB-018 `test_sector.gd` l. 43–64 e relatório | T02 usa cinco setores sintéticos | Só amostra de teste. O modelo avalia **um** setor e não depende da contagem |

Nos demais laboratórios (003–017) não há nenhuma ocorrência de setor (§4).

### 3.3 Nas regras

São as linhas da tabela do §1. Sete decisões e três documentos citam "cinco setores" de forma explícita.

## 4. Objetivo 2 — Avaliação dos laboratórios existentes

| Lab | Tema | Relação com setores | Granularidade | Revisão necessária |
| --- | --- | --- | --- | --- |
| LAB-001 | Motor de corrida (distância, tick, classificação) | Direta: limites, travessias, voltas | mm e tick de 500 ms | **Sim** (D01–D03) |
| LAB-002 | Geometria, mapa e editor de circuitos | Direta e central | mm na volta | **Sim** (D04–D11) |
| LAB-003 | Equilíbrio econômico | Nenhuma | — | Não |
| LAB-004 | IA das equipes | Nenhuma | — | Não |
| LAB-005 | Motor de calendário | Nenhuma: usa circuitos como itens de agenda | Data | Não |
| LAB-006 / 007 | Contratos; desenvolvimento de pilotos | Nenhuma | — | Não |
| LAB-008 | Experiência por pista | Por **circuito** (014.15), não por setor | Circuito | Não |
| LAB-009 | Adaptação ao carro | Por voltas | Volta | Não |
| LAB-010 | Fadiga do piloto | Nenhuma | Tempo | Não |
| LAB-011 | Consumo de combustível | Indireta: o motor fornece metros e modo | Metros | Não. Contrato de entrada no §8 |
| LAB-012 | Energia híbrida (ERS) | Indireta: a recuperação depende da frenagem do trecho | ms | Não. Contrato no §8 |
| LAB-013 | Desgaste de pneus | Indireta: condições por eixo por trecho | Metros | Não. Contrato no §8 |
| LAB-014 | Clima e pista | Nenhuma: água global (023.28) | Segundos | Não |
| LAB-015 / 016 | Desgaste de componentes; falhas | Nenhuma | km e distância | Não |
| LAB-017 | Gestão térmica | Nenhuma | Ticks | Não |
| LAB-018 | Desempenho relativo por setor | Avalia **um** setor por chamada | Setor | **Leve:** T02 e relatório (D12) |

Os laboratórios de subsistemas físicos (011–017) foram feitos em unidades contínuas (metros, ms, segundos, ticks), sem supor uma quantidade de trechos. **Esse é o desenho certo**, e eles servem sem mudança para 3 ou 5 setores.

## 5. Objetivo 3 — Impactos no motor de corrida

O motor (LAB-001, a ser integrado) trabalha com distância acumulada em mm e tick fixo de 500 ms (029E.2.03, 029F.18). O setor é **derivado** da distância, e não precisa ser estado primário. Impactos:

1. **Origem dos limites.** Os limites saem do catálogo, pelo objeto `TrackLayout` do §13. Somem `TEST_SECTOR_ENDS_MM` e `SECTOR_COUNT`. O motor só usa `layout.sector_count()`, `layout.sector_end_mm(i)` e `layout.sector_index_at(lap_mm)`.
2. **Travessias por tick.** Hoje o teste do LAB-001 exige "0 ou 1 cruzamento por tick", e isso só vale porque o setor mais curto (650 m) é maior que o avanço máximo por tick (35 m). Em ovais curtos ou circuitos de três setores longos a premissa continua plausível, mas **não deve ser presumida**. Requisitos:
   - **TSV-M01:** o motor processa **k ≥ 0** travessias num mesmo tick, em ordem;
   - **TSV-M02:** o catálogo rejeita setores com menos de `MIN_SECTOR_MM` (proposta: 200 m) como sanidade de dados, não como garantia do motor.
3. **Cursor incremental.** Cada carro guarda o índice do setor atual e compara só com o **próximo** limite (TSV-M03). O custo fica O(1) por carro e por tick, **independente da quantidade de setores** (§12). Fora do laço quente, a busca linear ou binária só serve para restaurar um snapshot.
4. **Volta.** A volta continua definida pela linha de chegada, que é o fim do último setor. Com N setores, a volta se completa quando o carro cruza o limite de índice N−1. Nada no motor usa a constante 5.
5. **Peso de cada setor no tempo de volta.** O tempo de volta é a **soma dos tempos dos setores**, e cada setor contribui na proporção do **seu comprimento** (§7). Não se usa média simples por setor. É isso que torna comparáveis um circuito de 3 e um de 5 setores.
6. **Sem efeito colateral na aleatoriedade.** O consumo do RNG não pode depender das travessias de setor (TSV-M04, §11).
7. **Boxes (rev. 1.1, TSV-M05).** O LAB-002 liga os boxes à pista por duas âncoras. Um limite de setor ou a linha de chegada pode cair entre a entrada e a saída dos boxes, em qualquer quantidade de setores. Requisito: o progresso no pit lane é projetado em distância de volta de forma monotônica, entre a âncora de entrada e a de saída, e as travessias de limites dentro dessa janela são registradas na mesma ordem e com a mesma interpolação do §6. Nenhum setor é pulado ou contado duas vezes, e a volta é contada uma única vez. O limite de 80 km/h (024.12) é regra do pit lane, independente da quantidade de setores. Teste T-PIT-01.

## 6. Objetivo 4 — Cronometragem e classificação

**Classificação.** A ordem é por distância acumulada decrescente, com o menor ID em caso de empate (LAB-001). Ela **não usa setores** e não é afetada pela regra.

**Tempos de setor e de volta.** Com tick de 500 ms, o tempo da travessia precisa ser interpolado dentro do tick. Do contrário, todos os tempos sairiam em múltiplos de 500 ms. Proposta determinística, só com inteiros:

```
t_cross_ms = t0_ms + floor( (limite_mm − d0_mm) × 500 / (d1_mm − d0_mm) )
```

Aqui `d0` e `d1` são as distâncias do carro no início e no fim do tick. Requisitos:
- **TSV-C01:** o tempo de setor é `t_cross(i) − t_cross(i−1)`;
- **TSV-C02:** o tempo de volta é `t_cross(linha) − t_cross(linha anterior)`;
- **TSV-C03:** a soma dos N tempos de setor de uma volta é **exatamente igual** ao tempo de volta, sem arredondamento acumulado, porque todos derivam das mesmas marcas de travessia;
- **TSV-C04:** um arredondamento único, sempre para baixo (`floor`), documentado.

**Diferenças ao vivo (022.30).** Recomenda-se calcular as diferenças pela **distância-tempo**: o tempo em que o carro de trás alcança a distância atual do da frente. Assim não dependem de pontos de setor. Com 3 setores, diferenças calculadas só nos limites seriam atualizadas com menos frequência que com 5, o que criaria assimetria (TSV-C05).

**Volta mais rápida (022.34).** Não muda.

**Melhores setores e "volta ideal".** O GDD não aprova um destaque para eles. Se forem adotados, valem **por circuito**, com N componentes.

## 7. Objetivo 5 — Desempenho relativo por setor

**Modelo do LAB-018.** Calcula a pontuação de **um** setor a partir:
- da distribuição de 100 pontos do setor entre as cinco dimensões técnicas (029E.2.02);
- dos pesos 50/25/10/10/5 (029E.2.01);
- dos modificadores e do ar sujo.

Ele **não depende** da quantidade de setores e se aplica sem mudança.

**Integração.** O motor converte a pontuação do setor atual em ritmo no trecho. Requisitos:
- **TSV-P01:** cada setor tem a sua distribuição de 100 pontos. Um circuito de 3 setores tem 3 distribuições, e um de 5 tem 5;
- **TSV-P02:** o efeito no tempo de volta é ponderado pelo **comprimento** do setor (§5, item 5). Sem isso, um setor curto de um circuito de 5 pesaria o mesmo que um setor longo de um circuito de 3;
- **TSV-P03 (propriedade de equivalência):** um circuito de 5 setores em que dois setores **vizinhos** têm atributos idênticos deve produzir o **mesmo** resultado que o circuito de 4 limites obtido pela fusão deles. O mesmo vale para chegar a 3 setores. Isso prova que a quantidade de setores não altera a física por si só, só pela granularidade dos dados (teste T-EQ-01, §14).

**Consequência de projeto.** Com 3 setores, cada distribuição de 100 pontos descreve um trecho maior, e o perfil técnico do circuito fica **menos detalhado**. É uma decisão de conteúdo por circuito, a ser tomada na autoria do catálogo (DS-02), e não uma limitação do motor.

## 8. Objetivo 6 — Ultrapassagens, clima, pneus, energia e combustível

| Subsistema | Regra | Impacto da quantidade de setores | Requisito |
| --- | --- | --- | --- |
| Ultrapassagem | 022.15 (qualquer setor); 029E.2.19 (dificuldade do setor); tentativa elegível até 1 s, uma vez por volta | A dificuldade é **atributo do setor**. Com 3 setores ela cobre trechos maiores. A regra "uma vez por volta" não depende de setores | **TSV-O01:** `overtaking_difficulty` por setor no catálogo. **TSV-O02:** nenhuma rolagem de RNG por travessia de setor (§11) |
| Bandeira amarela | 024.23: proibido ultrapassar **no setor** | Com 3 setores, uma amarela proíbe ultrapassar em cerca de 1/3 da volta; com 5, em cerca de 1/5. **Efeito esportivo real** | **DS-04:** manter "o setor inteiro" ou limitar a uma extensão fixa em torno do incidente |
| Clima e água | 023.28: água global de 0 a 100 %, sem água por setor | Nenhum | — |
| Pneus | 029E.2.06–11; LAB-013 por metros e por eixo, com `conditions_pct` | O motor fornece as condições do **setor atual**. Com 3 setores a variação ao longo da volta é mais grosseira. Abrasividade única (014.13) | **TSV-S01:** contrato "o motor chama o subsistema por tick com as entradas do setor corrente"; nenhum subsistema recebe vetor de 5 |
| Energia (ERS) | 029E.2.15–18; LAB-012 por ms; recuperação conforme a frenagem | A exigência de frenagem vem do setor atual | Mesmo TSV-S01 |
| Combustível | 029E.2.12–14; LAB-011 por metros; 031B.19 (massa afeta o ritmo por setor) | Nenhum estrutural: o consumo é por distância | Mesmo TSV-S01 |
| Ar sujo | 022.19, 023.24–25, 031B.21: 2 % fixo até 1 s | Nenhum | — |

## 9. Objetivo 7 — Circuitos ovais

**Situação normativa.** Na `main`, nenhum documento normativo menciona ovais: a busca por "oval" em `docs/` não teve resultado, e a 030.15 fixa 48 circuitos. **Rev. 1.1:** a regra reenviada e a decisão do §1.1 acrescentam o oval como **49º circuito do universo inicial**, o **049 Empire Speedway** (inspirado em Indianápolis): 4,02 km, três setores, sentido anti-horário, quatro curvas. Como entra no universo inicial, não contraria a proibição de criar pistas durante a carreira, mas exige trocar "48" por "49" nas decisões do §1 (DS-08).

**Representação.** A geometria do LAB-002 (laço de controles com curvas, sentido pela ordem dos controles, boxes por âncoras) representa um oval sem mudança. Basta um `layout.kind` informativo (`road` ou `oval`) para a apresentação e a ficha técnica. O motor **não ramifica** pelo tipo (TSV-V01): o comportamento vem dos atributos dos setores.

**Quantidade de setores.** O Empire Speedway tem 3 setores, por decisão. Com quatro curvas e setores de extensão livre, um arranjo natural é S1 = reta principal até a saída da curva 2, S2 = reta oposta até a saída da curva 4, S3 = trecho final até a linha; a divisão exata é autoria do catálogo, validada por V02–V04. Nenhum setor fica abaixo de `MIN_SECTOR_MM` com 4,02 km.

**Sentido anti-horário.** A geometria do LAB-002 define o sentido **só pela ordem dos controles** (`loop_m`); os produtos vetoriais aparecem apenas no teste de interseção (`circuit_geometry.gd` l. 249–270), sem suposição de sentido horário. Requisito **TSV-V09:** nenhuma regra do catálogo, do mapa ou dos boxes presume sentido; os boxes do oval ficam do lado interno ou externo conforme as âncoras. Teste T-LAY-03 (§14).

**Ritmo por tick.** O LAB-001 usa 25–35 m por tick. Num oval rápido, o avanço por tick é maior (a 330 km/h, cerca de 46 m em 0,5 s), ainda muito abaixo de qualquer setor do 049. Mesmo assim vale TSV-M01 (k travessias por tick), sem presumir 0 ou 1.

**Pontos que exigem decisão (DS-03):**
- **Vácuo.** A 022.18 proíbe simular vácuo, e a 022.19 aplica ar sujo fixo. Num oval, isso reduz o realismo das ultrapassagens. Manter as regras é coerente com o restante do jogo, e mudá-las é decisão do criador.
- **Inclinação (banking).** Não há atributo para ela. A aproximação sem nova regra é refletir a inclinação na distribuição de 100 pontos do setor (mais "potência/velocidade" e "aderência mecânica").
- **Distância de 305 km (014.07).** Com 4,02 km, o Empire Speedway exige **76 voltas** (305 / 4,02 = 75,9, arredondado para cima), na faixa dos circuitos mais curtos do catálogo (Port Azure, 3,37 km, dá 91). O volume de telemetria fica dentro do estimado no §12. A 014.07 admite "exceções por circuito", e a distância do oval entra nas regras especiais pendentes (DS-10).
- **Regras especiais de competição.** A decisão as declara **pendentes** (DS-10). O motor não deve receber ramificação por `kind`; qualquer regra especial futura entra como dado ou regra esportiva com decisão própria.
- **Pneus.** O LAB-013 trata os eixos dianteiro e traseiro, não os lados. O desgaste assimétrico típico de oval **não** é modelado. Fica como limitação aceita, salvo decisão contrária.

## 10. Objetivo 8 — Mapas, interfaces e telemetria

| Área | Regra | Impacto | Requisito |
| --- | --- | --- | --- |
| Mapa 2D | 032A.16, 022.33; LAB-002 `circuit_map.gd` | Cinco cores e rótulos fixos | **TSV-U01:** a paleta tem pelo menos 5 cores. Um circuito de N setores usa as N primeiras, com rótulos `S1…SN` gerados pela quantidade. As cores dos setores devem ser distinguíveis entre si e da cor dos boxes (o LAB-002 usa rosa para os boxes) |
| Tabelas de tempos | 021.27, 024.36 | Colunas de setor fixas em 5 quebram com 3 | **TSV-U02:** colunas geradas pela quantidade do circuito. Em paisagem, 3 colunas deixam espaço livre; usá-lo para o tempo de volta e as diferenças, sem esticar as colunas |
| Telemetria e análise | 026.06, 026.10; tabela "Telemetria por setor: Completo / Resumido" | Comparar o "setor 3" de circuitos diferentes não tem sentido, menos ainda entre um circuito de 3 e um de 5 | **TSV-U03:** toda estatística por setor é indexada por **(circuito, versão do layout, índice do setor)**. Agregados entre circuitos usam só volta ou distância. Isso respeita a 026 (sem comparação entre pilotos) |
| Relatório pré-corrida | 014.18 (características do circuito) | Lista de setores variável | **TSV-U04:** a ficha mostra N setores, com comprimento e perfil de cada um |
| Editor (LAB-002, ferramenta de autoria) | — | "Recalcular 5 setores" | **TSV-U05:** "Recalcular N setores", com N escolhido entre os valores permitidos pelo catálogo (3 ou 5) |
| Localização | pt-BR e en | Textos com "cinco" literal | **TSV-U06:** nenhuma cadeia traduzível com o número de setores embutido; usar parâmetro |

## 11. Objetivo 9 — Persistência e determinismo

**Persistência:**
- **TSV-D01:** o save guarda o **ID do circuito e a versão do layout**, nunca uma cópia da lista de limites (dado de catálogo).
- **TSV-D02:** os vetores por setor da telemetria têm tamanho igual ao `sector_count` do layout referenciado. A leitura recusa vetores de tamanho diferente com erro explícito (`invalid_sector_count`) e nunca trunca nem completa.
- **TSV-D03:** o layout de um circuito é **imutável por versão**. Mudar a quantidade ou os limites de setor cria uma nova `layoutVersion`. Os dados históricos continuam ligados à versão antiga, e as fichas antigas continuam legíveis. O catálogo mantém as versões referenciadas por saves existentes, ou define uma migração explícita (DS-07).
- **TSV-D04:** o snapshot de corrida em andamento guarda só as distâncias, o relógio e o RNG, como no LAB-001. O setor atual e o cursor se **recalculam** da distância na restauração, e assim não há estado redundante que possa divergir.
- **TSV-D07 (saves existentes, rev. 1.1):** os saves do DEV-008 na `main` não guardam circuito, setor nem telemetria de corrida (busca de "sector", "setor", "circuit" e "track" em `core/`, `persistence/`, `simulation/`, `data/` e `modules/` sem resultado em `1cff3aa`). **Nenhuma migração** de save é necessária hoje. Quando o catálogo de circuitos e a telemetria entrarem, o formato ganha campos novos com subida de versão e a regra de compatibilidade do DEV-008; saves anteriores, sem dados de corrida, continuam carregando sem conversão.

**Determinismo:**
- **TSV-D05:** com o mesmo layout e a mesma semente, o resultado é idêntico, inclusive com restauração de snapshot **no meio** de um setor e com lotes de 1, 2, 4 e 8 ticks, a mesma bateria do LAB-001.
- **TSV-M04 (repetido aqui por ser de determinismo):** nenhuma retirada de RNG é condicionada a "cruzou um setor". As retiradas seguem a ordem tick → carro → subsistema já fixada no LAB-001. Do contrário, dois layouts fisicamente equivalentes (3 setores contra 5 com setores vizinhos iguais) consumiriam o RNG de forma diferente, e a propriedade T-EQ falharia.
- **TSV-D06:** a interpolação do §6 usa só inteiros (int64), sem ponto flutuante no caminho que define o resultado.

### 11.1 Velocidades 1x, 2x, 4x e 8x (rev. 1.1)

A 021.10, a 022.05 e a 029E.2.03 mantêm as quatro velocidades com passo fixo de 0,5 s, e a 029F.18 proíbe degradar a precisão. A velocidade muda só **quantos ticks** a apresentação consome por quadro; a simulação é a mesma. Requisitos:
- **TSV-VEL01:** as travessias de setor são **eventos do tick** (carro, setor, `t_cross_ms`) gerados no avanço, na ordem tick → carro → travessia. Nunca são detectados pela interface a cada quadro.
- **TSV-VEL02:** a 8x, um quadro pode trazer vários ticks e várias travessias por carro (mais provável com 3 setores e no oval). A interface e a telemetria recebem a **fila completa**; nada é descartado nem fundido.
- **TSV-VEL03:** a sequência de eventos de travessia, os tempos de setor e de volta, a classificação e o RNG são **idênticos** em 1x, 2x, 4x e 8x e na corrida delegada, para 3 e para 5 setores (T-VEL-01). É a mesma bateria de lotes 1/2/4/8 do LAB-001, estendida aos eventos.
- **TSV-VEL04:** a quantidade de setores não altera o custo por tick (cursor O(1), TSV-M03); a 8x não muda de comportamento entre circuitos de 3 e de 5 setores.

## 12. Objetivo 10 — Desempenho computacional no Android

**Nenhum número desta seção foi medido.** Os benchmarks existentes (LAB-001 e LAB-002) foram feitos em Linux x86-64 de desktop. Pelo critério do recurso `perf-profile` (REF-001), uma métrica sem medição é **NÃO AVALIADA**, e não aprovada. Os orçamentos vêm das decisões aprovadas: corrida delegada em até 5 s (029F.08), sem degradar o passo de 0,5 s (029F.18), 600 MB de RAM (029F.04) e 50 MB por carreira de 30 temporadas (029F.09).

| Aspecto | Análise | Conclusão |
| --- | --- | --- |
| Consulta de setor no laço quente | Busca linear: até N comparações por carro por tick. Numa corrida de 90 min com 32 carros (10 800 ticks), seriam até 1,7 milhão de comparações com N = 5, executadas em GDScript, e o custo cresce com N. Com o cursor incremental (TSV-M03), é **1** comparação por carro por tick, qualquer que seja N | Exigir o cursor. A quantidade de setores deixa de influir no custo |
| Interpolação de tempo | Só nos ticks com travessia: no máximo N + 1 por volta por carro. Desprezível frente ao avanço | Sem risco |
| Memória do layout | N ≤ 5 inteiros por circuito, mais os atributos | Desprezível |
| Telemetria por corrida (estimativa) | Registro por carro por volta: tempo de volta mais N tempos de setor em int32, ou (N + 1) × 4 bytes. Com 32 carros e cerca de 60 voltas: **46 KB** com N = 5 e **31 KB** com N = 3, sem compressão | Pequeno por corrida |
| Telemetria por temporada (estimativa) | Se o universo guardasse tudo das 72 provas anuais (3 categorias × 24) com N = 5, seriam cerca de 3,3 MB por temporada, ou cerca de 100 MB em 30 temporadas sem compressão. **Acima** da meta 029F.09 | A regra "temporadas anteriores: Resumido" (026) é **necessária** de qualquer forma. Circuitos de 3 setores reduzem o volume em cerca de 1/3 nesses circuitos. O oval 049 (76 voltas, 3 setores) gera 76 × 4 × 4 = 1,2 KB por carro, abaixo de um circuito de 60 voltas com 5 setores (1,4 KB) |

**Plano de medição (TSV-B01).** Medir no aparelho de referência (Android 10+, arm64, 4 GB), antes de aprovar a integração:
- corrida delegada de 32 carros em circuito de 3 setores, de 5 setores e no oval 049 (76 voltas);
- 100 sementes, com p50, p95 e máximo;
- RAM de pico.

Critério: diferença entre 3 e 5 setores menor que o ruído da medição, e todos os casos dentro de 5 s.

## 13. Objetivo 11 — Arquitetura orientada aos dados do circuito

### 13.1 Princípio

**A quantidade de setores é dado do circuito.** O motor recebe um objeto de layout imutável e nunca declara quantos setores existem. Os valores permitidos ({3, 5}) são **regra de conteúdo do catálogo**, validada na carga. O motor aceita qualquer `1 ≤ N ≤ MAX_SECTORS` (proposta: 8, limite defensivo) e funciona para 3 e 5 sem saber que a regra os escolheu. Se a regra mudar no futuro, muda só a validação do catálogo.

### 13.2 Formato proposto da entrada de circuito (catálogo, `schemaVersion` novo)

```json
{
  "id": "circuit:<slug>",
  "name": "<nome>",
  "countryId": "country:<id>",
  "layout": {
    "layoutVersion": 1,
    "kind": "road",
    "lengthMm": "4000000",
    "sectors": [
      { "endMm": "1550000", "weights": { "power_speed": 30, "acceleration": 20, "aero": 20, "braking": 15, "mechanical_grip": 15 }, "overtakingDifficulty": 40 },
      { "endMm": "3100000", "weights": { "...": 0 }, "overtakingDifficulty": 70 },
      { "endMm": "4000000", "weights": { "...": 0 }, "overtakingDifficulty": 55 }
    ]
  }
}
```

**Convenções** (seguem o LAB-002 e o DEV-004):
- milímetros em **string decimal canônica** (int64 seguro no parser do Godot);
- IDs estáveis e chaves exatas;
- `sectors` é uma lista ordenada, e a **quantidade de setores é o tamanho da lista**. Não existe um campo `sectorCount` separado, que poderia divergir do tamanho.

A geometria 2D (controles e boxes, como no LAB-002) fica num arquivo de recurso do circuito referenciado pela entrada. Os limites `endMm` do catálogo são a **única** fonte dos setores, e a geometria não repete limites.

### 13.3 Regras de validação do catálogo (`catalog_content_rules`)

| ID | Regra | Erro |
| --- | --- | --- |
| V01 | `len(sectors) ∈ ALLOWED_SECTOR_COUNTS = {3, 5}` (regra de conteúdo) | `invalid_sector_count` |
| V02 | `endMm` estritamente crescentes, todos > 0 | `sector_order` |
| V03 | O último `endMm` é igual a `lengthMm` | `sector_lap_mismatch` |
| V04 | Comprimento de cada setor ≥ `MIN_SECTOR_MM` (proposta: 200 000) | `sector_too_short` |
| V05 | `weights` com as cinco dimensões exatas, inteiros de 0 a 100, soma 100 (029E.2.02) | `sector_weights` |
| V06 | `overtakingDifficulty` inteiro de 0 a 100 (escala a confirmar; DS-05) | `sector_overtaking` |
| V07 | `kind ∈ {road, oval}`, informativo | `layout_kind` |
| V08 | `layoutVersion` inteiro ≥ 1, e o par (id, versão) é único | `layout_version` |

### 13.4 Componentes

| Componente | Camada (DEV-002) | Responsabilidade |
| --- | --- | --- |
| `TrackLayout` (valor imutável) | `core/domain` | `sector_count()`, `sector_end_mm(i)`, `sector_length_mm(i)`, `sector_index_at(lap_mm)`, `sector(i)` (atributos). Construído só a partir de dados validados |
| Regras de setor | `core/domain/catalogs/catalog_content_rules.gd` | V01–V08. `ALLOWED_SECTOR_COUNTS` mora **aqui**, não no motor |
| Motor de corrida | `simulation/` | Cursor por carro, travessias múltiplas, interpolação inteira, chamada dos subsistemas com o setor corrente |
| Telemetria | `core/domain`, com persistência em `persistence/` | Registros com vetores de tamanho N, validados contra o layout |
| Apresentação | `ui/` | Mapa, tabelas e ficha montados a partir de `sector_count()` |

O `dependency_checker.gd` existente já impede que `ui/` acesse `simulation/` diretamente, com exceção de `ui/composition`, a raiz de composição. Os setores chegam à interface por contratos, como os demais dados.

## 14. Objetivo 12 — Testes para circuitos de três e cinco setores

Fixtures: **C3** (circuito de 3 setores), **C5** (5 setores), **C5-eq** (5 setores com os setores 1–2 e 4–5 idênticos dois a dois), **C3-eq** (fusão de C5-eq: 3 setores com os mesmos atributos fundidos), **OV3** (oval curto de 3 setores, muitas voltas, teste de estresse) e, na rev. 1.1, **EMP3** (oval sintético de 4,02 km, quatro curvas, anti-horário, 3 setores, com as proporções do 049; não é a geometria definitiva) e **L001-5** (os cinco limites do LAB-001: 650, 1.550, 2.300, 3.100 e 4.000 m).

| ID | Área | Caso | Esperado |
| --- | --- | --- | --- |
| T-CAT-01 | Catálogo | C3 e C5 válidos | Aceitos |
| T-CAT-02 | Catálogo | 0, 1, 2, 4 e 6 setores | `invalid_sector_count` |
| T-CAT-03 | Catálogo | Limites fora de ordem, repetidos, ≤ 0, último ≠ comprimento | Erros V02 e V03 |
| T-CAT-04 | Catálogo | Setor < `MIN_SECTOR_MM`; pesos com soma ≠ 100, chave extra ou ausente, tipo coercível | V04 e V05 |
| T-CAT-05 | Catálogo | Campo `sectorCount` presente, que é proibido | Chave extra recusada |
| T-LAY-01 | Layout | `sector_index_at` em limite − 1, limite e limite + 1, para cada limite de C3 e de C5, inclusive na segunda volta | Índice correto; o limite exato inicia o próximo setor; a linha inicia o setor 1 |
| T-LAY-02 | Layout | `sector_length_mm` soma o comprimento da volta, em C3 e C5 | Igualdade exata |
| T-MOT-01 | Motor | Sequência de travessias por 3 voltas em C3 e C5 | 1→2→3→1 e 1→…→5→1; voltas contadas só na linha |
| T-MOT-02 | Motor | Avanço por tick maior que um setor (layout sintético de teste, fora da regra V04) | k travessias no mesmo tick, em ordem, sem perder a volta (TSV-M01) |
| T-MOT-03 | Motor | Cursor incremental contra busca completa, em 10 800 ticks com 32 carros, C3 e C5 | Índices idênticos em todos os ticks |
| T-TMP-01 | Cronometragem | Interpolação inteira em travessia no início, no meio e no fim do tick | Valores de referência calculados à mão |
| T-TMP-02 | Cronometragem | Soma dos tempos de setor de cada volta, em C3, C5 e OV3 | Exatamente igual ao tempo de volta (TSV-C03) |
| T-CLS-01 | Classificação | Mesmas distâncias em C3 e C5 | Mesma classificação (independe de setores) |
| T-EQ-01 | Equivalência | C5-eq contra C3-eq, mesma semente, 32 carros, 90 min | Distâncias, classificação, tempos de volta e estado do RNG **idênticos** (TSV-P03, TSV-M04) |
| T-DET-01 | Determinismo | Snapshot no meio de um setor; lotes de 1, 2, 4 e 8 ticks; C3 e C5 | Igual à execução contínua |
| T-SUB-01 | Subsistemas | Pneus, ERS e combustível recebem as entradas do setor corrente; troca de setor no meio de um lote | Entradas mudam exatamente no tick da travessia |
| T-OVT-01 | Ultrapassagem | Dificuldade lida do setor do carro atacante | Vem do setor certo em C3 e C5 |
| T-FLG-01 | Bandeiras | Amarela no setor 2 de C3 e de C5 | Proibição limitada ao setor (ou à extensão de DS-04) |
| T-PER-01 | Persistência | Round-trip de telemetria de C3 e C5 | Vetores de tamanho 3 e 5 preservados |
| T-CAT-06 | Catálogo (rev. 1.1) | Catálogo real de 49 entradas | 49 IDs únicos; quantidade de setores de cada ID igual à tabela aprovada (10 com 3, 39 com 5); 049 com `kind = oval` e 3 setores |
| T-LAY-03 | Layout (rev. 1.1) | EMP3 anti-horário e o mesmo traçado espelhado horário | Comprimento, limites e `sector_index_at` idênticos; validação aceita os dois sentidos (TSV-V09) |
| T-PIT-01 | Boxes (rev. 1.1) | Entrada e saída dos boxes envolvendo um limite de setor e a linha, em C3, C5 e EMP3 | Travessias em ordem, sem pulo nem duplicidade, volta contada uma vez (TSV-M05) |
| T-VEL-01 | Velocidades (rev. 1.1) | Mesma semente em 1x, 2x, 4x, 8x e delegada, em C3, C5 e EMP3 | Fila de eventos de travessia, tempos, classificação e RNG idênticos (TSV-VEL03) |
| T-RES-01 | Restauração (rev. 1.1) | Snapshot salvo exatamente num limite de setor, um tick antes e um depois, em C3 e C5 | Setor e cursor recalculados iguais; continuação idêntica (TSV-D04) |
| T-REG-01 | Regressão de 5 setores (rev. 1.1) | Motor novo com L001-5 contra os resultados do LAB-001 (32 carros, 10.800 ticks, mesmas sementes) | Distâncias, classificação, voltas e estado final do RNG **bit a bit iguais** (§15.1) |
| T-PER-02 | Persistência | Vetor de tamanho errado para o layout; `layoutVersion` inexistente | Erro explícito, sem truncar |
| T-UI-01 | Interface | Mapa e tabela de C3 e de C5, em pt-BR e en, paisagem | 3 e 5 colunas e cores; nenhum texto com "cinco" literal |
| T-B01 | Desempenho | Plano TSV-B01 no aparelho | Dentro de 029F.08 |

O T-EQ-01 é o teste principal: é ele que prova que a quantidade de setores não está escondida no motor.

## 15. Objetivo 13 — Laboratórios que precisarão de revisão

| Lab | Revisão | Quando |
| --- | --- | --- |
| **LAB-002** (geometria e editor) | Remover `SECTOR_COUNT`. Validar contra a regra de conteúdo (3 ou 5). Ajustar `sector_at`, a paleta e os rótulos, o botão "Recalcular N setores", as mensagens e os testes. Acrescentar um exemplo de 3 setores e um oval | Antes de servir de base para o catálogo de circuitos |
| **LAB-001** (motor) | Tirar os limites da constante e receber `TrackLayout`. Cursor incremental, travessias múltiplas, interpolação. Testes sem `% 5` | Antes de integrar o motor |
| **LAB-018** (desempenho por setor) | Só documental e de teste: o T02 cobre também um circuito de 3 setores e cita a ponderação por comprimento (TSV-P02). O modelo não muda | Na integração do desempenho |
| LAB-011, 012, 013 | Nenhuma mudança de modelo; só registrar o contrato TSV-S01 na integração | Na integração |
| Demais (003–010, 014–017) | Nenhuma | — |

Esta especificação **não altera** nenhum laboratório. As revisões acima são tarefas futuras, cada uma com autorização própria.

### 15.1 Efeito nos resultados dos benchmarks anteriores (rev. 1.1)

**Esta revisão não reexecutou nenhum benchmark** (sem Godot nesta sessão e sem autorização para mexer em laboratório). A análise abaixo é estática, com as linhas citadas como evidência verificável.

| Lab | O que o benchmark mede | Depende da quantidade de setores? | Efeito esperado |
| --- | --- | --- | --- |
| LAB-001 (PR nº 10) | `advance` de 32 carros por 10.800 ticks e classificação final; uma retirada `next_int` por carro por tick (`race_engine.gd` l. 46–49) | **Não.** O setor só é calculado em `progress_at` (l. 75–87), na consulta, fora do laço medido | Resultados (distâncias, líder, voltas, estado final do RNG) **inalterados**. O tempo do laço passa a incluir o cursor incremental (1 comparação por carro por tick) e precisa ser **remedido**; a comparação com a mediana de 529,561 ms fica no relatório da integração, sem limite inventado aqui |
| LAB-002 (PR nº 12) | Construção da geometria e `pose_at` de 32 carros por tick, em 3 circuitos × 3 densidades (`run_lab.gd` l. 73–142) | **Não.** A consulta usa `pose_at`, não `sector_at`. Os setores só entram na construção (`_set_sectors`, l. 160–176) | Extensões, poses, somas de controle e p95/p99 **inalterados**. O tempo de construção pode variar de forma desprezível com a validação de 3 ou 5 limites; remedir na revisão do laboratório |
| LAB-018 (PR nº 42) | Pontuação de um setor por chamada (T01–T04) | **Não.** O cálculo recebe um setor | Os valores de T02 para os cinco setores sintéticos **continuam válidos**. Acrescentar um caso de 3 setores não muda os existentes |
| LAB-003 a LAB-017 | Economia, IA, calendário, pessoas e subsistemas em unidades contínuas | **Não** (§4) | Inalterados |

**Requisito de regressão (TSV-R01):** a integração do motor só é aceita se reproduzir **bit a bit** os resultados do LAB-001 com o layout L001-5 (T-REG-01). É a prova de que a troca da constante por dados do catálogo não mudou a simulação de cinco setores, como pede a decisão do §1.1 ("regressão de cinco setores").

## 16. Decisões necessárias do criador

| ID | Decisão | Recomendação do executor |
| --- | --- | --- |
| **DS-01** | Registrar formalmente a regra nova no `REGISTRO-DE-DECISOES.md`, substituindo a quantidade da 014.08 (mantendo "sem subdivisões") e atualizando 021.27, 022.02, 022.33, 026.06, 029E.2.02, 032A.16, o `GDD-CONSOLIDADO` e a `ARQUITETURA-TECNICA` (§1) | **Bloqueante** para qualquer implementação |
| DS-02 | Critério de 3 ou 5 setores por circuito | **Respondida** pela decisão do §1.1 (10 com 3, 39 com 5; critério por extensão e complexidade). Falta o registro (DS-01) |
| DS-03 | Ovais: quantos, vácuo (022.18), ar sujo fixo (022.19), inclinação | **Em parte respondida:** um oval, o 049, com 3 setores, anti-horário, quatro curvas. Vácuo, ar sujo e inclinação continuam abertos; recomendação: manter as regras atuais e representar a inclinação pelos pesos do setor |
| DS-04 | Bandeira amarela "no setor" (024.23) com setores de tamanhos tão diferentes | Manter "setor inteiro" na primeira versão e reavaliar depois de simulações |
| DS-05 | Escala de `overtakingDifficulty` e se ela é atributo do setor ou derivada dos pesos | Atributo explícito de 0 a 100 |
| DS-06 | Valores permitidos: exatamente {3, 5} ou qualquer N | **Respondida:** exclusivamente 3 ou 5 (§1.1). Recomendação mantida: {3, 5} na validação do catálogo; motor genérico (§13.1) |
| DS-07 | Mudança de layout entre versões do catálogo e dados históricos | Layout imutável por versão (TSV-D03) |
| DS-08 (rev. 1.1) | Registrar 49 circuitos: 014.03, 017.19, 030.11, 030.14, 030.15 e `GDD-CONSOLIDADO` (§1) | **Bloqueante** para o catálogo de circuitos (S3); pode ir no mesmo registro da DS-01 |
| DS-09 (rev. 1.1) | Revisar os textos concorrentes que mantêm cinco setores fixos: PR nº 44 (DESIGN-001, REG-D01), PR nº 46, branch `art/002` (§1.2) | Revisar o PR nº 44 **antes** do merge dele; os demais na próxima rodada de cada um |
| DS-10 (rev. 1.1) | Regras especiais de competição do oval 049 (pendentes na decisão), inclusive distância | Decidir antes da S6; o motor continua sem ramificar por `kind` |

## 17. Objetivo 14 — Sequência de implementação futura

Cada etapa é uma entrega própria, com branch, PR, CI, auditoria e autorização, conforme o `PROCEDIMENTO-PROTECAO-MAIN.md`.

| Etapa | Conteúdo | Pré-requisito | Testes do §14 |
| --- | --- | --- | --- |
| S0 | Registro normativo (DS-01, DS-08), revisão dos textos concorrentes (DS-09) e decisões DS-03 a DS-05, DS-07 e DS-10 | — | — |
| S1 | `TrackLayout` e regras V01–V08 em `core/domain`, com fixtures C3, C5 e OV3 | S0 | T-CAT, T-LAY |
| S2 | Revisão do LAB-002 (§15), como ferramenta de autoria | S1 | Testes do LAB-002 adaptados |
| S3 | Especificação e entrega do catálogo de circuitos (**49 entradas**, `CATALOGOS.md`) no formato do §13.2 | S1, S2, DS-08 e geometria aprovada das artes | T-CAT com dados reais, T-CAT-06, T-LAY-03 |
| S4 | Integração do motor (LAB-001 revisado): cursor, travessias, cronometragem, eventos por tick e boxes | S1 | T-MOT, T-TMP, T-CLS, T-DET, T-RES-01, T-VEL-01, T-PIT-01, **T-REG-01** |
| S5 | Desempenho por setor (LAB-018) ponderado por comprimento | S4 | **T-EQ-01** |
| S6 | Subsistemas (pneus, ERS, combustível), ultrapassagem e bandeiras | S5, DS-04, DS-05 e DS-10 | T-SUB, T-OVT, T-FLG |
| S7 | Telemetria e persistência | S4, DS-07 | T-PER |
| S8 | Mapa, tabelas, ficha e localização | S3, S7 | T-UI |
| S9 | Medição no Android | S6 | T-B01 |

O caminho crítico é S0 → S1 → S4 → S5. A S2 e a S3 podem andar em paralelo à S4.

## 18. Riscos

| ID | Risco | Probabilidade | Impacto | Mitigação |
| --- | --- | --- | --- | --- |
| R01 | Implementar sem registrar a regra (DS-01), com os documentos dizendo "cinco" | Média | Alto: auditorias e entregas futuras seguiriam a regra antiga | DS-01 bloqueante |
| R02 | A constante 5 reaparecer em ponto escondido (interface, teste, localização) | Média | Médio | T-EQ-01, T-UI-01 e busca de "5", "cinco" e `SECTOR_COUNT` na revisão de cada PR |
| R03 | Cronometragem com arredondamento acumulado (soma dos setores ≠ volta) | Média | Médio | TSV-C03 e T-TMP-02 |
| R04 | RNG consumido por travessia de setor | Baixa | Alto: quebra a equivalência e a reprodutibilidade | TSV-M04 e T-EQ-01 |
| R05 | Bandeira amarela desproporcional em circuitos de 3 setores | Média | Médio, esportivo | DS-04 |
| R06 | Ovais destoarem das regras sem vácuo | Média | Médio, de realismo | DS-03 |
| R07 | Telemetria acima de 029F.09 com ovais de muitas voltas | Média | Médio | Resumo de temporadas (026) e medição (TSV-B01) |
| R08 | Mudança de layout invalidar históricos | Baixa | Alto | TSV-D03 |
| R09 | Desempenho no Android não medido | — | Desconhecido | TSV-B01 antes de aprovar a integração |
| R10 (rev. 1.1) | PR nº 44 integrado antes da revisão, reinstalando "cinco setores" e "nenhuma refatoração para três" como regra vigente | Média | Alto: conflito normativo novo e mais recente que a regra | DS-09 antes do merge do PR nº 44 |
| R11 (rev. 1.1) | Decisão do §1.1 continuar só numa branch sem PR | Média | Alto: a `main` segue dizendo 5 setores e 48 circuitos | DS-01 e DS-08 |
| R12 (rev. 1.1) | Regras especiais do oval criarem ramificação por tipo no motor | Baixa | Médio: quebra o desenho orientado a dados | DS-10 como dado ou regra esportiva; TSV-V01 |
| R13 (rev. 1.1) | Extensões das artes divergirem da geometria validada e mudarem a classe 3/5 de um circuito na faixa 4,51–5,00 km | Baixa | Baixo | A quantidade é decidida por ID na tabela aprovada, não recalculada pela extensão (T-CAT-06) |

## 19. Dependências

**Normativas:**
- DS-01 e DS-08, bloqueantes;
- decisão do §1.1 integrada à `main` (hoje só na branch `docs/setores-configuraveis`, `f167c75`, sem PR);
- DS-03 a DS-05, DS-07, DS-09 e DS-10.

**Técnicas:**
- motor de corrida (LAB-001) ainda não integrado;
- catálogo de circuitos ainda não especificado (`CATALOGOS.md`, "Pendente");
- LAB-001, LAB-002 e LAB-018 em PRs abertos (nº 10, 12 e 42);
- geometria definitiva dos 49 circuitos (artes, ainda pendente).

**De processo:** nenhuma implementação antes da autorização. Esta especificação não interfere no DEV-009 (Codex) nem no DEV-010, e a rev. 1.1 não tocou em nenhuma outra branch.

## 20. Revisão complementar (REF-001)

A mudança é **exclusivamente documental**, e por isso o `code-review` não se aplica. Revisão documental feita:
- cada referência de linha dos laboratórios foi conferida contra o conteúdo das branches;
- as decisões citadas foram conferidas no `REGISTRO-DE-DECISOES.md`.

Recurso consultado como texto em `/root/ccgs-1.3.0-ref`: `perf-profile`, cujo critério "métrica sem medição é NÃO AVALIADA" foi aplicado no §12. Nenhuma recomendação amplia o escopo. Os achados fora do escopo (ovais, bandeira amarela) viraram decisões do criador (§16), sem correção por conta própria.

**Rev. 1.1.** Também só documentação; `code-review` não se aplica. **Limitação:** o zip do CCGS não estava disponível nesta sessão, e nenhum arquivo do pacote foi lido; o critério do `perf-profile` da rev. 1.0 foi mantido sem releitura. Godot também não estava disponível, e nenhum teste ou benchmark foi executado (§15.1). Revisão documental feita:
- tabela da decisão do §1.1 conferida linha a linha (10 IDs com 3 setores, 39 com 5);
- decisões 014.03, 017.19, 030.11, 030.14, 030.15, 021.10, 022.05, 024.12 e 029F.18 conferidas no `REGISTRO-DE-DECISOES.md`;
- linhas do LAB-001 (`race_engine.gd` l. 46–49, 75–87) e do LAB-002 (`circuit_geometry.gd` l. 160–176, 249–270; `run_lab.gd` l. 73–142) conferidas nas branches;
- todas as branches remotas comparadas com a `main` para o §1.2.
