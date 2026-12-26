# PERF-025 — Relatório de entrega: núcleo e saves para o mundo de 42 equipes

Status: **aguardando auditoria (FEM-CCH)** | Alvo: v0.2.0 | Data: 25/12/2026
Branch: `dev/perf-025` | Base: `main` @ `002ed1b` | Executor: FEM-CCD (Claude Code)
Autorização: criador, 25/12/2026 17:18, DP-01 a DP-03 da [PERF-025-PRE](../analises/PERF-025-PRE.md) | Trata: PEND-PERF019-01, PEND-PERF025-01 e 02
Contrato: [CONTRATOS-TECNICOS.md §12.2 a §12.4 e §16.1](../CONTRATOS-TECNICOS.md), [SALVAMENTOS.md §4](../SALVAMENTOS.md)

## 1. Resultado

Medido em contêiner Linux, sem tela, com o jogo de hoje:

| | Antes | Depois |
| --- | ---: | ---: |
| Turno de 9 passos com 14 obras (DEV-018) | 549 a 691 ms | **208 a 222 ms** |
| Turno de 9 passos com 20 empréstimos (DEV-017) | 457 ms | **158 ms** |
| Salvar, 3 cópias no slot | 803 ms | **68 ms** |
| Carregar, 3 cópias | 523 ms | **58 ms**; 135 ms na primeira vez após abrir o jogo |
| Listar os slots | 528 ms | **1 ms** depois da primeira vez |

Com o mundo de 42 equipes (§5), virar o mês cabe na meta de 3 s. **Salvar ainda não cabe na de 2 s:** 3,3 a 4,9 s no volume médio com folha agregada. O maior custo que sobra é o codificador do save, que só muda com a DP-04.

Regras, valores e formato do save não mudam: os turnos dão o mesmo snapshot e o arquivo gravado é o mesmo, byte a byte (§4).

**Três pontos para o criador e a auditoria:**

1. **O teto de 100.000 valores por seção da SEC-020-A não comporta as rivais** numa seção única: são 111 mil no volume enxuto e 198 mil no médio, já com folha agregada. Decidido pela D04 do [LEV-025](../analises/LEV-025.md): 300 mil em `people` e em `rivals`, 100 mil nas demais, na DEV-025A (PEND-PERF025-05).
2. **O primeiro salvamento depois de abrir o jogo é mais lento que os seguintes**, porque confere as cópias antigas do slot: 0,3 s hoje e 8 a 13 s no volume médio (PEND-PERF025-06).
3. **Uma cópia antiga íntegra, mas recusada pela validação, não aparece mais ao listar** (§3). É a consequência prevista na PERF-025-PRE. A **incompatível** continua protegida: gravar é recusado, e ela fica intacta. A **inválida** conta como corrompida e é substituída na gravação, como já era antes.

## 2. O que mudou

| | Mudança | Onde |
| --- | --- | --- |
| P1 | O módulo recebe a seção rasa e devolve só o que altera. O que volta sendo o mesmo objeto não é copiado, comparado nem conferido | `module_transaction.gd`, `section_merge.gd` (novo) |
| P2 | O validador lê a própria seção, travada, sem cópia | `career_snapshot.gd` |
| P3, P5 | O validador recebe também o último estado aprovado, e o `economy` só confere obrigações, lançamentos e empréstimos que mudaram | `obligations.gd`, `ledger_kinds.gd`, `loans.gd`, `economy_module.gd` |
| P4 | Obrigações ordenadas por uma chave inteira, sem comparador em GDScript | `obligations.gd` |
| S1 | Módulos montados uma vez para os slots, sobre o catálogo aberto uma vez | `career_composition.gd` (`slot_validator`) |
| S2 | Só a cópia usada é decodificada e validada; a já aprovada não se repete; a gravação é conferida byte a byte, com uma decodificação | `local_slot_store.gd`, `save_file_format.gd`, `plain_codec.gd` |
| S4 | "Alterações não salvas" pela sequência confirmada, sem capturar a carreira a cada tela | `save_coordinator.gd` |
| DP-01 | Folha agregada das rivais: um compromisso por classe salarial. Regra pura, **não ligada a módulo** | `payroll_aggregate.gd` (novo) |

S3 (trocar o formato do save, DP-04) **não** foi feito; fica para a DEV-026.

## 3. Mudanças de contrato

**Escrita na seção.** Em comando e assinante, trocar um campo é livre (`section["items"] += [x]`). Escrever dentro dele (`section["items"].append(x)`) é erro do motor e nunca altera o estado. Numa atribuição, o motor interrompe a função **no binário de editor e debug**, onde foi provado; em release isso não foi provado (PEND-PERF025-09). Num método, ele ignora a chamada e **o comando segue sem a mudança**; quem acusa é o erro do motor, que reprova qualquer teste. Nenhum módulo de produção escrevia assim.

**Testes antigos ajustados.** Só a forma de escrever dos módulos fictícios mudou; nenhum valor esperado:

| Arquivo | Ajuste |
| --- | --- |
| `due_modules.gd`, `economy_lab.gd`, `test_dev013_steps`, `test_dev018_t08_capacity_refusal` | `append` e `append_array` num campo viram `+=` |
| `test_perf019_t01_query_section` | O comando troca a lista e o item. Sai a linha em que o validador esvaziava a própria cópia, que deixou de existir |

**Slots.** Listar e carregar conferem cabeçalho e SHA-256 de todas as cópias, e validam só a mais recente; se for recusada, a seguinte. Gravar continua conferindo **todas** as cópias do próprio slot e recusa se houver uma que o jogo não entende (C01); uma inválida é substituída. Nenhum teste de slot anterior precisou mudar.

## 4. Provas

- **Mesmo resultado.** Snapshot com o mesmo hash antes e depois, na base com a DEV-019+020: turno da DEV-020 (`d4aca4803ca6`), folha de 248 pessoas (`754c8a14531b`), 42 equipes com folha agregada (`1fe9d9b27b11`) e por pessoa (`468f4e9058b2`). A comparação com o núcleo congelado da DEV-011, 600 comandos sorteados, continua idêntica (`test_perf011_t01`).
- **T01, escrita:** 1.500 seções sorteadas dão o mesmo que a conferência e a cópia inteiras, com tudo travado. Uma lista que o módulo já entregue travada (um `const`, por exemplo) não escapa da conferência.
- **T02, o que mudou:** 1.500 seções e estados alterados, válidos ou não, dão a mesma resposta (código, motivo e campo) da conferência inteira; 120 listas saem na mesma ordem.
- **T03, slots:** quem é validado em cada operação; bytes trocados no arquivo, na escrita e entre duas leituras; cópias recusadas em cada posição, inclusive a antiga inválida, que é substituída; arquivo idêntico ao do codificador.
- **T04 e T05:** "não salvo" igual à comparação completa, inclusive entre duas sessões de mesma sequência; folha agregada com os mesmos centavos por mês e classe em 40 equipes sorteadas.
- **Com a DEV-019+020 (`ce842f5`):** suíte da mesclagem local, não publicada: 993 de 993 testes.

**Mutações**, em cópias descartáveis: **53 de 54 detectadas**. Na primeira rodada 17 escaparam: 15 levaram a casos novos ou mais fortes, e uma mostrou uma condição redundante, que saiu. A que resta tira a comparação do save decodificado com o original. Com o codificador atual ela nunca difere, então não há teste que a acuse; fica como defesa contra defeito futuro no codificador.

## 5. Tempos

Medições em série, com antes e depois na mesma sessão, salvo onde indicado. O contêiner oscila até 40%.

**Jogo de hoje** (`main` × esta branch, uma rodada dos testes de desempenho; saves, mediana de 3):

| Cenário | Antes | Depois |
| --- | ---: | ---: |
| DEV-013, 420 itens numa seção, 7 passos | 294 ms | 27 ms |
| DEV-013, dia 1 e espalhada, pior turno | 30 e 68 ms | 29 e 71 ms (sem diferença) |
| DEV-014, 500 obrigações, 9 passos | 310 ms | 148 ms |
| DEV-014, 500 obrigações, 47 passos | 1.150 ms | 324 ms |
| DEV-017, 20 empréstimos, 9 passos | 457 ms | 158 ms |
| DEV-018, 14 obras em andamento, 9 passos (3 amostras) | 549 / 619 / 691 ms | 208 / 209 / 222 ms |
| DEV-018, 14 obras terminando, 10 passos | 754 ms | 337 ms |
| Salvar; carregar, com 3 cópias | 803; 523 ms | 68; 58 ms |
| Após abrir o jogo: primeira carga; primeiro salvamento sem carga antes | 522; 803 ms | 135; 318 ms |
| "Alterações não salvas", a cada tela | 11 ms | menos de 1 ms |

**Com a DEV-019+020** (mesclagem descartável; mediana de 5):

| Cenário | Antes | Depois |
| --- | ---: | ---: |
| Turno da DEV-020, 9 passos | 861 ms | 231 ms |
| Folha de 248 pessoas, dia 1 | 482 ms | 115 ms |

**42 equipes**, módulo de rivais descartável da PERF-025-PRE, adaptado para usar o estado aprovado. "Antes" é o da PERF-025-PRE, medido no mesmo dia:

| Volume | | Meta | Antes | Depois |
| --- | --- | ---: | ---: | ---: |
| Médio, folha agregada | Virar o dia 1 | 3 s | 3,0 s | 0,34 a 0,38 s |
| | Salvar, 3 cópias | 2 s | 14,8 s | **3,3 a 4,9 s** |
| | Carregar | 3 s | 8,9 s | 2,5 a 3,7 s |
| | Primeiro salvamento após abrir e carregar | 2 s | 14,8 s | **8,3 a 12,7 s** |
| Médio, folha por pessoa | Virar o dia 1 | 3 s | 8,6 s | 1,1 s |
| | Salvar; carregar | 2; 3 s | 44,8; 26,4 s | **9,9; 7,4 s** |
| Cheio, folha agregada | Virar o dia 1 | 3 s | 5,2 s | 0,57 s |
| | Salvar; carregar | 2; 3 s | 24,2; 14,6 s | **5,2; 4,0 s** |

Em negrito, acima da meta. Para medir, o teto por seção da SEC-020-A foi afastado na cópia descartável (§1, ponto 1).

## 6. Revisão complementar

CCGS 1.3.0: nenhum arquivo do pacote lido, porque o zip está indisponível nesta sessão (limitação registrada). Revisão própria nos eixos do CLAUDE.md:

| Eixo | Resultado |
| --- | --- |
| `code-review` | Diff relido. O protótipo guardava o último estado aprovado numa variável estática; aqui ele vem do estado confirmado, e carga, criação e captura não o recebem. Todo atalho cai na conferência inteira quando a condição não vale |
| `godot-gdscript-specialist` | Conferir, copiar e travar numa passagem só; sessão referida por `WeakRef`, sem prolongar a vida dela |
| `perf-profile` | Medição antes e depois, em série, com hash do resultado |
| `security-audit` | Abrir um save valida tudo, sem estado aprovado. A cópia só é tida como aprovada depois de conferir o SHA-256 dos bytes lidos naquele momento. Recusa nunca é lembrada. As recusas da SEC-020-A seguem valendo ao abrir e ao gravar |
| `engine-reference/godot` | Provados na 4.7.2: `duplicate()` raso de contêiner travado sai livre no primeiro nível; atribuição em contêiner travado interrompe a função (binário de editor e debug), método só registra erro |

## 7. Limitações e pendências

- Tempos só em contêiner, sem tela. Nada foi medido em aparelho, e nenhum APK foi gerado.
- No APK de release o motor pode não registrar a escrita recusada nem interromper a função na atribuição; o contêiner continua travado. A detecção vale nos testes (PEND-PERF025-09).
- A `main` com a SEC-020-A (#170) e a PERF-025-PRE (#171) foi trazida para a branch. O conflito em `career_snapshot.gd` foi resolvido mantendo as duas mudanças. Depois entrou a `main` @ `5668d4f`, com a DEV-019+020 (#165). Ela conflitou em `REFERENCIAS-EXTERNAS.md`, `modules/README.md` e `career_composition.gd`, onde os dois lados guardavam o catálogo aberto. Ficou um só mecanismo, o da `main` (`_open_catalog`); o validador dos slots guarda por cima dele só o registro de módulos.

| ID | Achado | Proposta |
| --- | --- | --- |
| PEND-PERF019-01 | Copiar, comparar e revalidar a seção a cada passo | **Tratada** |
| PEND-PERF025-01 | Salvar e carregar restauravam a carreira várias vezes | **Tratada** |
| PEND-PERF025-02 | "Não salvo" capturava a carreira a cada tela | **Tratada** |
| PEND-PERF025-05 | O teto de 100.000 valores por seção (SEC-020-A) recusaria o save com as rivais numa seção só | **Decidida** pela D04 do LEV-025: 300 mil em `people` e em `rivals`, 100 mil nas demais. Implementação na DEV-025A, com as duas condições da §7 do LEV-025 |
| PEND-PERF025-06 | O primeiro salvamento após abrir o jogo confere duas cópias antigas do slot | DEV-026, com a DP-04. Não conferi-las tiraria a proteção C01 |
| PEND-PERF025-07 | Uma cópia antiga incompatível não aparece ao listar, e o jogador só descobre ao salvar que o slot não aceita gravação | DEV-026, **obrigatório antes de um APK público** (decisão do criador, 25/12/2026 21:18): avisar e oferecer saída que não apague as cópias boas |
| PEND-PERF025-08 | `payroll_aggregate.of` devolve só parcelas **posteriores** ao instante do cálculo. Recalculada à 0h do dia 1, antes da fase `payroll`, a folha daquele dia sumiria | **DEV-025** (DEV-025A): trocar o compromisso só depois da fase `payroll`, ou preservar a parcela do dia, com teste no dia 1 |
| PEND-PERF025-09 | O efeito da escrita recusada (atribuição e método) não foi provado no binário de release | Roteiro do próximo APK: testar os dois casos |
