# DEV-006 — Relatório de entrega: Criação da equipe

Status: IMPLEMENTADO — aguardando auditoria técnica do ChatGPT | Alvo: v0.1.0 | Data: 07/12/2026
Branch: `dev/006-team-creation` | Base: `main` @ `f4955ad` (especificação integrada; PR nº 17) | Executor: Claude

## 1. Resumo

O rascunho do DEV-005 agora vira **equipe constituída** por uma confirmação atômica:

- identidade e sede fixa;
- investidor inicial com capital recebido integralmente;
- compra das quatro instalações obrigatórias e dos centros de pesquisa escolhidos, em nível 1;
- caixa exato com livro-caixa auditável;
- IDs `team:1` e `facility_instance:<n>`.

A tela de criação reutiliza o DEV-003, e a R-DEV005-01 (nome) e a R-DEV005-03 (comparação exata do RNG) foram resolvidas.

**Não implementado**, por escopo:

- carros, pilotos, funcionários, peças, desenvolvimento, testes, corridas, adversários;
- calendário e economia recorrente (contratos, receitas, manutenção cobrada, empréstimo);
- menu principal e navegação (DEV-007) e saves (DEV-008).

A tela avisa que gestão e calendário ainda não estão disponíveis.

**Resultado:**

- **333/333 testes**: os 298 anteriores preservados, mais 35 novos;
- **5.516 asserções**;
- smoke 12/12, 9 catálogos com 92 registros, PCK dos dois presets e controle negativo;
- **9 mutações** detectadas;
- **10 capturas reais** do Godot.

Contrato normativo: [ESTADO-DA-CARREIRA.md](../ESTADO-DA-CARREIRA.md) §8.

## 2. Revisão documental e integração

- **PR nº 17:**
  - revisão registrada (comentário 7490873025);
  - CI do PR: run 47873001269, verde;
  - merge commit `f4955ad` com a sua autorização;
  - CI na `main`: run 47882683907, verde.
- **Conferências contra o catálogo real:**
  - obrigatórias: 140.000.000 centavos (US$ 1,4 mi);
  - sete centros: 250.000.000 (US$ 2,5 mi), ou US$ 3,9 mi com as obrigatórias;
  - ofertas: 10/15/20/25/30 mi, com metas 12/9/6/3/1.
- **Observação:** com os dados oficiais, o menor capital cobre a seleção máxima. Por isso saldo zero, negativo e estouro foram exercitados com fixtures de domínio.
- **Não tocados:** TEC-001 (PR nº 15), LAB-001 a 004, branches paralelas, workflow, presets, catálogos e GDD.

## 3. Implementação

| Requisito | Onde |
| --- | --- |
| §1 Nome (R-DEV005-01) | `core/domain/career/team_name_policy.gd` |
| §1 Cores (aviso, não bloqueio) | `core/domain/career/color_advice.gd` |
| §1 Recorte da compra inicial | `career_catalog.gd`: `INITIAL_SELECTABLE_FACILITY_IDS`, custo de nível 1 exato, disponibilidade |
| §2 Estado v2 e `team_created`, revalidação por reconstrução exata | `core/domain/career/career_state.gd` |
| §2–3 Cotação e construção do estado final | `core/domain/career/career_creation.gd` |
| §3 Comandos e consultas | `core/application/career/career_handlers.gd` (`get_creation_quote`, `confirm_creation`, recusas após criar) |
| §2 Snapshot v2 e conversão v1 | `core/domain/career/career_snapshot.gd` + `CareerState.upgrade_v1_state` |
| §3 R-DEV005-03 | `core/domain/values/exact_compare.gd`; cópia defensiva em `application_session.gd`; `career_session.gd` |
| §4 Tela | `ui/screens/team_creation/{team_creation_screen, team_creation_text, identity_preview}.gd` |
| §4 Prévia e capturas | `tests/fixtures/team_creation_preview/` e `tools/capture_team_creation.sh` |

**Decisões técnicas registradas:**

- **Seleção de centros.** É um array canônico na ordem do catálogo; ordem diferente é recusada, sem reordenar em silêncio. `[]` significa nenhum centro, e `null` é recusado para que o tipo fique sempre definido.
- **Investidor no estado.** Fica em `team.initialInvestor`, com perfil, capital, meta e data de aceitação. Não há duração, renovação, aporte, ações nem multa.
- **Finanças.** `capitalReceivedCents`, `infrastructureCostCents`, `cashCents` e `ledger` (capital +, compras −).
- **Caixa zero é permitido.** Custo acima do capital bloqueia, sem reserva mínima inventada e sem "aviso de caixa baixo", porque não há regra aprovada para ele.
- **Validação do estado criado.** É feita por reconstrução com o mesmo construtor da confirmação e comparação exata. Não há duplicação de preços no runtime: o custo vem do catálogo.
- **Opções após a criação.** São recusadas (spec §3). Por isso a tela mostra nomes a partir das opções carregadas durante o fluxo. Ao abrir uma carreira já criada sem passar pelo fluxo, mostra os IDs estáveis em vez de inventar nomes; o painel definitivo é do DEV-007.

## 4. Tela e evidências

**Fluxo:** Identidade (nome, país, duas cores, símbolo, pintura, prévia) → Investidor (5 cards com capital, perfil e meta) → Infraestrutura (obrigatórias "Incluída"; centros com Adicionar/Remover e custo; indisponíveis identificadas; totais e caixa projetado) → Resumo (escolhas, totais, avisos, "Criar equipe").

**Comportamento:**

- O botão "Criar equipe" fica desabilitado com o motivo em texto enquanto houver pendências ou problemas.
- A criação exige confirmação em diálogo, e uma trava impede a confirmação repetida.
- Depois de criar, a tela mostra equipe, sede, investidor, caixa e instalações efetivos, mais o aviso de que gestão e calendário ainda não existem.
- "Limpar rascunho" pede confirmação.
- Voltar e editar não perdem o rascunho.
- Erros aparecem no campo ou num badge, com textos traduzidos dos motivos técnicos.

**Acessibilidade e layout:**

- Paleta e componentes do DEV-003.
- A seleção tem marca textual "✓", e não só cor.
- Contorno neutro nas prévias.
- Alvos de toque e foco dos componentes; safe area; rolagem; paisagem larga e compacta; três tamanhos de texto.

**Capturas reais** (Godot 4.7.2, Compatibility/OpenGL, Mesa llvmpipe via `xvfb-run`; `tools/capture_team_creation.sh`), em `docs/entregas/evidencias/`:

| Arquivo | Cenário | SHA-256 (16) |
| --- | --- | --- |
| DEV-006-01-identidade-largo-1600x720.png | Identidade preenchida, layout largo | 99279f14060202fb |
| DEV-006-02-identidade-vazia-compacto-1280x720.png | Rascunho vazio, compacto | 88137278acd30c45 |
| DEV-006-03-investidor-1280x720.png | Cinco ofertas | 52561061d30df745 |
| DEV-006-04-infraestrutura-orcamento-1600x720.png | Obrigatórias, centros escolhidos, custos | ac80d4d408fd4e99 |
| DEV-006-05-resumo-incompleto-960x540.png | Seleção incompleta, confirmação bloqueada com motivo | 09ea598f21b85efb |
| DEV-006-06-resumo-nome-longo-contraste-1280x720.png | Nome longo e aviso de baixo contraste | 3d5fd2087db32356 |
| DEV-006-07-confirmacao-1280x720.png | Diálogo de confirmação | d7b489fec5b395db |
| DEV-006-08-equipe-criada-1280x720.png | Sucesso real, criado pelo fluxo da tela | da9dcd8f8e1bb6b2 |
| DEV-006-09-texto-grande-960x540.png | Texto ampliado, 960x540 | e58226878e72b0fe |
| DEV-006-10-limpar-safe-area-1600x720.png | Limpar com confirmação e margens seguras | 651f4dd82c1d9ec9 |

**Problemas encontrados pelas próprias capturas e corrigidos antes do PR:**

- o custo da infraestrutura quebrava letra a letra (rótulo com quebra de linha dentro do fluxo);
- o capital do card de investidor quebrava em duas linhas;
- a prévia de "criada" mostrava IDs (passou a ser feita pelo fluxo real);
- o rótulo curto "Resumo" quebrava no texto grande (virou "Res.").

## 5. Testes

| Teste | Arquivo | Cobertura |
| --- | --- | --- |
| T01 | suíte completa e runner | 298 anteriores preservados, smoke, 92 registros, PCKs e negativo |
| T02 | `tests/unit/test_dev006_t02_identity.gd` | 11 nomes internacionais válidos guardados sem normalização; 21 inválidos (espaços Unicode, controles, bidi, invisíveis, ZWJ indevido, 161 code points); tipos; diagnóstico sem texto bruto; referências; cores e avisos que não bloqueiam |
| T03 | `tests/integration/test_dev006_t03_selection.gd` | Classificação 4/7/3; 5 investidores e 7 centros; obrigatória, indisponível, repetido, fora de ordem, fora do catálogo, tipo errado, StringName, null; patch atômico |
| T04 | `tests/unit/test_dev006_t04_quote.gd` | 5 ofertas; mínimo 1,4 mi; máximo 3,9 mi; **640 combinações** com tabela dourada independente; pendências sem fabricar; zero, negativo e estouro (soma e subtração) com fixtures de domínio; cotação sem efeitos |
| T05 | `tests/integration/test_dev006_t05_confirm.gd` | Cada oferta (IDs, ordem, caixa, livro-caixa, data, reputação, sem RNG, sem recursos futuros); duplicada; CONFLICT; payload adulterado; incompleta; orçamento insuficiente via catálogo injetado; overflow de alocação; validação pós-comando com rollback |
| T06 | `tests/integration/test_dev006_t06_state_snapshot.gd` | Ida e volta pendente e criado; sessão nova; conversão v1; v1 inválido; v3; 19 falsificações do estado criado; cópias isoladas |
| T07 | `tests/integration/test_dev006_t07_ui.gd` | Fluxo completo com digitação real na viewport; sucesso conferido por consulta; voltar/editar; erro no campo; bloqueio com motivo; limpar com confirmação; clique duplo; prévia; 1600x720, 960x540 (texto grande) e 1280x720 (texto pequeno) |
| T08 | `tests/integration/test_dev006_t08_architecture.gd` | Verificador; tela só com dependências permitidas; sem persistência, RNG, domínio, IO ou composição; sem exceção nova; fora do boot e do projeto; composição só com o script autorizado; prévia em tests/; presets; 92 registros |
| T09 | `tests/integration/test_dev006_t09_rng_exact.gd` | `ExactCompare`; porta com dicionário compartilhado; troca int/float; restauração mentirosa; vetores dourados |
| T10 | mutações (§6) | 9 independentes |

**Ajustes em testes anteriores** (contrato evoluído pela §2 da especificação; nenhum teste removido, nenhuma asserção perdida):

- **`test_dev005_t02_init`, `test_dev005_t04_commands` (`clear_draft`):** o rascunho agora tem `researchCenterIds = []` como "nenhuma escolha".
- **`test_dev005_t07_snapshot`:** o snapshot atual é v2; a versão desconhecida de teste passou de 2 para 3.
- **`test_dev005_t03_state`:** `team_created` passou a ser fase válida. O teste usa uma fase desconhecida (`season_running`) para `unsupported_phase` e acrescenta a verificação de `team_created` com rascunho.
- **Fixture `career_fixtures.full_patch`:** inclui `researchCenterIds: []`.

**Contagem de asserções dos 298 testes anteriores:** 4.801 → 4.897, só aumentos:

| Teste | Antes | Agora | Motivo |
| --- | --- | --- | --- |
| DEV-003-T10 `test_preview_isolated_from_runtime` | 55 | 62 | Percorre mais arquivos de runtime (tela nova) |
| DEV-003-T10 `test_ui_dependencies_and_purity` | 82 | 106 | Idem |
| DEV-004-T10 `test_runtime_does_not_use_tests_or_ui_composition` | 294 | 355 | Idem |
| DEV-005-T02 `test_setup_has_no_resources` | 18 | 19 | +1 chave no rascunho |
| DEV-005-T04 `test_clear_draft` | 21 | 22 | Idem |
| DEV-005-T03 `test_dates_defaults_counter_and_phase` | 24 | 26 | Fase desconhecida + `team_created` com rascunho |

Os 35 testes novos somam 619 asserções.

**Ressalva sobre a entrada na UI:** o T07 digita o nome por eventos reais de teclado na viewport. Os botões são acionados pelo sinal `activated` do componente, que é o mesmo caminho do clique já testado no DEV-003, porque vários ficam fora da área visível sem rolagem. Toque em Android físico não foi testado.

## 6. Mutações (T10)

| ID | Mutação | Testes que falharam |
| --- | --- | --- |
| M1 | Capital gratuito (caixa = capital, sem descontar compras) | 2 (T05, T07) |
| M2 | Custo das obrigatórias omitido | 11 (T03, T05 ×3, T06, T07…) |
| M3 | Confirmação duplicada permitida | 1 (T05) |
| M4 | Estado criado sem a comparação por reconstrução | 2 (T05, T06) |
| M5 | Rollback sem a cópia defensiva (R-DEV005-03) | 1 (T09) |
| M6 | Obrigatória aceita como opcional (referência) | 1 (T03) |
| M7 | UI sem trava contra confirmação dupla | 1 (T07) |
| M8 | Nome aceita bidi e invisíveis | 2 (T02, T06) |
| M9 | Igualdade sem comparar tipos | 4 (T06, T09 ×3) |

Todos os arquivos foram restaurados e a suíte voltou a 333/333.

## 7. Execução

```
[runner] OK: etapa 'import' | 'smoke' | 'tests' | 'catalogs'
[tests] RESUMO: 56 arquivos, 333 testes, 333 aprovados, 0 falhos, 5516 asserções, 0 erros fora de testes, 0 avisos
[catalogs] TOTAL: 9 catálogos, 92 registros
[pck] controle negativo: falha detectada pelo motivo esperado
[pck] verify_catalog_pck.sh: SUCESSO
== tools/run_tests.sh: SUCESSO
```

O CI no SHA final está registrado no PR.

## 8. Revisão complementar (REF-001)

- **Recursos usados**, lidos como texto da cópia extraída fora do repositório: `code-review`, `security-audit`, `ux-review`, `godot-gdscript-specialist` e `engine-reference/godot`. O SHA-256 do zip não foi reconferido (zip indisponível na sessão), e nenhum hook foi executado.
- **`ux-review`:** a seleção de país, símbolo e pintura era indicada **só por cor**. Corrigido com a marca textual "✓". Também conferidos: estados vazio e erro, ausência de dado de jogo pertencente à UI, e motivo textual de bloqueio. Ordem de foco e navegação por teclado seguem a ordem dos containers (Godot); não há especificação formal de foco (R-DEV003-02, DEV-007).
- **`code-review`:** `CareerCreation.quote` tinha 44 linhas; foi dividida (`_available_lines`, `_unavailable_lines`). As demais funções novas têm até 40 linhas.
- **`security-audit`:**
  - entrada de texto: nome sem bidi nem invisíveis, e diagnóstico sem eco do texto;
  - estado e snapshot: reconstrução exata contra falsificação;
  - sem achados novos de gravidade.
- **`engine-reference/godot` e sondagem:** um método estático `_set` numa fixture sobrescrevia o virtual `Object._set` do Godot e travou a cena de prévia. Foi renomeado (`_apply_patch`), e o achado está registrado para fixtures futuras.
- **`godot-gdscript-specialist`:** tipagem estática nos módulos novos; `Variant` só em fronteiras de validação.

## 9. Limitações e testes não executados

- **Android físico e APK oficial** (Gradle, API 29) não foram testados: P01, P05 e P06 ficam até o DEV-010 (TEC-001 independente). Entrada por toque e densidade reais também não foram verificadas.
- **Build release** não executado.
- **Snapshot editado de forma coerente** (por exemplo, outro país válido) é indistinguível de uma criação legítima: a integridade física fica no DEV-008.
- **Tela aberta sobre carreira já criada sem passar pelo fluxo** mostra IDs estáveis em vez de nomes, porque as opções de criação são recusadas depois da criação. O painel da equipe é do DEV-007.
- **Textos** só em PT-BR, com chaves preparadas; a localização é do DEV-009.

## 10. Pendências

- **Resolvidas:** R-DEV005-01 (nome) e R-DEV005-03 (igualdade exata e cópia defensiva).
- **Novas, não implementadas:**
  - **R-DEV006-01:** consulta somente leitura de nomes do catálogo após a criação, para a tela ou o painel mostrarem nomes de uma carreira restaurada (DEV-007).
  - **R-DEV006-02:** integridade do snapshot contra edição coerente de identidade (DEV-008).
- **Preservadas:**
  - R-DEV005-02, R02 e R-DEV004-06 (DEV-008);
  - P01–P06 (DEV-010);
  - R06/R07;
  - R-DEV003-01 a 04;
  - R-DEV004-01 a 05.

## 11. Arquivos

**Novos:**

- `core/domain/career/{career_creation, team_name_policy, color_advice}.gd` e `core/domain/values/exact_compare.gd`;
- `ui/screens/team_creation/{team_creation_screen, team_creation_text, identity_preview}.gd`;
- `tests/fixtures/team_creation_preview/{team_creation_preview.gd, .tscn}` e `tests/fixtures/career/probe_random_source.gd` (ampliada);
- 8 arquivos `test_dev006_*`;
- `tools/capture_team_creation.sh`;
- 10 capturas e este relatório.

**Alterados:**

- `core/domain/career/{career_state, career_catalog, career_snapshot}.gd`;
- `core/application/{application_session.gd, career/career_handlers.gd, career/career_session.gd}`;
- 4 testes do DEV-005 (§5) e a fixture `career_fixtures.gd`;
- `docs/ESTADO-DA-CARREIRA.md`, `docs/CONTRATOS-TECNICOS.md` e `docs/REFERENCIAS-EXTERNAS.md`;
- os READMEs de `core/`, `ui/` e `tools/`.

**Não alterados:** GDD, catálogos e dados, boot, paleta, presets, workflow, TEC-001 e LABs.
