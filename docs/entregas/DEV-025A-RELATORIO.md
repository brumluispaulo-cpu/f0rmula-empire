# DEV-025A — Relatório de entrega: 41 equipes rivais

Status: **aguardando auditoria (FEM-CCH)** | Alvo: v0.2.0 | Data: 27/12/2026
Branch: `dev/025a-rivais` | Base: `main` @ `762e878`, com a `main` @ `17943c8` (DEV-027A parte 2) @ `bdbc3cd` (DEV-030A) e @ `4397127` (DEV-027B, OPS-CI-03) mescladas | Executor: FEM-CCD (Code 1)
Autorização: criador, 26/12/2026 23:22 | Especificação: [DEV-025A.md](DEV-025A.md) rev. 1.1
Contratos: [CONTRATOS-TECNICOS.md §21](../CONTRATOS-TECNICOS.md), [ESTADO-DA-CARREIRA.md §17](../ESTADO-DA-CARREIRA.md), [SALVAMENTOS.md §6](../SALVAMENTOS.md), [CATALOGOS.md §4.5](../CATALOGOS.md)

## 1. Resultado

Ao criar a equipe, o jogador passa a dividir o mundo com 41 rivais: 15 na Bronze, 14 na Silver e 12 na Gold. Elas têm 2.072 funcionários, 164 pilotos, instalações, investidor e sete patrocínios cada. Pagam salário e manutenção e recebem patrocínio com as mesmas regras puras do jogador, sem parar o turno. Ainda não decidem nada: isso é da DEV-025B.

Uma temporada inteira roda com todas em dia, reproduzível, e o jogador fica igual ao de uma carreira sem rivais, exceto os números dos IDs.

Tempos em contêiner Linux, sem tela, com o mundo completo:

| Operação | Meta | Medido |
| --- | ---: | ---: |
| Criar a equipe | 3 s | **2,0 s** |
| Virar o dia 1 | 1 s | **0,6 a 0,8 s** |
| Salvar | 2 s | **1,1 a 1,6 s** |
| Carregar | 3 s | **1,1 a 1,5 s** |
| Abrir save adulterado, com as duas seções perto do teto | 5 s | **3,1 s** |
| Memória do processo de teste | 600 MB | **354 a 426 MB** |

O save ocupa 0,26 MB. O aparelho real fica para a DEV-026B.

**Pontos para o criador e a auditoria:**

1. **Mundo real somado ao sintético da DEV-026A passa da meta de salvar.** O caso pesado da DEV-026A já simulava 42 equipes. Com as 41 reais por cima (10,1 MB), salvar levou 2,24 s e o primeiro salvamento 2,27 s, para uma meta de 2 s. Como contava as mesmas equipes duas vezes, tirei as reais do mundo sintético, e o mundo real é medido à parte, na tabela acima. É uma mudança de medição, e a auditoria deve dizer se concorda.
2. **A suíte ficou mais lenta** (§6).
3. **Nada foi medido em aparelho** (DEV-026B).

## 2. O que mudou

| | Mudança | Onde |
| --- | --- | --- |
| §4.1 | Catálogo 2.7.0, com `rival_teams` (41), `management_profiles` (6) e `rival_world_rules` (1), da CONT-003, sem alteração de valor | `data/catalogs/v2/`, `catalog_schema.gd`, `catalog_set_validator.gd`, `catalog_content_rules.gd`, ferramentas do PCK e do Android |
| §4.2 a §4.7 | Geração, razão resumido, folha por classe e ligação às regras do jogador | `core/domain/rivals/` (novo) |
| §4.2, §4.9 | Módulo `rivals`, sem comandos | `modules/rivals/` (novo), `production_modules.gd`, `calendar_module.gd` |
| §4.3 | `people` na versão 4: contrato com equipe, vagas e elenco por equipe; consultas do jogador filtradas | `people_section.gd`, `team_people.gd`, `people_module.gd`, `people_queries.gd` |
| §4.4 | Nome de rival recusado ao criar | `career_creation.gd`, `career_catalog.gd`, textos em `pt_br.gd` e `en.gd` |
| §4.8 | Teto de 300 mil valores só em `people` e `rivals`; conferência resumida de patrocínios e instalações | `snapshot_limits.gd`, `commercial_section.gd`, `facilities_section.gd` |
| §4.9 | Lista fechada de consultas internas | `career_session.gd`, `module_registry.gd` |

Nada mudou em `simulation/`, `application_session.gd`, `module_transaction.gd` nem nos sorteios do mercado e das ofertas.

## 3. Onde a especificação deixava margem

- **Seção `people` que não mudou** não é conferida de novo quando só o dia avança (`PeopleSection.still_valid`). Sem isso, a virada do dia 1 ficava entre 1,1 e 1,4 s, acima da meta. A regra lista o que a conferência lê do estado-base e volta à conferência inteira se algo disso mudar para pior.
- **Pessoa de rival em `people:hiring`** é omitida, como quem não existe. Função e salário pedido diriam a faixa e o salário dela. Por isso a proposta a ela é recusada com `person_not_found`, e não `person_unavailable`.
- **Potencial estimado** dos pilotos das rivais não sai em `rivals:team`: a §4.9 lista "potencial" entre o que nunca sai.
- **Transmissão no nascimento** entra no ato, porque o calendário recusaria um vencimento marcado para o próprio instante.

## 4. Aceite

| ID | Situação | Prova |
| --- | --- | --- |
| A01 | Atendido | T01, `test_dev012_t04_golden`; adaptações na §5 |
| A02 | Atendido | T02: quadro por perfil igual ao da §4.4 |
| A03 | Atendido | T07: mercado, ofertas, dinheiro e pessoas do jogador iguais em janeiro e em 31/12 |
| A04 | Atendido | T03, T07, T10, T14 |
| A05 | Atendido | T06: nove contratados e sete patrocínios, de fevereiro a dezembro |
| A06 | Atendido | T07 |
| A07 | Atendido | T04 |
| A08 | Atendido | T05, T11 |
| A09 | Atendido | T07, T09, `test_dev026a_t04_real_files` (todos os saves antigos, em produção) |
| A10 | Atendido | T12: 5.122 funcionários, com `people` abaixo do teto, salva e reabre |
| A11 | Atendido | T10 |
| A12 | Atendido | T11 |
| A13 | Atendido, com ressalva | T12 e §6 |
| A14 | Atendido | T14: 2.154 adulterações com a mesma resposta das cópias congeladas |
| A15 | Atendido | T15 |

## 5. Testes

**Novos:** 57 testes em 13 arquivos `test_dev025a_t*` (T08 junto do T06, T13 junto do T12).

**Adaptados (§6.1):**

| O que mudou | Arquivos |
| --- | --- |
| Catálogo 2.7.0, 35 catálogos e 354 registros | `test_dev004_c03`, `c04`, `t02`, `t04`, `t08`, `t09`, `test_dev005_t02`, `t05`, `t07`, `test_dev006_t08`, `test_dev011_t15`, `test_dev012_t03`, `t04`, `t08`, `t11`, `test_dev017_t09`, `test_dev018_t07`, `test_dev020_t08`, `test_dev022_t08`, `test_dev023_t08` |
| Ordem dos módulos, com `rivals` antes de `calendar` | `test_dev011_t02`, `test_dev013_t02`, `test_dev018_t05` |
| `people` na versão 4 e seção `rivals` nas conversões | `test_dev013_turns`, `test_dev014_t09`, `test_dev015_t07`, `test_dev020_t08`, `test_dev021c_t08`, `test_dev022_t08`, `test_dev023_t08` |
| Contrato com `teamId` | `test_dev020_t08`, `test_dev020_t09`, `test_dev022_t08` |
| Pessoas e IDs das rivais nas contagens | `test_dev007_t04_t06`, `test_dev020_t08`, `test_dev022_t08` |
| Investidor sintético que tornava uma rival incapaz de pagar a abertura | `test_dev006_t05` |
| Exceção escrita: os 41 nomes não entram em `career:get_catalog_names` (§4.11) | `test_dev027a_t08` |
| A folha agregada já tem quem a use, só nas rivais | `test_perf025_t05` |
| `rivals` deixou de ser um requisitante desconhecido | `test_dev026a_t07` |
| Contrato com `teamId` nos casos escritos à mão | `test_dev021c_t10` |
| Módulos e catálogos novos nas listas exatas de arquivos | `test_t11_scope_regression`, `test_dev012_t01_t02` |
| Data adiantada à mão: as rivais ficam por nascer, senão as parcelas delas ficariam no passado | `test_sec020_a` |
| Mundo sintético da DEV-026A sem as 41 reais, que contariam as mesmas equipes duas vezes (o mundo real é medido no T12) | `tools/diagnostics/save_world.gd`, usado por `test_dev026a_t09` |
| Laboratório sem o módulo `rivals`, para os testes que não o registram | `people_lab.gd` |

Nenhum teste foi removido, pulado ou afrouxado.

**Mutações:** as 31 da especificação e mais 4 minhas. A M3 escapou na primeira rodada; o teste `test_own_stream` foi criado e a detecta. A M27 (multa antes da troca da folha) depende da ordem de quem chama, que só existirá na DEV-025B: `test_replace_before_the_fee` executa as duas ordens e exige que a invertida seja recusada. As demais foram detectadas. As 4 extras: `people` sempre tratada como já conferida, folha sem conferência, caixa sem conferência, e pessoa de rival visível em `people:hiring`.

## 6. Suíte e tempo

Suíte completa em `51a3356` (Godot 4.7.2 oficial, um processo). Depois dele só mudou documento; a linha do último commit está no PR.

`[tests] RESUMO: 225 arquivos, 1285 testes, 1285 aprovados, 0 falhos, 34231 asserções, 0 erros fora de testes, 0 avisos`

| | Antes (`762e878`) | Depois (`51a3356`) |
| --- | ---: | ---: |
| `tools/run_tests.sh` inteiro | 980 s | **2.270 s** |

As duas rodaram ao mesmo tempo, no mesmo contêiner. O tempo **passa do limite de 1.200 s** da etapa de testes: com o limite padrão, `tools/run_tests.sh` é cortado antes do fim. Aqui rodou com `RUN_TIMEOUT_TESTS=5400`, sem reduzir verificação nem mudar o padrão. O aumento vem sobretudo de testes antigos que gravam e abrem muitas carreiras, agora com o mundo inteiro: `test_dev011_t17` foi de 30 para 276 s, `test_dev026a_t07` de 42 para 141 s, `test_refac011_t02` de 23 para 91 s e `test_sec020_a` de 23 para 79 s.

**PEND-025A-10:** o limite padrão de `RUN_TIMEOUT_TESTS` passou a 3.600 s, pelo parecer do PR nº 202 (C2, §9). Fica para depois dividir a etapa em quatro processos, com os testes de tempo sozinhos, porque falham sob carga.

## 7. Revisão complementar

- **CCGS 1.3.0:** nenhum arquivo do pacote lido; o zip não está disponível nesta sessão (limitação registrada).
- **`code-review` do Claude Code**, sobre `762e878...71a0985`: um achado, corrigido. `people:hiring` e `market:quote` respondiam por pessoa contratada por rival, com o salário pedido, que revela a faixa. Agora a resposta é a de quem não existe, com teste no T11.
- **Revisão própria** nos eixos `code-review`, `security-audit`, `perf-profile`, `localize`, `godot-gdscript-specialist` e `engine-reference/godot`:
  - desempenho: a conferência repetida de `people` na virada do dia 1 (§3);
  - teste: o save adulterado era medido pelo caminho antigo, em JSON; passou a ser medido abrindo o arquivo do slot;
  - teste: uma comparação de `market:quote` passava por erro de parâmetro nos dois lados; agora exige `person_not_found`.

## 8. Limites e pendências

- **Limite da conciliação (N2):** valor movido entre dois patrocínios da mesma rival, com a soma mantida, é aceito. Está num teste.
- **PEND-025A-01** encerrada: a DEV-023+024 entrou antes, e a migração partiu dela.
- **PEND-025A-02 a 08:** continuam, para a DEV-025B ou a virada (Q02).
- **PEND-025A-09 (nova):** o `market` guarda a última resposta por pessoa e, ao abrir, exige que ela exista em `people:hiring`. Quando a DEV-025B deixar uma rival contratar quem já respondeu ao jogador, essa pessoa some da consulta, e o save seria recusado. A DEV-025B precisa tratar isso.
- **PEND-025A-10 (nova):** dividir a etapa de testes em processos (§6). O limite padrão já é de 3.600 s.
- **PEND-025A-11 (nova):** criar a equipe tem pouca folga para a meta de 3 s numa máquina lenta (§9). Reduzir exige mexer no núcleo; medir em aparelho na DEV-026B antes.
- **PEND-PERF025-05** resolvida pelos tetos por seção.

## 9. Resposta ao parecer do Code 4 (PR nº 202, 30/12/2026)

| Item | O que mudou | Prova |
| --- | --- | --- |
| **B1** | `loans` que não seja uma lista vazia é recusado com `rival_loans_not_supported`. Antes, `null` ou número interrompia a conferência, e o resto dela não rodava | T10: lista com item, `null`, número, `true` e `{}`; e, abrindo o save, `null` junto com `nextOffersAt` marcado |
| **C1** | Obrigação de rival só com os pedintes da §4.6: a folha da própria equipe, por classe, ou a manutenção de uma instalação dela. O resto é recusado com `rival_obligation_unknown`. A DEV-025B amplia a lista quando houver multa de rescisão | T10: pedinte inexistente ou trocado, instalação inexistente ou de outra rival, chave de outra equipe e tipo que a rival não usa; e abrindo o save |
| **C2** | `RUN_TIMEOUT_TESTS` passa a 3.600 s por padrão | `tools/run_tests.sh`, `CONTRATOS-TECNICOS.md` |

**Mescla da `main` @ `17943c8`:** conflito só no registro de uso, com todas as linhas mantidas. A tabela de motivos da DEV-027A ganhou os códigos desta entrega. São todos técnicos, sem texto para o jogador.

**Mescla da `main` @ `bdbc3cd`:** conflitos em `people_module.gd`, `CONTRATOS-TECNICOS.md` (as rivais passaram a §21) e no registro de uso, mantendo os dois lados. A consulta `people:identify`, que veio com a DEV-030A, também passa a omitir pessoa contratada por rival, como a DEV-025B §4 supõe; conferido no T11.

**Meta de criar a equipe, com pouca folga.** Na primeira suíte depois do parecer (`9c3633b`), `test_goals` foi o único reprovado: criar levou 3,9 s, para a meta de 3 s. Isolado, o mesmo commit fez 2,8 s. O commit já auditado (`ef562b2`), medido na mesma máquina e na mesma hora, fez de 2,7 a 4,0 s; em 27/12 tinha feito 2,0 s. A diferença é da máquina, e não desta correção. Meta e teste não mudaram. Da criação, cerca de 0,8 s é a geração das rivais, e o resto são conferências e cópias do núcleo, boa parte em `module_transaction.gd`, que a especificação proíbe alterar. Fica como **PEND-025A-11**.

**Mutações:** 4 novas (tipo de `loans`, pedinte, instalação e chave da folha), todas detectadas no T10.

## 10. Correções pedidas pela FEM-CCH (PR nº 202, 31/12/2026)

1. **`main` @ `4397127` mesclada**, sem rebase nem force-push e sem conflito. Traz a DEV-027B e o limite de 120 minutos do workflow.
2. **`tests/fixtures/ui/company_app.gd`:** o `people` do laboratório usa `P.alone`, como em `people_lab.gd`, porque esse registro não tem `rivals`.
3. **`tools/android/tests/test_android_tools.sh`:** 36 catálogos ausentes, e não 33, com os três novos.
4. **`test_dev030a_t12_performance::test_steps_cost_the_same`, decisão do criador (opção A, 31/12/2026):** o avanço em passos passa com até 10% **ou** até 25 ms acima de `advance`, nos três meses simulados. Os 10%, os três meses, as medições e a conferência do razão não mudaram. O avanço ficou mais rápido com esta entrega, e o custo quase fixo da fotografia do resumo pesa mais na proporção. Se o GitHub medir acima de 25 ms, o valor não sobe: volta ao criador.

Resultado do CI: no PR.
