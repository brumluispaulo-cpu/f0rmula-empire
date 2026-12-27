# Salvamentos locais (DEV-008)

Revisão 1.7 | 27/12/2026 (1.7: multa de rescisão adiada, sem migração, DEV-021C; 1.6: `people` e `market` na versão 3 e seção `academy`, DEV-023+024; 1.5: seções `people` e `market` na versão 2, DEV-021+022; 1.4: seções `people` e `market`, DEV-019+020; 1.3: seção `facilities`, DEV-018; 1.2: snapshot lógico v5, DEV-017; 1.1: snapshot lógico v4, DEV-015) | Contrato do formato físico, do protocolo transacional e da política de salvamento.

## 1. Componentes

| Arquivo | Camada | Papel |
| --- | --- | --- |
| `persistence/saves/plain_codec.gd` | persistence | Codec binário de dados simples (§3) |
| `persistence/saves/save_file_format.gd` | persistence | Formato físico de uma cópia, versão 1 (§2) |
| `persistence/saves/local_save_fs.gd` | persistence | Único ponto de E/S de saves: write, read, rename, remove, make_dir |
| `persistence/saves/local_slot_store.gd` | persistence | Serviço de slots: `SnapshotStorePort`, listagem, carga, exclusão (§4) |
| `core/application/career/save_policy.gd` | core.application | Política de momento seguro (§5) |
| `ui/composition/save_coordinator.gd` | ui.composition | Slot da sessão, estado de salvamento, cartões dos slots |
| `ui/screens/slots/slots_screen.gd` | ui | Tela dos cinco slots; não conhece arquivos |

- **Isolamento:** a UI não abre arquivos nem importa a persistência; só a composição a conhece.
- **Validação completa:** é injetada no serviço como `CareerComposition.restore`, que cobre catálogo, estado, sequência e RNG.

## 2. Formato físico v1

```
offset  campo                     tipo
0       magic "F1KS"              4 bytes
4       formatVersion = 1         u16
6       headerSize = 112          u16
8       slot (1..5)               u8
9       compression = 1 (DEFLATE) u8
10      reservado = 0             u16
12      reservado = 0             u32
16      generation >= 1           s64   ordem das cópias no slot
24      commit >= 1               s64   ordem global entre slots
32      uncompressedSize          s64   <= 64 MiB
40      compressedSize            s64   <= 16 MiB, = tamanho do arquivo - 112
48      SHA-256 do payload        32 bytes
80      SHA-256 dos bytes 0..79   32 bytes
112     payload: PlainCodec(snapshot lógico), comprimido com DEFLATE
```

- **Versões independentes:** a versão física é independente da `schemaVersion` lógica (v5, aceitando v1 a v4), do `catalogVersion` e da versão do RNG, que viajam dentro do snapshot.
- **Hashes:** o hash do cabeçalho permite confiar em geração e ordem mesmo com o payload danificado. O hash do payload é conferido **antes** de descomprimir, e a descompressão usa o tamanho declarado como limite de saída real.
- **Descompressão (auditoria C04):** usa `decompress(tamanho declarado)`. Saída maior que a declarada é recusada pelo motor; saída menor dá `size_mismatch`. `decompress_dynamic` **não** é usado: no 4.7.2 ele entra em laço infinito quando há bytes após o fim do fluxo DEFLATE (reproduzido). **Limitação:** bytes inertes depois do fim do fluxo DEFLATE, com os hashes recalculados, são ignorados pelo motor e o arquivo é aceito se o snapshot for válido. Isso exige adulteração deliberada com hash refeito (mesma classe de R-DEV006-02) e não muda o snapshot carregado.
- **O que o SHA-256 cobre:** detecta corrupção acidental. Não é assinatura contra adulteração deliberada e coerente (R-DEV006-02 continua como limitação declarada).

**Classificação na leitura:**

| Situação | Classe | Motivo |
| --- | --- | --- |
| Menos de 112 bytes | **desconhecida** (`foreign`) | `truncated_header` |
| Magic diferente | **desconhecida** (`foreign`) | `not_a_save` |
| Hash do cabeçalho inválido | corrompida, geração desconhecida | `header_corrupt` |
| `formatVersion` desconhecida | incompatível | `unsupported_format_version` |
| Campos reservados, compressão ou tamanho do cabeçalho inválidos | corrompida | `header_invalid` |
| Slot do cabeçalho diferente do diretório | corrompida | `wrong_slot` |
| Geração ou commit menor que 1 | corrompida | `invalid_order` |
| Tamanhos acima dos limites | incompatível | `exceeds_limit` |
| Tamanho do arquivo diferente do declarado (truncado ou bytes extras) | corrompida | `size_mismatch` |
| Hash do payload inválido | corrompida, geração confiável | `payload_corrupt` |
| Codec inválido | corrompida | `payload_<motivo>` |
| Snapshot recusado com `v1_name_incompatible`, `catalog_version_mismatch` ou `unsupported_phase`, ou com qualquer código que não seja `INVALID_ARGUMENT` nem `INVALID_STATE` (DEV-011: inclui `NOT_IMPLEMENTED` e `INTERNAL_ERROR`) | incompatível | `snapshot_<motivo>` |
| Snapshot recusado com `INVALID_ARGUMENT` ou `INVALID_STATE`, por outro motivo | corrompida | `snapshot_<motivo>` |
| Arquivo maior que 16 MiB + 112 | incompatível | `file_too_large` (recusado antes de ler) |

Cópias `foreign` contam como incompatíveis para o slot (C01): o arquivo pode vir de outro programa ou de uma versão futura com outro cabeçalho, e nunca é sobrescrito nem tratado como corrupção recuperável.

## 3. Codec (PlainCodec)

**Tags**, little-endian:

| Tag | Tipo | Conteúdo |
| --- | --- | --- |
| 0, 1, 2 | null, false, true | — |
| 3 | int64 | 8 bytes |
| 4 | float64 | 8 bytes, só finitos |
| 5 | String | u32 n + UTF-8 |
| 6 | Array | u32 n + n valores |
| 7 | Dictionary | u32 n + n pares (chave String sem tag + valor) |

**Recusado na codificação:** StringName (seria convertido), chaves não String, objetos, recursos, Callable, vetores, NaN, infinitos, profundidade acima de 64 e strings acima de 1 MiB.

**Limites simétricos (C04):** a codificação aplica os mesmos limites da decodificação, para nunca gravar um arquivo que a leitura recusaria: 4 milhões de nós (`too_many_nodes`), conferidos **antes** de percorrer cada Array ou Dictionary contra o orçamento restante, e 64 MiB codificados (`too_large`), conferidos antes de crescer o buffer.

**Na decodificação:**

- todo comprimento é conferido contra os bytes restantes **antes de alocar**;
- limites de 4 milhões de nós, 1 MiB por string e profundidade 64;
- chave duplicada é recusada;
- UTF-8 é estrito: a recodificação tem de ser idêntica aos bytes, o que recusa formas longas, surrogates, U+0000 e truncamento;
- bytes sobrando ao fim são erro.

**Ordem e tamanho:**

- A ordem gravada dos dicionários é a de inserção; a igualdade é verificada com `ExactCompare`, que não depende de ordem.
- O snapshot atual ocupa cerca de 0,5 KiB comprimido, medido no rascunho. Os limites ficam muitas ordens de grandeza acima e não invalidam nenhum snapshot permitido hoje.
- A meta futura de 50 MB por carreira de 30 temporadas **não** foi comprovada.

## 4. Protocolo transacional

**Layout:** `user://careers/slot_N/` (N de 1 a 5) contém:

- `copy_a.f1s`, `copy_b.f1s` e `copy_c.f1s`: até três cópias confirmadas, em arquivos fixos rotativos, ordenadas pela geração do cabeçalho;
- `write.tmp`: temporário;
- `deleting.marker`: marcador de exclusão.

Os IDs dos slots são enumerados (`slot:1`..`slot:5`); nenhum caminho vem do jogador. A raiz é privada do pacote provisório, e **trocar o `applicationId` no futuro não migra estes dados**.

### 4.1 Gravação

1. Valida o candidato com a restauração completa. Snapshot inválido não grava (`invalid_snapshot`).
2. Varre os cinco slots uma vez e **recusa**:

   | Motivo | Situação |
   | --- | --- |
   | `deletion_pending` | Exclusão pendente |
   | `slot_incompatible` | Slot com cópia incompatível; nunca é sobrescrito |
   | `slot_corrupt` | Nenhuma cópia válida; exige exclusão explícita |
   | `slot_unreadable` | Cópia ilegível: a geração é desconhecida e poderia duplicar |
      | `slot_unknown_copy` | Cópia sem a assinatura do formato (C01) |
   | `slot_mixed_careers` | Cópias válidas de carreiras diferentes no mesmo slot (C01) |
   | `slot_belongs_to_other_career` | Slot com outra carreira |
   | `career_in_other_slot` | A mesma carreira já está em outro slot |
   | `order_uncertain` | Cópia ilegível em **outro** slot: o commit dela é desconhecido e poderia repetir (C02) |

   Qualquer cópia incompatível ou desconhecida bloqueia, não só a principal: antiga, recente, grande demais ou sem cabeçalho confiável (C01).

3. Define a geração (máxima confiável do slot + 1) e o commit (máximo confiável de todos os slots + 1). Se um deles chegaria ao limite de int64, falha com `counter_overflow`.
4. Remove um temporário antigo, escreve `write.tmp` (store_buffer, flush, close, erro conferido), relê, confere byte a byte com o que se quis gravar, decodifica e compara exatamente com o snapshot, já validado no passo 1.
5. **Ponto de commit:** `rename(write.tmp → alvo)`, no mesmo diretório. No Linux e no Android é `rename(2)`, atômico e substituindo o destino; verificado no binário 4.7.2.
6. Relê o alvo e confere byte a byte. Se essa releitura falha, o resultado é `commit_unverified` com `indeterminate: true` (C02): o rename já aconteceu e o novo save **pode** estar publicado. O coordenador reconcilia relendo o slot: se a cópia carregável tem a geração gravada e é exatamente igual ao snapshot, o salvamento conta como feito; senão o estado é "Não foi possível confirmar se o último salvamento foi gravado" e a sessão segue como não confirmada.

   **Persistência da incerteza (C06):** o coordenador guarda a gravação pendente (snapshot e geração). O estado indeterminado só termina com prova: a reconciliação tentada no início de cada nova tentativa de salvar, uma gravação confirmada ou um novo vínculo (carregar ou criar outra carreira, sempre com confirmação de descarte). Uma tentativa seguinte que falha **antes** do commit não apaga a incerteza. Enquanto durar, sair ou trocar de carreira pede confirmação.

**Escolha do alvo:** primeiro um arquivo ausente, depois uma cópia corrompida deste formato, depois a válida mais antiga. A cópia válida mais recente **nunca** é o alvo.

**Falhas:** antes do commit, nenhum arquivo confirmado muda (o temporário é removido). Temporários nunca são candidatos a carga.

### 4.2 Leitura e recuperação (não alteram arquivos)

**Varredura só de metadados (C04/C05):** cada cópia retém arquivo, classe, motivo, geração, commit, confiança do cabeçalho e careerId. Para o cartão, a candidata é relida, validada e resumida num **DTO compacto** (nome, fase, categoria e data, só valores primitivos, função `summarize` injetada pela composição); a sessão restaurada é descartada logo depois. A listagem e os cartões não retêm sessão nem envelope. Na carga, só a candidata é relida e restaurada (se mudou desde a varredura: `changed_during_read`). O pico é limitado a um arquivo (16 MiB + 112) e sua sessão por vez. Medida no teste com cinco slots cheios: nenhum objeto retido após a listagem e menos de 8 KiB serializados para os cinco DTOs. A meta de memória em Android não é afirmada aqui.

**Conferência proporcional ao uso (PERF-025):**

| Operação | Conferido em todas as cópias | Decodificado e validado |
| --- | --- | --- |
| Listar, Continuar | Cabeçalho, tamanhos, SHA-256 e careerId | A candidata de cada slot |
| Carregar | O mesmo, nos cinco slots | A candidata do slot |
| Gravar | O mesmo, nos cinco slots | O snapshot novo e **todas** as cópias do próprio slot |
| Identidades conhecidas | O mesmo | Nada |

- Se a validação recusa a candidata, a cópia passa a corrompida ou incompatível, o slot é reclassificado e a seguinte vira candidata.
- **Consequência aceita:** uma cópia mais antiga íntegra nos bytes, mas recusada pela validação, não aparece ao listar nem impede carregar a mais recente. Ela aparece quando chega a sua vez ou ao gravar. Se é **incompatível**, a gravação é recusada com `slot_incompatible`, sem tocar nela (C01). Se é **inválida**, conta como corrompida: a gravação é aceita e a substitui. O aviso ao jogador é a PEND-PERF025-07.
- Cópia já aprovada pelo mesmo serviço não é validada de novo para listar ou gravar enquanto o arquivo for o mesmo. Compara-se o cabeçalho, que leva o SHA-256 do conteúdo, depois de conferir o SHA-256 dos bytes lidos. Só o resumo do cartão fica na memória. Recusa nunca é lembrada. Carregar sempre restaura uma sessão nova.
- O catálogo é aberto uma vez por execução, e os módulos são montados uma vez por serviço (`CareerComposition.slot_validator`); falha não é guardada.

**Falha entre a varredura e a releitura (C05):** se a releitura da candidata falha ou o arquivo mudou, o slot não aparece como válido: `ok` ou `recoverable` viram `io_error` com o motivo, sem geração oferecida e sem resumo. O menu explica que o último salvamento está com erro de leitura e não quebra; a leitura seguinte recupera.

O estado do slot é determinado assim:

| Estado | Situação | Carga |
| --- | --- | --- |
| `ok` | A cópia de maior geração confiável é válida e não há cópia de geração desconhecida | Carrega diretamente |
| `recoverable` | A principal está corrompida, mas há cópia anterior válida | Só com confirmação explícita da geração (`requires_confirmation`); a UI avisa da possível perda de progresso |
| `incompatible` | **Qualquer** cópia incompatível ou desconhecida (C01) | Nunca vira recuperação implícita (`NOT_IMPLEMENTED`); uma cópia válida só carrega com escolha explícita da geração, e o slot não aceita gravação |
| `corrupt` | Nenhuma cópia válida, duas cópias com a mesma geração (`duplicate_generation`) ou carreiras diferentes no slot (`mixed_careers`) | Não carrega |
| `io_error` | Cópia ilegível | Não carrega |
| `deleting` | Marcador de exclusão presente | Não carrega |
| `empty` | Sem cópias | — |

**Continuar (C02/C03):** usa o slot com o maior commit confiável **só quando a ordem é certa**. Se algum slot ocupado tem cópia sem ordem confiável (cabeçalho danificado, desconhecida ou ilegível) ou há empate de commit, o menu diz que não é possível saber qual foi o último salvamento e a escolha fica em Carregar partida. Se o alvo mudou entre a listagem e o toque, nada é carregado: o menu mostra o erro e se atualiza.

**Colisão de carreira entre slots (C01):** carregar um slot cuja carreira também está em outro slot é recusado (`career_in_other_slot`), assim como gravar.

**Snapshot convertido (C03; ampliado na DEV-011):** vale para qualquer conversão na carga — `schemaVersion`, versão do catálogo ou seção de módulo. O snapshot é normalizado em memória. A referência de "alterações não salvas" é o snapshot normalizado, então a migração não suja a sessão; o estado diz "versão anterior carregada — salve para gravar no formato atual". Nada é gravado automaticamente; o primeiro salvamento grava a versão atual (v3) e a cópia antiga fica como backup rotativo.

### 4.3 Exclusão

1. Grava o marcador (temporário + rename). Esse é o **commit lógico**; antes dele nada muda.
2. Remove as cópias e os temporários.
3. Remove o marcador.

Com o marcador presente, o slot está excluído: não ressuscita, não carrega e não aceita gravação até a limpeza terminar. Uma nova exclusão conclui a limpeza. Se o slot era o da sessão viva, a sessão só é encerrada depois do commit lógico.

### 4.4 Limites declarados

- Não há fsync no Godot 4.7.2 (só flush), então **não** há garantia contra perda de energia física.
- O comportamento em Android físico fica para o DEV-010.
- Diagnósticos não levam caminho, nome de equipe nem conteúdo de save.
- Bytes inertes após o fim do fluxo DEFLATE com hashes refeitos são aceitos (§2).

## 5. Política de salvamento

| Situação | Comportamento |
| --- | --- |
| **Manual** | Só em gerenciamento (criação e painel), com a sessão não bloqueada e fora de sessão esportiva ativa; pausar não torna a sessão segura. `SavePolicy.manual_allowed` |
| **Automático** | Só depois de `race_result_confirmed` com as consequências aplicadas, uma vez por `eventId`. `SavePolicy.autosave_due`. Corridas ainda não existem: o app não o chama, e a política é exercitada por fixtures |
| **Nunca salva** | No boot, ao criar, editar, navegar, pausar, ir para segundo plano ou fechar. O último salvamento válido é preservado |

**Estado exibido:**

- "Slot N · ainda não salvo";
- "alterações não salvas", quando o snapshot lógico difere do último salvo ou carregado; navegar não suja a sessão. Sequência confirmada diferente da salva já responde; com a mesma sequência, a comparação completa é feita uma vez por sessão e vale até o próximo comando (PERF-025);
- "salvo (cópia nº G)";
- "Falha ao salvar (motivo). O último salvamento íntegro foi preservado.".

- "Não foi possível confirmar se o último salvamento foi gravado" (indeterminado, C02);
- "versão anterior carregada" (v1 migrado em memória, C03).

**Confirmações:** criar, carregar ou sair só pedem confirmação se houver progresso não salvo, e cancelar preserva a sessão e o slot.

**Nova carreira (C03/C06):** o `careerId` evita os IDs de todos os slots legíveis e o da sessão viva. Ao confirmar, o slot escolhido é inspecionado de novo; se deixou de estar vazio, nada é criado, a lista se atualiza e o motivo aparece. Falhas de identidade ou de composição aparecem na tela atual (menu ou slots), com a sessão e o progresso preservados.

**Determinismo:** salvar, listar e carregar não consomem RNG nem alteram a sessão; a restauração reproduz estado, sequência e RNG (T06).

**Sem armazenamento acessível:** Carregar partida e Salvar ficam indisponíveis com motivo, e vale o comportamento do DEV-007 (carreira só em memória).

## 6. Snapshot lógico v5 (DEV-011, DEV-015, DEV-017)

O formato físico (§2) não mudou. O envelope lógico passa a ser:

```
{schemaVersion: 5, payload: {state, creation, modules, confirmedSequence, rng}}
```

- `creation`: cópia integral do estado no momento da criação da equipe, ou `null` no rascunho. É a prova da abertura: a reconstrução estrita do DEV-006 vale sobre ela, e o estado corrente é validado contra ela.
- `modules`: `{<moduleId>: {sectionVersion, data}}`, gravado em ordem crescente de id. Em produção: `academy` (DEV-023+024), `calendar` (DEV-013), `commercial` (DEV-015), `economy` (DEV-014), `facilities` (DEV-018), `market` e `people` (DEV-019+020), descritas em [ESTADO-DA-CARREIRA.md §11 a §16](ESTADO-DA-CARREIRA.md).

**Migração:** v1 → v2 → v3 → v4 → v5 por passos puros em `core/domain/career/snapshot_migrations.gd`. O arquivo antigo não é alterado. A v4 só muda a escala da reputação, de pontos para décimos, no estado e na prova. A v5 só acrescenta `endedAt: null` aos dois. Seções têm versão própria: a do `economy` passou à 2 na DEV-017. A DEV-018 acrescenta a seção `facilities`, criada na abertura de um save anterior, e não muda o snapshot. A DEV-019+020 faz o mesmo com `people` e `market`. A DEV-021+022 leva as duas à versão 2: `people` ganha a lista de pilotos, vazia, e o papel nos contratos; `market`, o papel nas propostas e respostas e a marca `driversGenerated: false`, que faz os pilotos nascerem no primeiro vencimento. A DEV-023+024 as leva à versão 3: `people` ganha a lista de jovens, vazia, e a evolução zerada nos pilotos; `market`, a faixa do envio nas propostas (`null`) e a marca `youthsGenerated: false`. Acrescenta também a seção `academy`, vazia, com a primeira evolução no dia 1 seguinte. A DEV-021C não muda a forma nem a versão de nenhuma seção: a multa adiada é uma obrigação comum do `economy`, conferida também pelo `people` na etapa 11. Um build de desenvolvimento anterior a ela recusa esse save como inválido.

**Ordem de restauração** (`career_snapshot.gd`): 1 dados simples; 2 `schemaVersion`; 3 raiz e payload; 4 RNG; 5 migração estrutural; 6 cabeçalho das seções; 7 versão do catálogo, origem da prova e reassociação; 8 prova; 9 estado corrente; 10 seções; 11 conferência entre seções. O que é futuro ou desconhecido sai como `NOT_IMPLEMENTED` antes de qualquer exigência que o faria parecer corrompido.

| Caso | Motivo | Slot |
| --- | --- | --- |
| Seção que este build não conhece | `unknown_module_section` | incompatível |
| Seção de versão futura | `future_section_version` | incompatível |
| Seção ausente sem `initialSection` | `module_section_missing` | incompatível |
| Prova de origem não reconhecida | `unknown_creation_origin` | incompatível |
| Versão corrente de catálogo fora de `compatibleFrom` | `catalog_version_mismatch` | incompatível |
| Prova, estado ou seção divergente depois da reassociação de catálogo | `catalog_rebind_mismatch` | incompatível |
| RNG de versão ou algoritmo desconhecido | `unsupported_rng_*` | incompatível |
| Migrador, seção inicial ou validador de módulo com defeito; catálogo do aplicativo indisponível | `INTERNAL_ERROR` | incompatível |
| Campo que mudou sem módulo responsável com seção presente | `change_without_owner` | corrompida |
| Prova, saldo, lançamento, instalação ou contador incoerente | vários | corrompida |
| Inteiro ou quantidade de valores acima do teto | `integer_out_of_range`, `too_many_values` | corrompida |
| Vencimento em hora já passada; manutenção que seria registrada de novo | `due_in_past`, `maintenance_already_registered` | corrompida |

**Tetos do save (SEC-020-A):** `core/domain/career/snapshot_limits.gd` os confere entre os passos 6 e 7, antes de percorrer o conteúdo. Valem ao abrir e ao capturar, nunca na sessão viva. Um valor é cada item de lista ou de dicionário.

| Teto | Valor | Motivo |
| --- | ---: | --- |
| Inteiros do estado, da prova, das seções e `confirmedSequence` | ±10^13 (US$ 100 bilhões em centavos) | `integer_out_of_range` |
| Valores no estado, e o mesmo na prova | 1.000.000 (cerca de 125 mil lançamentos) | `too_many_values` |
| Valores em cada seção | 100.000 (cerca de 6 mil obrigações) | `too_many_values` |

Um módulo novo que precise de mais de 100.000 valores numa seção tem de rever o teto na própria entrega.

**Versão de catálogo (DEV-012):** o save de uma versão em `compatibleFrom` é reassociado à vigente no passo 7, em `core/domain/catalogs/catalog_rebind.gd`; a prova mantém a origem, que precisa estar em `recognizedOrigins`. Regras e listas em [CATALOGOS.md §1.1](CATALOGOS.md). Divergência depois da reassociação não vira corrupção: o slot fica incompatível, com os bytes preservados.

**Tamanho:** a prova quase dobra o payload lógico de uma carreira recém-criada: 2.653 → 5.164 bytes sem centros opcionais e 5.212 → 10.282 bytes com os sete, antes da compressão. É um custo único por carreira.
