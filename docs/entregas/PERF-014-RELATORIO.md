# PERF-014 — Relatório de entrega: razão compartilhado, antes da DEV-014

Status: **aguardando auditoria (FEM-CCH)** | Alvo: v0.2.0 | Data: 24/12/2026
Branch: `dev/perf-014` | Base: `main` @ `75f3831` | Executor: FEM-CCD (Claude Code)
Autorização: criador, 24/12/2026, em resposta ao parecer AUD-DEV-014 (B6, PR nº 139) | Trata: PEND-PERF011-01 ([PERF-011-RELATORIO](PERF-011-RELATORIO.md))
Contrato: [CONTRATOS-TECNICOS.md §12.3](../CONTRATOS-TECNICOS.md)

## 1. Resultado

Um turno de 72 h com 9 passos, 5.000 lançamentos no razão e 500 obrigações guardadas cai de **1,5–1,9 s para cerca de 0,5 s**, abaixo da meta de 1.000 ms. Regras, erros, valores e formato do save não mudam.

| Verificação | Início (`75f3831`) | Fim |
| --- | --- | --- |
| Arquivos de teste | 111 | 112 |
| Testes | 671, todos aprovados | 675, todos aprovados |
| Asserções | 18.602 | 18.645 |
| Erros fora de testes / avisos | 0 / 0 | 0 / 0 |

O início é o do CI da PERF-011. Nenhum teste existente foi alterado.

## 2. O que mudou

Cada módulo, consulta e validação recebia uma cópia de todos os lançamentos, a cada passo. Desde a PERF-011 eles já são travados contra escrita no estado confirmado. Agora são **entregues por referência**, somente leitura.

| Mudança | Onde |
| --- | --- |
| Visão do estado-base: tudo cópia livre, menos os lançamentos já travados | `CareerSnapshot.career_view` |
| Usada no `ctx`, nas consultas, em `validateSection` e no `state` de `execute` | `module_transaction.gd`, `career_snapshot.gd` |
| Lançamento novo nasce travado; a lista só é copiada quando recebe um | `career_handlers.gd` (`_post_ledger`, `lock_ledger`) |

**Diferença em relação ao que foi recomendado.** O parecer sugeria entregar o razão só a quem pedisse. Compartilhar dá o mesmo ganho sem que o módulo precise declarar nada, e ninguém deixa de receber o razão. Muda menos o contrato.

## 3. Mudança de contrato

Uma só: quem **escrevia dentro de um lançamento** recebido passa a ter erro do motor, em vez de alterar a própria cópia. A lista continua livre (acrescentar, limpar, ordenar). Nenhum código de produção ou teste existente fazia isso. `career:get_state` e `capture_snapshot` devolvem tudo livre, como antes. Está em `CONTRATOS-TECNICOS.md` §12.2 e §12.3 e em `modules/README.md`.

## 4. Provas

`test_perf014_t01_shared_ledger` (novo):

1. **Mesmos bytes** da cópia congelada da PERF-011, depois de cada um de 12 comandos: lançamentos na própria criação, em lote, em cascata, recusados no meio do lote, depois de lançar, por estouro e na validação da seção, que lê o razão.
2. **Isolamento:** tudo o que módulos, validadores, consulta e resultado receberam é adulterado depois; o estado confirmado não muda, e nenhum lançamento livre é o confirmado.
3. **Lista ainda aberta** (carga e estado novo) é copiada inteira e não é travada.
4. **Desempenho:** 5.000 lançamentos, 500 itens na seção, 9 passos, com reprovação acima de 1.000 ms.

`test_perf011_t01` e `t02` passam sem alteração.

**Mutações**, em cópia descartável, sobre 22 testes. Controle: 22 de 22. As 13 são detectadas: lista sem cópia; lançamento novo destravado; lista aberta compartilhada; lançar na lista confirmada; lista que não volta às finanças; finanças compartilhadas; equipe e instalações compartilhadas; validador, resultado e módulo recebendo o original (três); finanças do trabalho iguais às confirmadas; lista que nunca volta a travar; tudo copiado. A penúltima só é pega pelo teste de tempo, porque não altera resultado.

## 5. Tempos

Headless, contêiner da sessão, `main` e entrega intercaladas. O snapshot final tem o mesmo SHA-256 nas duas versões em todos os casos.

**Protótipo do `economy`** usado no parecer, com 500 obrigações, das quais 420 vencem no turno:

| Razão | Passos | Turno antes | Turno depois | Um lançamento antes → depois |
| --- | ---: | ---: | ---: | ---: |
| 1.000 | 9 | 561 ms | 313 a 375 ms | 26 → 9–10 ms |
| 5.000 | 9 | 1.461 a 1.928 ms | **457 a 509 ms** | 93–129 → 13–17 ms |
| Só a abertura | 47 | 1.423 ms | 1.365 a 1.436 ms | 14 → 11 ms |
| 5.000 | 47 | 8.653 ms | **1.927 ms** | 160 → 14–16 ms |

**Cenários da DEV-013**, pior turno:

| Cenário | Antes | Depois |
| --- | --- | --- |
| Espalhada (2 rodadas) | 213 a 229 ms | 88 a 132 ms |
| Dia 1 de cada mês (2) | 65 a 74 ms | 36 a 37 ms |
| Itens nas seções (5) | 691 a 850 ms | 627 a 964 ms |

O terceiro não depende do razão: a diferença é a oscilação da máquina, que hoje estava lenta (452 a 542 ms na PERF-011). A margem até a meta fica pequena neste contêiner; no CI, o mesmo cenário mediu 234 e 326 ms nas execuções da REFAC-011.

## 6. O que esta entrega não resolve

O custo de **guardar muitas obrigações na seção** continua, e agora é o que domina: com 500 delas, cerca de 30 a 40 ms por passo. Por isso 47 passos no mesmo turno ainda passam da meta (1,4 a 1,9 s), mesmo com o razão pequeno. A causa é a lista única: mudar uma obrigação faz a lista inteira ser copiada, comparada e conferida.

Para a rev. 1.2 da DEV-014, recomendo:

- fixar na §4.8 o turno de **9 passos** com 5.000 lançamentos e 500 obrigações, que cabe na meta com folga para o validador real, ausente no protótipo;
- remover a obrigação paga (A2 do parecer) e agregar a folha por fase, para a seção ficar pequena;
- se 500 for realista, separar as obrigações por mês em campos de primeiro nível, porque o núcleo só confere o campo que mudou. Não medi essa forma.

## 7. Revisão complementar

CCGS 1.3.0: nenhum arquivo do pacote lido, porque o zip está indisponível nesta sessão (limitação registrada). Revisão própria nos eixos do CLAUDE.md:

| Eixo | Resultado |
| --- | --- |
| `code-review` | A primeira versão conferia lançamento por lançamento a cada visão e ainda crescia com o razão (916 ms em 47 passos com 47 obrigações); trocada pela trava da lista (387 ms) |
| `godot-gdscript-specialist` | Função pura no domínio, sem estado novo fora da transação, tipos explícitos |
| `engine-reference/godot` | Provados na 4.7.2: `duplicate()` raso de lista travada nasce livre e mantém os mesmos lançamentos; `duplicate(true)` devolve tudo livre |

## 8. Limitações e pendências

- Tempos só headless, no contêiner. Nenhum APK foi gerado.
- Entrega independente da REFAC-011 (PR nº 140): nenhum arquivo de código em comum. Só a linha de `REFERENCIAS-EXTERNAS.md` pode conflitar, e basta manter as duas.

| ID | Achado | Proposta |
| --- | --- | --- |
| PEND-PERF011-01 | Custo por lançamento guardado | **Tratada** |
| PEND-PERF014-01 | Custo por item guardado numa lista única da seção (§6) | Resolver na forma da seção da DEV-014; mexer no núcleo só se a medição real exigir |
