# DEV-012 — Relatório de entrega: Catálogos de dados v2

Status: **aguardando auditoria (FEM-CCH)** | Alvo: v0.2.0 | Data: 23/12/2026
Branch: `dev/012-catalogos-v2` | Base: `main` @ `8c5eb59` | Executor: FEM-CCD (Claude Code)
Especificação: [DEV-012 rev. 1.4.1](DEV-012.md) | Autorização: criador, 23/12/2026 13:41
Contrato: [CATALOGOS.md rev. 2.0](../CATALOGOS.md) e [SALVAMENTOS.md §6](../SALVAMENTOS.md)

## 1. Resultado

O aplicativo passa a ler o conjunto `2.0.0`: 28 catálogos e 197 registros. Nenhuma regra nova roda; os dados ficam disponíveis para as próximas entregas. Os saves da 0.1.x abrem com o catálogo novo e só são regravados quando o jogador salva. Para o jogador mudam os nomes das categorias (Empire Bronze, Silver e Gold) e o subtítulo da criação.

| Verificação | Início (`8c5eb59`) | Fim |
| --- | --- | --- |
| Arquivos de teste (`tools/run_tests.sh`) | 98 | 104 |
| Testes | 580, todos aprovados | 618, todos aprovados |
| Asserções | 12.413 | 17.593 |
| Erros fora de testes / avisos | 0 / 0 | 0 / 0 |
| Etapa 4, catálogos | 9 catálogos, 92 registros | 28 catálogos, 197 registros |
| Etapa 5, PCK dos dois presets | 1 controle negativo | 7 controles negativos |
| Ferramentas Android (`test_android_tools.sh`) | 35 casos, 348 verificações | 36 casos, 358 verificações |
| Testes de arte | 26 | 26 |

Os 580 testes da base continuam na suíte e 38 são novos. Um foi renomeado, porque o nome trazia a contagem antiga: `test_reads_nine_real_catalogs_and_92_records` → `test_reads_real_catalogs_and_197_records`. O SHA final e o CI ficam no PR.

## 2. O que foi feito

| Requisito | Onde |
| --- | --- |
| Conjunto v2, §4 com as alterações da §5.1 | `data/catalogs/v2/` (manifesto e 28 arquivos) |
| Esquemas, `schemaVersion` por catálogo (TD-13), `status`/`blockedBy`, `sources`, pontos-base e décimos (DP-02) | `core/domain/catalogs/catalog_schema.gd` |
| Regras de conjunto da §8 | `catalog_set_validator.gd` |
| Invariantes, `compatibleFrom` e `recognizedOrigins` | `catalog_content_rules.gd` |
| Reassociação K1 no gancho R1 (TD-03), para saves v1, v2 e v3 | `catalog_rebind.gd` (novo), `career_snapshot.gd` |
| Leitor de um conjunto só (D4) | `persistence/catalogs/` |
| v1 fora do pacote (A7) | `export_presets.cfg`, só o filtro, nos dois presets |
| Etapa 5 e verificação do APK (TD-06) | `tools/pck_catalog_check.gd`, `tools/verify_catalog_pck.sh`, `tools/android/` |
| Nomes (TD-07, NOME-001) | `categories.json`, `localization/pt_br.gd`, `localization/en.gd` |
| Elegibilidade como dado (TD-14) | `investor_profile_eligibility.json`; o teste exige igualdade com `investor_access.gd` |
| PEND-TD18-01 | `docs/SALVAMENTOS.md`: v3, aceitando v1 e v2 |

Aplicação das decisões de 23/12:

- **Pneus** dentro do teto: classe "Operação de corrida (logística, pneus)". Marketing fora.
- **Reservas** 2 por equipe nas três categorias.
- **DP-07:** Mecânico e Engenheiro de corrida em Operação esportiva.
- **D2:** preço do nível 1, capital, meta, padrões da carreira e regra de criação congelados e vinculados ao `catalogVersion` da prova.
- **D4:** nenhum código de produção lê a v1; o PCK com ela é recusado.
- **Origens reconhecidas** (`1.0.0` e `2.0.0`) substituem a regra provisória da DEV-011.

`data/catalogs/v1/`, `modules/`, `ui/`, `simulation/`, `persistence/saves/`, `career_state.gd`, `career_creation.gd`, `investor_access.gd`, `career_overview.gd`, `snapshot_migrations.gd`, GDD e registro de decisões não foram alterados. Nenhum APK foi gerado.

## 3. Diferenças v1 × v2 nos nove migrados

Sete arquivos têm os mesmos bytes (SHA-256 comparado no teste de paridade). Nos outros dois:

| Catálogo | Campo | v1 | v2 |
| --- | --- | --- | --- |
| `categories` | nomes pt-BR / en | Fórmula Horizonte / Horizon Formula; Fórmula Vetor / Vector Formula; Fórmula Vértice / Vertex Formula | Empire Bronze; Empire Silver; Empire Gold |
| `categories` | `minimumCoreFacilityLevel` | 1 / 2 / 3 | 1 / 3 / 5 |
| `categories` | `reserveSlotsPerTeam` | 1 | 2 |
| `facility_levels` | custo incremental | 100, 75, 100, 125, 150, 200, 250, 300, 400, 500% | 100; 112,5; 150; 187,5; 225; 300; 375; 450; 600; 750% (em pontos-base) |

Os prazos, tetos, grades, preços e a manutenção não mudaram.

## 4. Mudança de comportamento que pede atenção

**Um save 1.0.0 adulterado agora fica incompatível, e não corrompido.** É o que a §7.2 (passo 4) e a §7.4 pedem: depois da reassociação não dá para saber se o arquivo foi adulterado ou se o catálogo mudou, então os bytes são preservados e a escrita é recusada. Na prática o jogador deixa de poder sobrescrever esse slot como faria com um corrompido. Um save já 2.0.0 com o mesmo defeito continua corrompido e recuperável pela outra cópia. `test_tampered_legacy` da DEV-011 foi adaptado e cobre os dois casos.

## 5. Decisões de representação

Escolhas de formato que a especificação deixa abertas, para conferência:

1. `sources` só nos dezenove catálogos novos. Nos migrados mudaria o esquema e quebraria a igualdade de bytes.
2. Catálogos com mais de um tipo de registro usam o prefixo do ID (`reputation_band`, `reputation_event`…).
3. Quando só um valor está bloqueado, ele traz a própria situação: `saleRecoveryBp`, `cancelRecoveryBp`, `retirementLikelyFromAge` e `paymentSplitBp`.
4. A última faixa de idade não tem `maxAge`. É o único campo opcional do conjunto.
5. Pontos de acesso: 25/15/5 nas três primeiras posições e um campo explícito 0 para as demais.
6. **Nomes em inglês dos registros novos** (espaços, eventos, departamentos, funções, atributos): traduções minhas; as fontes trazem só o português. Nenhuma tela os usa ainda.
7. Fontes que não são itens do registro (`GP-*`, `DP-07`, `CONS-C01`, `UX-INV-01`…) existem no GDD ou na própria DEV-012; o teste procura nesses lugares.

## 6. Aceite

| ID | Situação | Evidência |
| --- | --- | --- |
| A01 | Atendido, com um teste renomeado e as expectativas da §7 adaptadas | §1, §7 |
| A02 | Atendido | T02, etapa 5 nos dois presets |
| A03 | Atendido | T04: todos os registros novos, inteiros, e existência de cada fonte |
| A04 | Atendido | T04 `test_sources_exist_and_nothing_undefined`; M2 |
| A05 | Atendido | T05; §3 |
| A06 | Atendido | T11: busca pelos IDs, constantes e campos dormentes em todo o código de produção |
| A07 | Atendido | T07: cada um dos 28 arquivos retirado, um a um |
| A08 | Atendido | T08, T09, T12; arquivos gravados de fato pela 0.1.x |
| A09 | Atendido | T04 `test_opening_values_frozen`; T15 |
| A10 | CI no PR | — |
| A11 | Atendido | T08, T12, T15: aviso único, bytes comparados |
| A12 | Atendido na etapa 5 e nos testes das ferramentas; **APK real não verificado** (§9) | T13, T16 |
| A13 | Atendido por teste automatizado; sem aparelho físico | T14 |

## 7. Testes

Novos: T01, T02 e T06 (`test_dev012_t01_t02_schema`), T03 e T07 (`t03_set_rules`), T04 e T05 (`t04_golden`), T08, T09, T12 e T15 (`t08_rebind`), T11, T13 e T16 (`t11_architecture`, etapa 5 e ferramentas Android), T14 (`t14_names`, `test_dev010m_brand`).

Além do golden, conferi os números com as tabelas do GDD por um script avulso que lê o próprio `GDD-CONSOLIDADO.md`: nenhuma divergência em patrocínio, transmissão, prêmios, reputação, salários, capacidades, bônus e desenvolvimento.

**Expectativas adaptadas** (NT-011-012 §7.2 e DEV-012 §10): versão, raiz, contagens, filtros de exportação e lista de arquivos em DEV-002 T11, DEV-004, DEV-005, DEV-006 e DEV-007; rótulos em DEV-009 e DEV-010-M; origens da prova e adulteração em DEV-011 T15 e T16. Dois casos do DEV-004 C03 passaram a ajustar também os catálogos novos que referenciam o registro mexido, para continuar provando a mesma recusa. Nenhuma recusa foi retirada.

## 8. Mutações

Cada uma em cópia descartável, com controle sem mutação aprovado (54 de 54).

| Mutação | Detectada por |
| --- | --- |
| M1 um centavo no prêmio da 1ª posição | golden de `race_economy` |
| M1b um centavo no preço da sede | 7 testes: golden, paridade, abertura congelada e reassociação dos saves reais |
| M2 operação por GP (§6) gravada em `race_economy` | leitor recusa o conjunto; 21 testes |
| M3 `dormant` → `active` com o bloqueio mantido | leitor recusa (`status_blockers_mismatch`); 19 testes |
| M3b `dormant` → `active` com o bloqueio apagado | golden de `investor_settlement` |
| M4 `1.0.1` incluída em `compatibleFrom` | 3 testes: listas, regra pura e slots |
| M4b conferência de `compatibleFrom` desligada | 3 testes |
| M5 reassociação sem cópia | `test_pure_rule` |
| M6 leitor de produção na v1 | 7 testes: leitura, guardas de E/S e arquitetura |
| X1 origem da prova reescrita | 2 testes: saves reais e v3 com catálogo antigo |
| X2 divergência reassociada tratada como corrupção | 5 testes |
| X3 elegibilidade 31 no dado | igualdade com `investor_access.gd` |

Na etapa 5, sete alterações do pacote foram recusadas pelo motivo esperado: teto alterado, filtro da v1 retirado em cada preset, arquivo ausente, arquivo extra, versão e total.

## 9. Limitações

- Nenhum APK foi gerado ou verificado. As verificações do conteúdo do APK foram testadas com pacotes simulados; os casos de integração com APK real existem e dependem de `F1000_TEST_APK`.
- Nomes a 960 × 540 com texto grande conferidos por teste de layout, sem aparelho físico.
- A existência das fontes é conferida; que cada decisão diga exatamente aquele valor foi conferido por leitura, não por teste.
- Os nomes em inglês (§5, item 6) precisam de revisão autoral antes de aparecerem em tela.

## 10. Revisão complementar

CCGS 1.3.0: nenhum arquivo do pacote lido, porque o zip está indisponível nesta sessão (limitação registrada). Revisão própria nos eixos do CLAUDE.md:

| Eixo | Resultado |
| --- | --- |
| `code-review` | Corrigidos antes do PR: a busca do controle negativo do filtro nunca casava, por causa do escape no `grep -F`; `SALVAMENTOS.md` §6 ainda descrevia a regra provisória de origem; o script de mutações pulava testes e gerava falso "detectado" (todas repetidas) |
| `godot-gdscript-specialist` | Tipos explícitos, funções puras, cópia profunda na reassociação e comparação sem coerção de `StringName`; dinheiro só em `int` |
| `engine-reference/godot` | `DirAccess`, `exclude_filter` e a leitura a partir do PCK provados na 4.7.2 pela etapa 5, com os dois presets |

shellcheck 0.11.0 sem avisos nos scripts alterados.

## 11. Pendências

| ID | Achado | Proposta |
| --- | --- | --- |
| PEND-DEV012-01 | `README.md`, `core/README.md`, `data/README.md`, `tools/README.md` e um comentário de `catalog_reader_port.gd` ainda citam a v1 ou nove catálogos, assim como `docs/CONTRATOS-TECNICOS.md:127`. Fora da lista de arquivos da §9 | Ajuste documental |
| PEND-DEV012-02 | `docs/ESTADO-DA-CARREIRA.md:422` diz que só a origem do catálogo ativo é aceita, e a linha 35 cita nove catálogos. Fora da lista da §9 | Junto com a 01 |
| PEND-DEV012-03 | Revisar os nomes em inglês dos registros novos | **Resolvida** em [PEND-DEV012-03-RELATORIO](PEND-DEV012-03-RELATORIO.md) |
| PEND-DEV012-04 | O slot incompatível por `catalog_rebind_mismatch` usa a mensagem genérica de versão incompatível | Avaliar texto próprio numa entrega de interface |
