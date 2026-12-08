# DEV-008 — Relatório de entrega: Salvamentos, carregamento e recuperação de carreiras

Status: **APROVADO TECNICAMENTE** (auditoria final em `9031bfd`, [parecer](DEV-008-AUDITORIA.md)) — integração autorizada pelo criador em 08/12/2026 | Alvo: v0.1.0 | Data: 08/12/2026
Branch: `dev/008-local-saves` | Base: `main` @ `92af482` (DEV-007 integrado em `918b759` e especificação DEV-008 em `92af482`) | Executor: Claude
Contrato técnico: [docs/SALVAMENTOS.md](../SALVAMENTOS.md)

## 1. Resumo

| Item | Situação |
| --- | --- |
| Slots | Cinco slots locais em `user://careers/slot_N`, com até três cópias confirmadas cada |
| Formato | Binário v1 versionado, com cabeçalho de 112 bytes e SHA-256 do cabeçalho e do payload, payload comprimido com DEFLATE e codec próprio sem perda de int64, tipos e Unicode |
| Protocolo | Transacional: temporário, verificação completa, rename atômico como ponto de commit; recuperação ordenada com escolha explícita; exclusão por marcador que não ressuscita |
| Salvar | Manual na criação ("Salvar rascunho") e no Início ("Salvar"), com estado fiel |
| Menu | Carregar partida habilitado; Continuar usa o último salvamento válido |
| Confirmações | Só quando há progresso não salvo |

**Não implementado**, por escopo:

- contas, nuvem, importação e exportação;
- autosave real (não há corridas; a política foi testada com fixtures);
- configurações (DEV-009);
- APK e testes físicos (DEV-010).

**Resultado:**

| Item | Valor |
| --- | --- |
| Testes | **411/411**: os 385 do DEV-007 preservados e 26 novos |
| Asserções | **8.431**, das quais 931 nos testes novos |
| Smoke | SUCESSO |
| Catálogos | 92 registros; PCK dos dois presets com controle negativo |
| Mutações | 11 detectadas |
| Capturas reais | 10 |

## 2. Integrações prévias

| Item | Registro |
| --- | --- |
| **DEV-007** | Aprovação registrada em `DEV-007-AUDITORIA.md` (commit `cb0fea3`, só documentação). CI do PR 48037181412 success. Merge `918b759`. CI da `main` 48037513900 success |
| **Especificação DEV-008** | PR nº 35, aberto a partir da branch `docs/dev-008-specification`. Revisão documental registrada (comentário 7513698741), CI do PR 48037549627 success, merge `92af482` |
| **Divergência** | Nenhuma normativa. As observações de durabilidade (sem fsync), rename, `decompress_dynamic`, codec e `applicationId` foram registradas no PR nº 35 e estão tratadas abaixo |

## 3. Implementação

| Requisito | Onde |
| --- | --- |
| §1 Cinco slots, IDs enumerados, nova carreira por slot, carregar, excluir, Continuar | `ui/composition/app_root.gd` (rota `slots`), `ui/composition/save_coordinator.gd`, `ui/screens/slots/slots_screen.gd` |
| §1 Estado fiel (sem save, alterações não salvas, último save, falha) | `SaveCoordinator.status()` (comparação exata do snapshot lógico) e rótulo no cabeçalho da criação e do Início |
| §2 Persistência atrás de `SnapshotStorePort`, validação por `CareerComposition.restore` | `persistence/saves/local_slot_store.gd` (validador injetado) |
| §2 Política de momento seguro e autosave | `core/application/career/save_policy.gd` |
| §3 Formato físico, codec e limites | `persistence/saves/save_file_format.gd`, `plain_codec.gd` |
| §4 Protocolo transacional e E/S | `local_slot_store.gd`, `local_save_fs.gd` |
| Menu | "Carregar partida" passa a depender do armazenamento; aviso permanente de salvamento manual |

**Decisões técnicas**, detalhadas em SALVAMENTOS.md:

- **Codec:** binário próprio em vez de JSON. O parser de catálogos não foi alterado.
- **Ordem entre slots:** contador global `commit` gravado no cabeçalho (máximo confiável + 1), sem relógio.
- **Rotação:** arquivos fixos rotativos `copy_a/b/c`, ordenados pela geração do cabeçalho e nunca por mtime ou nome.
- **Hash do cabeçalho separado:** permite distinguir "principal danificada com geração conhecida" de "cópia de origem desconhecida".
- **Incompatível × corrompido:** versão física futura, limite excedido e recusas lógicas `NOT_IMPLEMENTED`, `v1_name_incompatible`, `catalog_version_mismatch` e `unsupported_phase` contam como incompatíveis. O resto conta como corrompido. Um slot incompatível nunca é sobrescrito, e a cópia anterior só carrega por escolha explícita.
- **Identidade:**
  - o `careerId` de uma carreira não pode estar em dois slots;
  - um slot de outra carreira não é sobrescrito;
  - o slot do cabeçalho tem de coincidir com o diretório;
  - gerações duplicadas tornam o slot corrompido.

  Limite: uma cópia com o cabeçalho danificado não revela a carreira, então a colisão só é verificada nas cópias legíveis.
- **Sem armazenamento acessível:** Salvar e Carregar ficam indisponíveis com motivo, e o app mantém o comportamento do DEV-007. Por isso os 385 testes anteriores continuam válidos sem alteração de expectativa.
- **Composição:** `save_coordinator.gd` foi acrescentado à lista exata de arquivos autorizados de `ui/composition`, sem exceção por pasta.

## 4. Testes

| Teste | Arquivo | Testes / asserções | Cobertura |
| --- | --- | --- | --- |
| T01 | runner completo | 385 anteriores | regressão (§5) |
| T02 | `tests/unit/test_dev008_t02_codec.gd` | 6 / 130 | Int64 extremos, float bit a bit, tipos distintos, Unicode (CJK, RTL, ZWJ, combinantes), profundidade máxima; recusa de StringName, chaves não String, objetos, NaN/Inf, profundidade, string grande; todo prefixo truncado, bytes extras, tag desconhecida, chave duplicada, 7 casos de UTF-8 inválido, contagens gigantes recusadas antes de alocar; round-trip de rascunho e equipe criada com RNG; cabeçalho e payload danificados, truncado, bytes extras, slot errado, versão futura, limite, reservados; v1 válido e v1 incompatível sem alterar bytes |
| T03 | `tests/integration/test_dev008_t03_storage.gd` | 9 / 124 | 5 slots isolados, rotação de 3 cópias, ordem global; **falha injetada em cada operação de uma gravação** (oráculo: carrega o antigo ou o novo, e antes do commit nenhuma cópia confirmada é tocada); disco cheio (escrita parcial), permissão de rename e de diretório; recuperação principal → backup 1 → backup 2 → todas inválidas; leitura e listagem não alteram bytes; incompatível sem recuperação implícita; temporário interrompido; geração duplicada; cópia de outro slot; **falha em cada operação da exclusão** (nunca ressuscita); colisões; candidato inválido; estouro de contador; reentrância do serviço |
| T04 | `tests/integration/test_dev008_t04_ui.gd` | 4 / 46 | Nova carreira por slot, salvar rascunho e equipe, estados exibidos, restart lógico (novo controlador sobre os mesmos arquivos) com rascunho e equipe exatos e nomes reais no painel; 5 slots cheios e exclusão confirmada; cancelamentos; carregar com alterações não salvas; falha de gravação e de leitura sem descartar a sessão; recuperação com aviso; exclusão do slot em uso; saída confirmada só com progresso não salvo |
| T05 | `test_dev008_t05_t07_policy_determinism.gd` | 3 / 19 | Política manual (gerenciamento, bloqueada, ativa, pausada); autosave só por evento confirmado e uma vez; boot, criação, edição, navegação ("Menu principal" da criação e do Início), créditos, voltar, saída cancelada, pausa e perda de foco sem nenhuma escrita |
| T06 | idem | 1 / 6 | Restauração em sessão nova com estado, sequência e RNG exatos e o mesmo comando com o mesmo resultado; salvar, listar e carregar sem consumir RNG |
| T07 | idem | 1 / 537 | Raiz e IDs fixos; testes não tocam `user://careers`; E/S de arquivos só nos adaptadores; telas sem persistência; sem rede nem área de transferência; verificador e negativo |
| T08 | `tests/integration/test_dev008_t08_layout.gd` | 2 / 69 | Matriz 1280×720, 1440×720, 1600×720, 1920×1080 e 960×540 com os três perfis e estados mistos em texto; ações por estado; foco inicial; rolagem até o último slot; insets assimétricos; modal na área segura com foco preso; estado de salvamento na criação |

**Isolamento:** cada teste usa `user://_test_saves/<id>/` e o apaga ao fim. Depois do runner completo não sobra diretório de teste nem `user://careers`.

## 5. Regressão (T01)

Comparação teste a teste com a `main` `92af482`: os 385 testes passam, e só testes de varredura ganharam asserções, porque percorrem os arquivos novos.

| Teste | Mudança | Motivo |
| --- | --- | --- |
| DEV-003-T10 (2 testes) | aumento | Varredura dos arquivos novos |
| DEV-004-T10 runtime | aumento | Idem |
| DEV-006-T08 | aumento | Idem |
| DEV-007-T09 entropia e E/S | aumento | Idem |
| DEV-007 roteador | 15 → 19 | Rota nova |

**Ajustes de expectativa**, ditados pela especificação:

- **T11:** a allowlist de `persistence/` inclui os quatro arquivos de `saves/`.
- **DEV-003-T10:** a lista exata de composição inclui `save_coordinator.gd`.
- **DEV-007-T09:** `user://` é permitido só em `persistence/saves/local_slot_store.gd`, que contém a raiz de produção.

```
[smoke] RESULTADO: SUCESSO
[tests] RESUMO: 70 arquivos, 411 testes, 411 aprovados, 0 falhos, 8431 asserções, 0 erros fora de testes, 0 avisos
[catalogs] TOTAL: 9 catálogos, 92 registros
[pck] controle negativo: falha detectada pelo motivo esperado
== tools/run_tests.sh: SUCESSO
```

## 6. Mutações

| ID | Mutação | Testes que falharam |
| --- | --- | --- |
| MS1 | Grava direto no alvo, sem temporário | 1 (falha em cada etapa) |
| MS2 | Alvo = cópia mais recente | 1 |
| MS3 | Sem hash do payload | 5 |
| MS4 | Recuperação implícita | 2 |
| MS5 | Exclusão sem marcador | 2 |
| MS6 | Incompatível vira corrupção | 1 |
| MS7 | Sem verificação de colisão de carreira | 2 |
| MS8 | Int gravado como float | 19 |
| MS9 | Alterações não salvas ignoradas | 1 |
| MS10 | Sessão trocada antes de validar o carregamento | 1 |
| MS11 | Salva ao navegar | 1 |

Todos os arquivos foram restaurados.

**Corrigido antes do PR:**

- **MS1 e MS11:** inicialmente não foram detectadas. Fortaleci o teste de falha em cada etapa (três cópias existentes e oráculo de bytes antes do commit) e o de ausência de escrita (navegação pelos botões "Menu principal").
- **Validador próprio de UTF-8:** a mutação dele não mudava nenhum resultado, porque a recodificação idêntica já recusa todas as formas inválidas. O código redundante foi **removido**.

## 7. Evidências

As capturas são reais (Godot 4.7.2, Compatibility/OpenGL, Mesa llvmpipe via `xvfb-run`; `tools/capture_saves.sh`, com saves de prévia em `user://_test_saves/` apagados ao fim) e estão em `docs/entregas/evidencias/`. As capturas anteriores não foram repetidas.

| Arquivo | Cenário | SHA-256 (16) |
| --- | --- | --- |
| DEV-008-01-nova-carreira-slots-1280x720.png | Nova carreira: 5 slots vazios | 8ec72aaec3123edf |
| DEV-008-02-carregar-estados-1600x720.png | Carregar: salvo, recuperável, incompatível, corrompido, vazio | 65ed67105dffdd64 |
| DEV-008-03-carregar-estados-rolado-960x540.png | Idem, compacto, texto grande, rolado | adf030fd39bbd162 |
| DEV-008-04-slots-cheios-1280x720.png | Cinco ocupados: aviso e só exclusão | 90dd42e7f5f5aa98 |
| DEV-008-05-criacao-salva-1280x720.png | Criação com "Slot 2 · salvo (cópia nº 1)" e "Salvar rascunho" | e9c3c4cf84ecd218 |
| DEV-008-06-inicio-salvo-1600x720.png | Início salvo, botão Salvar | 5564ccdb26372879 |
| DEV-008-07-modal-recuperacao-1280x720.png | Recuperar cópia anterior: aviso de perda possível | f7366bb4dec6239a |
| DEV-008-08-modal-excluir-slot-em-uso-1280x720.png | Excluir o slot em uso: as duas perdas | 0fbaa36b37ff7b20 |
| DEV-008-09-menu-ultimo-save-corrompido-1920x1080.png | Menu com o último salvamento corrompido: Continuar bloqueado com explicação (insets) | dd8aa96a32aad63c |
| DEV-008-10-falha-ao-salvar-1280x720.png | Falha de publicação: "o último salvamento íntegro foi preservado" | 7083c962ca6e3678 |

## 8. Revisão complementar (REF-001)

**Limitação:** o zip do CCGS 1.3.0 não estava disponível nesta sessão. Nenhum arquivo do pacote foi lido, nenhum hook foi executado e o SHA-256 não foi conferido, conforme o CLAUDE.md.

Fiz a revisão nos eixos dos recursos autorizados, com evidência verificável:

- **`security-audit`:**
  - limites conferidos antes de alocar (arquivo, compressão, nós, strings, contagens);
  - hash conferido antes de descomprimir;
  - caminhos e IDs fixos;
  - nenhum eco de nome, caminho ou conteúdo nos diagnósticos;
  - codec sem objetos.
- **`code-review`:** um teste de mutação revelou código redundante, que foi removido (§6). Verifiquei a reentrância do serviço e do coordenador.
- **`ux-review`:**
  - estados dos slots sempre em texto com ícone;
  - avisos de recuperação e de exclusão do slot em uso;
  - estado de salvamento no cabeçalho;
  - confirmação só quando há perda real.
- **Engine, no binário 4.7.2:**
  - `DirAccess.rename_absolute` substitui o destino;
  - `decompress_dynamic` respeita o limite;
  - `store_buffer` devolve bool;
  - não há fsync;
  - não existem surrogates em `String`.

## 9. Limitações e testes não executados

- **Android:** sem APK e sem aparelho. A durabilidade em armazenamento físico, a interrupção real de energia e o comportamento ao ir para segundo plano no Android ficam para o DEV-010. **Não** há garantia contra perda de energia (não há fsync).
- **Adulteração deliberada:** um save adulterado de forma coerente, com hashes recalculados, é aceito se for logicamente válido (R-DEV006-02 continua como limitação declarada; não há assinatura).
- **Cópia com cabeçalho danificado:** não revela geração nem carreira. O slot vira "recuperável", Continuar deixa de escolher sozinho (ordem incerta) e a colisão é verificada nas cópias legíveis (§12).
- **Bytes inertes após o DEFLATE:** com hashes refeitos, são ignorados pelo motor e o arquivo é aceito se o snapshot for válido (§12, C04).
- **applicationId provisório:** trocá-lo no futuro **não migra** os saves em `user://`. A decisão precisa vir antes da publicação.
- **Desempenho:** cada listagem restaura os snapshots para validar (cerca de 150 ms por gravação no ambiente de CI, dominados pela leitura de catálogos). A meta de 50 MB por carreira longa não foi medida.
- **Colagem, IME e cursor em aparelho (R-DEV007-01):** continuam para o DEV-010.

## 10. Pendências

- **Resolvidas:**
  - R-DEV005-02 (limite de tamanho antes da validação estrita): limites físicos conferidos antes de decodificar e de alocar;
  - R-DEV006-03 (v1 incompatível): o slot é apresentado como incompatível, com bytes preservados e sem conversão automática, e a cópia anterior só carrega por escolha explícita;
  - R02 e R-DEV004-06 (envelope e saves): resolvidas pelo formato físico versionado.
- **Preservadas:**
  - R-DEV006-02 (adulteração coerente);
  - R-DEV007-01;
  - P01–P06 (DEV-010);
  - `applicationId`;
  - R-DEV004-01 a 05, R06/R07, R-DEV003-01/03 e os limites da política Unicode.
- **Nova:**
  - **R-DEV008-01:** validar no Android físico (DEV-010) a durabilidade das gravações, o rename em armazenamento interno e a ausência de gravação ao ir para segundo plano ou fechar.

## 11. Arquivos

**Novos:**

- `persistence/saves/{local_slot_store, local_save_fs, save_file_format, plain_codec}.gd`;
- `core/application/career/save_policy.gd`;
- `ui/composition/save_coordinator.gd`;
- `ui/screens/slots/slots_screen.gd`;
- os fixtures `tests/fixtures/saves/{faulty_fs, save_fixture}.gd`;
- 6 arquivos `test_dev008_*`;
- `tools/capture_saves.sh`;
- `docs/SALVAMENTOS.md`, 10 capturas e este relatório.

**Alterados:**

- `ui/composition/app_root.gd` (slots, salvar, carregar, excluir, confirmações);
- `ui/navigation/app_router.gd` (rota `slots`);
- as telas de menu, criação e Início (salvar e estado);
- `app_text.gd`;
- `tests/fixtures/app/app_fixture.gd` e a prévia `app_preview.gd`;
- três testes de escopo (§5);
- `docs/NAVEGACAO.md` 1.3, `docs/REFERENCIAS-EXTERNAS.md` e os READMEs.

**Não alterados:** GDD, catálogos, presets, `project.godot`, workflow, TEC-002.1, TEC-003 e LABs.

## 12. Correções da auditoria — rodada 1 (C01–C04)

Parecer: [PR nº 36, comentário 7519714117](https://github.com/brumluispaulo-cpu/F-rmula-1000-manager/pull/36#issuecomment-7519714117). Base das correções: `5b6ecdc`. Contrato atualizado em [SALVAMENTOS.md](../SALVAMENTOS.md).

| Item | Correção | Teste (oráculo) |
| --- | --- | --- |
| **C01** Incompatibilidade em qualquer cópia | O slot é `incompatible` se **qualquer** cópia for incompatível ou desconhecida: antiga, recente, maior que o limite (`file_too_large`) ou sem assinatura do formato (nova classe `foreign`). Gravação recusada (`slot_incompatible` / `slot_unknown_copy`); uma cópia válida só carrega por escolha explícita | `test_c01_any_incompatible_or_unknown_copy_blocks_writing`: quatro casos, bytes do slot idênticos antes e depois de gravar e ler |
| **C01** Carreiras misturadas e colisão entre slots | Cópias válidas de carreiras diferentes no mesmo slot → `corrupt/mixed_careers`, sem carga nem gravação. Carga de uma carreira presente em outro slot → `career_in_other_slot` | `test_c01_mixed_careers_and_cross_slot_collision` |
| **C02** Ordem incerta e empate | `continue_target()` devolve `uncertain` (`order_unknown` ou `order_tie`) em vez de escolher em silêncio; o menu explica e manda para Carregar partida. Gravação com cópia ilegível em outro slot → `order_uncertain` (o commit dela poderia repetir) | `test_c02_uncertain_order_and_ties` |
| **C02** `commit_unverified` | Falha após o rename vira **indeterminada** (`indeterminate: true`). O coordenador reconcilia relendo o slot (geração + igualdade exata); sem confirmação, o estado diz que não foi possível confirmar, a sessão segue não confirmada e nunca é dita "preservada" | `test_c02_commit_unverified_is_reconciled` (releitura falhando só uma vez → reconciliado; mídia parando de responder → indeterminado, nova gravação resolve; falha antes do commit não é indeterminada) e `test_c02_indeterminate_status_never_claims_not_published` |
| **C03** Identidade e confirmação tardia | O `careerId` evita os IDs de todos os slots e o da sessão viva. Ao confirmar (direto ou depois do diálogo de alterações não salvas), o slot é reinspecionado; se deixou de estar vazio, nada é criado, a lista atualiza e o motivo aparece | `test_c03_identity_avoids_all_slots_and_late_confirmation` |
| **C03** Continuar com alvo alterado e v1 | O alvo é revalidado no toque; se mudou, erro visível e menu atualizado. Um v1 carregado é comparado com o snapshot **normalizado** (não suja a sessão), mostra "versão anterior carregada" e não grava nada até o jogador salvar | `test_c03_continue_target_changed_and_v1_loaded` (bytes do v1 idênticos após carregar) |
| **C04** Limites simétricos | Codificação com os limites da leitura: nós (contêiner conferido contra o orçamento restante antes de percorrer) e 64 MiB acumulados antes de crescer o buffer | `test_c04_symmetric_limits_retention_and_deflate_tail` |
| **C04** Retenção | A varredura guarda só metadados; a candidata é relida e revalidada na carga (`changed_during_read` se mudou). Pico de memória: um arquivo e seu snapshot por vez | idem (chaves da varredura sem `envelope`/`validated`) |
| **C04** DEFLATE com bytes extras | `decompress_dynamic` trocado por `decompress(tamanho declarado)`: no 4.7.2 o primeiro entra em laço infinito com bytes após o fim do fluxo (reproduzido). Limitação declarada: bytes inertes com hashes refeitos são aceitos | idem (decodifica sem travar) |

**Preservado:** pendências físicas (R-DEV008-01, sem fsync), `applicationId` provisório, R-DEV006-02 (adulteração coerente) e todas as funcionalidades aprovadas. Nenhuma tela capturada mudou de layout; só textos de erro novos, então **não** houve novas capturas. Sem APK.

**Testes:** 419/419 (411 anteriores + 8 novos em `test_dev008_c01_c04.gd`), 8.508 asserções, 0 erros fora de testes. `test_dev008_t03_storage` ajustado: o dano de cabeçalho do teste de recuperação passou do byte da assinatura (agora "desconhecida", portanto incompatível) para o byte 20. O fixture `FaultyFs` ganhou `fail_from` (falha a partir da n-ésima operação). Regressão oficial (`tools/run_tests.sh`): SUCESSO em todas as etapas, com o controle negativo do PCK falhando pelo motivo esperado.

**Mutações direcionadas** (suíte `test_dev008_*`):

| ID | Mutação | Resultado |
| --- | --- | --- |
| MC1 | Slot `ok` mesmo com cópia incompatível antiga | Detectada |
| MC2 | Remove a recusa por cópia incompatível em `_write_refusal` | Equivalente: o estado do slot já é `incompatible` e a recusa por estado vem antes (defesa em profundidade) |
| MC3 | Remove a recusa por cópia desconhecida em `_write_refusal` | Equivalente, pelo mesmo motivo |
| MC4 | Não marca `mixed_careers` | Detectada |
| MC5 | Carrega carreira presente em outro slot | Detectada |
| MC6 | Continuar ignora ordem desconhecida | Detectada |
| MC7 | Continuar ignora empate | Detectada |
| MC8 | Grava com cópia ilegível em outro slot | Detectada |
| MC9 | Sem reconciliação após `commit_unverified` | Detectada |
| MC10 | Nunca marca indeterminado | Detectada |
| MC11 | Não reinspeciona o slot ao confirmar | Detectada |
| MC12 | Gerador ignora IDs existentes | Detectada |
| MC13 | v1 não marcado como migrado | Detectada |
| MC14 | Referência "salva" = envelope v1 (não normalizado) | Detectada |
| MC15 | Remove a pré-checagem de contêiner contra o orçamento | Equivalente no resultado: a contagem por nó recusa da mesma forma; a pré-checagem só evita percorrer |
| MC16 | Arquivo grande demais vira "ilegível" em vez de incompatível | Detectada |

13 detectadas, 3 equivalentes justificadas.

**Revisão complementar (REF-001):** zip CCGS indisponível nesta sessão; nenhum arquivo do pacote lido nem executado. Revisão nos eixos `security-audit` (cópias desconhecidas nunca sobrescritas, limites simétricos, laço infinito evitado, retenção limitada) e `code-review`/GDScript tipado; comportamento do motor verificado no binário 4.7.2.

## 13. Correções da auditoria — rodada 2 (C05–C06)

Parecer: [PR nº 36, comentário 7521618602](https://github.com/brumluispaulo-cpu/F-rmula-1000-manager/pull/36#issuecomment-7521618602). Base: `a3695ab`. As correções C01–C04 foram preservadas, e os testes delas seguem passando sem alteração.

| Item | Correção | Teste |
| --- | --- | --- |
| **C05** Retenção | `inspect`/`list_slots` devolvem um DTO só com valores primitivos e `summary` compacto (nome, fase, categoria, data). Uma função `summarize` injetada pela composição produz o resumo, porque a persistência não pode depender de `core.application`. A sessão restaurada para validar é descartada logo depois. Os cartões não carregam mais o `info` bruto. Na carga, só a candidata escolhida é restaurada | `test_c05_listing_is_compact_dto_without_sessions`: cinco slots cheios; DTO e cartões sem objetos; **delta de objetos vivos ≤ 0** após listar (`Performance.OBJECT_COUNT`); menos de 8 KiB serializados |
| **C05** Falha na releitura | Se a releitura ou a validação da candidata falha depois da varredura, `ok`/`recoverable` viram `io_error` com o motivo, sem geração oferecida nem resumo. `summary_lines` aceita resumo ausente ou vazio sem erro | `test_c05_reread_failure_is_explicit_and_recovers`: oráculo de bytes; menu sem erro de execução, Continuar indisponível com motivo; a leitura seguinte recupera e carrega |
| **C06** Incerteza persistente | O coordenador guarda a gravação pendente. O estado indeterminado só termina com prova: reconciliação no início da tentativa seguinte, gravação confirmada ou novo vínculo explícito. Uma falha antes do commit não o apaga, e `binding`/`restore_binding` o preservam | `test_c06_indeterminate_survives_later_precommit_failure`: rename sucedido, falha persistente, nova tentativa falha antes do commit (segue indeterminado e pede confirmação para sair), mídia volta e a reconciliação comprova, nova gravação. `test_c06_unproven_commit_stays_indeterminate`: sem prova, a incerteza continua |
| **C06** Erro na rota atual | `_menu_error` mostra o erro na tela atual (menu ou slots). Falha de identidade ou de composição na tela de slots preserva a rota, a sessão e o progresso | `test_c06_identity_and_compose_errors_show_on_slots` |

**Testes:** 424/424 (419 anteriores + 5 novos em `test_dev008_c05_c06.gd`), 8.551 asserções, 0 erros fora de testes. Regressão oficial (`tools/run_tests.sh`): SUCESSO em todas as etapas, com o controle negativo do PCK falhando pelo motivo esperado.

**Mutações direcionadas** (suíte `test_dev008_*`), **10 de 10 detectadas**:

| ID | Mutação |
| --- | --- |
| MD1 | DTO volta a reter a sessão validada |
| MD2 | Slot segue `ok` com releitura falha |
| MD3 | Releitura falha ainda oferece geração |
| MD4 | `summary_lines` sem defesa para resumo vazio |
| MD5 | Cartão volta a carregar o `info` bruto |
| MD6 | Falha antes do commit apaga o indeterminado |
| MD7 | Sem reconciliação da pendência na tentativa seguinte |
| MD8 | Pendência dada como resolvida sem prova |
| MD9 | `restore_binding` perde a incerteza |
| MD10 | Erro de identidade/composição só aparece no menu |

**Limitações mantidas:** bytes inertes após o DEFLATE com hashes refeitos, ausência de fsync, `applicationId` provisório e validação em Android físico (R-DEV008-01). Não há meta de memória afirmada para Android. Sem novas capturas (nenhum layout mudou), sem APK.

**Revisão complementar (REF-001):** o zip CCGS não estava disponível nesta sessão; nenhum arquivo do pacote foi lido nem executado. Revisão `security-audit` (retenção, falha entre leitura e uso, incerteza de commit) e `code-review`/GDScript tipado. O verificador de camadas recusou a primeira versão (persistência → `core.application`), e o resumo passou a ser injetado pela composição.
