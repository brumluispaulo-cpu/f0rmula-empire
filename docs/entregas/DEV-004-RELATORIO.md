# DEV-004 — Relatório de implementação

Status: IMPLEMENTADO — aguardando auditoria técnica do ChatGPT | Alvo: v0.1.0 | Data: 07/12/2026
Branch: `dev/004-catalogs-validation` | PR: nº 9 | Base: `main` @ `e3b5ee0534802e388028bf9e01b0cd9f89689012` (merge do PR nº 8, especificação DEV-004; PR nº 7 já integrado)
Executor: Claude | Especificação: [DEV-004.md](DEV-004.md) rev. 1.0 | Formato e conteúdo: [CATALOGOS.md](../CATALOGOS.md)

Não foram alterados GDD, paleta, cena principal (`ui/boot/`), presets Android (`export_presets.cfg`), requisitos, `core/application`, `simulation/`, UI e as assinaturas de `CatalogReaderPort`, `Result`, `SchemaEnvelope`, `StableId`, `Money` e `PlainData`. Também não foram implementados criação de carreira ou equipe, telas, sorteio, caixa inicial, ofertas, construção, progressão, saves, equipes adversárias, circuitos, patrocinadores, fornecedores, peças nem assets. O DEV-005 não foi iniciado.

## 1. Pré-condições

| Item | Situação |
| --- | --- |
| PR nº 7 (`CLAUDE.md`) | Integrado: merge `19326a1`, CI na `main` verde (run 47791911609) |
| PR nº 8 (especificação) | Integrado: merge `e3b5ee0`, CI na `main` verde (run 47792267853) |
| Branch | `dev/004-catalogs-validation` criada a partir de `e3b5ee0` depois do CI verde |
| Godot | 4.7.2.stable.official.ed1daf0bf, com SHA-512 do zip conferido |

## 2. Arquivos

| Caminho | Conteúdo |
| --- | --- |
| `data/catalogs/v1/manifest.json` + 9 `*.json` | Manifest (`catalogVersion` 1.0.0) e nove catálogos, 92 registros |
| `core/domain/catalogs/catalog_schema.gd` | Esquemas dos nove catálogos, decodificação estrutural e dinheiro (string canônica → int64). Puro |
| `core/domain/catalogs/catalog_set_validator.gd` | Referências e regras do conjunto. Puro |
| `persistence/catalogs/catalog_file_reader.gd` | Leitor de produção, implementa `CatalogReaderPort` (`open_default`, `read_catalog`, `get_record`, `catalog_version`, `catalog_ids`) |
| `persistence/catalogs/catalog_manifest.gd` | Manifest e allowlist de arquivos |
| `persistence/catalogs/res_catalog_source.gd` | Fonte somente leitura com raiz constante |
| `persistence/catalogs/strict_json_parser.gd` | Decodificador JSON estrito |
| `tools/validate_catalogs.gd` | Validação headless dos catálogos reais (etapa 4 do runner) |
| `tools/verify_catalog_pck.sh`, `tools/pck_catalog_check.gd` | Exportação do PCK e leitura a partir dele (etapa 5 do runner) |
| `tools/run_tests.sh` | Etapas 4 e 5 acrescentadas |
| `tests/unit/test_dev004_t03…t05`, `tests/integration/test_dev004_t02, t06…t10, t12` | 60 testes novos |
| `tests/fixtures/catalogs/` | Fonte em memória, utilitários e consumidor mínimo da porta (somente teste) |
| `tests/integration/test_t11_scope_regression.gd` | T11 do DEV-002 evoluído para allowlist exata (§7, T10) |
| `docs/CATALOGOS.md` (novo), `docs/CONTRATOS-TECNICOS.md`, `docs/REFERENCIAS-EXTERNAS.md`, READMEs (raiz, `core`, `data`, `persistence`, `tests`, `tools`) | Documentação |

## 3. Formato físico × lógico e evidência do JSON do motor

Exemplo físico (`categories.json`, trecho):

```json
{ "id": "category:f3000", "order": 1, "tier": 1, "gridSize": 16, "annualCostCapCents": "2500000000", "entryCategory": true }
```

Retorno lógico de `get_record("catalog:categories", "category:f3000")`: `{"id": "category:f3000", "order": 1, "tier": 1, "gridSize": 16, "annualCostCapCents": 2500000000, "entryCategory": true, …}`, com `annualCostCapCents` como TYPE_INT.

| Tipo | Físico | Lógico |
| --- | --- | --- |
| Inteiro pequeno | número JSON canônico ≤ 2^53 − 1 | `int` |
| Dinheiro (`*Cents`) | string decimal canônica de int64 | `int` (int64 exato) |
| Referência opcional | ID ou `null` | `String` ou `null` |

**Por que um decodificador próprio:** sondagem no Godot 4.7.2 (repetida no teste `test_godot_json_parse_is_permissive_evidence`):

| Entrada | `JSON.parse` |
| --- | --- |
| `{"a":1,"a":2}` | aceita; resultado `{"a": 2.0}` |
| `{"a":1,}` | aceita |
| `{"a":-0}`, `{"a":01}` | aceita (`0.0`, `1.0`) |
| `{"a":"<U+0001>"}` | aceita o controle cru |
| `{"a":9007199254740993}` | aceita como float `9007199254740992.0` (perde precisão) |
| `PackedByteArray.get_string_from_utf8()` com UTF-8 inválido | imprime "Unicode parsing error" e substitui por U+FFFD |

O decodificador (`strict_json_parser.gd`) trabalha sobre bytes e valida o UTF-8 antes de converter. Ele só chama `get_string_from_utf8` em trechos já validados, por isso não gera erro do motor.

Versões: `catalogVersion` "1.0.0" (conteúdo) e `schemaVersion` 1 (formato). Uma versão positiva desconhecida gera NOT_IMPLEMENTED (T03). Detalhes completos em [CATALOGOS.md](../CATALOGOS.md) §1–3.

## 4. Conteúdo, contagens e fontes

| Catálogo | Registros | Fonte |
| --- | ---: | --- |
| `catalog:categories` | 3 | DEV-004 §4.1, GDD |
| `catalog:countries` | 32 | DEV-004 §4.2 |
| `catalog:investor_profiles` | 5 | DEV-004 §4.3, GDD |
| `catalog:investors` | 15 (5 ofertas iniciais) | DEV-004 §4.3, 030.16 |
| `catalog:facilities` | 14 | DEV-004 §4.4, GDD |
| `catalog:facility_levels` | 10 | DEV-004 §4.5, GDD |
| `catalog:identity_symbols` | 8 | DEV-004 §4.6 |
| `catalog:livery_templates` | 4 | DEV-004 §4.6 |
| `catalog:career_defaults` | 1 | DEV-004 §4.7, 014.06 |
| **Total** | **92** | |

IDs, nomes e valores são exatamente os da especificação, conferidos um a um pelo T07. Os nomes em inglês das instalações e dos países são traduções diretas e não foram definidos pela especificação (§10, decisão D10). Inventário do universo futuro: [CATALOGOS.md](../CATALOGOS.md) §5.

## 5. Testes T01–T12: esperado × obtido

Ambiente local: Linux x86_64, Godot 4.7.2, `.godot/` limpo, `GODOT=… tools/run_tests.sh`, **exit 0**.

```
[smoke] RESULTADO: SUCESSO
[tests] RESUMO: 31 arquivos, 198 testes, 198 aprovados, 0 falhos, 3100 asserções, 0 erros fora de testes, 0 avisos
[catalogs] TOTAL: 9 catálogos, 92 registros
[catalogs] RESULTADO: SUCESSO
[pck] leitor a partir do PCK: catalogVersion 1.0.0, 92 registros
[pck] RESULTADO: SUCESSO
```

| ID | Esperado (especificação) | Obtido | Status |
| --- | --- | --- | --- |
| T01 | Smoke 12/12 e 138 testes anteriores sem redução | Smoke 12/12. Os 138 testes anteriores passam, com **1.907** asserções (antes 1.901). A diferença de +6 vem de `test_dev003_t10_scope::test_preview_isolated_from_runtime`, que faz uma asserção por arquivo de runtime e agora vê os 6 `.gd` novos (comparação teste a teste com a `main`). O T11 do DEV-002 mantém 5 asserções (§7) | OK |
| T02 | Manifest + 9 arquivos reais, 92 registros, porta, cópias, NOT_FOUND, INVALID_ARGUMENT | `open_default()` sobre `res://data/catalogs/v1`. Cobre `is CatalogReaderPort`, versão, ordem, contagens e cópias independentes; seis IDs inválidos dão INVALID_ARGUMENT e IDs desconhecidos dão NOT_FOUND (5 testes, 74 asserções) | OK |
| T03 | Envelope; versão ausente, 0, fracionária, de tipo errado ou desconhecida; campos faltantes ou extras; enum, tipo e faixa; nomes e IDs | 8 testes, 228 asserções. Versão 2 dá NOT_IMPLEMENTED; demais dão INVALID_STATE com motivo estável; diagnóstico completo verificado | OK |
| T04 | JSON estrito e R02 | Truncado, vírgula final, comentário, lixo final, duplicata (inclusive por escape), controle cru, `\u0000`, surrogate, UTF-8 inválido, BOM, NaN/Infinity, `-0`, zeros à esquerda, fração, expoente, > 2^53 − 1, profundidade, tamanho, itens e string; chaves `int` e `StringName` rejeitadas sem coerção; defeitos reprovam o conjunto pelo leitor real (10 testes, 161 asserções) | OK |
| T05 | Dinheiro e int64 | Valores aprovados em centavos como TYPE_INT; round-trip de 2^53 + 1 e INT64_MAX; overflow, `-0`, zeros à esquerda, número JSON, decimal, bool, negativo, zero, espaços e `\n` rejeitados (4 testes, 95 asserções) | OK |
| T06 | Integridade referencial | Duplicatas no catálogo e no conjunto, referência inexistente ou de tipo errado, perfil repetido ou ausente, meta além do grid, níveis não contíguos, `maxLevel` sem dados de nível, mínimo acima do `maxLevel`, padrão fora da entrada, 30 de fevereiro, 10 investidores sem oferta (7 testes, 126 asserções) | OK |
| T07 | Golden data | Todos os valores e nomes de §4 conferidos; totais de US$ 1,4 mi e US$ 28 mil derivados; nenhum campo indevido em países e investidores (7 testes, 160 asserções) | OK |
| T08 | Imutabilidade e determinismo | Alterar envelope, itens e arrays aninhados não afeta leituras; bytes de entrada intactos; reabertura igual na serialização; sem RNG/relógio; falha no último catálogo não publica nada e não afeta leitor existente (5 testes, 45 asserções) | OK |
| T09 | IO e segurança | 14 caminhos maliciosos no manifest rejeitados antes de qualquer leitura de catálogo; manifest duplicado, desconhecido, faltante ou extra; arquivo ausente, > 1 MiB, conjunto > 8 MiB e erro de leitura; só a allowlist é pedida; fonte de produção recusa caminhos fora da allowlist; sem escrita, `user://`, rede, `JSON`, `load` ou `Expression` no adaptador (7 testes, 128 asserções) | OK |
| T10 | Arquitetura, escopo e exportação | Verificador DEV-002 sem violações; domínio puro; adaptador só depende do núcleo; runtime sem referência a testes; UI sem composição de catálogo; `data/` sem `.gdignore`; presets inalterados e filtros preservados; API 29; T11 com allowlist exata. **PCK real exportado e lido** (§8) (4 testes, 163 asserções + etapa 5) | OK |
| T11 | Runner, CI e 3+ regressões induzidas | 7 mutações independentes, todas detectadas com exit ≠ 0 (§6). A validação real roda no runner (etapa 4). CI no SHA final: registrado no PR | OK (CI no PR) |
| T12 | Consumo pela porta | Consumidor de teste recebe o leitor real tipado como porta e consulta entrada, ofertas e instalações; NOT_IMPLEMENTED e NOT_FOUND propagados; o consumidor não conhece o adaptador (3 testes, 13 asserções) | OK |

## 6. Regressões induzidas (T11)

Cada mutação foi aplicada isoladamente sobre o código final, com o runner e `validate_catalogs` executados e o arquivo restaurado. As cópias de segurança ficaram fora do repositório, e o `git status` foi conferido depois.

| Mutação | Runner | `validate_catalogs` | Testes que falharam |
| --- | --- | --- | --- |
| M1 dinheiro: aceita número JSON | exit 1 (2 falhos) | 0 (dados reais válidos) | T05 `test_reader_rejects_money_defects`, `test_schema_rejects_invalid_money_formats` |
| M2 referência: alvo inexistente aceito | exit 1 (1) | 0 | T06 `test_references` |
| M3 parse: chave duplicada aceita | exit 1 (2) | 0 | T04 `test_duplicate_keys_including_escapes`, `test_reader_rejects_set_on_json_defects` |
| M4 conjunto atômico: publica apesar da referência inválida | exit 1 (4) | 0 | T06 `test_references`, `test_investor_offers`, `test_profiles_categories_and_targets`, `test_categories_levels_and_defaults` |
| M5 parse: inteiro > 2^53 − 1 aceito | exit 1 (1) | 0 | T04 `test_non_finite_and_non_integer_numbers` |
| M6 dado: capital Elite F1000 + 1 centavo | exit 1 (2) | 0 (formato válido) | T05 `test_approved_values_are_exact_ints`, T07 `test_investor_profiles_capital_and_targets` |
| M7 dado: investidor → perfil inexistente | exit 1 (24) | **1**: `reference_not_found`, `catalog:investors`, `investor:orvantis`, `initialOfferProfileId`, `data/catalogs/v1/investors.json` | T02, T03, T05–T09, T12 |

M1–M5 mexem no código, e os dados reais continuam válidos, por isso a ferramenta passa e os testes falham. M6 mostra que o golden pega uma mudança de conteúdo que o esquema aceita. M7 mostra a ferramenta e o conjunto atômico reprovando dados reais.

Observação de método: numa primeira rodada, as cópias de segurança ficaram dentro da pasta mutada e também fizeram falhar o T11 (allowlist), o que mostra que ele detecta arquivos estranhos. A tabela acima é da rodada final, com as cópias fora do repositório.

## 7. Alterações em testes anteriores (justificativa)

`tests/integration/test_t11_scope_regression.gd::test_future_layers_have_no_business_code`:

- `modules/`, `localization/` e `assets/` continuam exigindo apenas o README.
- `data/` e `persistence/` passaram de "apenas README" para uma **allowlist exata**: README + 10 JSON, e README + 4 scripts do adaptador. Isso é exigido pelo DEV-004 §1: "evoluir estritamente […] não remover a fiscalização". Qualquer arquivo a mais ou a menos reprova.
- A contagem de asserções do teste continua 5.

Nenhum outro teste anterior foi alterado.

## 8. Empacotamento e exportação

- **Verificação real**:
  - `tools/verify_catalog_pck.sh` copia o projeto para uma pasta temporária e importa.
  - Em seguida executa `--export-pack "Android Debug (template, teste rapido)"`. Exportar só o PCK não exige templates nem SDK.
  - Por fim monta o PCK num projeto vazio (`ProjectSettings.load_resource_pack`) e executa `open_default()` a partir dele.
  - Resultado: os 10 JSON estão presentes, o leitor abre com **92 registros** e a versão 1.0.0, `annualCostCapCents` chega como `int`, e os testes não estão no pacote.
  - O passo é a etapa 5 do runner e do CI, então se repete em todo SHA.
- **Presets:** **nenhuma alteração** foi necessária. `export_filter="all_resources"` já inclui `.json`, porque o motor reconhece `json` como recurso (`JSON`, verificado no T10), e os filtros de exclusão não alcançam `data/`.
- **Referência oficial:** a documentação de `FileAccess.file_exists` (4.7.2) adverte que recursos *importados* não levam o arquivo-fonte ao pacote. O `.json` não é importado (não gera `.import`), e o teste de PCK confirma `file_exists == true`.
- **Limites:** nenhum APK foi gerado (fora do escopo). A leitura dentro de um APK em aparelho físico fica para o DEV-010 (R-DEV004-03). O PCK do preset Android é o mesmo conteúdo que vai no APK, mas isso não substitui o teste no aparelho.

## 9. Segurança e limites

- Allowlist fixa e raiz constante. O manifest precisa coincidir com a tabela. O `FileAccess` nunca recebe caminho derivado de ID externo.
- Tamanho por arquivo (1 MiB) verificado antes de ler. Total (8 MiB) verificado para todos os arquivos **antes** de decodificar qualquer catálogo. Profundidade (32), itens (10.000), membros (256) e string (4.096 bytes) verificados antes de alocar ou recursar.
- O diagnóstico não copia conteúdo do arquivo: chave desconhecida vira `<chave inválida>`, e o ID malformado não é copiado (correção da revisão complementar, §12).
- Sem escrita, sem `user://`, sem rede, sem `print`, sem `assert` como guarda nos arquivos novos (R03 revisado nos contratos novos). O `assert` remanescente de `Result.failure` é anterior e segue com prazo no DEV-005.

## 10. Decisões técnicas delegadas

| ID | Decisão | Motivo |
| --- | --- | --- |
| D1 | Decodificador JSON próprio em bytes, em vez de pré-validação léxica + `JSON.parse` | Uma passada só garante int exato, duplicatas por escape e UTF-8 estrito, sem depender do comportamento permissivo do motor |
| D2 | Números com fração ou expoente rejeitados no decodificador; inteiros limitados a 2^53 − 1 | Nenhum campo contínuo nesta versão (§3 da especificação); int64 maior só como string |
| D3 | Nomes de campos técnicos: `categoryReferences`, `isoAlpha2`, `colorSlots` (`["primary","secondary"]`), `initialOfferProfileId` (`null` explícito), `level` como ordem dos níveis | A especificação delega o formato exato ao `CATALOGOS.md` |
| D4 | Faixas técnicas por campo (ex.: `order` 1–10.000, `gridSize` 1–1.000) | Sanidade de formato, sem regra de negócio |
| D5 | Dia do mês validado com fevereiro de 28 dias | Não há ano civil (§4.7) |
| D6 | Diagnóstico do primeiro erro encontrado, em ordem determinística | Simplicidade e reprodutibilidade |
| D7 | BOM UTF-8 rejeitado | Os arquivos autorados não têm BOM, e aceitar seria tolerância silenciosa |
| D8 | Versão do arquivo diferente da do manifest dá INVALID_STATE | Incoerência de manifest (§2) |
| D9 | Regras do conjunto no runtime: categoria de entrada única, uma oferta por perfil, referências por categoria completas, níveis contíguos, obrigatórias ≥ 1 com `maxLevel` suficiente. Contagens exatas (32, 14, 4 obrigatórias…) só no golden | Separar a validação estrutural reutilizável do golden da versão inicial (§6) |
| D10 | Nomes em inglês de instalações e países (tradução direta) e ordem dos investidores (5 iniciais, depois os 10 na ordem da especificação) | Não definidos na especificação; são conteúdo de exibição, não regra |
| D11 | T12 com consumidor de teste (`tests/fixtures/catalogs/catalog_consumer_probe.gd`), sem alterar `core/application` | Nenhuma composição na UI nem na aplicação nesta etapa (§2) |
| D12 | Etapas 4 (validação real) e 5 (PCK) acrescentadas ao `tools/run_tests.sh` | §6 e T10/T11: validação real e pacote verificados em todo SHA pelo CI |

## 11. Riscos e limitações

- A leitura em APK num aparelho físico não foi testada (R-DEV004-03). O PCK foi verificado no desktop headless.
- O diagnóstico relata só o primeiro erro (D6). Com catálogos maiores, listar vários erros pode ajudar na autoria (R-DEV004-05).
- Os nomes autorais não passaram por verificação jurídica (030.25, R-DEV004-04).
- O decodificador é GDScript byte a byte. Os 92 registros (~25 KB) abrem bem abaixo de 1 s no runner local, mas o desempenho em aparelho não foi medido (metas 029F no DEV-010).

## 12. Revisão complementar (REF-001)

Recursos do Claude Code Game Studios 1.3.0 lidos como texto, fora do repositório (`/root/ccgs-1.3.0-ref`, extraídos do zip com SHA-256 conferido), sem instalar nem executar hooks ou scripts. Usados: `code-review` (checklist de padrões, SOLID e testabilidade), `security-audit` (categorias 1, 3 e 4: desserialização, caminhos, exposição de dados), `godot-gdscript-specialist` (tipagem e idioma) e `engine-reference/godot`. Este último não cobre JSON nem `FileAccess` além da mudança de `store_*` na 4.4; por isso as APIs `FileAccess.get_buffer/get_length/get_error/file_exists` e `ProjectSettings.load_resource_pack` foram conferidas na **referência oficial de classes do Godot 4.7.2-stable** (`raw.githubusercontent.com/godotengine/godot/4.7.2-stable/doc/classes/`), porque `docs.godotengine.org` está bloqueado na rede da sessão.

**Achados aplicados (dentro do escopo):**

| Achado | Recurso | Correção | Evidência |
| --- | --- | --- | --- |
| ID malformado (até 4 KB do arquivo) era copiado para `recordId` no diagnóstico e impresso pela ferramenta | `security-audit` (exposição e log de conteúdo) | `recordId` só recebe o ID se ele tiver forma de StableId | `test_malformed_id_is_not_copied_to_diagnostic` |
| Catálogos eram decodificados antes de se conhecer o total do conjunto | `security-audit` (verificar antes de alocar) | Leitura e verificação de tamanho de todos os arquivos antes de decodificar | `test_total_set_limit` e T08 |
| `open_with_source` tinha cerca de 60 linhas | `code-review` (métodos ≤ 40) | Dividido em `_read_all`, `_decode_all` e `_publish` | Suíte completa |

**Recomendações não aplicadas (para decisão):**

| ID | Recomendação | Quando |
| --- | --- | --- |
| R-DEV004-01 | A importação headless imprime "Unicode parsing error … Unexpected NUL character". **Isso já acontece na `main` sem as mudanças do DEV-004** (reproduzido com `git stash`). Origem não investigada | Avaliar antes do DEV-010 |
| R-DEV004-02 | Funções acima de 40 linhas: `catalog_schema._decode_value` (despacho por tipo) e `strict_json_parser._object/_string` | Melhoria contínua (como DEV-002-R06) |
| R-DEV004-03 | Testar a leitura dos catálogos dentro do APK em aparelho físico | DEV-010 (junto de P05/P06) |
| R-DEV004-04 | Revisão de originalidade dos nomes autorais (030.25) | Antes da publicação comercial |
| R-DEV004-05 | Opcionalmente listar vários erros de validação por execução (ferramenta de autoria) | Quando os catálogos crescerem |

## 13. Pendências preservadas

- DEV-001: P01–P06, com P05/P06 no DEV-010 e o applicationId definido antes do DEV-008.
- DEV-002:
  - **R02 resolvida somente para catálogos**: chaves String, inteiros canônicos e dinheiro como string. **Saves continuam no DEV-008**.
  - R01, R03, R04 e R05 com prazo no DEV-005.
  - R06 contínua; R07 opcional.
- DEV-003: R-DEV003-01 a 04.
- DEV-004: R-DEV004-01 a 05 (§12).

## 14. Confirmações

- Os valores, nomes, IDs e parâmetros especificados não foram alterados.
- GDD, paleta, cena principal, presets, núcleo de aplicação e UI não foram alterados.
- O DEV-005 não foi iniciado.
- Não há merge antes da auditoria técnica do ChatGPT registrada no PR e da autorização do criador.
