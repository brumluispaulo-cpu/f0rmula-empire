# Estado da carreira (DEV-005)

Revisão 1.1 | 07/12/2026 (1.1: correções DEV-005-C01 a C03) | v0.1.0 | Especificação: [entregas/DEV-005.md](entregas/DEV-005.md)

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
| `core/domain/career/` | `career_state.gd` | Forma do estado v1, validação integral, regras de rascunho |
| | `career_catalog.gd` | Índice do catálogo (revalida o contrato do DEV-004, monta defaults e opções) |
| | `entity_id_allocator.gd` | Alocador puro de IDs de entidades |
| | `career_snapshot.gd` | Forma e validação do snapshot lógico |
| `core/application/career/` | `career_session.gd` | Fachada da sessão: create, restore, execute, query, capture_snapshot |
| | `career_handlers.gd` | Comandos e consultas da carreira |
| | `career_catalog_loader.gd` | Leitura dos nove catálogos pela `CatalogReaderPort` |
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
- reputação 10;
- `nextEntitySequence` 1;
- fase `setup_pending`.

Não há ano civil nem data do dispositivo. A data é validada pelo mês, com fevereiro de 28 dias (o mesmo modelo do DEV-004). O calendário definitivo virá na versão 0.2.0.

**Fase de rascunho.**

- `season`, `month`, `day`, `categoryId` e `reputation` precisam ser iguais aos defaults e não são editáveis por comando.
- `nextEntitySequence` precisa ser 1: o rascunho não aloca IDs.
- `team` e `finance` são `null` e `facilities` é `[]`. Isso significa: sem equipe constituída, sem capital ou saldo (nem zero), sem instalações, sem calendário e sem resultado esportivo.
- `phase` diferente de `setup_pending` é recusada: `team_created` não é aceita como se funcionasse.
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
- **Falhas da porta.** Cada uma gera um erro explícito e **nenhuma sessão parcial**:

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
- **Namespaces.** Allowlist técnica: `team` e `facility_instance`. O nome do usuário nunca é concatenado.
- **Uso.** O alocador é puro (`allocate`, `allocate_many` tudo-ou-nada). Ele é aplicado só na **cópia de trabalho** de um comando: se o comando falha, o contador confirmado não muda.
- **Situação atual.** Nesta entrega nenhum comando aloca IDs. O primeiro consumidor será a criação do DEV-006.

## 6. Snapshot lógico (em memória)

```
{schemaVersion: 1, payload: {state: Dictionary, confirmedSequence: int,
 rng: {schemaVersion: 1, algorithm: "pm48271-v1", state: int}}}
```

**Escopo.** Não é o formato físico de save: não tem JSON, arquivo, slot, hash, data real nem estado gráfico. A representação física de int64, as migrações e as cópias são do DEV-008. `catalogVersion` fica dentro de `state`.

**Captura.** `CareerSession.capture_snapshot()` devolve uma cópia defensiva. Desde a correção C02, o snapshot montado é **revalidado integralmente** antes de sair, inclusive a faixa do RNG e o estado contra o catálogo. Se a fonte passar a capturar um estado inválido depois da abertura, o resultado é INTERNAL_ERROR (`snapshot_invalid`), nunca um snapshot normal que depois não restauraria.

- Em sessão **bloqueada** por falha de rollback (DEV-002-C02), devolve INVALID_STATE (`session_blocked`), nunca um snapshot normal enganoso.
- A recuperação técnica é `recovery_info()`, com estado, sequência e `expectedRandomState`, sem auto-save.

**Restauração.** `CareerSession.restore(snapshot, reader, random)` cria uma instância **nova**:

1. Valida tudo:
   - chaves exatas e tipos;
   - versões: snapshot ou RNG com versão desconhecida, ou algoritmo diferente, geram NOT_IMPLEMENTED;
   - forma: erro de forma gera INVALID_ARGUMENT;
   - sequência ≥ 0;
   - estado de RNG em [1, 2147483646] (C02);
   - estado contra o catálogo injetado.
2. Restaura a fonte aleatória nova e confere a captura efetiva: uma restauração "bem-sucedida" que não restaura gera INTERNAL_ERROR (`random_restore_mismatch`).
3. Só então cria a sessão.

Uma falha não afeta nenhuma sessão viva. `CareerComposition.restore(snapshot)` usa um leitor e um RNG novos.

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
