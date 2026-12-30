# DEV-026A — Relatório de entrega: persistência, parte A

Status: **aguardando auditoria (FEM-CCH)** | Alvo: v0.2.0 | Data: 26/12/2026
Branch: `dev/026a-persistencia` | Base: `main` @ `deb60c9`, com a `main` @ `8b3ac1d` (DEV-023+024) e @ `425d496` (DEV-027A) e @ `2e4168a` (DEV-021C) mescladas, e @ `37b6da6`, só documentos | Executor: FEM-CCD (Code 1)
Autorização: criador, 26/12/2026 09:34 | Especificação: [DEV-026A.md](DEV-026A.md) rev. 1.3 (parecer do Code 6), com o ajuste da PEND-021C-02
Contrato: [SALVAMENTOS.md](../SALVAMENTOS.md) §§1 a 4 e 6, [ESTADO-DA-CARREIRA.md §12.3](../ESTADO-DA-CARREIRA.md), [CONTRATOS-TECNICOS.md](../CONTRATOS-TECNICOS.md)

## 1. Resultado

Salvar e carregar validam a carreira **uma vez** cada, o save passa ao formato 2 com índice, e as falhas de segurança 06, 07, 08, 09 e 11 estão fechadas. Nenhum save legítimo testado foi recusado: 8 casos nomeados, 4 carreiras de ações sorteadas, carreira encerrada e as amostras reais antigas.

Medido em contêiner Linux, sem tela, com o mundo sintético de 42 equipes (mediana de 5, em série, já com a academia integrada):

| Operação | Meta | Leve (3,6 MB) | Pesado (4,6 MB) |
| --- | ---: | ---: | ---: |
| Salvar | 2 s | **0,53 s** (0,52 a 0,68) | **0,97 s** (0,95 a 1,01) |
| Primeiro salvamento após carregar | 2 s | **0,53 s** (0,53 a 0,61) | **1,80 s** (1,74 a 2,17) |
| Carregar, dados prontos | — | 0,63 s | 1,15 s |
| Carregar até a tela pronta | 3 s | **0,78 s** (0,75 a 0,79) | **3,96 s** (3,93 a 4,90), acima da meta |
| Transição: primeiro salvamento sobre cópias do formato 1 | sem meta | 2,86 s | 6,02 s |

Leve: 11.600 pessoas e 42 equipes em 4 seções. Pesado: 5.000 obrigações e 13.000 lançamentos no razão, com a validação real do `economy`.

**Três pontos para o criador e a auditoria:**

1. **A meta de carregar (A10) não é atendida no extremo pesado.** Os dados ficam prontos em 1,15 s, mas a tela só aparece em 3,96 s. Com ela aberta, o primeiro salvamento também sobe, de cerca de 1,1 s para 1,80 s. A mediana cumpre a meta, mas a pior das cinco medições deu 2,17 s. A tela Início escreve o razão inteiro numa lista (DEV-007, fora do escopo desta entrega). Fica como PEND-026A-04.
2. **O primeiro salvamento de um save antigo passa de 2 s.** Ele valida as cópias do formato 1 uma única vez, como a §4.10 previa.
3. **Nada foi medido em aparelho.** O diagnóstico da D-04 está preparado, sem APK. Compilar e instalar dependem de outra autorização.

## 2. O que mudou

| | Mudança | Onde |
| --- | --- | --- |
| §4.1, §4.2 | `ValidatedSnapshot`, criado só por `CareerSnapshot`. A gravação, a sessão aberta e o estado "salvo" usam o mesmo objeto travado | `validated_snapshot.gd` (novo), `career_snapshot.gd`, `career_session.gd`, `application_session.gd`, `save_coordinator.gd`, `app_root.gd` |
| §4.3, §4.4 | Formato 2: índice e snapshot no codificador do motor, com tipos conferidos e bytes recodificados. Teto de 32 MiB | `native_codec.gd` (novo), `save_file_format.gd` |
| §4.5 | Lê 1 e 2, grava só 2 | `save_file_format.gd` |
| §4.6 | Snapshot v6, com `modality` no estado e na prova | `career_state_shape.gd`, `snapshot_migrations.gd`, `career_state_v1.gd` |
| §4.7 | Cópia antiga com índice igual ao do jogo não é validada ao gravar; não conta como validada | `local_slot_store.gd` |
| §4.8 | Aviso de cópia de outra versão, gravação em outro slot vazio, escolha explícita com a carreira em dois slots | `local_slot_store.gd`, `save_coordinator.gd`, `app_root.gd`, textos em `pt_br.gd` e `en.gd` |
| §4.9 | Conferências novas ao abrir e ao salvar; a da instalação com custo vale também em jogo | `ledger_references.gd` (novo), `loans.gd`, `commercial_section.gd`, `facilities_section.gd`, `people_section.gd`, `career_current.gd`, `module_transaction.gd` e os cinco módulos |
| §4.10, §4.11 | Mundo sintético, medição no terminal e diagnóstico da D-04 | `tools/diagnostics/` (novo) |

**Ajuste da PEND-021C-02:** `contract_termination` aceita contrato ou obrigação. O caso legítimo está no T07: multa de rescisão paga pela fila das vencidas. A FEM-CCH já registrou o ajuste na especificação (#186).

**Academia (DEV-023+024, #190):** entrou na `main` durante esta entrega e foi mesclada. A tabela do razão ganhou `academy_fee`, que aceita o financiamento (ato) ou a obrigação (folha). O T07 confere uma carreira com jovem financiado. A `d26a_team`, gravada antes da academia, serve agora também de amostra do formato 2 com seções a converter.

## 3. Onde a especificação deixava margem

- **Campo a mais no índice** sai como `index_unknown_field`, e não `index_unknown_<campo>`: o nome vem do arquivo e não deve ir para mensagem nem registro.
- **Proposta a pessoa inexistente:** a conferência cobre também as respostas já dadas, que guardam a mesma referência.
- **Pessoa e contrato:** salário de contrato vale por lançamento com referência ao contrato ou por obrigação aberta dele.
- **Continuar** com o slot mais recente travado fica indisponível e manda o jogador a Carregar partida, onde o aviso aparece antes de abrir.

- **T09 no pesado** mede salvar e carregar sem a tela Início, com a mesma meta. Com ela, o primeiro salvamento fica perto demais do limite para um teste automático; os tempos com a tela estão na §1. O leve mede com ela.

## 4. Aceite

| ID | Situação | Prova |
| --- | --- | --- |
| A01 | Atendido | 69 testes novos; adaptações na §5 |
| A02 | Atendido | T01: contador em 1 ao salvar e em 1 ao carregar até a tela; teste estático de criação única |
| A03 | Atendido | T04: amostras de 0.1.x a DEV-021+022 abrem e viram formato 2, menos a `V4_OVERDUE`, gravada com um cliente fictício de teste, que o aplicativo não tem; slot misto rotaciona |
| A04 | Atendido | T02, T03 |
| A05 | Atendido | T05 |
| A06 | Atendido | T02, T05, T06 |
| A07 | Atendido | T06 |
| A08 | Atendido | T08 |
| A09 | Atendido | T07 e mutações M11 a M17; T02 e T08 com M21 |
| A10 | **Atendido, menos carregar até a tela no pesado** | §1, T09, PEND-026A-04 |
| A11 | Atendido | T03 repete os bytes hostis do LEV-026 §3.5; `test_sec020_a` continua, com duas expectativas mais severas (§5). Suíte completa registrada no PR (OPS-CI-02) |

**Mutações:** M1 a M22 em 35 variantes, todas detectadas.

**Amostras novas,** geradas pelo jogo, a não regravar:

| Arquivo | Conteúdo | SHA-256 |
| --- | --- | --- |
| `d22_team.f1s` | Formato 1, snapshot v5, da `main` antes desta entrega | `af7094c530f9761f91c9579b808dea370358825b49d5bf05aac5823de02dcc83` |
| `d26a_team.f1s` | Formato 2, snapshot v6 | `fde96347b185f8646a30688f9fcb08462f706813166081613f157ed921ff7097` |

O T04 confere o hash das duas. As antigas, em `legacy_saves.gd`, não mudaram.

## 5. Testes e fixtures adaptados (A01)

Nenhum teste foi removido, pulado ou desativado.

| Motivo | Arquivos |
| --- | --- |
| Snapshot v6 e versão física 2: números esperados, "versão futura" passa a 3 e saves antigos são escritos no formato 1 | `test_dev005_t02`, `t07`; `test_dev006_t06`; `test_dev008_t02`, `t08`, `c01_c04`; `test_dev011_t14`, `t15`, `t17`; `test_dev012_t08`, `t14`; `test_dev014_t09`; `test_dev015_t07`; `test_dev017_t09`; `test_dev018_t07`; `test_dev020_t08`; `test_dev022_t08`; `core_dev011/`, `legacy_snapshots.gd`, `format_v1.gd` (novo) |
| O serviço de slots recebe e devolve `ValidatedSnapshot`, e não um dicionário e uma sessão | `test_dev008_t03`, `t05_t07`, `c05_c06`; `test_dev011_t16`; `test_dev013_turns`; `test_dev017_t08`; `test_dev023_t08`; `test_pend_015_03`; `test_perf025_t03`, `t04`; `envelope_store.gd` (novo), `save_fixture.gd`, `slot_lab.gd`, `tampered_lab.gd`, `fake_snapshot_store.gd` |
| Arquivo novo previsto na §3 (`native_codec.gd`) na lista de arquivos permitidos | `test_t11_scope_regression` |
| Regra 06, instalação com custo fora da abertura (previsto no A01) | `sample_modules.gd`, `test_perf011_t01`, `test_refac011_t01` |
| Dados fictícios que o jogo não produz e a §4.9 agora recusa: referência do razão de outro tipo, contrato sem folha | `economy_lab.gd`, `test_dev014_t03`, `t04`, `test_dev020_t09` |
| Mesma carreira copiada para dois slots passa a carga por escolha (§4.8) | `test_dev008_c01_c04` |
| Mais severo: dois saves adulterados que abriam ou eram recusados por outro motivo | `test_sec020_a`: manutenção de instalação que nunca existiu e transmissão reagendada |

## 6. Diagnóstico da D-04 (sem APK)

- `tools/diagnostics/d04_screen.tscn` cria o mundo sintético e mostra os tempos. Grava em `user://diagnostico_d04` e recusa `user://careers`.
- `prepare_d04.sh` monta uma **cópia** do projeto com outro nome e outro pacote (`com.motorsportempire.manager.diagnostico`), para não substituir o jogo instalado. Rodou inteiro, com PCK exportado e medido.
- O aplicativo do jogador não muda: presets e `project.godot` estão intocados, e um teste confere que a tela não é alcançável pelo jogo.
- **Não provado:** o build do APK a partir da cópia.

## 7. Revisão complementar

CCGS 1.3.0: nenhum arquivo do pacote lido, porque o zip está indisponível nesta sessão (limitação registrada). Revisão própria nos eixos do CLAUDE.md:

| Eixo | Resultado |
| --- | --- |
| `code-review` | Diff relido inteiro contra a especificação. Corrigido: o comentário de `module_descriptor.gd` dizia que `validateRestored` só roda ao abrir; roda também ao salvar |
| `godot-gdscript-specialist` | Conferência de tipos com pilha própria, sem recursão. `ValidatedSnapshot` é compartilhado sem cópia porque o conteúdo é travado; a sessão não o altera |
| `security-audit` | Índice conferido antes de o snapshot ser decodificado; objetos nunca são decodificados; nome de campo do arquivo não vai para o motivo; recusa nunca é lembrada; cópia aceita pelo índice nunca conta como validada. Achado: PEND-026A-05 |
| `perf-profile` | Medição em série e contador de validações. Corrigido no medidor: ele abria a tela seguinte com a anterior ainda viva, e cada volta saía mais lenta (salvar de 0,9 a 2,1 s). Sem tela, 24 salvamentos e 10 reaberturas seguidas não degradam. Achado: PEND-026A-04 |
| `engine-reference/godot` | Provado na 4.7.2: `bytes_to_var` aceita listas e dicionários tipados, sobras e chaves repetidas, e por isso a recodificação é comparada |

## 8. Limitações e pendências

- **Memória com save adulterado (TD-26):** o teto de 32 MiB recusa a bomba conhecida, mas um arquivo feito de propósito abaixo dele passa da meta de 600 MB. Medido pelo Code 6: 4,19 milhões de dicionários vazios, em 49 KB, chegam a **1.061 MB** e 6,4 s; de listas vazias, 805 MB e 5,3 s; 8,38 milhões de nulos, em 33 KB, 452 MB e 1,3 s. A leitura ocorre já no menu, que lista os slots: num aparelho, o sistema pode fechar o jogo antes de a pessoa excluir o arquivo.
- **Conteúdo inválido sob índice atual** só se revela ao carregar a cópia (D-03, perda aceita).

| ID | Achado | Proposta |
| --- | --- | --- |
| PEND-026A-01 | Medição no aparelho (D-04) | Autorizar o build de diagnóstico |
| PEND-026A-02 | Gravação em segundo plano, se o aparelho passar de 2 s | Depende da 01 |
| PEND-026A-03 | Cópia do formato 1 incompatível só pelo conteúdo não é avisada antes de gravar | Limitação declarada na §4.8 |
| **PEND-026A-04** | A tela Início escreve o razão inteiro numa lista: carregar até a tela e salvar com ela aberta ficam mais lentos conforme o razão cresce | Mostrar só os lançamentos recentes. Vai para a DEV-030A |
| **PEND-026A-05** | A tabela da 08 confere o **tipo** da referência, não se a entidade existiu. Save adulterado com dinheiro inventado ainda abre: provado com capital repetido do investidor, estorno sem obra, transferência sem contrato e patrocínio de contrato inexistente | **Decidida pelo criador (26/12/2026 21:46): opção A**, fechar em parte (toda receita com origem), em entrega própria depois da 0.2.0. Não implementada aqui |
| **PEND-026A-06** | Duas conferências supõem que ninguém sai das seções. `season_aging.gd`, ainda sem uso, tira os aposentados de `people`, e uma resposta do mercado a um deles faria o save ser recusado. A regra 09 (`check_income`) só confere contratos de patrocínio ainda na seção | **Condição da entrega que ligar a virada de ano** (Q02, PEND-024-01): limpar as respostas junto com os aposentados ou rever a regra; rever a 09 se contratos encerrados saírem |
| **PEND-026A-07** | O cartão do slot sai sem o nome da categoria se a equipe não estiver na de entrada: o recorte do catálogo só traz essa (`career_snapshot.gd`). Hoje não ocorre | Condição da entrega que permitir mudar de categoria |
| PEND-026B-01 | Política da Rodada 22 e medição final | DEV-026B |
| PEND-PERF025-07 | Aviso da cópia incompatível | **Resolvida** (§4.8), salvo o caso da 03 |
| PEND-SEC020-06, 07, 08, 09, 11 | Falhas de segurança dos saves | **Tratadas** |

## 9. Resposta ao parecer do Code 6 (27/12/2026)

| Item | O que mudou | Prova |
| --- | --- | --- |
| **B1** Vendida à 0h do dia 1 | A conferência aceita a parcela pendente de uma instalação vendida só quando ela vence hoje; a de outro dia continua recusada (`facilities_module.gd`) | T07: `test_legit_sold_before_todays_maintenance` salva, reabre e abre o mesmo estado em snapshot v5; M14f e M14g |
| **B2** Catálogo futuro no índice | `catalogVersion` conferido no passo 3, com a regra do formato 1 numa função só (`save_file_format.gd`). Motivo `index_unknown_catalogVersion` | T02 (futuro, tipo errado, conversíveis) e T08 com catálogo futuro nos três cenários do parecer; M21a a M21c |
| **C1** Memória no teto | Números e consequência na §8 e no SALVAMENTOS §2 | — |
| **C2, C3** Quem sai das seções | Comentários corrigidos no código; PEND-026A-06 | — |
| **C4** Nome da categoria no cartão | PEND-026A-07 | — |
| **C5** Testes | Além dos casos acima, 4 carreiras com 60 ações sorteadas, capturadas depois de cada uma, desde a 0h de 1/1 e parando à 0h de outros cinco dias 1 | T07: `test_random_careers_always_save` |

Revisão complementar repetida sobre estas mudanças: `code-review`, `godot-gdscript-specialist` e `security-audit` por leitura própria (pacote CCGS indisponível). Um achado, corrigido: com a regra nova, a mutação M14d sobrevivia, porque o caso (1) era capturado no próprio dia do vencimento. O teste agora captura também no dia seguinte.

## 10. Mescla da DEV-021C (27/12/2026)

- **`people_module.gd`:** as duas entregas criaram um `_validate_restored`. Ficou um só, com as duas conferências: primeiro a multa adiada contra o histórico (DEV-021C), depois o salário por trás de cada contrato (DEV-026A). A saída antecipada sem contratos caiu, porque a multa pode existir sem nenhum.
- **Efeito:** a conferência da multa, que valia só ao abrir, passa a valer também ao salvar, como as demais desta entrega.
- **Testes:** `test_dev021c_t08_saves` abre pelo `ValidatedSnapshot`, com as mesmas verificações. O T07 ganhou uma carreira com multa adiada e outro contrato ativo, que salva, abre e é recusada pelo motivo certo em cada adulteração.
- **Mutações novas:** M22a (sem a da multa), M22b (sem a do salário) e M22c (com a saída antecipada), detectadas.
- **Documentos:** `SALVAMENTOS.md` rev. 1.9 e `ESTADO-DA-CARREIRA.md` rev. 2.11 juntam o histórico das duas.
