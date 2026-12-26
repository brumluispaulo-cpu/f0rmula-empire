# DEV-026A — Persistência, parte A: validação única, formato 2 nativo, índice, modalidade e correções de segurança

**Revisão 1.0 · 25/12/2026 · Claude Chat (FEM-CCH) · Motorsport Empire · Fórmula Empire (en: Formula Empire)**

**Especificado, não implementado.** Decisões D-01 a D-13 do LEV-026 aprovadas pelo criador em 25/12/2026 21:19 (registro contínuo; §10), com base no levantamento [`LEV-026.md`](../analises/LEV-026.md). Ordem aprovada: CONT-003 → **DEV-026A** → DEV-025A → DEV-025B → DEV-026B. A implementação depende da auditoria desta especificação, da integração do PR nº 173 (PERF-025, mesmos arquivos) e do PR nº 141 (Rodada 27 na `main`, D-05), e de nova autorização.

## 0. Fontes

| Fonte | Uso |
| --- | --- |
| [`LEV-026.md`](../analises/LEV-026.md) §§3–5, §7, §8 | Medições, protótipos A/B, PEND-SEC020, migração, modalidade, decisões |
| Registro contínuo, 25/12/2026 21:19 | D-01 a D-13 |
| [`SALVAMENTOS.md`](../SALVAMENTOS.md) | Formato físico v1, classificação na leitura, protocolo transacional, política, snapshot v5 |
| [`SEC-020.md`](../analises/SEC-020.md), SEC-020-A (#170) | PEND-SEC020-06 a 13; `validateRestored`; teto por valor e por seção |
| PERF-025 (#173) e parecer do FEM-CCD | Caminho de gravação atual, contrato da §12.2, cópia recusada fora da listagem (C2), decisões de 21:18 |
| GDD-CONSOLIDADO §13B.1 (Rodada 27) | Chave `"formula"` — entra na `main` pelo PR nº 141 |
| GDD-MESTRE 028, 029F, 031A.29 | Slots, cópias, metas: salvar 2 s, carregar 3 s |

## 1. Objetivo

Salvar e carregar dentro das metas com o mundo de 42 equipes, antes de as rivais existirem (D-01): validar o estado **uma vez** por gravação, trocar o codificador pelo nativo do Godot com conferências próprias (D-02), conferir cópias antigas por um **índice** (D-03), gravar a modalidade (D-10), avisar e oferecer outro slot quando uma cópia antiga incompatível trava o atual (D-11) e fechar as falhas de segurança 06, 07, 08, 09 e 11 (D-08).

## 2. Escopo

**Inclui**
- validação única na gravação (§4.1) e na restauração (§4.2);
- formato físico **2**: cabeçalho v1 com `formatVersion = 2`, payload nativo (`var_to_bytes`) com **índice** à frente (§4.3–4.4); leitura de 1 e 2, gravação só de 2 (§4.5);
- snapshot lógico **v6** com `modality` no estado e na prova da criação (§4.6);
- índice das cópias antigas no lugar da validação completa no primeiro salvamento (§4.7);
- aviso da cópia incompatível ao listar e ao carregar, e salvar em outro slot vazio (§4.8; também resolve o aviso suspenso pela decisão 1 de 21:18 no #173);
- correções 06, 07, 08, 09 e 11, mais as equivalentes de pessoas e mercado (§4.9);
- amostras reais de bytes da DEV-019+020 e do formato 2 (§6);
- medição em contêiner com saves sintéticos de 42 equipes (§4.10); preparo do APK de teste da D-04 (§4.11).

**Exclui**
- mundo das rivais nas carreiras antigas (D-09) e medição final: DEV-026B;
- política da Rodada 22 (salvar antes da largada, D-06, D-07): DEV-026B, com eventos simulados; ligação à largada na 0.4.0;
- teto por seção das rivais (D04 do LEV-025): DEV-025A; aqui só o mecanismo de teto declarado por módulo continua como está;
- PEND-SEC020-10 (adiada, 0.4.0), 12 (encerrada), 13 (aceita);
- chave de assinatura estável (D-12): responsabilidade do criador, antes do primeiro APK cujos saves devam sobreviver;
- teto do razão (D-13, mantido).

## 3. Arquivos

| Pode alterar ou criar | Motivo |
| --- | --- |
| `core/infrastructure/save/` (gravação, leitura, slots, formato) | Formato 2, índice, validação única, aviso, outro slot |
| `core/infrastructure/save/native_codec.gd` (novo) | Codificador nativo com as conferências da §4.4 |
| `core/application/career/` (`career_session.gd` só no caminho de captura e restauração; `save_policy.gd`) | Validação única; `career_in_other_slot` revista (§4.8) |
| `core/domain/career/snapshot_*.gd`, migração v5 → v6, prova da criação | `modality` (§4.6) |
| Validadores entre seções (`validateRestored`) de `economy`, `commercial`, `facilities`, `people`, `market` | §4.9 |
| `ui/` só nas telas de slots e carregamento | Aviso e oferta de outro slot (texto e botão; sem tela nova) |
| `localization/pt_br.gd`, `localization/en.gd` | Textos do aviso e das recusas |
| `tests/…/test_dev026a_*`, amostras em `tests/fixtures/saves/`, adaptações listadas | Testes |
| `docs/SALVAMENTOS.md`, `docs/ESTADO-DA-CARREIRA.md`, `docs/CONTRATOS-TECNICOS.md`, `docs/REFERENCIAS-EXTERNAS.md` | Contrato e registro de uso |

Proibido: `simulation/`, regras de jogo dos módulos (só os validadores da §4.9 mudam), catálogos (nenhuma versão nova), `LEDGER_KEYS`. **Nunca regravar** as amostras de bytes já guardadas.

## 4. Projeto

### 4.1 Gravação com validação única (LEV §3.2)

Hoje: captura valida; `write_snapshot` restaura uma sessão inteira para conferir; a montagem dessa sessão valida de novo; a sessão é descartada.

Passa a ser:
1. **Capturar** o snapshot com **uma** validação completa (seções + `validateRestored` entre seções, SEC-020-A).
2. **Codificar** (§4.4) e conferir que **decodificar + recodificar** reproduz os mesmos bytes, sem nova validação de domínio.
3. Comprimir, SHA-256, escrita atômica, releitura dos bytes e comparação com os gravados (como hoje).

Proibido restaurar sessão só para conferir. A validação de domínio na gravação acontece **uma** vez.

### 4.2 Restauração com validação única

Carregar = ler, conferir hashes, decodificar com as conferências da §4.4, migrar se preciso (§4.5), **validar uma vez** e montar a sessão **sem** revalidar o que acabou de ser validado. A montagem recebe o snapshot já validado por um caminho que não aceita snapshot não validado (tipo ou marca interna, não flag pública).

### 4.3 Formato físico 2

Cabeçalho igual ao v1 (112 bytes, `magic "F1KS"`), com `formatVersion = 2`. Payload descomprimido:

```
offset 0   indexSize          u32   bytes do índice, ≤ 4 KiB
offset 4   índice             var_to_bytes(Dictionary)   ver abaixo
offset 4+n snapshot           var_to_bytes(Dictionary)   snapshot lógico v6
```

**Índice** (coberto pelo SHA-256 do payload, como tudo): `{"schemaVersion", "catalogVersion", "rngVersion", "modality", "sectionVersions": {módulo: versão}, "codec": "native-1"}`. Só tipos permitidos pela §4.4. O índice repete campos do snapshot; na leitura completa, índice e snapshot devem coincidir campo a campo, senão `payload_index_mismatch` (corrompida).

Limites: os do v1 (64 MiB descomprimido, 16 MiB comprimido). O nativo é ~33% maior em bruto (LEV §3.5): manter os limites e registrar a folga medida no relatório (TD-26).

### 4.4 Codificador nativo com conferências (D-02)

`native_codec.gd`:
- **Codificar:** `var_to_bytes(valor)` **sem objetos** (`var_to_bytes_with_objects` proibido).
- **Decodificar:** `bytes_to_var` (sem objetos) dentro do limite de tamanho; qualquer falha → corrompida `payload_decode_failed`.
- **Conferência de tipos** recursiva, em pilha explícita, profundidade máxima 64: só `null`, `bool`, `int`, `String`, `Array` **sem tipo declarado** e `Dictionary` **sem tipo declarado** com chaves `String`. Recusa: `float` (incl. NaN), `StringName`, vetores, listas compactas (`Packed*Array`), `Array[int]` e outras listas tipadas (o achado aberto do LEV §3.5), `Dictionary` tipado, objetos, `Callable`, `RID`, profundidade > 64 → corrompida `payload_type_<motivo>`.
- **Recodificar e comparar:** `var_to_bytes(decodificado)` deve ser **idêntico** ao recebido; diferença (bytes sobrando, chave repetida) → corrompida `payload_not_canonical`.
- O snapshot inteiro já é feito só desses tipos (PlainData); a conferência é a mesma regra no sentido inverso.

As provas do LEV §3.5 (objeto, truncado, UTF-8 inválido, lista de 2 bilhões, StringName, NaN, vetores, listas compactas, profundidade 70, bytes sobrando, chave repetida) viram testes (T03), mais `Array[int]`.

### 4.5 Leitura de 1 e 2; migração

- `formatVersion` 1: lido pelo PlainCodec atual, inalterado; snapshot v1–v5 migrado até v6.
- `formatVersion` 2: lido pelo §4.4.
- Outra versão física: incompatível `unsupported_format_version` (como hoje).
- **Grava só o formato 2.** Um slot pode misturar 1 e 2 até a terceira gravação; a rotação não muda.
- O aviso de conversão (DEV-011) continua: carregar um save v1–v5 avisa que, ao salvar, ele vira formato 2/v6 e não abre mais em versões antigas do jogo.

### 4.6 Modalidade, snapshot v6 (D-10, Rodada 27)

- Campo `modality` no estado da carreira **e** na prova da criação, com o único valor conhecido `"formula"`; a prova impede mudança depois (mesmo caminho do `endedAt` na v5).
- Passo v5 → v6 acrescenta `"formula"` aos dois lugares. Save v5 ou anterior que já traga o campo: adulteração, corrompida `snapshot_modality_unexpected`.
- Em v6, valor desconhecido → **incompatível** `snapshot_modality_unknown`, conferido **antes** das demais conferências de conteúdo; o slot fica preservado (C01).
- O nome exibido vem da localização (`Fórmula Empire`/`Formula Empire`), nunca do save. Cartões de slot: "Fórmula Empire • Empire Silver".
- Uma única subida de versão para tudo o que a DEV-026A muda no estado: v6.

### 4.7 Índice no primeiro salvamento (D-03, PEND-PERF025-06)

Ao gravar, para cada cópia antiga do slot ainda não aprovada nesta execução:
- ler cabeçalho e hashes; ler **só** `indexSize` + índice (descomprimindo só o necessário, ou o payload inteiro se a descompressão parcial não for possível — o custo de decodificar o snapshot é o que se evita);
- índice **igual** ao do jogo em uso (todos os campos) → tratada como compatível, sem validação de domínio;
- índice **diferente**, ilegível, ou cópia no formato 1 → validação completa, como hoje (formato 1 não tem índice);
- incompatível continua **nunca** sobrescrita; corrompida pode ser substituída (como hoje).

**Perda aceita (D-03, LEV §3.3):** cópia antiga com índice atual e conteúdo inválido só se revela ao carregá-la, e um defeito de validador não a protege como incompatível. A cópia mais recente nunca é o alvo da gravação.

### 4.8 Cópia incompatível: aviso e outro slot (D-11; decisão 1 de 21:18)

- **Listar slots:** slot com alguma cópia incompatível ou `foreign` mostra o aviso "Há uma cópia de outra versão neste slot; ela será preservada". A listagem usa o índice (§4.7) e o cabeçalho, sem validação completa (não reintroduz o custo que a PERF-025 tirou).
- **Carregar** de slot com cópia incompatível: aviso antes de abrir, informando que esse slot não poderá receber novas gravações enquanto a cópia existir.
- **Salvar** com o slot travado: em vez de só recusar, oferecer **salvar em outro slot vazio**. A regra `career_in_other_slot` passa a permitir a mesma carreira em um segundo slot **somente** quando o slot de origem está travado por cópia incompatível; nada é apagado. Sem slot vazio: recusa com o motivo, como hoje.
- Nenhuma cópia é apagada automaticamente em nenhum caso.

### 4.9 Correções de segurança (D-08)

Todas em `validateRestored` (enxerga outras seções), valendo **ao carregar e ao salvar**. Regra de ouro (LEV §4): **nenhuma regra nova recusa save legítimo** — cada uma passa antes pelas amostras reais (§6), por carreira jogada até 31/12 e por carreira encerrada (T07).

| ID | Correção | Não fazer |
| --- | --- | --- |
| 06 Instalação inventada | Instalação sem obra lançada só é aceita se constar da **prova da criação**; `validateRestored` passa a receber a prova | — |
| 07 Receita paga de novo | Recusar transmissão agendada se o razão já tem a da temporada; conferir os níveis de instalação contra as vendas lançadas (nível vendido duas vezes) | — |
| 08 Referências soltas | Recusar obrigação com requisitante inexistente, com número de instalação que não é instalação e com tipo de referência incompatível (receita ligada a empréstimo) | **Não** exigir manutenção futura (em dezembro ou após venda ela não existe) |
| 09 Ofertas, contratos, obras | Recusar contrato sem o lançamento do recebimento da assinatura; recusar oferta cuja temporada 1 passe do valor anual | **Não** comparar obra com o catálogo (muda entre versões) |
| 11 Empréstimos | Recusar mais de 20 ativos (PEND-016-03) e prazo fora da lista de prazos, conferida contra uma lista que só cresce | — |
| #165 Pessoas e mercado | Recusar proposta para pessoa inexistente e contrato sem folha correspondente | — |

Cada correção: save adulterado recusado como **corrompido** com motivo próprio, e mutação que a desliga detectada (§6).

### 4.10 Medição em contêiner

Dois saves sintéticos (leve e pesado do LEV §3.1), ajustados ao snapshot v6, mais o cenário de 42 equipes da PERF-025. Medir: salvar seguinte, primeiro salvamento após carregar, carregar; mediana de 5. Registrar no relatório com a faixa (contêiner oscila até 40%). Testes de desempenho pela menor de até 5 medições (PERF-TESTS-01).

### 4.11 APK de teste da D-04

Preparar, sem gerar, um modo de teste que cria um mundo sintético de 42 equipes e mede salvar/carregar na tela de diagnóstico, **fora** de qualquer fluxo de jogador. O build e a instalação só com **autorização específica do criador** no momento (D-04 é exceção à regra de APK só no fim da 0.2.0, não autorização de build). Se salvar passar de 2 s no aparelho, a gravação em segundo plano com aviso vira entrega própria (PEND-PERF025-04).

## 5. Aceite

| ID | Critério |
| --- | --- |
| A01 | Contagem de testes; adaptações listadas |
| A02 | Uma validação de domínio por gravação e uma por restauração, provadas por contador em teste |
| A03 | Formato 2 gravado; formato 1 lido; slot misto rotaciona corretamente; amostras reais antigas abrem todas |
| A04 | Conferências do codificador recusam todos os casos da §4.4, incluindo `Array[int]`; recodificação idêntica |
| A05 | Índice coerente com o snapshot; índice divergente = corrompida; primeiro salvamento sem validação completa das cópias de índice atual |
| A06 | `modality` em v6 no estado e na prova; v5 → v6; desconhecida = incompatível preservada; adulteração em v5 = corrompida |
| A07 | Aviso na listagem e no carregamento; salvar em outro slot vazio sem apagar nada; sem slot vazio, recusa |
| A08 | 06, 07, 08, 09, 11 e #165 corrigidas, cada uma com save adulterado e mutação; nenhuma recusa as amostras reais, a carreira até 31/12 e a encerrada |
| A09 | Metas no contêiner: salvar ≤ 2 s, inclusive o primeiro após carregar, e carregar ≤ 3 s com 42 equipes sintéticas; medições no relatório |
| A10 | Nada do LEV §3.5 ou da SEC-020 reaberto; suíte completa local registrada (OPS-CI-02) |

## 6. Testes

| ID | Tipo | Conteúdo |
| --- | --- | --- |
| T01 | Unidade | Contador de validações na gravação e na restauração |
| T02 | Unidade | Formato 2: cabeçalho, índice, limites, classificação na leitura |
| T03 | Unidade | Codificador: todos os bytes hostis do LEV §3.5 + `Array[int]` + `Dictionary` tipado |
| T04 | Integração | Leitura das amostras reais v1–v5 (0.1.x, DEV-014, 015, 017, 018) e da nova amostra DEV-019+020; gravação em formato 2; slot misto |
| T05 | Integração | Índice no primeiro salvamento: igual, diferente, ilegível, formato 1 |
| T06 | Integração | Modalidade: v5 → v6, desconhecida, adulteração |
| T07 | Integração | Correções da §4.9 com saves adulterados; carreira até 31/12 e encerrada aceitas |
| T08 | Integração | Aviso e outro slot; sem slot vazio |
| T09 | Desempenho | §4.10 |

**Amostras novas** (nunca regravadas depois): save real da DEV-019+020 (formato 1, v5) e save do formato 2 (v6), gerados pelo jogo e guardados em `tests/fixtures/saves/`.

Mutações: M1 restaurar para conferir de novo; M2 conferência de tipos sem `Array[int]`; M3 sem recodificar e comparar; M4 índice não conferido contra o snapshot; M5 cópia de índice diferente sem validação; M6 modalidade desconhecida tratada como corrompida (sobrescrevível); M7 até M12, cada correção da §4.9 desligada; M13 `career_in_other_slot` liberada sem slot travado.

## 7. Riscos

| Risco | Mitigação |
| --- | --- |
| Formato do motor muda entre versões do Godot | `codec: "native-1"` no índice; recodificação idêntica detecta mudança; versão do motor fixada (4.7.2) |
| Regra nova recusa save legítimo | Regra de ouro da §4.9; amostras reais; carreira até 31/12 e encerrada |
| Metas não se confirmam no aparelho | APK de teste da D-04 com autorização; gravação em segundo plano como plano B |
| Tempo da suíte perto de 1.200 s | Testes de formato em memória; amostras pequenas |

## 8. Pendências

- **PEND-026A-01:** medição no aparelho (D-04), com autorização de build no momento.
- **PEND-026A-02:** gravação em segundo plano se o aparelho passar de 2 s (= PEND-PERF025-04).
- **PEND-026B-01:** mundo das carreiras antigas (D-09), política da Rodada 22 (D-06, D-07), medição final.

## 9. Revisão

Revisão documental por FEM-CCH. Sem alteração de código. Pacote CCGS 1.3.0 não lido (documental, indisponível nesta sessão); eixos `security-audit` e `perf-profile` aplicados por leitura própria do LEV-026 e da SEC-020.

## 10. Decisões do criador

**Aprovadas em 25/12/2026 21:19** (registro contínuo): D-01 a D-13 do LEV-026 como recomendadas; D-04 com APK de teste não publicado como exceção à regra de APK só no fim da 0.2.0, build sujeito a autorização no momento. **21:18** (#173): sem o aviso da cópia recusada até a DEV-026 — entregue aqui (§4.8).

**Pontos técnicos para a auditoria:** O-01 ler só o índice sem descomprimir o payload inteiro (DEFLATE não permite acesso aleatório; avaliar `decompress` com limite parcial ou aceitar descomprimir); O-02 caminho tipado para a montagem sem revalidar; O-03 `career_in_other_slot` revista.
