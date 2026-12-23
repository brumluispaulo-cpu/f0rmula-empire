# DEV-011 — Relatório de entrega: Base modular

Status: **aguardando auditoria (FEM-CCH)** | Alvo: v0.2.0 | Data: 23/12/2026
Branch: `dev/011-base-modular` | Base: `main` @ `4f55a78` | Executor: FEM-CCD (Claude Code)
Especificação: [DEV-011 rev. 1.4](DEV-011.md) | Autorização: criador, 23/12/2026 08:31
Contratos: [CONTRATOS-TECNICOS.md §12](../CONTRATOS-TECNICOS.md) e [SALVAMENTOS.md §6](../SALVAMENTOS.md)

## 1. Resultado

O núcleo aceita módulos de jogo com seção própria no save, comandos, eventos e consultas, tudo dentro da transação atômica que já existia. O save passa ao snapshot v3, com a prova da criação separada do estado corrente. A lista de módulos de produção está vazia: para o jogador, nada muda na tela. A única diferença visível é o aviso de "versão anterior carregada" ao abrir um save da 0.1.x.

| Verificação (`tools/run_tests.sh`) | Início (`4f55a78`) | Fim |
| --- | --- | --- |
| Arquivos de teste | 83 | 98 |
| Testes | 508, todos aprovados | 580, todos aprovados |
| Asserções | 11.066 | 12.413 |
| Erros fora de testes / avisos | 0 / 0 | 0 / 0 |
| Smoke, catálogos, PCK dos dois presets e controle negativo | SUCESSO | SUCESSO |

Os 508 testes da base continuam na suíte com o mesmo nome (comparação das duas listas); 72 são novos. O SHA final e o CI ficam registrados no PR.

**Sete expectativas adaptadas**, exatamente as previstas na NT-011-012 §7.1: versão 3 no lugar da 2, versão futura 4 no lugar da 3 e montagem dos envelopes v1 pelo auxiliar `tests/fixtures/modules/legacy_snapshots.gd`. Nenhuma recusa foi retirada; a de "campo ausente" passou a cobrir v2 e v3.

## 2. O que foi feito

| Requisito | Onde |
| --- | --- |
| §5.1 Descritor e registro | `core/contracts/module_descriptor.gd`, `core/application/module_registry.gd` |
| §5.2 Prova, estado corrente e responsáveis por campo (TD-01, TD-02) | `core/domain/career/career_state.gd`, `career_catalog.gd` (só `categoryIds`) |
| §5.3 a §5.6 Comandos, `baseOps`, eventos e `ask` | `core/application/module_transaction.gd`, `application_session.gd`, `career/career_handlers.gd`, `core/contracts/domain_event.gd` |
| §5.7 Data e porta de tempo | `core/domain/time/sim_date.gd`, `core/contracts/ports/time_port.gd`, `core/application/career/career_state_time_source.gd` |
| §5.8 Snapshot v3, migração e ordem de restauração | `core/domain/career/snapshot_migrations.gd`, `career_snapshot.gd`, `career/career_session.gd`, `ui/composition/career_composition.gd` |
| §5.8 Proteção das cópias e aviso de conversão | `persistence/saves/local_slot_store.gd`, `ui/composition/save_coordinator.gd` |
| §5.10 Regra de plataforma | `tools/dependency_checker.gd` |
| Lista de produção vazia | `ui/composition/production_modules.gd` |

Nenhum arquivo da §4.2 foi alterado (conferido com `git diff --name-only`). Fora da lista da §4.1, só `docs/REFERENCIAS-EXTERNAS.md`, pela linha de registro que o CLAUDE.md exige.

**Não implementado:** fragmentos de localização (§5.9, A12, T12), porque a DP-03 segue aberta.

## 3. Aceite

| ID | Situação | Evidência |
| --- | --- | --- |
| A01 | Atendido | §1 |
| A02 | Atendido | T07, T15: quatro arquivos gravados de fato pelo código da `main` `4f55a78` |
| A03 | Atendido | T07 `test_section_migration` |
| A04 | Atendido | T02 |
| A05 | Atendido | T05: dez pontos de falha, comparando estado, seções, sequência e RNG |
| A06 | Atendido | T09: 200 comandos, bytes iguais, com save e carga no meio |
| A07 | Atendido | T06, T13 |
| A08 | Atendido | T07, T08, T17: bytes comparados |
| A09 | Atendido | T10 |
| A10 | Atendido | T02 `test_production_list_is_empty`; telas sem alteração |
| A11 | Atendido | T05 `test_team_created_event` |
| A12 | **Não aplicável por ora** | DP-03 aberta |
| A13 | Relatório pronto; CI no PR | — |
| A14 | Atendido | T13, T14, T16, com responsáveis fictícios |
| A15 | Atendido | T15, T17 |

## 4. Mutações

Cada mutação foi aplicada numa cópia fora do repositório, rodando os 72 testes da DEV-011. A cópia sem mutação passou inteira. Todas foram detectadas.

| Mutação | Testes que falharam |
| --- | --- |
| **M1** assinantes fora da ordem canônica | T05 `fifo_and_canonical_order` |
| **M2** RNG não restaurado quando um assinante falha | T05 `failure_at_each_stage_rolls_back`, `failed_rollback_blocks_session`; T09 |
| **M3** seção desconhecida aceita | T07 `unknown_future_and_missing`; T08 `incompatible_sections_preserved`; T17 `sections_before_base` |
| **M4** `modules` em ordem de inserção | T07 `sections_sorted_whatever_the_order` |
| **M5** `modules` fora da regra de plataforma | T10, dois testes |
| **M6** módulo devolve o estado-base | T05 `failure_at_each_stage_rolls_back`; T06 `module_cannot_return_base_or_other_section` |
| **T15** base congelada na abertura | 11 testes de T07, T09, T13, T14 e T16 |
| **T15** origem falsa aceita | T16, dois testes |
| Base validada antes das seções | T17 `sections_before_base` |
| Custo sem débito aceito | T14 `work_without_responsible_is_not_confirmed` |
| Erro interno classificado como corrompido | T17, dois testes |
| Autor do pedido não conferido | T13, dois testes |
| Aviso de conversão só pelo schema | T15 `notice_per_axis` |
| Alocação de ID sem permissão | T14 `id_allocation_permission` |

## 5. Medições

**DP-04, `MAX_EVENTS_PER_COMMAND`: proposta de 1024, para decisão na auditoria.** Mediana de cinco execuções, sem interface, no contêiner da sessão:

| Eventos no comando | Sem assinante | 1 assinante | 5 assinantes |
| --- | --- | --- | --- |
| 0 | 2,8 ms | 2,9 ms | 3,1 ms |
| 64 | 5,9 ms | 10,3 ms | 27,5 ms |
| 256 | 14,9 ms | 32,5 ms | 100,5 ms |
| 1024 | 52,9 ms | 123,6 ms | 395,5 ms |

O custo cresce em linha reta, perto de 0,07 ms por entrega a um assinante. O limite só interrompe uma cascata sem fim: ela para em menos de meio segundo aqui. Em aparelho Android não foi medido.

**Prova da criação:** 2.653 → 5.164 bytes lógicos numa equipe sem centros opcionais e 5.212 → 10.282 com os sete, antes da compressão. Custo único por carreira.

## 6. Decisões de implementação a conferir

A especificação deixava estes pontos abertos, ou o código exigiu escolher:

1. **Custo exige débito.** Um pedido com `costCents` maior que zero só é confirmado se, na mesma transação, houver `post_ledger` de mesmo valor e referência. É como a "recusa de débito desfaz a obra" (§5.2.1) fica garantida pela sessão, e não pela boa conduta do módulo.
2. **ID previsto pelo módulo.** O módulo calcula o próximo ID com o alocador e pede `allocate_id`; a sessão recusa ID não alocado. Assim o retorno do módulo continua sendo dado simples.
3. **Referência de lançamento** restrita a investidor, equipe ou instalação já alocada. A DEV-014 poderá precisar ampliar.
4. **Módulo sem `initialSection` numa carreira nova** começa com a seção `{}`. Sem isso o próprio save sairia incompatível.
5. **Seção que o migrador do módulo converteu para algo inválido** é defeito do módulo: a cópia é preservada, não tratada como corrompida.
6. **Conflito com tipos `career:*`** é conferido antes da regra de namespace, para devolver `CONFLICT` como pede a §5.1.
7. **`SimDate` é a fonte única** da tabela de dias por mês; `CareerState.DAYS_IN_MONTH` aponta para ela.
8. **`advance_date` aceita a mesma data** e recusa data anterior.
9. **`at` do evento** é a data depois dos pedidos do emissor.
10. **DP-06:** `career.team_created` já é emitido nesta entrega, como proposto.

## 7. Revisão complementar

**Limitação:** o zip CCGS 1.3.0 não está no contêiner nem foi encontrado no Drive. Nenhum arquivo do pacote foi lido; portanto `code-review`, `godot-gdscript-specialist` e `engine-reference/godot` **não foram usados como pedido**. Fiz revisão própria nos mesmos eixos, com a documentação oficial do Godot 4.7 (`Dictionary`, `Callable`, `Array`, `JavaClassWrapper`, `JNISingleton`).

Problemas encontrados e corrigidos antes do PR:

| Problema | Correção |
| --- | --- |
| Catálogo defeituoso do próprio aplicativo saía como `INVALID_STATE`, e o slot trataria um save íntegro como corrompido, logo substituível | `CareerSession.restore` devolve `INTERNAL_ERROR` `catalog_unavailable`; teste em T17 |
| A validação da fase escondia o motivo `unsupported_phase`, que protege a cópia | A conferência da prova só vale no rascunho |
| Retorno de módulo com chave não textual causava erro de script | Tipo da chave conferido antes; teste em T06 |

A revisão não substitui a auditoria.

## 8. Limitações e pendências

- **Sem teste em aparelho.** Nada foi medido em Android; não houve APK.
- **Módulos fictícios.** TD-01 e TD-02 estão demonstrados com responsáveis de teste. Em produção nenhum campo evolui até existir o módulo dele.
- **TD-04 continua aberta** (D3): a visão geral e o cartão do slot ainda não foram preparados para categoria ou lançamento novos.
- **DP-03 aberta:** sem ela, A12 e T12 não existem.

| ID | Pendência para o criador | Proposta |
| --- | --- | --- |
| PEND-DEV011-01 | `docs/ESTADO-DA-CARREIRA.md` ainda descreve o snapshot v2 e não está na lista da §4.1 | Autorizar a atualização documental |
| PEND-DEV011-02 | `career_state.gd` chegou a 625 linhas, porque a §4.1 não previa arquivo novo para a validação do estado corrente | Autorizar a separação em arquivo próprio, sem mudar comportamento |
