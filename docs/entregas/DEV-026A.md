# DEV-026A — Persistência, parte A: validação única, formato 2 nativo, índice, modalidade e correções de segurança

**Revisão 1.3 · 27/12/2026 · FEM-CCD (Code 1)** — aplica o parecer do Code 6 no #193: parcela de hoje da instalação vendida (§4.9, 08; oitavo caso legítimo) e `catalogVersion` na classificação pelo índice (§4.4, passo 3).

**Revisão 1.2 · 26/12/2026 (T1, T2) · Claude Chat (FEM-CCH)** — também: regra 3 da §4.8 para dois destravados haja ou não travados; pilotos no razão.

**Revisão 1.2 · 25/12/2026 · Claude Chat (FEM-CCH)** — aplica a conferência do FEM-CCD no #177 (R1–R3, S1–S4): tabela de referências do razão pelo código real; mesma carreira em dois slots sem contradição; listagem decodifica só a candidata de cada slot.

**Revisão 1.1 · 25/12/2026 · Claude Chat (FEM-CCH)** — aplica o parecer do FEM-CCD no #177 (B1–B6, C1–C8, O-01–O-03): carga e gravação da mesma carreira em outro slot; `careerId` no índice; ordem de classificação que protege saves futuros; `ValidatedSnapshot`; textos exatos das correções 07, 08, 11 e de pessoas; caminhos reais; teto bruto de 32 MiB no formato 2.

**Revisão 1.0 · 25/12/2026 · Claude Chat (FEM-CCH) · Motorsport Empire · Fórmula Empire (en: Formula Empire)**

**Especificado, não implementado.** Decisões D-01 a D-13 do LEV-026 aprovadas pelo criador em 25/12/2026 21:19 (registro contínuo; §10), com base no levantamento [`LEV-026.md`](../analises/LEV-026.md). Ordem aprovada: CONT-003 → **DEV-026A** → DEV-025A → DEV-025B → DEV-026B. PERF-025 (#173, `88ed855`) e CONS-002 (#141, `9ca2b2b`, Rodada 27, D-05) já integradas. A implementação depende da auditoria desta especificação e de nova autorização.

## 0. Fontes

| Fonte | Uso |
| --- | --- |
| [`LEV-026.md`](../analises/LEV-026.md) §§3–5, §7, §8 | Medições, protótipos A/B, PEND-SEC020, migração, modalidade, decisões |
| Registro contínuo, 25/12/2026 21:19 | D-01 a D-13 |
| [`SALVAMENTOS.md`](../SALVAMENTOS.md) | Formato físico v1, classificação na leitura, protocolo transacional, política, snapshot v5 |
| [`SEC-020.md`](../analises/SEC-020.md), SEC-020-A (#170) | PEND-SEC020-06 a 13; `validateRestored`; teto por valor e por seção |
| PERF-025 (`88ed855`) e pareceres | Caminho de gravação, contrato da §12.2, cópia recusada fora da listagem (PEND-PERF025-07) |
| GDD-CONSOLIDADO §13B.1 (Rodada 27) | Chave `"formula"` |
| GDD-MESTRE 028, 029F, 031A.29 | Slots, cópias, metas: salvar 2 s, carregar 3 s, 600 MB de RAM |
| Parecer do FEM-CCD no #177 | B1–B6, C1–C8, medições de O-01 e de memória do codificador nativo |

## 1. Objetivo

Salvar e carregar dentro das metas com o mundo de 42 equipes, antes de as rivais existirem (D-01): validar o estado **uma vez** por operação, trocar o codificador pelo nativo do Godot com conferências próprias (D-02), conferir cópias antigas e identificar carreiras por um **índice** (D-03), gravar a modalidade (D-10), permitir continuar a carreira em outro slot quando uma cópia antiga incompatível trava o atual (D-11) e fechar as falhas de segurança 06, 07, 08, 09 e 11 (D-08).

## 2. Escopo

**Inclui**
- validação única na gravação, na carga e no estado exibido (§4.1–4.2), com o tipo `ValidatedSnapshot`;
- formato físico **2**: cabeçalho v1 com `formatVersion = 2`, payload nativo (`var_to_bytes`) com **índice** à frente (§4.3–4.4); leitura de 1 e 2, gravação só de 2 (§4.5);
- snapshot lógico **v6** com `modality` no estado e na prova da criação (§4.6);
- índice das cópias antigas e dos `careerId` no lugar da validação completa (§4.7);
- aviso da cópia incompatível ao listar e ao carregar, e continuar a carreira em outro slot (§4.8; resolve a PEND-PERF025-07);
- correções 06, 07, 08, 09 e 11, mais as equivalentes de pessoas e mercado (§4.9);
- amostras reais de bytes da DEV-019+020 e do formato 2 (§6);
- medição em contêiner com saves sintéticos de 42 equipes (§4.10); preparo do APK de teste da D-04 (§4.11).

**Exclui**
- mundo das rivais nas carreiras antigas (D-09): **DEV-025A** (E-03, 26/12/2026); medição final: DEV-026B;
- política da Rodada 22 (salvar antes da largada, D-06, D-07): DEV-026B, com eventos simulados; ligação à largada na 0.4.0;
- teto por seção das rivais (D04 do LEV-025): DEV-025A;
- PEND-SEC020-10 (adiada, 0.4.0), 12 (encerrada), 13 (aceita);
- chave de assinatura estável (D-12): procedimento PROC-APK-01 e guarda do criador;
- teto do razão (D-13, mantido).

## 3. Arquivos (B6)

| Pode alterar ou criar | Motivo |
| --- | --- |
| `persistence/saves/local_slot_store.gd`, `save_file_format.gd` | Formato 2, índice, validação única, aviso, outro slot, classificação |
| `persistence/saves/native_codec.gd` (novo) | Codificador nativo com as conferências da §4.4 |
| `persistence/saves/plain_codec.gd` | **Só leitura** (formato 1 continua lido); sem mudança de comportamento |
| `core/application/application_session.gd`, `core/application/module_transaction.gd` | Montagem sem revalidar (§4.2); prova da criação para o núcleo (§4.9) |
| `core/application/career/career_session.gd`, `save_policy.gd` | Captura única; regra de slot da §4.8 |
| `core/contracts/module_descriptor.gd`, `core/contracts/ports/snapshot_store_port.gd` | `validateRestored` com a prova; porta que só aceita `ValidatedSnapshot` |
| `core/domain/career/career_snapshot.gd`, `career_state_shape.gd`, `career_opening.gd`, `career_creation.gd`, `career_current.gd`, `validated_snapshot.gd` (novo), migração v5 → v6 | `ValidatedSnapshot`, `modality`, regra 06 |
| Validadores (`validateRestored`) de `economy`, `commercial`, `facilities`, `people`, `market` | §4.9 |
| `ui/composition/save_coordinator.gd`, `career_composition.gd`, `app_root.gd`; telas de slots e carregamento | Estado "salvo" pelo objeto validado; aviso e oferta de outro slot (texto e botão; sem tela nova) |
| `localization/pt_br.gd`, `localization/en.gd` | Textos do aviso e das recusas |
| `tests/…/test_dev026a_*`, amostras em `tests/fixtures/saves/`, adaptações listadas | Testes |
| `docs/SALVAMENTOS.md` (§§1–4 e snapshot v6), `docs/ESTADO-DA-CARREIRA.md`, `docs/CONTRATOS-TECNICOS.md`, `docs/REFERENCIAS-EXTERNAS.md` | Contrato e registro de uso |

Proibido: `simulation/`, regras de jogo dos módulos (só os validadores da §4.9 mudam), catálogos (nenhuma versão nova), `LEDGER_KEYS`. **Nunca regravar** as amostras de bytes já guardadas. Os arquivos acima são os necessários ao que esta especificação pede; não ampliam o escopo.

## 4. Projeto

### 4.1 `ValidatedSnapshot` e gravação com validação única (B4)

**Tipo único.** `validated_snapshot.gd`: objeto criado **só** por `CareerSnapshot`, depois da validação das seções **e** do `validateRestored` (SEC-020-A), com conteúdo travado (`PlainData.seal`). `write_snapshot`, a montagem da sessão e o estado "salvo" da interface só aceitam esse tipo. Teste estático: nenhum outro arquivo cria o objeto.

**Gravação:**
1. **Capturar** e validar **uma vez** → `ValidatedSnapshot`.
2. **Codificar** (§4.4) e conferir que decodificar + recodificar reproduz os mesmos bytes, sem validação de domínio.
3. Comprimir, SHA-256, escrita atômica, releitura dos bytes e comparação com os gravados.
4. **Resumo do cartão do slot** vem do `ValidatedSnapshot` gravado (ou da sessão viva), nunca de sessão restaurada só para isso.

Proibido restaurar sessão só para conferir. A captura continua executando o `validateRestored`, de modo que as regras da SEC-020-A seguem valendo ao salvar.

### 4.2 Carga com validação única (B4)

Carregar = ler, conferir hashes, classificar (§4.4), decodificar, migrar se preciso (§4.5), **validar uma vez** → `ValidatedSnapshot` → montar a sessão **sem** revalidar (a segunda validação de `application_session.gd` sai) → usar o **mesmo** objeto como referência de "salvo" na interface, sem nova captura (a captura de `app_root.gd` depois de restaurar sai).

**A02 conta a operação completa do jogador:** carregar até a tela pronta = **uma** validação de domínio; salvar = **uma**.

### 4.3 Formato físico 2 (B2, C3)

Cabeçalho igual ao v1 (112 bytes, `magic "F1KS"`), com `formatVersion = 2`. Payload descomprimido:

```
offset 0   indexSize          u32   bytes do índice, ≤ 4 KiB
offset 4   índice             var_to_bytes(Dictionary)
offset 4+n snapshot           var_to_bytes(Dictionary)   snapshot lógico v6
```

**Índice** (coberto pelo SHA-256 do payload): `{"codec", "schemaVersion", "catalogVersion", "rngVersion", "modality", "sectionVersions": {módulo: versão}, "careerId"}`, exatamente esses campos, só tipos da §4.4.
- `careerId` identifica a carreira na listagem, na carga e na gravação **sem decodificar o snapshot** (substitui o `Format.peek` do formato 1) e **não** entra na comparação "índice igual ao do jogo" (§4.7).
- Na leitura completa, índice e snapshot devem coincidir campo a campo; senão `index_mismatch` (corrompida).

**Limites do formato 2:** descomprimido ≤ **32 MiB** (C3: o nativo não tem teto de itens antes de alocar; um arquivo de 91 KiB com 8 milhões de dicionários vazios levou o processo a 1,5 GB; 32 MiB é cerca de 6 vezes o save de 42 equipes do LEV), comprimido ≤ 16 MiB. Formato 1 mantém 64 MiB. Risco restante (save adulterado ainda pode consumir memória acima da meta de 600 MB) registrado no relatório (TD-26).

### 4.4 Codificador nativo e ordem de classificação (D-02, B3)

`native_codec.gd`:
- **Codificar:** `var_to_bytes(valor)`; `var_to_bytes_with_objects` proibido.
- **Decodificar:** `bytes_to_var` (sem objetos).
- **Conferência de tipos** recursiva, em pilha explícita, profundidade ≤ 64: só `null`, `bool`, `int`, `String`, `Array` sem tipo declarado e `Dictionary` sem tipo declarado com chaves `String`. Recusa `float` (incl. NaN), `StringName`, vetores, `Packed*Array`, `Array[int]` e demais listas tipadas, `Dictionary` tipado, objetos, `Callable`, `RID`, profundidade > 64.
- **Recodificar e comparar:** `var_to_bytes(decodificado)` idêntico ao recebido.

**Ordem de classificação na leitura do formato 2 (C01):**
1. Cabeçalho e hashes, como no v1 (tabela de `SALVAMENTOS.md` §2).
2. Descomprimir com o tamanho declarado (O-01). Ler `indexSize` e o **índice**, com as conferências acima. Índice ilegível ou fora dos tipos → **corrompida** `index_invalid`.
3. **Primeiro o `codec`**: desconhecido → incompatível, mesmo que falte campo. Depois, índice com `schemaVersion`, `rngVersion`, `modality`, `catalogVersion`, módulo ou versão de seção **que este jogo não conhece**, ou com **campo a mais** → **incompatível** `index_unknown_<campo>`, **sem** decodificar o snapshot. Catálogo conhecido é o do jogo ou um de `compatibleFrom`, a mesma regra do `peek` do formato 1. Campo a menos → corrompida.
4. Só então: decodificar o snapshot, conferir tipos, recodificar e comparar, conferir contra o índice. Falha aqui → **corrompida** (`payload_decode_failed`, `payload_type_<motivo>`, `payload_not_canonical`, `index_mismatch`).
5. Validação de domínio (§4.6 para a modalidade, depois o resto).

**Mudança do Godot:** toda atualização do motor roda a amostra do formato 2; se os bytes mudarem, muda o `codec` (ex.: `native-2`), que o jogo antigo classifica como incompatível pelo passo 3. Teste e mutação para codec futuro e para campo extra no índice.

### 4.5 Leitura de 1 e 2; migração

- `formatVersion` 1: lido pelo PlainCodec atual, inalterado; snapshot v1–v5 migrado até v6.
- `formatVersion` 2: §4.4.
- Outra versão física: incompatível `unsupported_format_version`.
- **Grava só o formato 2.** Slot pode misturar 1 e 2 até a terceira gravação; a rotação não muda.
- Aviso de conversão (DEV-011): carregar save v1–v5 avisa que, ao salvar, ele vira formato 2/v6 e não abre em versões antigas do jogo.

### 4.6 Modalidade, snapshot v6 (D-10, Rodada 27, B3, C7)

- Campo `modality` no estado da carreira **e** na prova da criação, único valor conhecido `"formula"`; a prova impede mudança depois.
- Passo v5 → v6 acrescenta `"formula"` aos dois lugares. Save v5 ou anterior que já traga o campo: corrompida, motivo interno `modality_unexpected`.
- Em v6, valor desconhecido → **incompatível**, motivo interno `modality_unknown` (o serviço acrescenta o prefixo `snapshot_`), conferido **antes** de `SnapshotLimits` e das seções (os tetos dariam corrompida); slot preservado (C01). No formato 2 isso já sai no passo 3 da §4.4 pelo índice.
- Nome exibido vem da localização; cartão "Fórmula Empire • Empire Silver".
- Uma única subida de versão para tudo o que a DEV-026A muda no estado: v6.

### 4.7 Índice no primeiro salvamento e na listagem (D-03, O-01, B2, B4)

- **O-01:** descomprimir o payload inteiro (5 ms para 4,3 MB, medido); o custo evitado é decodificar e validar o snapshot (76 ms + validação). Sem leitura parcial.
- Ao **gravar**, para cada cópia antiga do slot ainda não conhecida nesta execução: índice **igual** ao do jogo em uso (todos os campos, menos `careerId`) → tratada como compatível, sem validação de domínio; índice **diferente**, ilegível, ou cópia no formato 1 → classificação e validação completas, como hoje.
- Cópia aceita só pelo índice **não** entra em `_approved` (que significa "validada"); fica num conjunto próprio de "compatível pelo índice".
- **Listar** os cinco slots: só a **candidata** de cada slot é decodificada e validada, uma vez por execução (o cartão mostra nome, categoria e data, que não estão no índice); as demais cópias usam cabeçalho e índice (`careerId`, versões); formato 1 usa o `peek` atual. É o contrato atual da PERF-025.
- Incompatível continua **nunca** sobrescrita; corrompida pode ser substituída.

**Perda aceita (D-03, LEV §3.3):** cópia antiga com índice atual e conteúdo inválido só se revela ao carregá-la, e um defeito de validador não a protege como incompatível. A cópia mais recente nunca é o alvo da gravação.

### 4.8 Cópia incompatível: aviso e outro slot (D-11, B1, C4)

**Slot travado** = slot com ao menos uma cópia incompatível ou `foreign`.

- **Listar:** slot travado mostra "Há uma cópia de outra versão neste slot; ela será preservada".
- **Carregar** de slot travado: aviso antes de abrir, informando que esse slot não pode receber gravações enquanto a cópia existir.
- **Salvar** com o slot atual travado: oferecer **salvar em outro slot vazio**. Sem slot vazio: recusa com o motivo, como hoje. Nada é apagado.

**Regra `career_in_other_slot` revista (vale na gravação e na carga):**
1. **Um outro slot travado:** carregar e gravar C em X são permitidos se **todo outro** slot com C está travado. Depois de salvar em X, a sessão pertence a X; "Continuar" aponta para X, quando a ordem das cópias é conhecida.
2. **Cópia antiga do slot travado:** abrir uma cópia de C num slot travado, existindo C mais nova em X, exige escolha explícita, e o aviso diz **antes de abrir** que essa sessão **não poderá ser salva** em lugar nenhum enquanto a de X existir.
3. **Dois ou mais slots destravados com C, haja ou não outros travados** (destravamento após atualizar o jogo, ou carreira copiada para dois slots por fora): carregar exige escolha explícita, mostrando data e ordem; a **sessão aberta grava no slot de onde veio**. A escolha não é gravada em disco e se repete a cada abertura; "Continuar" leva à tela de slots. Nada é apagado.
4. **Cópia `foreign`:** a ordem é desconhecida e "Continuar" responde "incerto"; a regra 1 não decide a ordem nesse caso, e vale o aviso atual (C02).

**Mudança declarada:** a carreira copiada para dois slots por fora, hoje recusada (`career_in_other_slot`), passa à regra 3. Adaptar `test_dev008_c01_c04.gd` (caso da linha 109).

**Limite (C4):** cópia do formato 1 não tem índice; o aviso usa `schemaVersion` e `catalogVersion` lidos por `PlainCodec.find`, e uma incompatível **só pelo conteúdo** segue sem aviso até a gravação (limitação declarada).

### 4.9 Correções de segurança (D-08, B5, C1, C2)

Valem ao carregar e ao salvar. **Regra de ouro:** nenhuma regra nova recusa save legítimo — cada uma passa pelas amostras reais (§6), por carreira jogada até 31/12, por carreira encerrada e pelos casos legítimos nomeados abaixo (T07).

| ID | Regra exata | Onde | Não fazer |
| --- | --- | --- | --- |
| 06 Instalação inventada | Instalação com custo de construção maior que zero fora da abertura é recusada (toda instalação construída entra com custo 0; as da abertura vêm da prova) (C1) | `career_current.gd`, que já recebe a prova | Não mudar o contrato do `validateRestored` só para isso |
| 07 Receita repetida | (a) Transmissão agendada recusada se o razão já tem a da temporada. (b) **Conta global de níveis:** instalações da abertura + obras pagas e não canceladas − vendas = soma dos níveis atuais + obras em andamento | `commercial`; `facilities` | Não conferir por instalação (o razão não liga obra vendida à instalação) |
| 08 Instalação na obrigação | A chave de instalação de uma obrigação é uma instalação **atual** ou tem `facility_sale` no razão; obrigação **pendente** exige instalação atual, salvo a **de hoje** de uma vendida: a venda à 0h do dia 1, antes da fase da manutenção, deixa essa parcela a pagar de propósito (DEV-018, R1); **vencida** aceita a vendida | `facilities` | Não exigir manutenção futura |
| 08 Requisitante | Requisitante de obrigação é um módulo registrado | Núcleo (`module_transaction.gd`), que conhece o registro | `economy` não depende de `facilities` |
| 08 Referência no razão | Referência aceita por tipo de lançamento (pelo código: pagamento de obrigação sai com o ID da obrigação): `investor_capital` → investidor; `sponsor_income` → contrato de patrocínio; `broadcast_income` → a própria equipe; `facility_purchase` → instalação da abertura ou obra; `facility_sale` → instalação; `facility_cancel_refund` → obra; `facility_maintenance` → obrigação; `salary_*` → contrato de funcionário ou piloto, ou obrigação; `contract_termination` → contrato ou obrigação (multa paga pela fila das vencidas, DEV-021C, PEND-021C-02); `transfer_fee` → contrato novo; `transfer_income` → contrato encerrado; `loan_disbursement`, `loan_prepayment` → empréstimo; `loan_installment` → obrigação. Entidade encerrada continua válida. `development` e `marketing`: regra atual, sem recusa nova. Tipos futuros (academia) ganham linha na entrega que os criar | `economy` (razão) | Não aplicar às obrigações, que não têm referência |
| 09 Ofertas e contratos | Contrato sem o lançamento do recebimento da assinatura é recusado; oferta **e contrato** com temporada 1 acima do valor anual são recusados (C2) | `commercial` | Não comparar obra com o catálogo |
| 11 Empréstimos | Mais de 20 ativos, ou prazo fora da lista, recusados. O máximo (20) e a lista de prazos são **constantes no código**, que só crescem, separadas do catálogo; se o catálogo baixar o limite, save antigo continua abrindo | `economy` | Não ler do catálogo |
| Pessoas e mercado | Proposta para pessoa inexistente recusada; contrato ativo exige **lançamento de salário no razão ou obrigação** do contrato | `market`; `people` | Não exigir só a obrigação (contratação em dezembro não gera folha futura) |

**Casos legítimos nomeados (T07, devem abrir):** (1) instalação vendida com manutenção **vencida** ainda na seção; (2) funcionário contratado em dezembro, sem obrigação futura e com um lançamento no razão; (3) carreira em 31/12 depois de vendas e cancelamento (conta global da 07 fecha); (4) save anterior à DEV-015 aberto em 31/12 (PEND-SEC020-13 aceita); (5) carreira com manutenção, folha mensal e parcela de empréstimo já pagas (referências por obrigação); (6) contrato rescindido, com salário e multa no razão; (7) multa de rescisão paga pela fila das vencidas (referência por obrigação); (8) instalação vendida à 0h do dia 1, com a parcela de hoje pendente.

Cada correção: save adulterado recusado como **corrompido** com motivo próprio (o save adulterado da SEC-020 para a 07b — 4 contra 5 — passa a ser recusado), e mutação que a desliga detectada.

### 4.10 Medição em contêiner (C5, C6)

Saves sintéticos leve e pesado (LEV §3.1), ajustados ao snapshot v6 e **divididos em seções** dentro do teto de 100.000 valores por seção (C6), mais o cenário de 42 equipes da PERF-025. Medir, mediana de 5: salvar seguinte; primeiro salvamento após carregar com cópias de índice atual; carregar até a tela pronta. **À parte, sem prometer 2 s (C5):** primeiro salvamento após atualizar o jogo ou com cópias do formato 1, que valida tudo. Testes de desempenho pela menor de até 5 medições (PERF-TESTS-01).

### 4.11 APK de teste da D-04 (C8)

Preparar, sem gerar, um modo de teste que cria um mundo sintético de 42 equipes e mede salvar/carregar na tela de diagnóstico, **fora** de qualquer fluxo de jogador, gravando em **pasta própria**, nunca em `user://careers`. Build e instalação só com **autorização específica do criador** no momento. Se salvar passar de 2 s no aparelho, a gravação em segundo plano com aviso vira entrega própria (PEND-PERF025-04).

## 5. Aceite

| ID | Critério |
| --- | --- |
| A01 | Contagem de testes; adaptações listadas, incluindo `sample_modules.gd` (linha 160) e `test_perf011_t01_equivalence.gd` (linha 249), que criam instalações com custo positivo e passam a violar a 06 (que vale também durante o jogo), e `test_dev008_c01_c04.gd` (§4.8) |
| A02 | Uma validação de domínio por salvamento e uma por carga completa até a tela pronta, por contador; `ValidatedSnapshot` criado só por `CareerSnapshot` |
| A03 | Formato 2 gravado; formato 1 lido; slot misto rotaciona; amostras reais antigas abrem todas |
| A04 | Conferências do codificador recusam todos os casos da §4.4, incluindo `Array[int]`; recodificação idêntica; teto de 32 MiB |
| A05 | Índice com `careerId`; coerente com o snapshot; listagem decodifica só a candidata de cada slot, uma vez por execução; primeiro salvamento sem validação das cópias de índice atual, que não entram em `_approved` |
| A06 | Codec futuro, campo extra, versão ou modalidade desconhecida = incompatível preservada, sem decodificar o snapshot; demais falhas de conteúdo = corrompida |
| A07 | `modality` v6 no estado e na prova; v5 → v6; adulteração em v5 = corrompida |
| A08 | Outro slot: carregar os dois slots, Continuar, segundo salvamento, destravamento — conforme a §4.8; nada apagado |
| A09 | Correções da §4.9 com save adulterado e mutação; os oito casos legítimos nomeados abrem |
| A10 | Metas no contêiner: salvar ≤ 2 s (inclusive o primeiro após carregar com índice atual) e carregar ≤ 3 s com 42 equipes sintéticas; caso de transição medido à parte |
| A11 | Nada do LEV §3.5 ou da SEC-020 reaberto; suíte completa local registrada (OPS-CI-02) |

## 6. Testes

| ID | Tipo | Conteúdo |
| --- | --- | --- |
| T01 | Unidade | Contador de validações em salvar e em carregar até a tela; teste estático de criação do `ValidatedSnapshot` |
| T02 | Unidade | Formato 2: cabeçalho, índice com `careerId`, limites (32 MiB), classificação na ordem da §4.4 |
| T03 | Unidade | Codificador: bytes hostis do LEV §3.5 + `Array[int]` + `Dictionary` tipado + 8 milhões de dicionários vazios recusado pelo teto |
| T04 | Integração | Amostras reais v1–v5 (0.1.x, DEV-014, 015, 017, 018) e nova amostra DEV-019+020; gravação em formato 2; slot misto |
| T05 | Integração | Índice: igual, diferente, ilegível, formato 1; codec futuro e campo extra incompatíveis |
| T06 | Integração | Modalidade: v5 → v6, desconhecida (antes dos tetos), adulteração |
| T07 | Integração | Correções da §4.9 com saves adulterados; os oito casos legítimos nomeados; captura depois de ações sorteadas, inclusive à 0h do dia 1 |
| T08 | Integração | Outro slot: carregar os dois, Continuar, segundo salvamento, cópia antiga sem salvar, carreira em três slots (um travado, dois destravados), destravamento (sessão grava no slot de origem), carreira copiada por fora, `foreign`, sem slot vazio |
| T09 | Desempenho | §4.10 |

**Amostras novas** (nunca regravadas depois): save real da DEV-021+022 (formato 1, v5, `people` e `market` v2 com piloto contratado; a da DEV-019+020 já existe em `legacy_saves.gd`) e save do formato 2 (v6), gerados pelo jogo em `tests/fixtures/saves/`.

Mutações: M1 restaurar para conferir; M2 sem `Array[int]` na conferência; M3 sem recodificar; M4 índice não conferido contra o snapshot; M5 cópia de índice diferente sem validação; M6 codec desconhecido como corrompida; M7 campo extra aceito; M8 modalidade conferida depois dos tetos; M9 cópia pelo índice em `_approved`; M10 carga do outro slot sem a regra nova; M11 a M17, cada correção da §4.9 desligada; M18 teto de 32 MiB removido; M19 gravar em outro slot sem o de origem travado; M20 sessão destravada gravando em slot diferente do de origem; M21 índice sem conferir `catalogVersion`.

## 7. Riscos

| Risco | Mitigação |
| --- | --- |
| Formato do motor muda | `codec` no índice; amostra do formato 2 a cada atualização do Godot; codec novo = incompatível |
| Regra nova recusa save legítimo | Regra de ouro e casos nomeados da §4.9; amostras reais |
| Memória com save adulterado | Teto de 32 MiB; risco restante declarado |
| Duas cópias da mesma carreira em slots diferentes | Regra da §4.8 e escolha explícita; nada apagado |
| Metas não se confirmam no aparelho | APK de teste da D-04 com autorização; gravação em segundo plano como plano B |
| Tempo da suíte perto de 1.200 s | Testes de formato em memória; amostras pequenas |

## 8. Pendências

- **PEND-026A-01:** medição no aparelho (D-04), com autorização de build no momento.
- **PEND-026A-02:** gravação em segundo plano se o aparelho passar de 2 s (= PEND-PERF025-04).
- **PEND-026A-03:** aviso de incompatível só pelo conteúdo em cópia do formato 1 (C4).
- **PEND-026B-01:** **amostras reais de carreiras antigas com o mundo das rivais**, política da Rodada 22 (D-06, D-07), medição final. O nascimento (D-09) é da DEV-025A.
- PEND-PERF025-07 resolvida pela §4.8.

## 9. Revisão

Revisão documental por FEM-CCH. Sem alteração de código. Pacote CCGS 1.3.0 não lido (documental, indisponível nesta sessão); eixos `security-audit` e `perf-profile` aplicados por leitura própria do LEV-026, da SEC-020 e do parecer do #177.

## 10. Decisões do criador

**Aprovadas em 25/12/2026 21:19** (registro contínuo): D-01 a D-13 do LEV-026 como recomendadas; D-04 com APK de teste não publicado como exceção à regra de APK só no fim da 0.2.0, build sujeito a autorização no momento. **21:18** (#173): sem o aviso da cópia recusada até a DEV-026 — entregue aqui (§4.8).

**Pontos técnicos resolvidos na auditoria:** O-01 descomprimir tudo (§4.7); O-02 `ValidatedSnapshot` (§4.1–4.2); O-03 regra de carga e gravação em outro slot (§4.8). Nenhuma regra de jogo nova.
