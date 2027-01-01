# Estado da carreira (DEV-005)

Revisão 2.13 | 01/01/2027 (2.13: decisões das rivais, transferência e reposição, com `people` na versão 5, `market` na 4 e `rivals` na 2, DEV-025B parte 1; 2.12: seção `rivals` e contrato com equipe em `people`, versão 4, DEV-025A; 2.11: modalidade e snapshot v6, DEV-026A; 2.10: multa de rescisão adiada em `economy` e a conferência dela em `people`, sem mudança de forma, DEV-021C; 2.9: jovens em `people` e `market`, versão 3, e seção `academy`, DEV-023+024; 2.8: pilotos, papéis e rescisão nas seções `people` e `market`, versão 2, DEV-021+022; 2.7: seções `people` e `market`, DEV-019+020; 2.6: seção `facilities`, DEV-018; 2.5: fim de carreira, snapshot v5 e seção `economy` versão 2, DEV-017; 2.4: reputação em décimos, snapshot v4 e seção `commercial`, DEV-015; 2.3: snapshot v3, prova da criação e estado corrente, DEV-011; 2.2: consulta de visão geral, DEV-007; 2.1: correções C01–C03 da auditoria do DEV-006; 2.0: criação da equipe, DEV-006; 1.1: correções DEV-005-C01 a C03) | v0.1.0 | Especificações: [entregas/DEV-005.md](entregas/DEV-005.md), [entregas/DEV-006.md](entregas/DEV-006.md), [entregas/DEV-011.md](entregas/DEV-011.md)

> As seções 1–7 descrevem a fundação do DEV-005. A §8 descreve o que o DEV-006 acrescentou (estado v2, fase `team_created`, cotação, confirmação e tela). A §10 descreve o que a DEV-011 mudou (prova da criação, estado corrente e snapshot v3). Onde houver diferença, prevalece a seção mais recente.

Fundação funcional de uma sessão de carreira **em memória**:

- estado central validado e identidade estável;
- data e temporada iniciais;
- referência ao catálogo do DEV-004;
- rascunho de criação da equipe;
- RNG determinístico, sequência de comandos e contador de entidades;
- snapshot lógico para a futura persistência (DEV-008).

**Ainda não existem:**

- telas, slots, arquivos de save ou calendário/avanço de tempo;
- economia, contratos, pilotos, funcionários, carros ou corrida;
- criação final da equipe (DEV-006).

Contratos gerais (Result, Command/Query, ApplicationSession, portas, RNG) em [CONTRATOS-TECNICOS.md](CONTRATOS-TECNICOS.md).

## 1. Arquitetura e propriedade

| Camada | Arquivo | Papel |
| --- | --- | --- |
| `core/domain/career/` | `career_state.gd` | Entrada única do estado para o resto do projeto; delega aos arquivos abaixo (REFAC-011) |
| | `career_state_shape.gd` | Forma do estado, fases, responsáveis por campo, estado inicial |
| | `career_draft.gd` | Regras das escolhas do rascunho |
| | `career_opening.gd` | Estado de abertura e prova da criação |
| | `career_current.gd` | Estado corrente contra a prova, e instalações |
| | `career_ledger.gd` | Livro-caixa |
| | `career_state_v1.gd` | Conversão do estado v1 |
| | `career_catalog.gd` | Índice do catálogo (revalida o contrato do DEV-004, monta defaults e opções) |
| | `entity_id_allocator.gd` | Alocação e leitura puras de IDs de entidades |
| | `career_snapshot.gd` | Forma e validação do snapshot lógico |
| | `snapshot_migrations.gd` | Cadeia de migração do snapshot, v1 → v2 → v3 → v4 → v5 → v6 (DEV-011, DEV-015, DEV-017, DEV-026A) |
| | `validated_snapshot.gd` | Snapshot validado e travado; só `career_snapshot.gd` o cria (DEV-026A) |
| `core/application/career/` | `career_session.gd` | Fachada da sessão: create, restore, execute, query, capture_snapshot |
| | `career_handlers.gd` | Comandos e consultas da carreira |
| | `career_catalog_loader.gd` | Leitura dos catálogos pela `CatalogReaderPort` |
| `core/application/` | `draw_scope.gd` | Invólucro de sorteio com escopo (R04) |
| `ui/composition/` | `career_composition.gd` | Único ponto que conhece o leitor de produção e o RNG concreto |

**Proprietário do estado.**

- O único dono do estado confirmado é a `ApplicationSession` interna de cada sessão. A fachada `CareerSession` só delega e não guarda uma segunda cópia.
- O índice de catálogo fica **fora** do estado. Ele é imutável por convenção e é passado por `bind` aos manipuladores e ao validador.
- Não há singleton, autoload, service locator nem estado global. Duas sessões coexistem sem compartilhar nada mutável.

**Composição.**

- `CareerComposition` é um `RefCounted`: não é cena, nem autoload, e não é chamada no boot nem por telas.
- Cada chamada cria o próprio leitor (`open_default`) e o próprio RNG, de posse exclusiva da sessão devolvida.

**Privacidade.** O GDScript não tem campos privados. A API pública não devolve a fonte RNG, o dispatcher nem o estado interno, mas código interno ainda pode ler campos com `get()`. A proteção evita vazamento **acidental**; não é um sandbox.

## 2. Estado lógico v1

```
{careerId: String, catalogVersion: String, phase: "setup_pending",
 season: int, month: int, day: int, categoryId: String, reputation: int,
 nextEntitySequence: int, draft: Dictionary, team: null, finance: null, facilities: []}
draft = {name, countryId, primaryColor, secondaryColor, symbolId, liveryId, investorId}  (cada um null ou valor válido)
```

**Formato.**

- As chaves são exatamente essas, todas String: campo ausente ou extra reprova.
- Os tipos são exatos: `int` não aceita `float`, `bool` ou `String`.
- São recusados StringName (em chave ou valor), chave `int`, Object, Callable, NaN/Inf, dados cíclicos e profundidade acima de 64.
- Não há conversão silenciosa.

**Defaults** (lidos pela porta, catálogo `career_defaults`):

- temporada 1, em 1º de janeiro;
- categoria `category:f3000`;
- reputação 10, guardada como 100 décimos desde a DEV-015 (§13);
- `nextEntitySequence` 1;
- fase `setup_pending`.

Não há ano civil nem data do dispositivo. A data é validada pelo mês, com fevereiro de 28 dias (o mesmo modelo do DEV-004). O calendário definitivo virá na versão 0.2.0.

**Fase de rascunho.**

- `season`, `month`, `day`, `categoryId` e `reputation` precisam ser iguais aos defaults e não são editáveis por comando.
- `nextEntitySequence` precisa ser 1: o rascunho não aloca IDs.
- `team` e `finance` são `null` e `facilities` é `[]`. Isso significa: sem equipe constituída, sem capital ou saldo (nem zero), sem instalações, sem calendário e sem resultado esportivo.
- No DEV-005, `phase` diferente de `setup_pending` era recusada. Desde o DEV-006, `team_created` também é válida, mas só com o estado criado completo e coerente (§8). Desde a DEV-011, essa coerência é conferida contra a prova da criação (§10).
- O DEV-006 preencherá `team`, `finance` e `facilities` atomicamente, com IDs alocados e dinheiro inteiro.

**`careerId`.**

- É um StableId no namespace `career:`, fornecido pelo chamador técnico.
- É independente do nome e do slot, e nunca vem de hora, índice ou RNG.
- A unicidade global entre carreiras será garantida no DEV-008, junto com os slots.

**Validação.** Roda na criação, na restauração e **antes de confirmar cada comando**: o validador é injetado na `ApplicationSession`. Um manipulador que devolve um estado estruturalmente simples, mas semanticamente inválido (por exemplo, com saldo inserido), é barrado sem confirmar nada.

**Códigos de erro do estado.**

| Situação | Código | `reason` típicos |
| --- | --- | --- |
| Estado incoerente com o catálogo ou com o contrato | INVALID_STATE | `missing_field`, `unexpected_field`, `key_not_string`, `wrong_type`, `invalid_date`, `setup_defaults_mismatch`, `setup_has_allocations`, `setup_has_team`, `setup_has_finance`, `setup_has_facilities`, `unsupported_phase`, `catalog_version_mismatch`, `invalid_career_id`, `state_not_plain` |

O contexto traz `field` com o caminho (ex.: `state.draft.name`), sem copiar valores arbitrários.

## 3. Catálogo e inicialização

- **Versão do catálogo.** `CatalogReaderPort.catalog_version() -> String` é novo nesta entrega. Na porta base, o default é `""`, e versão vazia **não** é válida.
- **Validação do índice.** `CareerCatalog.build` revalida o payload lógico recebido pela porta:
  - converte o dinheiro de volta para string canônica e decodifica de novo com `CatalogSchema`;
  - roda `CatalogSetValidator` e `CatalogContentRules`.

  Assim, uma porta injetada defeituosa falha explicitamente, sem fallback. Nomes e preços não são repetidos no código.
- **Falhas da porta.** Cada uma gera um erro explícito e **nenhuma sessão parcial**. A tabela vale para a criação da sessão. Na restauração, com exceção da porta nula, todas saem como INTERNAL_ERROR (`catalog_unavailable`, com `cause`), porque o defeito é do aplicativo e não do save (§10.4):

| Falha | Código | `reason` |
| --- | --- | --- |
| Porta nula | INVALID_ARGUMENT | `missing_dependency` |
| Versão vazia | INVALID_STATE | `catalog_version_missing` |
| Versão desconhecida | NOT_IMPLEMENTED | `unsupported_catalog_version` |
| Result malformado | INTERNAL_ERROR | `catalog_port_malformed_result` |
| Erro de leitura | código da porta | `catalog_read_failed` |
| Conteúdo incoerente | INVALID_STATE | — |

- **Fonte aleatória.** Precisa capturar um estado no formato `{schemaVersion: 1, algorithm: "pm48271-v1", state: int}`, com `state` na faixa do contrato **[1, 2147483646]** (C02). A porta base (`{}`) e estados 0, negativos ou ≥ 2147483647 são recusados. Criar a sessão não consome RNG.
- **Composição real.** `CareerComposition.create_new(career_id, seed)`:
  - recebe uma seed inteira explícita em [1, 2147483646], sem seed por relógio nem default silencioso (a seed do jogador é decisão do DEV-006);
  - abre o leitor com `open_default`;
  - cria o RNG com `Rng.create(seed)`;
  - chama `CareerSession.create`.

## 4. Comandos e consultas

| Tipo | Entrada | Efeito |
| --- | --- | --- |
| `career:set_draft` | patch com um ou mais campos do rascunho (`null` limpa) | tudo-ou-nada; sem RNG nem IDs |
| `career:clear_draft` | `{}` | rascunho todo `null`; o no-op aceito também avança a sequência |
| `career:get_state` | `{}` | DTO completo (cópia) |
| `career:get_creation_options` | `{}` | opções do catálogo (cópia) |

**Regras do rascunho.**

- Patch vazio, campo desconhecido ou payload não vazio em `clear_draft`: INVALID_ARGUMENT.
- **Nome:**
  - String não vazia, sem espaço nas pontas;
  - sem caracteres de controle (< U+0020, U+007F–U+009F, U+2028/2029);
  - até **160** caracteres. Esse teto é técnico e provisório; a regra final é do DEV-006.
- **Cores:** `#RRGGBB` canônico em maiúsculas, sem conversão automática e sem regra de contraste por enquanto.
- **Referências:**
  - `countryId`, `symbolId` e `liveryId` precisam existir no catálogo do tipo certo. Referência inexistente gera NOT_FOUND (`unknown_reference`); referência que não é String gera INVALID_ARGUMENT.
  - `countryId` não dá vantagem nenhuma (016.29).
  - `investorId` só aceita os **cinco** investidores com oferta inicial. Os outros dez geram INVALID_ARGUMENT (`investor_not_initial_offer`).
- O rascunho não atribui dinheiro, não instala a sede e não firma contrato.

**Opções de criação.** O DTO de `get_creation_options` traz:

- `catalogVersion`;
- `entryCategory`: id, nomes, `annualCostCapCents` e `minimumCoreFacilityLevel`;
- `countries` (32), `symbols` (8) e `liveries` (4);
- `initialInvestors` (5): investidor, perfil, `capitalCents` e `targetConstructorsPosition` da categoria de entrada;
- `facilities` (14): tipos e custos base, sem compra.

Tudo vem na ordem autorada, com dinheiro em int64. Não há cálculo de receita ou contrato, oferta aleatória nem RNG.

**Tipos desconhecidos.** Geram NOT_IMPLEMENTED. Não existem comandos para avançar tempo, finalizar, salvar, correr, mexer em saldo ou reservar IDs.

Sequência, conflito, rollback, overflow e adulteração seguem o DEV-002 (CONTRATOS-TECNICOS §3).

## 5. IDs de entidades

- **Formato.** `<namespace>:<decimal canônico>`, com um contador único por carreira (`nextEntitySequence`, int64 ≥ 1). Exemplo: `team:1`, depois `facility_instance:2`.
- **Avanço.** O contador avança com `Int64.add` verificado. Em INT64_MAX, a alocação devolve OVERFLOW e não emite ID: não há wrap nem reaproveitamento.
- **Namespaces.** Allowlist técnica: `team`, `facility_instance`, `obligation` (DEV-014), `sponsor_offer` e `sponsor_contract` (DEV-015), `loan` (DEV-017) e `facility_work` (DEV-018). O nome do usuário nunca é concatenado.
- **Uso.** O alocador é puro (`allocate`, `allocate_many` tudo-ou-nada). Ele é aplicado só na **cópia de trabalho** de um comando: se o comando falha, o contador confirmado não muda.
- **Situação atual.** Nesta entrega nenhum comando aloca IDs. O primeiro consumidor será a criação do DEV-006.

## 6. Snapshot lógico (em memória)

```
{schemaVersion: 6, payload: {state: Dictionary, creation: Dictionary | null,
 modules: {<moduleId>: {sectionVersion: int, data: Dictionary}},
 confirmedSequence: int,
 rng: {schemaVersion: 1, algorithm: "pm48271-v1", state: int}}}
```

`creation` e `modules` entraram na v3 (§10). As versões 1 e 2 não os têm e continuam aceitas na restauração (§8.5). A v4 tem a forma da v3 e a reputação em décimos (§13.1); a v5 acrescenta `endedAt` ao estado e à prova (§12.2), e a v6, `modality` (§12.3).

**Escopo.** Não é o formato físico de save: não tem JSON, arquivo, slot, hash, data real nem estado gráfico. A representação física de int64 e as cópias ficam em [SALVAMENTOS.md](SALVAMENTOS.md). `catalogVersion` fica dentro de `state` (corrente) e de `creation` (histórica).

**Captura.** `CareerSession.capture_snapshot()` devolve uma cópia defensiva, sempre na v6. `capture_validated()` devolve o mesmo conteúdo como `ValidatedSnapshot`, que é o que se grava (DEV-026A). Desde a correção C02, o snapshot montado é **revalidado integralmente** antes de sair, inclusive a faixa do RNG, a prova, o estado contra o catálogo e as seções. Se a fonte passar a capturar um estado inválido depois da abertura, o resultado é INTERNAL_ERROR (`snapshot_invalid`), nunca um snapshot normal que depois não restauraria.

- Em sessão **bloqueada** por falha de rollback (DEV-002-C02), devolve INVALID_STATE (`session_blocked`), nunca um snapshot normal enganoso.
- A recuperação técnica é `recovery_info()`, com `state`, `creation`, `modules`, `confirmedSequence` e `expectedRandomState`, sem auto-save.

**Restauração.** `CareerSession.restore(snapshot, reader, random)` cria uma instância **nova**. O quarto argumento, opcional, é o registro de módulos; sem ele a sessão não tem módulos. Os slots separam os dois passos: `CareerSession.validate` devolve um `ValidatedSnapshot`, e `CareerSession.open` monta a sessão sobre ele sem validar de novo (DEV-026A).

1. Carrega o catálogo e valida o snapshot inteiro contra ele, na ordem da §10.4. Entre as conferências:
   - chaves exatas e tipos: erro de forma do envelope gera INVALID_ARGUMENT;
   - versões: snapshot ou RNG com versão desconhecida, ou algoritmo diferente, geram NOT_IMPLEMENTED;
   - sequência ≥ 0;
   - estado de RNG em [1, 2147483646] (C02);
   - prova, estado e seções contra o catálogo injetado.
2. Restaura a fonte aleatória nova e confere a captura efetiva: uma restauração "bem-sucedida" que não restaura gera INTERNAL_ERROR (`random_restore_mismatch`).
3. Só então cria a sessão.

Uma falha não afeta nenhuma sessão viva. `CareerComposition.restore(snapshot)` confere o cabeçalho antes de criar o RNG e usa um leitor e um RNG novos.

**Replay.** A mesma sequência de comandos depois da retomada produz os mesmos dados (T07, T13). O replay técnico do DEV-002 (T09) continua intacto.

## 7. Limites e decisões técnicas

- **Reentrância (C01).** A guarda cobre a operação **inteira**:
  - no `execute`: captura do RNG, manipulador, validador, commit/rollback, restauração e conferência do RNG;
  - no `query`: a consulta inteira;
  - no `capture_snapshot`: a captura, inclusive a da porta.

  Qualquer chamada a `execute`, `query` ou `capture_snapshot` vinda de manipulador, validador ou callback de porta devolve INVALID_STATE (`reentrant_call`). Ela não consome RNG e não causa commit duplo. A guarda é liberada em todos os caminhos; um erro de script interno vira INTERNAL_ERROR (`session_internal_failure`).
- **Rollback verificado (C02).** Depois de `restore_state`, a captura efetiva precisa ser igual à anterior. Se divergir, a sessão bloqueia (`restore_result: mismatch`).
- **Sorteio (C02).** `next_int(bound)` exige bound `int` ≥ 1 e um resultado em [0, bound); fora disso, INTERNAL_ERROR (`random_port_value_out_of_range`).
- **Consultas.** Não recebem RNG e não alteram estado, sequência nem RNG.
- **Desempenho (R01).** O estado mínimo real custa ~0,15 ms por comando e ~0,06 ms por consulta. Medições completas e próximos passos estão no [DEV-005-RELATORIO.md](entregas/DEV-005-RELATORIO.md) §6.

## 8. Criação da equipe (DEV-006)

Especificação: [entregas/DEV-006.md](entregas/DEV-006.md). Escopo aprovado pelo criador em 07/12/2026.

### 8.1 Estado v2

- **Rascunho:** ganhou `researchCenterIds`, um array **canônico** de IDs únicos de centros de pesquisa selecionáveis.
  - A ordem é a autorada no catálogo; ordem diferente é recusada (`selection_not_canonical`), sem reordenação silenciosa.
  - `[]` significa nenhum centro escolhido; `null` é recusado.
  - Obrigatórias (`mandatory_facility_not_selectable`) e indisponíveis (`facility_unavailable_in_creation`) são recusadas.
- **Recorte da compra inicial (029B.06–08):**
  - as quatro obrigatórias em nível 1, sempre incluídas;
  - mais a escolha dos sete centros `research_*` em nível 1;
  - túnel de vento, supercomputador e centro de treinamento ficam **indisponíveis na criação**. Continuam no catálogo e isso não é regra definitiva de construção.
- **Custo de nível 1:** `baseBuildCents × incrementalBuildPercent(nível 1) / 100`, exato em int64 (hoje 100%).
- **Fase `team_created`** (forma normativa; chaves e tipos exatos):

```
draft: null
team: {id: "team:1", name, countryId (sede fixa), primaryColor, secondaryColor, symbolId, liveryId,
       categoryId, initialInvestor: {investorId, profileId, capitalCents, targetConstructorsPosition,
       acceptedSeason, acceptedMonth, acceptedDay}}
finance: {capitalReceivedCents, infrastructureCostCents, cashCents,
          ledger: [{entry, kind, referenceId, amountCents, season, month, day}]}
facilities: [{id: "facility_instance:<n>", facilityId, level: 1, costCents,
              acquiredSeason, acquiredMonth, acquiredDay}]   (ordem autorada do catálogo)
nextEntitySequence: 2 + quantidade de instalações
```

- **Livro-caixa (`ledger`):**
  - a entrada 1 é `investor_capital` (`+capital`, referência ao investidor);
  - depois vem uma `facility_purchase` por instalação (`−custo`, referência à instância);
  - a soma das entradas é igual a `cashCents`.
- **O que não existe:** transmissão, patrocínio, folha, empréstimo, juros ou manutenção cobrada.
- **Instalações:** fora do teto de custos; não simulam teto consumido nem manutenção.
- **Datas, categoria e reputação:** na criação são iguais aos defaults (1/1, temporada 1, Empire Bronze, reputação 10,0). Não há avanço automático. Depois, só o módulo responsável pode alterá-las (§10.2).
- **Revalidação do estado criado, por reconstrução** (desde a DEV-011, aplicada à prova da criação, §10.1):
  1. a seleção (identidade, investidor e centros) é extraída do próprio estado e validada como rascunho;
  2. ela passa pelo mesmo construtor da confirmação;
  3. o resultado precisa ser **exatamente igual** ao estado (`ExactCompare`, tipos exatos).

  Preço, saldo, capital, meta, IDs, níveis, contador, datas e livro-caixa falsificados na prova são recusados (`team_state_mismatch`, com o caminho da primeira diferença).
- **Limite:** uma edição coerente de identidade num snapshot (por exemplo, outro país válido, na prova e no estado) é indistinguível de uma criação legítima. A integridade física do snapshot é do DEV-008.

### 8.2 Nome da equipe (resolve R-DEV005-01; revisado em C01)

`core/domain/career/team_name_policy.gd`:

- **Aceito:**
  - 1 a 160 code points (limite técnico);
  - qualquer alfabeto, inclusive RTL, sem controles bidi;
  - acentos pré-compostos ou com marca combinante depois de uma base;
  - emoji com seletor de variação, tom de pele, ZWJ e keycap;
  - bandeiras por indicadores regionais e por sequência de tags (U+1F3F4 + tags + U+E007F);
  - ZWJ/ZWNJ entre caracteres visíveis (persa, línguas índicas, sequências de emoji).
- **Recusado:**
  - espaços Unicode nas pontas ou nome só de espaços (`name_untrimmed`);
  - controles C0/C1 e U+2028/2029 (`name_control_character`);
  - surrogates isolados, não-caracteres e U+FFFD, que o Godot põe no lugar de sequências inválidas (`name_invalid_code_point`);
  - formatos invisíveis, ignoráveis e bidi (`name_format_character`): U+00AD, U+034F, U+061C, U+115F/1160, U+17B4/17B5, U+180E, U+200B, U+200E/F, U+202A–E, U+2060–206F, U+2800, U+3164, U+FEFF, U+FFA0, U+FFF9–FFFC, U+1BCA0–3, U+1D173–A e U+E0001;
  - ZWJ/ZWNJ nas pontas, repetidos, depois de espaço ou antes de algo que não seja caractere visível (`name_format_character`);
  - nome sem nenhum caractere visível, só marcas, seletores, tags ou joiners (`name_no_visible_content`);
  - marca combinante genérica ou seletor de variação sem base visível antes, e tag fora de uma sequência de bandeira (`name_misplaced_modifier`).
- **Sem normalização:** o texto é guardado exatamente como digitado. Não há lista de nomes proibidos nem unicidade entre carreiras.
- **Limites declarados da política Unicode.** A política reduz o spoofing invisível; não faz detecção universal de spoofing.
  - As tabelas são próprias e puras, sem TextServer.
  - As marcas combinantes cobertas são as dos blocos genéricos (U+0300–036F, 1AB0–1AFF, 1DC0–1DFF, 20D0–20FF, FE20–FE2F, 3099–309A). Sinais vocálicos de escritas específicas, como o devanágari, contam como visíveis, porque o renderizador os desenha mesmo isolados.
  - Não detecta homóglifos entre escritas (ex.: "а" cirílico × "a" latino), code points não atribuídos, área de uso privado ou empilhamento excessivo de marcas.

### 8.3 Cores

`#RRGGBB` canônico, como no DEV-005. Avisos **não bloqueantes** (`color_advice.gd`):

- `colors_identical`;
- `colors_low_contrast`, quando a razão WCAG é menor que 3:1. É uma referência técnica de acessibilidade para gráficos, não regra de negócio.

A legibilidade da interface não depende das cores do jogador.

### 8.4 Comandos e consultas

| Tipo | Fase | Efeito |
| --- | --- | --- |
| `career:set_draft` | setup | patch tudo-ou-nada, inclusive `researchCenterIds` |
| `career:clear_draft` | setup | rascunho vazio (`researchCenterIds: []`) |
| `career:get_creation_options` | setup | opções; as instalações trazem `availability` (`mandatory`, `selectable`, `unavailable`) e `level1CostCents` |
| `career:get_creation_quote` | setup | cotação (abaixo); sem efeitos |
| `career:confirm_creation` | setup | payload `{}`; constitui a equipe atomicamente |
| `career:get_state` | ambas | estado confirmado (cópia) |

**Cotação.** Traz:

- identidade e investidor (`null` sem escolha, sem oferta fabricada);
- `mandatoryFacilities`, `selectedFacilities`, `availableFacilities` e `unavailableFacilities` (esta com `reason`);
- totais: `mandatoryTotalCents`, `optionalTotalCents` e `totalCostCents`;
- `projectedCashCents` (`null` sem investidor);
- `pending` (campos que faltam), `problems` (`insufficient_funds`, `cost_overflow`), `warnings` (cores) e `canConfirm`.

Caixa zero é permitido; custo acima do capital bloqueia. Não há reserva mínima nem aviso de caixa baixo inventado.

**Confirmação.** Recalcula tudo no domínio e não aceita nenhum valor do payload ou da UI. IDs são alocados na ordem equipe primeiro, depois instalações na ordem autorada. Não usa RNG.

| Falha | Código e motivo |
| --- | --- |
| Payload não vazio | INVALID_ARGUMENT |
| Rascunho incompleto | INVALID_STATE `creation_incomplete` (campo em `field`) |
| Orçamento | INVALID_STATE `insufficient_funds` |
| Estouro | OVERFLOW |
| Repetição | INVALID_STATE `career_already_created` |
| Sequência duplicada | CONFLICT |

Em qualquer falha, nada muda (rollback da `ApplicationSession`).

**Após a criação.** `set_draft`, `clear_draft`, `get_creation_options` e `get_creation_quote` devolvem INVALID_STATE (`career_already_created`). Nunca simulam uma segunda equipe.

### 8.5 Snapshots v1 e v2

- O DEV-006 criou a `schemaVersion: 2`, com payload `{state, confirmedSequence, rng}`. A versão atual é a 6 (§6 e §12.3).
- **v1 (DEV-005) e v2 (DEV-006 até a 0.1.x) são aceitos na restauração**, convertidos em cadeia: v1 → v2 → v3 → v4 → v5 → v6. O passo v2 → v3 está na §10.3, o v3 → v4, na §13.1, o v4 → v5, na §12.2, e o v5 → v6, na §12.3. O passo v1 → v2:
  1. o formato antigo é validado antes de converter: fase `setup_pending` e rascunho com exatamente as sete chaves v1;
  2. a conversão em memória acrescenta só `researchCenterIds: []`;
  3. o resultado segue para o passo v2 → v3 e para a validação completa.
- **Nova captura** sai sempre v6.
- **Recusados:** v1 com campo v2, v1 com `team_created` e v2 sem o campo novo. Versão 6 ou outra desconhecida gera NOT_IMPLEMENTED (`unsupported_schema_version`).
- **Incompatibilidade explícita de v1 (C02).** Um rascunho v1 cujo nome a regra do DEV-005 aceitava e a política atual (§8.2) recusa **não é limpo nem normalizado**. A restauração falha com `INVALID_STATE` e o contexto `{reason: "v1_name_incompatible", field: "state.draft.name", cause: <motivo da política>, action: "keep_snapshot_start_new_career"}`:
  - o snapshot recebido não é alterado;
  - a sessão em uso continua intacta;
  - o texto do nome não aparece no diagnóstico.

  Um nome que já era inválido em v1 mantém o motivo original. Rascunhos v1 conformes à política atual seguem compatíveis.
- **Diagnósticos sem texto bruto (C02).**
  - `unexpected_field` informa só o caminho do contêiner (`state`, `snapshot`…), nunca a chave recebida.
  - Os caminhos de `ExactCompare` mostram só chaves que são identificadores ASCII simples (até 64 caracteres). As demais aparecem como `{key}`, ou `{<tipo>}` quando a chave não é String.

### 8.6 R-DEV005-03

- A `ApplicationSession` faz **cópia defensiva** imediata da captura de RNG anterior. Uma porta que devolve o próprio dicionário interno não altera mais a referência de rollback.
- A comparação pós-rollback usa `ExactCompare`, com tipos exatos: `int` ≠ `float`, `String` ≠ `StringName`, tipo de chave incluído.
- `CareerSession.restore` usa a mesma comparação.
- Algoritmo e API pública inalterados; vetores dourados preservados.

### 8.7 Tela

`ui/screens/team_creation/`:

- `team_creation_screen.gd`: a tela;
- `team_creation_text.gd`: textos PT-BR com chaves `team_creation.*`;
- `identity_preview.gd`: prévia 2D abstrata e original.

**Uso e limites.** A tela recebe a sessão pronta por `setup(session)`. Não é cena de boot nem menu e não salva. Também não acessa persistência, RNG ou domínio, e não envia dinheiro, custos ou IDs. Fluxo: Identidade → Investidor → Infraestrutura → Resumo → equipe criada.

**Falha de atualização (C03).** O sucesso de um comando e a releitura da tela são etapas separadas:

- Se uma consulta falha depois de um comando aceito, a tela não usa dado parcial, marca `refresh_failed`, bloqueia a confirmação e mostra "Tentar novamente". Esse botão só relê a sessão; nenhum comando é repetido.
- Enquanto a última releitura não for completa (estado, opções e cotação, ou o estado criado), a tela fica bloqueada: sem passo exibido, sem navegação, edição, limpeza ou confirmação, inclusive por diálogo aberto antes da falha. Só "Tentar novamente" fica ativo (resíduo de C03, rodada 2).
- Depois de `career:confirm_creation` aceito, a trava de confirmação nunca é solta.
- `team_created` só é emitido uma vez, com o estado recém-lido, quando uma consulta confirma a fase `team_created`. Leitura desatualizada conta como falha de atualização.

**Prévia e capturas.** A prévia fica em `tests/fixtures/team_creation_preview/` e as capturas reais saem de `tools/capture_team_creation.sh` (ver o relatório).

## 9. Visão geral da equipe (DEV-007; resolve R-DEV006-01)

**Consulta:** `career:get_overview`, com `params = {}`, somente leitura e só na fase `team_created`. Construída em `core/domain/career/career_overview.gd` a partir do estado e do índice do catálogo. Não depende de `career:get_creation_options`, que continua recusada após a criação. Por isso os nomes aparecem também numa sessão restaurada, sem opções em cache.

**DTO** (todas as chaves sempre presentes; dinheiro em centavos `int`, USD):

| Chave | Conteúdo |
| --- | --- |
| `catalogVersion`, `reputation` | do estado; reputação em décimos |
| `reputationBand` | `{id, namePtBr, nameEn}` da faixa atual (DEV-015) |
| `date` | `{season, month, day}` |
| `category` | `{id, namePtBr, nameEn}` |
| `team` | `{id, name, primaryColor, secondaryColor, country {id, namePtBr, nameEn}, symbol {…, geometryKey}, livery {…, patternKey}}` |
| `investor` | `{id, namePtBr, nameEn, profileId, profileNamePtBr, profileNameEn, capitalCents, targetConstructorsPosition, acceptedSeason, acceptedMonth, acceptedDay}` |
| `finance` | `{currency: "USD", capitalReceivedCents, infrastructureCostCents, cashCents, ledger [{entry, kind, amountCents, referenceId, referenceNamePtBr, referenceNameEn, season, month, day}]}` |
| `facilities` | `[{id, facilityId, namePtBr, nameEn, level, maxLevel, mandatoryCore, costCents}]`, na ordem do estado |

**Campos ausentes por decisão:** campeonato, próximo evento, notificações, dívida, receitas e teto de gastos. A tela mostra "Ainda indisponível." para os três primeiros e não simula os outros.

**Falhas:**

- `INVALID_ARGUMENT` `params_not_empty`;
- `INVALID_STATE` `career_not_created`;
- `INVALID_STATE` `unknown_reference`, quando uma referência do estado não está no catálogo ou, no livro-caixa, não é válida para o estado.

**Garantias:**

- cada chamada devolve uma cópia nova (cópia defensiva);
- estado, sequência e RNG não mudam;
- a consulta não mudou o esquema do estado nem o do snapshot. O estado segue na v2; o snapshot passou à v3 na DEV-011 (§10), à v4 na DEV-015 (§13) à v5 na DEV-017 (§12.2) e à v6 na DEV-026A (§12.3).

**Livro-caixa (PEND-015-03):** todo lançamento que o estado aceita aparece. `referenceNamePtBr` e `referenceNameEn` trazem o nome do investidor ou da instalação. Vêm `""` quando a referência não tem nome no catálogo: a equipe (transmissão), um contrato de patrocínio, uma obrigação ou uma instalação que não existe mais. Nesse caso a tela mostra o tipo do lançamento (`home.ledger_<kind>`), e cada tipo novo de `ledger_kinds.gd` precisa do seu texto.

**Limite conhecido (TD-04):** a visão geral ainda só entende a categoria de entrada. Outra categoria devolve `unknown_reference`.

## 10. Prova da criação, estado corrente e snapshot v3 (DEV-011)

Especificação: [entregas/DEV-011.md](entregas/DEV-011.md). Contratos dos módulos: [CONTRATOS-TECNICOS.md §12](CONTRATOS-TECNICOS.md). Efeito nos slots: [SALVAMENTOS.md §6](SALVAMENTOS.md).

A **forma do estado não mudou**: continua a v2 da §8.1. O que mudou é a validação depois da criação, porque a abertura e o estado corrente passaram a ser coisas separadas. Em produção estão registrados o `commercial` (§13), o `economy` (§12) e o `calendar` (§11): podem evoluir a data, a reputação, o caixa com o razão e o contador de IDs.

### 10.1 Prova da criação

`creation` é a cópia integral do estado no instante da confirmação, ou `null` no rascunho.

- A reconstrução estrita da §8.1 vale sobre a prova (`CareerState.validate_creation`), e não mais sobre o estado corrente.
- Rascunho com prova é recusado (`setup_has_creation`); equipe criada sem prova também (`creation_missing`).
- A versão de catálogo da prova é histórica. São aceitas as origens da lista `recognizedOrigins` do conjunto vigente (hoje `1.0.0`, `2.0.0`, `2.1.0`, `2.2.0`, `2.3.0` e `2.4.0`); qualquer outra gera `unknown_creation_origin`. A reassociação de catálogo muda só a versão do estado corrente, nunca a da prova (DEV-012, [CATALOGOS.md §1.1](CATALOGOS.md)).

### 10.2 Estado corrente

`CareerState.validate_current` confere o estado contra a prova. Nunca mudam: `careerId`, `team`, `capitalReceivedCents` e `infrastructureCostCents` (`opening_changed`). Os demais grupos só podem diferir da prova quando o módulo responsável está registrado **e** tem seção no snapshot (senão, `change_without_owner`):

| Grupo | Responsável | Regra do valor corrente |
| --- | --- | --- |
| `season`, `month`, `day` | `calendar` | data válida, nunca anterior à criação |
| `categoryId` | ninguém, por ora | existe no catálogo |
| `reputation` | `commercial` | 0 a 1.000 décimos |
| `finance` | `economy` | lançamentos da abertura intactos; `entry` sequencial; datas em ordem e nunca futuras; referência válida; soma igual a `cashCents` |
| `facilities` | `facilities` | IDs já alocados e tipos sem repetição; nível de 1 ao máximo do catálogo; obrigatórias presentes. Numa instalação da abertura, só o nível pode mudar |
| `nextEntitySequence` | módulo com `allocatesIds: true` | nunca menor que o da prova |

O módulo não devolve o estado-base: ele faz pedidos (`baseOps`), e a sessão os aplica. `execute` devolve `{sequence, state, events}`, e `career:confirm_creation` emite `career.team_created` uma vez.

### 10.3 Migração v2 → v3

`snapshot_migrations.gd`, em passos puros, sem catálogo nem RNG. A entrada não é alterada.

- `creation` recebe a cópia do próprio estado, se a equipe já foi criada, ou `null` no rascunho. Na 0.1.x o estado não evolui depois da confirmação, então a cópia é a abertura. Copiar não valida: a reconstrução estrita vem depois.
- `modules` começa vazio.

### 10.4 Ordem de restauração

1. dados simples;
2. `schemaVersion`;
3. raiz e payload exatos;
4. RNG;
5. migração estrutural;
6. cabeçalho das seções;
7. versão do catálogo e origem da prova;
8. prova da criação;
9. estado corrente e, depois, as seções iniciais dos módulos ausentes;
10. migração e conteúdo das seções;
11. conferência entre seções (`validateRestored`): vencimento já passado e manutenção que seria registrada de novo.

Os tetos do save ([SALVAMENTOS.md §6](SALVAMENTOS.md)) são conferidos entre os passos 6 e 7.

A ordem protege os saves: o que é futuro ou desconhecido sai como NOT_IMPLEMENTED antes de qualquer exigência de forma que o faria parecer corrompido.

| Código | Quando |
| --- | --- |
| INVALID_ARGUMENT | forma ou tipo do envelope |
| INVALID_STATE | dado incoerente |
| NOT_IMPLEMENTED | versão, seção ou origem que este build não conhece |
| INTERNAL_ERROR | defeito de módulo ou do catálogo do aplicativo, nunca do save |

## 11. Tempo gerencial e seção `calendar` (DEV-013)

Especificação: [entregas/DEV-013.md](entregas/DEV-013.md). Contratos: [CONTRATOS-TECNICOS.md §13](CONTRATOS-TECNICOS.md).

A data continua no estado-base (`season`, `month`, `day`). A seção guarda só o que falta para saber a posição atual:

| Campo | Regra |
| --- | --- |
| `hour` | inteiro de 0 a 23 |
| `phase` | nome da última fase processada no instante; `""` = nenhuma. Nunca o índice: uma fase nova no meio da ordem não exige migração |

- **Carreira nova e save anterior:** `{hour: 0, phase: ""}`. Um save sem a seção abre com o aviso de conversão já existente, e nada é gravado até o jogador salvar.
- **Aplicativo anterior:** recusa o save novo como incompatível (`unknown_module_section`) e preserva o arquivo.
- **Data evoluída (TD-01):** exige a seção `calendar` presente. Sem ela, `change_without_owner`.
- **Fim da temporada:** o tempo para em 31/12 às 23h até a virada de temporada existir.

**Dois relógios separados (TD-19).** O tempo desta seção é o gerencial, em horas inteiras, e só muda por comando. `simulation/logical_clock.gd` é o relógio do motor de corrida, em ticks de 500 ms; não tem consumidor em produção, não é gravado na carreira e não converte de um para o outro. A ligação entre os dois será definida com o fim de semana de corrida.

## 12. Economia e seção `economy` (DEV-014, DEV-017)

Especificações: [entregas/DEV-014.md](entregas/DEV-014.md) e [entregas/DEV-016-017.md](entregas/DEV-016-017.md). Contratos: [CONTRATOS-TECNICOS.md §14 e §16](CONTRATOS-TECNICOS.md).

### 12.1 Seção, versão 2

Caixa e razão continuam no estado-base (`finance`). A seção guarda só o que está **em aberto**:

| Campo | Regra |
| --- | --- |
| `obligations` | lista de `{id, key, installment, requester, kind, voluntary, amountCents, dueAt, phase, stopsTurn, status}`. `status`: `pending` ou `overdue`. Paga sai da lista: o histórico é o razão |
| `overdueSince` | instante em que começou o atraso; `null` se, e só se, não há vencida |
| `noticeAt` | aviso obrigatório ainda não entregue, por vencimento sem caixa; ou `null` |
| `loans` | lista de `{id, principalCents, termMonths, takenAt, payments, status, repaidEntry}`, em ordem do número do ID. `payments` tem um item por parcela: o número do lançamento que a pagou, ou `null`. `status`: `active` ou `repaid`. `repaidEntry`: lançamento da quitação antecipada, ou `null` |
| `nextMilestoneAt` | 0h do dia 90 ou 120 da vencida mais antiga, o próximo por processar; ou `null` |

- **Derivados não são guardados:** cronograma, saldo devedor, estágio do atraso, gasto e reserva do teto, margem livre e caixa livre são calculados do razão e das obrigações.
- **Identidade:** `requester` + `key` + `installment` é única. O `requester` é o módulo que registrou.
- **Parcela de empréstimo:** `requester` é `economy`, `key` é o ID do empréstimo e `installment`, o índice em `payments`. Só as que vencem até 31/12 da temporada têm obrigação (PEND-016-02).
- **Multa de rescisão adiada (DEV-021C):** `kind` `contract_termination`, `requester` `people`, `key` do contrato, não voluntária, sem `stopsTurn`, fase `payroll`, no máximo uma por contrato, com vencimento à 0h de um dia 1. A pendente vence hoje ou no dia 1 do mês seguinte a hoje; em dezembro, na temporada seguinte. Recusas: `obligation_phase_invalid`, `obligation_deferred_invalid`, `obligation_amount_invalid`, `obligation_due_invalid`, `obligation_status_invalid`.
- **Carreira nova:** `{obligations: [], overdueSince: null, noticeAt: null, loans: [], nextMilestoneAt: null}`, também no rascunho.
- **Seção versão 1 (DEV-014 e DEV-015):** ganha `loans: []` e o marco: `null` sem vencida; com vencida, o do dia 90 da mais antiga.
- **Empréstimos conferidos nos dois sentidos:** cada baixa aponta um `loan_installment` do valor da parcela, usado uma vez; cada `loan_*` da temporada pertence a um empréstimo; cada parcela em aberto até 31/12 tem a obrigação dela.
- **Marco conferido:** sem vencida, `null`; com atraso de até 119 dias, o dia 90 ou o 120, ainda não passado; no dia 120, hoje, se ainda não processado; processado, `null`, e na Bronze só com a carreira encerrada.
- **Recusas do save:** além de forma e tipos, a validação recusa pendente com data passada (travaria o calendário), vencida com data futura, caixa negativo e lançamento com tipo ou sinal fora da tabela.
- **Hora:** o validador da seção só conhece a data. Um `noticeAt` ou uma pendente adulterados para uma hora já passada do mesmo dia são recusados ao abrir pelo `calendar` (`due_in_past`, SEC-020-A).
- **Aplicativo anterior:** recusa o save novo como incompatível (`unknown_module_section`) e preserva o arquivo.

### 12.2 Fim da carreira e snapshot v5

- `endedAt` no estado: `null`, ou o instante em que a insolvência encerrou a carreira. O grupo é `careerEnd`, do `economy`, pela operação `end_career`, aceita uma vez e só na data atual.
- **Save:** encerrada, a data de `endedAt` é a da carreira, a categoria é a Bronze e há vencida com 120 dias ou mais. Na prova é sempre `null`.
- **Depois do fim**, todo comando de módulo e todo turno são recusados com INVALID_STATE `career_ended`. Consultas e salvamento funcionam.
- **Migração v4 → v5:** acrescenta `endedAt: null` ao estado e à prova. Save anterior que já traga o campo é recusado.

### 12.3 Modalidade e snapshot v6 (DEV-026A)

- `modality` no estado e na prova: a modalidade da carreira, fixada na criação. O único valor conhecido é `"formula"` (GDD-CONSOLIDADO §13B.1). A prova impede que mude depois.
- **Valor desconhecido** é de outra versão do jogo: incompatível (`modality_unknown`), conferido antes dos tetos e das seções, e a cópia é preservada.
- **Migração v5 → v6:** acrescenta `"formula"` ao estado e à prova. Save anterior que já traga o campo é recusado (`modality_unexpected`).
- O nome vem da localização. O cartão do slot mostra "Fórmula Empire • Empire Bronze".

## 13. Reputação em décimos e seção `commercial` (DEV-015)

Especificação: [entregas/DEV-015.md](entregas/DEV-015.md). Contratos: [CONTRATOS-TECNICOS.md §15](CONTRATOS-TECNICOS.md).

### 13.1 Reputação e snapshot v4

- `reputation` guarda **décimos, 0 a 1.000**: reputação 10 é `100`. O catálogo e os limiares do investidor continuam em pontos; as telas mostram uma casa decimal e a faixa.
- **Migração v3 → v4:** multiplica por 10 a reputação do estado **e** da prova. É o único passo que confere a faixa antes (inteiro de 0 a 100, senão `reputation_out_of_range`): multiplicar um valor adulterado o disfarçaria ou estouraria o int64.

### 13.2 Seção

| Campo | Regra |
| --- | --- |
| `offers` | ofertas vivas: `{id, slotId, sponsorId, durationSeasons, annualValueCents, season1ValueCents, createdAt, expiresAt}`. Só para espaço sem contrato; vence às 23h do último dia do mês em que nasceu |
| `contracts` | `{id, slotId, sponsorId, startSeason, durationSeasons, annualValueCents, season1ValueCents, signedAt, schedule, finalShareCents, finalShareStatus}`. No máximo um por espaço e um por marca |
| `contracts[].schedule` | parcelas a receber `{installment, amountCents, dueAt}`, no dia 1 às 0h. Paga sai da lista: o histórico é o razão |
| `nextBroadcastAt`, `nextOffersAt` | próxima transmissão e próxima geração de ofertas, às 0h, hoje ou depois; ou `null` |

- **Ordem:** ofertas e contratos pelo **número** do ID; parcelas pelo número da parcela.
- **Conferência com o razão:** parcelas a receber + recebido do contrato na temporada 1 + parte final = valor da temporada 1, ao centavo.
- **`sponsorId`** é conferido só na forma: patrocinador que sair do catálogo não invalida o save.
- **Rascunho:** listas vazias e datas nulas.
- **Carreira nova:** duas ofertas por espaço, transmissão no próprio 1º de janeiro e a próxima geração em 1º de fevereiro.
- **Save anterior com equipe:** transmissão e primeiras ofertas (uma por espaço) no dia seguinte à data da carreira. Em 31/12, nada é agendado.
- **Hora:** como no `economy`, quem confere a hora é o `calendar`, ao abrir o save.
- **Aplicativo anterior:** recusa o save novo como incompatível e preserva o arquivo.

## 14. Instalações e seção `facilities` (DEV-018)

Especificação: [entregas/DEV-018.md](entregas/DEV-018.md). Contratos: [CONTRATOS-TECNICOS.md §17](CONTRATOS-TECNICOS.md).

Quais instalações a equipe tem, e em que nível, continua no estado-base (`facilities`), sem mudança de forma. A seção guarda o que falta:

| Campo | Regra |
| --- | --- |
| `levelCosts` | `{instanceId: [{costCents, workId}, ...]}`, um item por nível, do 1 ao atual: quanto se pagou por cada um. `workId: null` só no nível 1 comprado na abertura |
| `works` | obras em andamento `{id, kind, facilityId, instanceId, targetLevel, costCents, orderedAt, completesAt}`, em ordem do número do ID. `kind`: `build` (sem `instanceId`) ou `upgrade`. No máximo uma por tipo |
| `maintenanceFrom` | 0h em que a manutenção de um save anterior ao módulo será registrada; ou `null` |

- **`costCents` da base:** é o que a abertura pagou. Instalação construída depois tem 0 ali, porque a obra foi paga no pedido; o custo está em `levelCosts`.
- **Custo conferido no razão:** cada `workId`, em `levelCosts` ou em `works`, aponta um `facility_purchase` do mesmo valor, usado uma vez e sem `facility_cancel_refund`.
- **Obra conferida:** ID já alocado; construção só de tipo que a equipe não tem; melhoria só para o nível seguinte; pedida no dia do lançamento; conclusão no prazo do catálogo, de hoje em diante.
- **Rascunho:** `{levelCosts: {}, works: [], maintenanceFrom: null}`.
- **Carreira nova:** custos da abertura e manutenção registrada de janeiro a dezembro.
- **Save anterior com equipe:** custos da abertura e `maintenanceFrom` no dia seguinte à data da carreira. Em 31/12, `null`. A primeira parcela é a do primeiro dia 1 ainda por processar.
- **Ao abrir:** a hora é conferida pelo `calendar`. O próprio módulo recusa manutenção que seria registrada de novo: `maintenanceFrom` com parcelas já registradas, ou parcela de uma instalação que ainda não existe (`maintenance_already_registered`, SEC-020-A).
- **Limite conhecido:** a seção não prova o que já saiu dela: `maintenanceFrom` apagado no próprio dia da abertura do save deixa a temporada sem manutenção, sem recusa.
- **Aplicativo anterior:** recusa o save novo como incompatível e preserva o arquivo.

## 15. Pessoas, mercado e seções `people` e `market` (DEV-019+020 a DEV-023+024)

Especificações: [DEV-019+020](entregas/DEV-019-020.md), [DEV-021+022](entregas/DEV-021-022.md) e [DEV-023+024](entregas/DEV-023-024.md). `people` está na versão 5 e `market`, na 4 (DEV-025B). Contratos: [CONTRATOS-TECNICOS.md §18](CONTRATOS-TECNICOS.md).

**`people`** guarda toda pessoa uma vez só, livre ou contratada. Livre é quem não tem contrato. Toda pessoa é funcionário, piloto ou jovem, e só um deles.

| Campo | Regra |
| --- | --- |
| `persons` | `{id, name: {given, family}, bornDay, countryId, history}`. `bornDay` são dias desde 1/1 da temporada 1, negativo para quem nasceu antes |
| `staff` | um por funcionário, em ordem da pessoa: `{personId, functionId, departmentId, band, attributes}`. `band` de 1 a 5. `attributes` é sempre `{status: "blocked", blockedBy: ["V2-B09"]}` |
| `drivers` | um por piloto, em ordem da pessoa: `{personId, band, values, potentials, valueOffsets, potentialOffsets, progress, gainsThisSeason, reserved}`. `band` é o ID da faixa salarial. As quatro listas têm 16 inteiros, na ordem de `driver_attributes`: valor de 0 a 100, potencial do valor a 100 e desvios de −5 a 5. `reserved` guarda, vazios, os estados que ainda não têm regra |
| `youths` | um por jovem da academia, em ordem da pessoa: os campos do piloto sem `band` e sem `reserved`, e `rivalFunderId`, `null` até o segundo PR da DEV-025B |
| `contracts` | `{id, personId, teamId, functionId, role, monthlyCents, startDate, endSeason}`, no máximo um por pessoa. `teamId` é a equipe do jogador ou uma rival. Funcionário tem `role` vazio; piloto, `functionId` vazio e `role` `titular` ou `reserve` |

**`market`** guarda só o que é do mercado:

| Campo | Regra |
| --- | --- |
| `offers` | propostas pendentes de todas as equipes `{id, teamId, personId, fromTeamId, priority, role, monthlyCents, durationSeasons, sentAt, respondsAt}`, no máximo uma por pessoa e equipe. `fromTeamId` é a equipe da pessoa no envio, `null` se livre; `priority` é `null` até o segundo PR. `respondsAt` é a 0h do dia seguinte ao envio |
| `answers` | a última resposta por pessoa às propostas do jogador `{personId, offerId, role, monthlyCents, durationSeasons, answeredAt, reason}`; `reason` vazio = aceita |
| `rng` | estado do fluxo de sorteio próprio `{schemaVersion, algorithm, state}` |
| `generatedAt`, `generatesAt` | quando o mercado foi gerado; quando será, num save anterior ao módulo. Só dos funcionários |
| `driversGenerated`, `youthsGenerated` | os pilotos e os jovens já nasceram |
| `losses` | `{teamId, personId, at}`: quem cada equipe perdeu no mês, no máximo uma pessoa. A lista se renova no mês seguinte |
| `notices` | `{kind: "person_lost", personId, teamId, amountCents, dueAt, done}`: o aviso ao jogador, que vence 1 hora depois da perda e para o turno uma vez |
| `nextReplenishAt` | a próxima reposição, sempre um dia 1; `null` depois de 1/12 |

Cada proposta tem ainda `bandAtSend`: a faixa que o jovem tinha no envio, `null` para os demais. Ela vale na resposta, mesmo que o treino do dia 1 a mude.

- **Ordem:** as listas seguem o número do ID; `answers`, o da pessoa.
- **Conferido no `people`:** IDs já alocados e sem repetição, país e função do catálogo, duração de 1 a 5 temporadas, funcionários dentro das vagas das instalações, elenco de no máximo 2 titulares e 2 reservas em cada equipe, na categoria dela, e histórico que alterna entrada (`hired`) e saída (`terminated` ou `transferred`, com a equipe de destino e a multa) e termina no contrato atual.
- **Transferência com o jogador (DEV-025B):** cada uma tem no razão o recebimento ou o pagamento de mesmo valor, e cada lançamento desses tem a sua no histórico (`transfer_without_ledger`, `transfer_ledger_unfounded`).
- **Evolução:** `progress` guarda a fração de ponto de cada atributo em unidades de 1/12.000.000.000; `gainsThisSeason`, os pontos já ganhos no ano. Quem não treina tem zeros.
- **Jovem no save:** de 16 a 23 anos, com a idade em 1/1 para o máximo; quem faz 24 no meio do ano só sai na virada. Não tem contrato.
- **Valor interno de piloto e jovem:** `values`, `potentials`, desvios, `progress` e `gainsThisSeason` só existem no save. Nenhuma consulta nem evento entregue à interface os traz; a tela recebe a estimativa.
- **Conferido no `market`:** nenhuma proposta antes da geração, datas coerentes e motivo de recusa conhecido.
- **Rascunho:** `people` vazia; `market` só com o estado inicial do sorteio.
- **Carreira nova:** 105 profissionais, 30 pilotos livres e 12 jovens em 1/1. A equipe começa sem ninguém.
- **Save anterior com equipe:** `people` vazia e `generatesAt` no dia seguinte. Em 31/12, `null`: o mercado fica vazio até a virada de temporada (PEND-019-02).
- **Save da DEV-019+020:** abre sem pilotos. Eles nascem no primeiro vencimento de qualquer módulo, no mais tardar às 0h do dia seguinte. As propostas do mesmo instante são respondidas antes. Com `generatesAt` ainda pendente, todos nascem juntos.
- **Save da DEV-021+022:** abre sem jovens, que nascem do mesmo modo, no primeiro vencimento. Os pilotos ganham a evolução zerada.
- **Contrato encerrado:** o salário vencido continua no `economy` com a chave do contrato que já não existe. É um estado válido. A multa adiada também fica lá.
- **Conferido ao abrir (DEV-021C) e ao salvar (DEV-026A):** toda multa em aberto tem no histórico a rescisão do mesmo contrato, com `penaltyCents` igual ao valor e vencimento no dia 1 seguinte a ela (`termination_debt_unfounded`); contrato rescindido não tem folha pendente (`terminated_payroll_pending`). Uma multa apagada do arquivo não é detectada: o razão cita a obrigação, e o save é igual ao de quem já pagou.
- **Limites conhecidos:** cada seção é conferida só com o estado-base. Uma proposta para pessoa que não existe em `people`, ou um contrato sem a folha no `economy`, só apareceria num arquivo editado, e não é recusado na abertura. A proposta é recusada na resposta, com `person_unavailable`.
- **Aplicativo anterior:** recusa o save novo como incompatível e preserva o arquivo.

## 16. Academia e seção `academy` (DEV-023+024)

Especificação: [DEV-023+024](entregas/DEV-023-024.md). Versão 1. Contrato: [CONTRATOS-TECNICOS.md §19](CONTRATOS-TECNICOS.md). Os jovens são do `people`, e as mensalidades, do `economy`; aqui fica só o vínculo.

| Campo | Regra |
| --- | --- |
| `fundings` | `{id, personId, since, priorities, pendingEntryBp}`, em ordem do ID (`academy_funding`), no máximo um por jovem e até as vagas do centro de treinamento. `since` é data desta temporada. `priorities`: até 3 atributos, sem repetição. `pendingEntryBp`: parte já paga do mês de entrada que ainda não virou treino, em pontos-base |
| `lastEvolutionAt`, `nextEvolutionAt` | o dia 1 da última e da próxima evolução; `null` antes da primeira e depois de 1/12 |
| `filter` | `{minimums: [{attributeId, minEstimate}]}`: até 3, sem repetição, de 0 a 100, sempre sobre a estimativa |
| `watchlist` | até 24 jovens observados, sem repetição, na ordem em que entraram |

- **Limites do filtro e da lista:** no save, são constantes do código (`SAVE_MAX_FILTER_MINIMUMS`, `SAVE_MAX_WATCHED`), que só crescem. Os do catálogo valem para os comandos; se baixarem, o save antigo continua abrindo.
- **O que já foi pago** não é gravado: sai da data de entrada e das mensalidades que o `economy` mostra em aberto.
- **Conferido na abertura com os outros módulos:** financiado e observado são jovens; cada financiamento tem uma mensalidade pendente para cada dia 1 depois de hoje, até 31/12, e nenhuma mensalidade pendente fica sem financiamento. A do próprio dia 1 pode já ter sido paga.
- **Carreira nova:** a primeira evolução é a de 1/1 (sem ninguém financiado, não muda nada). **Save anterior com equipe:** a do dia 1 seguinte à data, porque não se sabe se a fase de hoje já passou.
- **Limite conhecido:** o save não prova que `pendingEntryBp` corresponde ao dia de entrada, nem o `progress` à história dos treinos. Um valor editado dentro dos limites é aceito.
- **Aplicativo anterior:** recusa o save como incompatível e preserva o arquivo.

## 17. Rivais e seção `rivals` (DEV-025A, DEV-025B)

Especificações: [DEV-025A](entregas/DEV-025A.md) e [DEV-025B](entregas/DEV-025B.md). Versão 2. Contrato: [CONTRATOS-TECNICOS.md §21](CONTRATOS-TECNICOS.md). As pessoas e os contratos das rivais são do `people`; aqui ficam o dinheiro, as obrigações, os patrocínios e as instalações.

| Campo | Regra |
| --- | --- |
| `teams` | as 41, na ordem do catálogo, ou vazia antes do nascimento |
| `rng` | estado do fluxo de sorteio próprio `{schemaVersion, algorithm, state}` |
| `bornAt` | instante em que nasceram; `null` antes |
| `bornsAt` | num save anterior às rivais, a 0h em que nascerão; `null` nos demais casos |
| `nextReviewAt` | a próxima revisão mensal, sempre um dia 1; `null` antes do nascimento e depois de 1/12 |

Cada equipe:

| Campo | Regra |
| --- | --- |
| `teamId`, `categoryId`, `managementProfileId`, `reputationTenths` | copiados do catálogo |
| `investor` | `{investorId, profileId, capitalCents}` |
| `cashCents`, `ledger` | caixa e razão **resumido**: `season`, uma linha por mês e tipo `{season, month, kind, amountCents}`, e `closed`, as temporadas fechadas |
| `commercial`, `economy` | a mesma forma das seções do jogador, sem ofertas nem agenda delas e sem empréstimos |
| `facilities`, `facilityState` | as instalações, o custo de cada nível e no máximo uma obra em andamento |
| `keepsYouth`, `restructuring`, `removedCostCents`, `recovery`, `academy` | do segundo PR da DEV-025B. Vazios; outro valor é recusado com `rival_field_not_supported` |

- **Folha:** três obrigações por mês (funcionários no teto, fora do teto e pilotos), cada uma com a soma da classe. Paga inteira ou vence inteira (D06).
- **Carreira nova:** nascem no ato da criação da equipe. **Save anterior:** às 0h do dia seguinte. Em 31/12, ou com a carreira encerrada, não nascem.
- **Conferido na seção:** ordem e identidade do catálogo; caixa igual à soma do razão; um lançamento de capital, igual ao do investidor, e uma transmissão da temporada; instalações, com a soma dos níveis igual às compras do razão; patrocínios, com o recebido no razão igual às parcelas já vencidas; obrigações; e nenhum ID repetido entre as equipes.
- **Conferido ao abrir e ao salvar, com o `people`:** vagas de cada rival e a folha pendente igual à soma dos contratos, por classe.
- **Multas de transferência:** a soma do razão de cada rival, paga e recebida, é a do histórico das pessoas (`rival_transfers_not_reconciled`).
- **Limite conhecido (N2):** o razão resumido não liga lançamento a contrato. Um valor movido entre dois patrocínios da mesma rival, com a soma mantida, é aceito.
- **Insolvência:** o atraso da rival aparece só como situação financeira. Não encerra a carreira.
- **Aplicativo anterior:** recusa o save como incompatível e preserva o arquivo.
