# TECH-DEBT-0.1 — Levantamento de dívida técnica da 0.1.x

Revisão 1.2 | 22/12/2026 (1.1: decisão do criador, §1.3; 1.2: ajustes do parecer AUD-TECH-DEBT-0.1, §8) | Executor: FEM-CCD | Base: `main` em `085ea52` (0.1.2) | Branch `claude/loving-curie-tj2bqb`

**Pedido do criador.** Levantar a dívida técnica de `core/`, `ui/`, `persistence/`, `simulation/`, `tests/` e dos scripts de build Android, com identificador, linha, evidência, risco, esforço e entrega da 0.2.0 para cada achado.

**Nada foi corrigido.** O PR é só documental: sem mudança de código, sem merge e sem APK. Cada achado é uma pendência para decisão do criador; três já foram decididos (§1.3).

## 1. Resultado

A base da 0.1.x está sã: a suíte passa inteira (§6). Não encontrei defeito que afete hoje uma carreira gravada. A dívida está nos pontos em que o código **fixa o estado da carreira no dia da criação**, o que era correto na 0.1.0 e impede a gestão da 0.2.0.

São **27 achados**: 7 bloqueiam a 0.2.0, 13 a encarecem e 7 são menores. TD-26 e TD-27 vieram do parecer de auditoria.

| | Alto | Médio | Baixo | Total |
| --- | --- | --- | --- | --- |
| Bloqueiam | 7 | 0 | 0 | **7** |
| Encarecem | 2 | 10 | 1 | **13** |
| Menores | 0 | 0 | 7 | **7** |

### 1.1 O que bloqueia

| ID | Bloqueio | Decidir antes de |
| --- | --- | --- |
| TD-01 | Data, categoria e reputação não podem mudar: qualquer valor diferente do inicial é recusado | DEV-011 |
| TD-02 | Caixa, livro-caixa, instalações e contador de IDs não podem mudar depois da criação | DEV-011 |
| TD-03 | Trocar os catálogos para 2.0.0 torna incompatíveis todos os saves da 0.1.x | DEV-012 |
| TD-04 | O Início e o cartão do slot falham com outra categoria ou com um lançamento que cite uma referência desconhecida (por exemplo, uma pessoa) | DEV-014 |
| TD-05 | Um save de versão futura pode ser tratado como corrompido e **sobrescrito** | DEV-011 |
| TD-06 | A verificação do APK recusa qualquer conjunto de catálogos que não seja o 1.0.0 com 92 registros | DEV-012 |
| TD-07 | Testes de escopo reprovam o primeiro módulo, os catálogos v2 e qualquer arquivo novo em `ui/composition/` | DEV-011 |

### 1.2 Lacuna entre as especificações

As especificações da DEV-011 (PR nº 84) e da DEV-012 (PR nº 85) ainda não estão integradas. Elas proíbem ou omitem arquivos que estes achados exigem alterar:

- **`career_state.gd` está proibido nas duas** (DEV-011 §4.2 e DEV-012 §9). TD-01 e TD-02 já têm entrega responsável (DEV-011, §1.3), mas falta a permissão na especificação.
- **`tools/android/` e `tools/pck_catalog_check.gd` não estão na lista de permitidos da DEV-012 §9.** Sem eles, a etapa 5 da suíte e o APK da 0.2.0 reprovam (TD-06).
- **`local_slot_store.gd` está proibido e `save_coordinator.gd` não está listado na DEV-011 §4.** Isso afeta TD-08 e TD-12.

Recomendo resolver isso na próxima revisão das duas especificações, antes de iniciar a implementação. O criador concordou (§1.3).

### 1.3 Decisão do criador (22/12/2026)

- **TD-01 e TD-02 ficam com a DEV-011**, porque a base modular define quem é dono de cada campo do estado.
- **TD-03 fica com a DEV-012** (reassociação de catálogos, DP-05).
- A decisão entra na próxima revisão das duas especificações, **antes de qualquer implementação**. Essa revisão deve liberar:

| Arquivo | Especificação |
| --- | --- |
| `core/domain/career/career_state.gd` | DEV-011 |
| `tools/android/` e `tools/pck_catalog_check.gd` | DEV-012 |
| `persistence/saves/local_slot_store.gd` e `ui/composition/save_coordinator.gd` | Onde for preciso, a definir na revisão |

`tools/verify_catalog_pck.sh` já é permitido pela DEV-012 §9 e também precisa mudar: a linha 76, do controle negativo, aponta para a v1.

As especificações não foram alteradas neste PR. O desenho da solução de TD-01 e TD-02 (§4.1) continua em aberto e cabe à revisão da DEV-011. Os demais achados seguem pendentes.

## 2. Critérios

- **Risco.** Alto: impede uma entrega, ou pode causar perda de dados ou estouro de meta aprovada. Médio: custo repetido ou erro provável. Baixo: manutenção.
- **Esforço.** P: um ou dois arquivos na mesma camada. M: vários arquivos ou uma ferramenta com seus testes. G: contrato entre camadas ou formato de dados.
- **Entrega.** Conforme o mapa da 0.2.0 usado nas especificações dos PRs nº 84 e nº 85. É sugestão, e a decisão é do criador.
- **Evidência "S1" a "S9".** Saída da sonda, um script descartável executado numa cópia da `main` fora do repositório. Fonte e saída estão em [`evidencias/TECH-DEBT-0.1/`](evidencias/TECH-DEBT-0.1/).

## 3. Tabela de achados

| ID | Achado | Onde | Risco | Esforço | Entrega |
| --- | --- | --- | --- | --- | --- |
| **TD-01** | Data, categoria e reputação presas aos valores iniciais | `core/domain/career/career_state.gd:108`, `:161-165` | Alto | G | **DEV-011** (decidido); uso na DEV-013 e DEV-015 |
| **TD-02** | Finanças, instalações e contador de IDs presos ao estado da criação | `career_state.gd:188-212` | Alto | G | **DEV-011** (decidido); uso na DEV-014, 018 e 019 |
| **TD-03** | Igualdade exata de `catalogVersion` | `career_state.gd:141-142`; `persistence/saves/local_slot_store.gd:60` | Alto | M | **DEV-012** (DP-05, decidido) |
| **TD-04** | Visão geral só entende o estado da criação | `core/domain/career/career_overview.gd:43-47`, `:105-118`; `ui/composition/save_coordinator.gd:266-269` | Alto | M | DEV-014 (livro-caixa); DEV-015 (investidor e categoria) |
| **TD-05** | Save futuro classificado como corrompido | `ui/composition/career_composition.gd:36-40`; `core/domain/career/career_snapshot.gd:41-50`; `local_slot_store.gd:410`, `:333-335` | Alto | P | DEV-011 |
| **TD-06** | Ferramentas do APK e do PCK fixas em v1, 1.0.0 e 92 registros | `tools/android/android_common.sh:60-62`; `tools/android/verify_android_apk.sh:129-136`, `:155`; `tools/pck_catalog_check.gd:23-24`, `:62`; `tools/verify_catalog_pck.sh:76` | Alto | M | DEV-012 |
| **TD-07** | Listas fixas de arquivos nos testes de escopo | `tests/integration/test_t11_scope_regression.gd:67-112`; `test_dev003_t10_scope.gd:55`; `test_dev004_t10_scope_export.gd:60`, `:80`; `test_dev006_t08_architecture.gd:48` | Alto | P | DEV-011 e DEV-012 |
| TD-08 | Cada tela de slots restaura todas as cópias e reabre os catálogos | `local_slot_store.gd:139`, `:168-171`, `:213-249`, `:376-407`, `:472`; `career_composition.gd:41` | Alto | M | DEV-011 (índice compartilhado); DEV-026 (varredura) |
| TD-09 | Custo de um comando cresce com o estado inteiro | `core/application/application_session.gd:121`, `:148`, `:150`, `:155` (comando); `:215-224` (consulta) | Alto | G | DEV-011 |
| TD-10 | Estado aceito em memória que o save recusa | `core/domain/values/plain_data.gd:35`, `:52`; `persistence/saves/plain_codec.gd:97-98`, `:105-106` | Médio | P | DEV-011 |
| TD-11 | Verificador não protege `modules/` nem APIs de plataforma | `tools/dependency_checker.gd:32`, `:46`, `:167` | Médio | P | DEV-011 (já previsto na §5.10) |
| TD-12 | Conversão de snapshot sem cadeia de versões | `core/domain/career/career_snapshot.gd:23`, `:63-68`; `save_coordinator.gd:71` | Médio | M | DEV-011 (§5.8); aviso de seção migrada na DEV-026 |
| TD-13 | Uma só versão de esquema e uma só lista de catálogos para todos os conjuntos | `core/domain/catalogs/catalog_schema.gd:25-26`, `:44`; `catalog_content_rules.gd:62-65`; `persistence/catalogs/catalog_file_reader.gd:95`, `:112` | Médio | M | DEV-012 |
| TD-14 | Regras de jogo no código em vez do catálogo | `core/domain/career/investor_access.gd:14-17`; `career_catalog.gd:39` | Médio | P | Dados na DEV-012 (DP-01); troca das constantes sem entrega definida |
| TD-15 | Falha de registro de comando ignorada | `core/application/career/career_handlers.gd:42-48` | Médio | P | DEV-011 |
| TD-16 | Controlador raiz e tela de criação concentram responsabilidades | `ui/composition/app_root.gd` (759 linhas; `:190`, `:270`); `ui/screens/team_creation/team_creation_screen.gd` (942 linhas) | Médio | M | Antes da DEV-027 |
| TD-17 | Textos em duas tabelas únicas por idioma | `localization/pt_br.gd` (399 linhas), `en.gd` (397); `ui/composition/localization_setup.gd:11-15` | Baixo | P | DEV-011 (DP-03) |
| TD-18 | CI não executa os testes das ferramentas Android, os de arte nem o shellcheck | `.github/workflows/smoke.yml:47-48` (suíte), `:30` (checkout) | Médio | P | Antes da DEV-012 |
| TD-26 | Limites do save mais estreitos que os da memória | `plain_data.gd:10`, `:32`; `plain_codec.gd:38-43`, `:56`, `:136`; `persistence/saves/save_file_format.gd:35-53` | Médio | P | DEV-011 (limites e testes); DEV-026 |
| TD-27 | Indicar alterações pendentes captura e compara a carreira inteira | `save_coordinator.gd:99-107`, `:125`, `:225` | Médio | M | DEV-011 (medição); DEV-026 |
| TD-19 | Código sem consumidor em produção e contexto esportivo fixo | `core/application/career/save_policy.gd:35`; `simulation/logical_clock.gd`; `save_coordinator.gd:199-201` | Baixo | P | DEV-013 (relógio); DEV-026 (política) |
| TD-20 | Tabela de dias do mês duplicada | `career_state.gd:41`; `catalog_schema.gd:182` | Baixo | P | DEV-011 (§5.7) ou DEV-013 |
| TD-21 | Fases da carreira repetidas como texto | `career_creation.gd:17-18`; `career_state.gd:35-36`; 9 usos em `ui/` (§4.3) | Baixo | P | DEV-011 |
| TD-22 | Ramo inalcançável | `career_state.gd:252-253` | Baixo | P | DEV-011, junto com TD-01 |
| TD-23 | Referências sem tipo em pontos centrais | `app_root.gd:77`; `save_coordinator.gd:28`; `team_creation_screen.gd:64`; `manager_home_screen.gd:41`; `local_slot_store.gd:62`; `preferences_store.gd:77` | Baixo | P | DEV-011 e DEV-027 |
| TD-24 | Cópia da árvore inteira no build e na verificação do PCK | `tools/android/build_android_apk.sh:195`; `verify_catalog_pck.sh:36` | Baixo | P | Próxima mudança nas ferramentas |
| TD-25 | Descrição do projeto e documentos de base desatualizados | `project.godot:10`; `docs/PLANO-DE-DESENVOLVIMENTO.md:35`; `docs/ARQUITETURA-TECNICA.md:16` | Baixo | P | PR documental próprio |

## 4. Detalhe e evidência

### 4.1 Bloqueiam a 0.2.0

**TD-01 — Data, categoria e reputação presas.** `_check_defaults` compara os cinco campos com os valores iniciais do catálogo, nas duas fases. A validação roda em todo comando, captura e restauração.

- Evidência (S1): somar 1 ao dia, somar 1 à reputação ou trocar a categoria devolve sempre `INVALID_STATE setup_defaults_mismatch`.
- A DEV-011 mantém esse estado intacto e prevê uma seção `calendar` para a DEV-013. Isso evita o erro, mas deixa a data da criação no estado-base, que é a data lida hoje pelo Início, pelo cartão do slot e pela porta de tempo proposta.
- **A definir na revisão da DEV-011:** liberar os campos do estado-base, ou declará-los históricos e trocar todos os leitores para a seção.

**TD-02 — Finanças, instalações e contador presos.** A fase `team_created` é validada refazendo a criação e exigindo igualdade exata.

- Evidência (S2): 1 centavo a menos no caixa, um nível a mais numa instalação, contador de IDs +1 ou um lançamento novo devolvem `team_state_mismatch`.
- É a mesma questão do A01 da AUD-DEV-011 (PR nº 86): quem é o dono do saldo e do razão. O contador `nextEntitySequence` acrescenta um caso: pessoas e contratos novos precisam de IDs.
- **A definir na revisão da DEV-011:** separar a prova da criação (histórico imutável) do estado corrente, e nomear o dono de cada campo.

**TD-03 — Versão dos catálogos.** Evidência (S3): `catalogVersion` 2.0.0 devolve `catalog_version_mismatch`, um motivo que o serviço de slots classifica como incompatível. O caso inverso, save 1.0.0 com catálogo 2.0.0, passa pela mesma comparação. O save não se perde, mas a carreira deixa de abrir. A DEV-012 §7.2 já propõe a reassociação, e o criador decidiu que ela fica na DEV-012. O novo conjunto não deve ir para um APK sem ela.

**TD-04 — Visão geral.** Evidência (S5), chamando `CareerOverview.build` diretamente:

- categoria `category:f2000`: `unknown_reference` em `state.categoryId`, porque só a categoria de entrada é procurada;
- lançamento com referência diferente do investidor ou de uma instalação: `unknown_reference` em `state.finance.ledger`.

Um lançamento novo com referência conhecida é aceito por essa consulta. Uma única referência desconhecida derruba o painel inteiro. O resumo do slot usa a mesma consulta e fica vazio. Hoje TD-01 e TD-02 impedem que isso aconteça; ao resolvê-los, este passa a aparecer.

**TD-05 — Save futuro sobrescrito.** `restore` lê o estado do RNG antes de conferir a versão do snapshot. Evidência (S4), com um snapshot de versão 3 gravado num slot que tem outras duas cópias válidas:

| Snapshot v3 | Classificação | Gravar por cima |
| --- | --- | --- |
| Com `payload.rng` no lugar atual | Incompatível (`unsupported_schema_version`) | Recusado; bytes preservados |
| Com o RNG em outro campo | **Corrompido** (`invalid_rng_snapshot`), slot "recuperável" | **Aceito; a cópia futura é substituída** |
| Com uma chave nova na raiz (`metadata`) | **Corrompido** (`unexpected_field`), slot "recuperável" | **Aceito; a cópia futura é substituída** |
| Com uma chave nova dentro de `payload` (`modules`) | Incompatível | Recusado; bytes preservados |

- São duas causas: `restore` exige o RNG, e `CareerSnapshot.validate` exige a forma exata da raiz, ambos antes de reconhecer a versão. A segunda foi apontada pela auditoria e está reproduzida na sonda complementar.
- Contraria a regra de nunca sobrescrever um save incompatível. Não há snapshot v3 hoje, e nenhuma carreira 0.1.x válida é afetada. A forma proposta na DEV-011 mantém a raiz e `payload.rng`, e por isso é recusada com segurança.
- **A registrar na DEV-011:** reconhecer a versão não suportada antes de exigir a forma atual e o RNG. Testar os dois casos pela API de slots, com escrita recusada e bytes preservados.
- **Leitores 0.1.x já instalados:** a correção não os alcança. Para que recusem um formato futuro sem sobrescrevê-lo, a raiz deve ter só `schemaVersion` e `payload`, e `payload.rng.state` deve continuar válido. Campos novos entram dentro de `payload`.
- O problema foi previsto no A05 da AUD-DEV-011; aqui está reproduzido.

**TD-06 — Verificação do APK e do PCK.** `verify_android_apk.sh:155` exige o texto `catalogVersion 1.0.0` e 92 registros. `pck_catalog_check.gd` fixa os dez arquivos, a versão e a contagem, e é usado também pela etapa 5 da suíte. Com catálogos 2.0.0, as duas verificações reprovam, e `build_android_apk.sh` não publica APK sem a verificação aprovada. A lista de arquivos está repetida em `catalog_manifest.gd:18-28`, `android_common.sh:60-61` e `pck_catalog_check.gd`. Evidência: leitura estática; não há conjunto 2.0.0 para reproduzir.

**TD-07 — Testes de escopo.** Evidência por mutação em cópias da `main`, com 28 testes de escopo e controle sem falhas:

| Mudança na cópia | Testes que reprovam |
| --- | --- |
| Um script em `modules/calendar/` | `test_future_layers_have_no_business_code` |
| Pasta `data/catalogs/v2/` e um script novo em `ui/composition/` | `test_future_layers_have_no_business_code`, `test_runtime_does_not_use_tests_or_ui_composition`, `test_scope_boundaries`, `test_no_new_exceptions_and_boot_untouched` |

Os testes cumprem seu papel. O bloqueio é de processo: cada entrega precisa de autorização para editar essas listas. Uma lista única e compartilhada reduziria as edições e os conflitos entre branches paralelas.

### 4.2 Encarecem a 0.2.0

**TD-08 — Custo dos slots.** Cada cópia é validada por uma restauração completa, e cada restauração reabre e valida os catálogos. Medição (S9) com cinco slots e três cópias pequenas em cada um:

| Operação | Restaurações | Mediana |
| --- | --- | --- |
| Listar slots (menu sem carreira aberta, tela de slots) | 20 | 1.351 ms |
| Carregar um slot | 16 | 1.176 ms |
| Salvar | 18 | 1.110 ms |
| Conferir IDs (nova carreira) | 15 | 1.050 ms |
| Uma restauração | 1 | 52 ms, dos quais 32 ms abrindo catálogos |

- "Continuar" lista e depois carrega: 36 restaurações.
- Em três execuções, a listagem variou de 1,17 a 1,55 s; a mais lenta dividia a máquina com a suíte.
- As metas do 029F são carregar em até 3 s e salvar em até 2 s. Os números são de um servidor Linux, não de um celular. **O tempo no aparelho não foi medido.** Catálogos maiores (DEV-012) e estados maiores aumentam os dois fatores.
- O DEV-008 (relatório, linha 186) já registrava a causa. A medida mais barata é compartilhar o índice de catálogos entre restaurações; a outra é listar pelo cabeçalho e só validar a cópia escolhida.

**TD-09 — Custo por comando.** Cada comando faz quatro cópias profundas e uma validação do estado inteiro. Benchmark do projeto (`run_session_benchmark.gd`, 10 repetições nesta sessão; 100 no relatório da DEV-005, em outra máquina):

| Estado sintético (42 equipes) | Mediana, hoje | Mediana, DEV-005 |
| --- | --- | --- |
| 94 KB | 30 ms | 9 ms |
| 702 KB | 202 ms | 83 ms |
| 2,05 MB | 723 ms | 274 ms |

As máquinas e as amostras diferem, então a comparação **não indica regressão**. Nas duas, o custo cresce com o estado: a 2 MB, os 3 s da meta de avançar três dias comportariam de 4 a 10 comandos. A DEV-005 §6 já lista quatro medidas. Corresponde ao M01 da AUD-DEV-011.

**TD-10 — Memória × save.** Evidência (S6): `StringName` como valor e chaves `int` ou `StringName` passam em `PlainData` e são recusados pelo codec (`unsupported_type`, `non_string_key`). A carreira atual não produz esses tipos, porque seu validador exige `String`. Um módulo novo poderia confirmar um estado que o jogador depois não consegue salvar.

**TD-11 — Verificador.** Evidência (S7): um script com `FileAccess`, `Time`, `randi` e `OS` gera 4 violações em `simulation/` e **nenhuma** em `modules/`. `JavaClassWrapper` no domínio também passa. A correção já está na DEV-011 §5.10 e deve entrar antes do primeiro módulo.

**TD-12 — Migração.** A conversão v1 → v2 é um único `if`. A cadeia está prevista na DEV-011 §5.8. Falta o aviso ao jogador: `save_coordinator.gd:71` detecta conversão só por `schemaVersion`, então uma seção de módulo migrada passaria sem aviso.

**TD-13 — Esquema dos catálogos.** `SUPPORTED_VERSIONS` vale para todos os arquivos, e o leitor publica sempre `SCHEMA_VERSION` 1. A DEV-012 pode levar `facility_levels` a esquema 2 mantendo os demais em 1. Além disso, `catalog_content_rules.gd:63-64` percorre a lista global e indexa as contagens da versão: um catálogo novo não teria contagem em "1.0.0".

**TD-14 — Regras no código.** São três passos distintos: carregar os dados (DEV-012), trocar as constantes que a criação usa (fora da DEV-012, segundo a DV-04 e o I12) e decidir sobre a lista de centros. Os dois últimos ainda precisam de dono. Os limiares 30 e 50 dos investidores e os centros selecionáveis estão em constantes. `PADROES-DE-CODIGO.md:30` pede tabela configurável. Os limiares já estão na PEND-INV-02, e a DEV-012 (DV-04) os coloca sob a DP-01. Os centros selecionáveis não tinham registro.

**TD-15 — Registro ignorado.** Evidência (S8): registrar um tipo repetido devolve `CONFLICT already_registered`, mas `build_dispatcher` descarta o retorno. Com vários módulos, uma colisão de nomes passaria em silêncio e o segundo comando não existiria.

**TD-26 — Limites de tamanho.** Complementa TD-10. Evidência (sonda complementar): 64 dicionários aninhados passam em `PlainData` e no codec isolado, mas falham com `too_deep` quando gravados sob `payload.state`; com 63, o arquivo é aceito. Uma string ASCII de 1.048.577 bytes passa em memória e falha com `string_too_long`. Convém definir os limites sobre o envelope completo e testar as fronteiras antes de aceitar estado de módulos.

**TD-27 — Alterações pendentes.** `is_dirty` captura e compara o snapshot inteiro. É chamado ao montar as telas de criação e Início, a cada alteração na criação, depois de salvar e no cartão do slot em uso. Hoje o estado é pequeno. No benchmark, só a captura da sessão chega a 46 ms com 2 MB, sem contar a revalidação da carreira nem a comparação. O caminho completo com estado grande **não foi medido** e deve ser medido à parte de TD-08 e TD-09. Uma otimização precisa preservar migração, RNG e gravação indeterminada.

**TD-16 — Arquivos centrais.** Cada rota nova altera `app_root.gd` em pelo menos dois pontos (`_guard`, `_build_screen`), além do roteador. As quatro entregas de interface (DEV-027 a 030) disputariam o mesmo arquivo. `team_creation_screen.gd` só encarece se as novas telas copiarem seu modelo.

**TD-17 — Textos.** Funciona bem hoje. O custo é o conflito entre branches de interface. A DP-03 da DEV-011 já propõe um fragmento por módulo.

**TD-18 — CI.** O workflow só chama `tools/run_tests.sh`. Ficam fora 347 verificações das ferramentas Android e 26 testes de arte, que não precisam do SDK. A TEC-001-PROP-04 já propõe a parte Android. Como TD-06 altera essas ferramentas, convém decidir antes. `actions/checkout@v4` está fixado por tag, não por SHA.

### 4.3 Menores

- **TD-19:** `autosave_due` e `logical_clock.gd` só são usados em testes. `_context` informa sempre "sem sessão esportiva". É intencional na 0.1.x e precisa ser religado quando houver corridas.
- **TD-20:** as duas tabelas são idênticas hoje. A DEV-011 §5.7 pede fonte única, mas `sim_date.gd` reutilizaria só a de `career_state.gd`.
- **TD-21:** usos em `app_root.gd:190`, `:345`, `:403`, `:638`; `save_coordinator.gd:266`, `:290`; `team_creation_screen.gd:152`, `:211`, `:215` (a primeira linha contém as duas fases). Uma fase nova exigiria revisar todos.
- **TD-22:** `researchCenterIds` retorna em `:245-246`, antes do `match`.
- **TD-23:** `Variant` impede o analisador de conferir chamadas. Parte é deliberada, para injetar dublês nos testes; `RefCounted` ou a porta já ajudariam.
- **TD-24:** a cópia por `tar` inclui `docs/` e `tests/`, cerca de 9 MB na `main`. O caso P1-2 (`smoke.yml`) é de outra ordem: o checkout de branches com GB de dados de experimento, somado às duas cópias do PCK, esgotou o disco do CI. O checkout esparso resolveu ali; as cópias seguem sem exclusão.
- **TD-25:** a descrição ainda diz "DEV-001 / Fundação em desenvolvimento"; o plano diz "Nenhum APK ou teste executado"; a arquitetura diz "Nenhum código criado". A parte de API 29 já está registrada na DEV-010 (I27).

## 5. Pendências por entrega e pendências antigas

| Entrega | Achados |
| --- | --- |
| Revisão das especificações DEV-011 e DEV-012 | TD-01, TD-02, TD-03, TD-06, TD-07 (dono e lista de arquivos) |
| DEV-011 base modular | TD-01, TD-02, TD-05, TD-07, TD-08 (índice), TD-09, TD-10, TD-11, TD-12, TD-15, TD-17, TD-20, TD-21, TD-22, TD-23, TD-26, TD-27 (medição) |
| DEV-012 catálogos | TD-03, TD-06, TD-07, TD-13, TD-14 (dados); TD-18 antes de começar |
| DEV-013 calendário | TD-01 (data), TD-19 (relógio) |
| DEV-014 economia | TD-02 (saldo e razão), TD-04 (livro-caixa) |
| DEV-015 comercial e reputação | TD-01 (reputação), TD-04 (investidor e categoria) |
| DEV-018 e DEV-019 | TD-02 (instalações; IDs novos) |
| DEV-026 persistência | TD-08 (varredura), TD-12 (aviso), TD-19 (política), TD-26, TD-27 |
| DEV-027 a 030 interfaces | TD-16, TD-23 |
| Sem entrega fixa | TD-14 (constantes e centros), TD-24, TD-25 |

**Ordem sugerida:** revisar as duas especificações com a decisão da §1.3 e tratar TD-05, TD-07, TD-10, TD-11, TD-15 e TD-26 no início da DEV-011, porque são pequenos e protegem o resto.

**Já registradas, não recontadas aqui:** tabela sem virtualização (R-DEV003-01), relevante para mercado e pessoas; ausência de fsync (R-DEV008-01); `.gitignore` que esconde arquivos novos em `tools/android/` (TEC-001-PROP-01); dependências do Gradle sem conferência (TEC-001-PROP-06); caso de API 32 e aviso SC2164 (N2 e OBS-DEV010-01); nome do preset com "API 29" (I26). O fluxo único de RNG é uma decisão pendente (H-02), não um defeito.

## 6. Verificação e limites

- **Suíte oficial** (`tools/run_tests.sh`, Godot 4.7.2-stable com SHA-512 conferido, cópia de `085ea52`): SUCESSO. 83 arquivos, 508/508 testes, 11.066 asserções, catálogos e PCK aprovados.
- **Ferramentas Android** (`test_android_tools.sh`): 35 casos, 347/347 verificações. A parte com SDK real não foi executada.
- **Ferramentas de arte** (`test_validate_art.py`): 26 testes, 1 pulado.
- **Sem marcadores** TODO, FIXME ou HACK em código próprio, e sem `print` ou `push_error` em `core/`, `ui/`, `persistence/`, `simulation/` e `localization/`.
- **Não verificado:** tempo e memória em aparelho Android; shellcheck, ausente nesta sessão; `perf-profile` e auditoria de segurança, fora do pedido.
- As linhas citadas valem para `085ea52`.

## 7. Revisão complementar

- **Recursos do pacote:** nenhum arquivo foi lido. O zip da REF-001 não está disponível nesta sessão, e o acesso ao repositório de origem foi recusado. O levantamento seguiu os eixos de `tech-debt` e `godot-gdscript-specialist` pela descrição registrada em `REFERENCIAS-EXTERNAS.md`, sem o texto original. Com o zip, posso conferir se falta algum critério.
- **Revisão documental:** conferência das linhas citadas, dos estados da sonda e das referências às especificações.
- **`code-review` não se aplica:** o PR não altera código, testes, scripts, cenas nem configuração. A sonda está anexada como texto, não é executável no projeto.
- Esta revisão não substitui a auditoria independente.

## 8. Ajustes do parecer AUD-TECH-DEBT-0.1

Parecer do FEM-CDX de 22/12/2026 sobre `bac6a4f`, no PR nº 129. Todos os pontos foram aceitos; os que dependiam de comportamento foram reproduzidos antes.

| Ponto | Ajuste |
| --- | --- |
| TD-05: segunda causa na forma da raiz | Reproduzida; recomendação corrigida, pois manter só o RNG era insuficiente |
| TD-01 a TD-03: "sem entrega responsável" | Corrigido na §1.2 e na descrição do PR |
| TD-04: resumo amplo demais | Limitado a referência desconhecida |
| TD-06: linha 76 de `verify_catalog_pck.sh` | Incluída na §1.3 |
| TD-07: risco diferente do critério | Elevado a alto |
| TD-09, TD-18: linhas | Corrigidas |
| TD-12, TD-14, TD-22, TD-23: entregas | Alinhadas entre a §3 e a §5 |
| TD-24: checkout e cópia | Separados |
| Duas dívidas adicionais | Incluídas como TD-26 e TD-27 |
