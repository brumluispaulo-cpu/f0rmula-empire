# Catálogos de dados

Revisão 2.7 | 27/12/2026 (2.7: as 41 equipes rivais, os seis perfis de administração e as regras do mundo das rivais, da CONT-003, DEV-025A; 2.6: regras do treino, da aposentadoria, da geração dos jovens e classe das mensalidades da academia, DEV-023+024; 2.5: regras dos pilotos, classe das multas de contrato e sobrenomes femininos da CONT-002 rev. 2.1, DEV-021+022; 2.4: faixas salariais 2 e 4, regras do mercado de profissionais e nomes de pessoas da CONT-002, DEV-019+020; 2.3: venda e cancelamento de instalações ativos em `facility_policy`, DEV-018; 2.2: mínimo do empréstimo e marcos do atraso em `credit`, DEV-017; 2.1: patrocinadores da CONT-001 e divisão do pagamento ativa, DEV-015) | Origem: DEV-004 ([especificação](entregas/DEV-004.md)) e DEV-012 ([especificação](entregas/DEV-012.md)) | Conjunto `catalogVersion` 2.6.0

Este documento descreve o formato e o conteúdo dos catálogos estáticos versionados. Ele não cria regra de jogo: os valores vêm do [`GDD-CONSOLIDADO.md`](GDD-CONSOLIDADO.md) e das especificações DEV-004 e DEV-012, e os nomes de exibição inéditos são conteúdo autoral delegado ao ChatGPT.

## 1. Organização

| Item | Valor |
| --- | --- |
| Pasta | `data/catalogs/v2/`: manifesto e 36 catálogos (allowlist verificada pelo teste DEV-002 T11). `data/catalogs/v1/` fica só como histórico no repositório: nenhum código de produção a lê e ela está fora do pacote exportado (DEV-012 D4) |
| Manifest | `manifest.json`: versão do conjunto e as 36 entradas `{catalogId, file, schemaVersion}`. Não se registra a si mesmo |
| Leitor | `persistence/catalogs/catalog_file_reader.gd` (`open_default()`), implementa `CatalogReaderPort` |
| Validação pura | `core/domain/catalogs/catalog_schema.gd` (esquemas e decodificação) e `catalog_set_validator.gd` (referências e regras do conjunto) |
| Reassociação de saves | `core/domain/catalogs/catalog_rebind.gd` (§1.1) |
| JSON estrito | `persistence/catalogs/strict_json_parser.gd` |
| Ferramenta | `tools/validate_catalogs.gd` (etapa 4 do runner/CI) e `tools/verify_catalog_pck.sh` (etapa 5: PCK exportado com os dois presets Android, leitura a partir dele, tipo e valor conferidos, conjunto exato de arquivos sob `res://data/catalogs` e sete controles negativos) |

### Versões

- **`catalogVersion`** (`"2.8.0"`, SemVer técnica, no manifest): versão do conteúdo do conjunto. É independente da versão do app, do GDD e do `schemaVersion`. Não substitui a identidade estável dos registros.
- **Invariantes por versão de conteúdo** (`core/domain/catalogs/catalog_content_rules.gd`): só é publicada uma `catalogVersion` com invariantes registradas. Para a 2.8.0, elas são:
  - contagens por catálogo da §4 (355 registros);
  - exatamente as quatro instalações obrigatórias (`headquarters`, `factory`, `garage`, `warehouse`), sem extras;
  - `maxLevel` 5 no almoxarifado e 10 nas demais;
  - entrada `category:f3000`;
  - cinco ofertas iniciais, uma por perfil;
  - cinco patrocinadores por setor, nenhum com nome de investidor;
  - insolvência depois da crise em `credit`;
  - 41 rivais: 15 na Bronze, 14 na Silver e 12 na Gold, com nomes diferentes entre si, sem nome de patrocinador ou investidor, e o capital de cada uma cobrindo as instalações da abertura (`rival_capital_below_opening`).

  Uma versão sem invariantes registradas gera `NOT_IMPLEMENTED` (`unsupported_catalog_version`), então trocar o texto do manifest não contorna a validação. O esquema genérico continua separado e reutilizável. Nomes e preços não são repetidos no código: eles ficam nos testes golden.
- **`schemaVersion`** (inteiro, em cada arquivo e em cada entrada do manifest): versão do formato **de cada catálogo** (TD-13). As duas precisam coincidir. Hoje `catalog:facility_levels`, `catalog:commercial_references`, `catalog:credit`, `catalog:facility_policy`, `catalog:staff_salary_references`, `catalog:person_names`, `catalog:driver_development` e `catalog:academy` estão na 2; `catalog:market_rules`, na 3; os demais, na 1. Versão positiva desconhecida gera `NOT_IMPLEMENTED`. Ausente, zero, negativa, fracionária ou de tipo errado gera `INVALID_STATE`. Não há migração de catálogo: o dado incompatível é preservado e o erro é devolvido.

### 1.1 Saves de outra versão de catálogo

`catalog_content_rules.gd` guarda duas listas por versão, separadas porque respondem a perguntas diferentes:

| Lista | 2.8.0 | Pergunta |
| --- | --- | --- |
| `compatibleFrom` | `1.0.0`, `2.0.0`, `2.1.0`, `2.2.0`, `2.3.0`, `2.4.0`, `2.5.0`, `2.6.0`, `2.7.0` | De qual versão corrente do save dá para passar para esta? |
| `recognizedOrigins` | `1.0.0`, `2.0.0`, `2.1.0`, `2.2.0`, `2.3.0`, `2.4.0`, `2.5.0`, `2.6.0`, `2.7.0`, `2.8.0` | Com qual catálogo a carreira pode ter sido criada? (prova `creation`) |

Ao carregar, depois da migração do snapshot e da conferência das seções desconhecidas (gancho R1):

1. a versão corrente do estado é a vigente ou está em `compatibleFrom`; senão `catalog_version_mismatch`;
2. a origem da prova está em `recognizedOrigins`; senão `unknown_creation_origin`;
3. numa cópia, só `state.catalogVersion` passa à vigente. A prova mantém a origem para sempre;
4. prova, estado e seções são conferidos contra o conjunto vigente. Divergência depois da reassociação é `NOT_IMPLEMENTED` `catalog_rebind_mismatch`, com `field` e `cause`.

As três recusas deixam o slot incompatível: os bytes ficam no disco e a escrita sobre eles é negada. A consequência do passo 4 é que um save de versão anterior com valor adulterado também fica incompatível, e não corrompido, porque não dá para distinguir adulteração de catálogo mudado. Num save já 2.8.0, o mesmo defeito continua sendo corrupção.

**Os valores que incidem na abertura estão congelados** entre versões compatíveis: preço do nível 1, capital e meta da oferta, padrões da carreira, IDs e a regra de criação, que fica vinculada ao `catalogVersion` da prova (DEV-012 D2). Mudar qualquer um deles exige uma versão de catálogo nova, com regra própria por origem.

O aviso de "versão anterior carregada" aparece quando o envelope no disco difere do restaurado, inclusive quando só o catálogo mudou. Carregar e listar não gravam; o arquivo passa à 2.8.0 no primeiro salvamento.

## 2. Formato físico e formato lógico

Arquivo (físico): JSON UTF-8 estrito, com envelope.

```json
{
  "schemaVersion": 1,
  "payload": {
    "catalogId": "catalog:categories",
    "items": [
      { "id": "category:f3000", "order": 1, "annualCostCapCents": "2500000000", "entryCategory": true, "...": "..." }
    ]
  }
}
```

Retorno do leitor (lógico): `{"schemaVersion": 1 (int), "payload": {"catalogId": String, "items": Array[Dictionary]}}`, em cópia profunda própria do chamador.

| Tipo | No arquivo | No retorno lógico |
| --- | --- | --- |
| Inteiro pequeno (`order`, `tier`, níveis, dias, mês, posição, pontos-base, décimos) | número JSON inteiro canônico: sem fração, sem expoente, sem `-0`, sem zero à esquerda, sem `+`, −(2^53 − 1) ≤ n ≤ 2^53 − 1 (comparação direta nos dois sinais) | `int` (TYPE_INT) |
| Dinheiro (todo campo terminado em `Cents`) | **string** decimal canônica de int64 em centavos (`"2500000000"` = US$ 25 mi) | `int` (TYPE_INT), int64 exato |
| Texto (nomes, IDs, enums, ISO) | string JSON | `String` |
| Booleano | `true`/`false` | `bool` |
| Referência opcional | ID ou `null` explícito | `String` ou `null` |
| Pontos-base (campo terminado em `Bp`) | número inteiro, 0 a 1.000.000; base 10.000 = 100% | `int` |
| Décimos (campo terminado em `Tenths`) | número inteiro, −1.000 a 1.000; 5 = 0,5 | `int` |
| Lista de dinheiro | array de strings decimais canônicas | `Array` de `int` |

Regras do JSON estrito (DEV-004 §3), implementadas sem `JSON.parse`, que no Godot 4.7.2 aceita duplicatas, vírgula final, `-0`, zeros à esquerda e controles crus, e converte inteiros em float:

- **Bytes:** UTF-8 válido, sem BOM.
- **Sintaxe:** nada de comentários, vírgula final, aspas simples, NaN/Infinity ou conteúdo depois do valor raiz.
- **Chaves:** sempre String, sem duplicatas, comparadas depois de desfazer os escapes. Nas APIs que recebem `Dictionary` (`CatalogSchema.decode_payload`, `CatalogManifest.decode` e suas entradas, `CatalogSetValidator.validate`), chave `StringName` ou `int` é rejeitada (`key_not_string`) sem coerção. No Godot 4.7, `&"a" == "a"` e o `Dictionary` trata as duas formas como a mesma chave, então comparar o texto não basta.
- **Strings:** sem caracteres de controle crus, `\u0000` ou surrogates desemparelhados.
- **Números:** só inteiros canônicos; decimal ou expoente é rejeitado.
- **Dinheiro:** não aceita número JSON, `+`, `-0`, zeros à esquerda, separadores, espaços, casas decimais nem overflow. Valores negativos ou zero são rejeitados, porque todo campo monetário desta versão é positivo.

### Limites técnicos (não são regras de negócio)

| Limite | Valor |
| --- | --- |
| Arquivo | 1 MiB, verificado antes de ler |
| Conjunto (manifest + catálogos) | 8 MiB, verificado antes de decodificar |
| Aninhamento | 32 níveis |
| Elementos por array / registros por catálogo | 10.000 |
| Membros por objeto | 256 |
| String (chave ou valor) | 4.096 bytes **brutos** do arquivo entre as aspas; as aspas delimitadoras não contam. Cada escape conta o que ocupa no arquivo: 2 bytes (`\n`), 6 (`\u00e9`) ou 12 (par surrogate) |
| Nome de exibição | 1–160 caracteres; sem espaço nas pontas; sem C0, DEL, C1, U+2028 ou U+2029. Acentos válidos |
| ID | `StableId` (até 128), exatamente `prefixo:slug`, com slug em `[a-z0-9][a-z0-9_]*` |
| `order` | 1–10.000, único no catálogo |

Faixas numéricas por campo estão em `catalog_schema.gd`. São limites de sanidade de formato, e o conteúdo aprovado fica bem dentro delas. Os limites para nomes criados pelo jogador não são definidos aqui (DEV-006).

### Erros

O leitor publica tudo ou nada: qualquer defeito em qualquer arquivo reprova o conjunto inteiro, e um leitor já publicado não muda.

- `read_catalog` e `get_record`:
  - `INVALID_ARGUMENT` para ID inválido;
  - `NOT_FOUND` para catálogo ou registro inexistente.
- `open_default` e `open_with_source`:
  - `INVALID_STATE` para arquivo ausente, corrompido ou grande demais, tipo, faixa, enum, referência ou manifest incoerente;
  - `NOT_IMPLEMENTED` para versão de esquema positiva desconhecida.

O diagnóstico tem a forma `{"reason", "catalogId", "recordId", "field", "file"}`, mais `"offset"` em erros de JSON. O `reason` é um código estável, por exemplo `duplicate_key`, `money_not_canonical`, `reference_not_found` ou `parent_traversal`. Conteúdo do arquivo (valores, chaves desconhecidas, IDs malformados) não é copiado para o diagnóstico.

### Segurança de IO

- Lê somente a allowlist fixa (manifest + 28 arquivos) em `res://data/catalogs/v2/`, com raiz constante.
- O manifest precisa coincidir exatamente com a tabela. São rejeitados: caminho absoluto, `..`, barra invertida, esquema (`res://`, `user://`, URL), subpasta, extensão errada, arquivo não autorizado, duplicata, entrada faltante ou extra, e referência ao próprio manifest.
- Nenhum `FileAccess` usa caminho derivado de ID recebido de fora. Sem escrita, sem `user://`, sem rede, sem `JSON`/`Expression`/carga dinâmica.

## 3. Esquemas

Todos os registros têm `id` (`StableId` com o prefixo do catálogo). A ordem de apresentação é o array autorado e o campo `order` (ou `level`), nunca a iteração de `Dictionary`. Campos exatos: ausente ou extra reprova.

### 3.1 Catálogos do DEV-004

| Catálogo | Prefixo | Campos (além de `id`) | Únicos | Regras de conjunto |
| --- | --- | --- | --- | --- |
| `catalog:categories` | `category` | `order`, `namePtBr`, `nameEn`, `tier`, `gridSize`, `titularSlotsPerTeam`, `reserveSlotsPerTeam`, `carsPerTeam`, `racesPerSeason`, `minimumCoreFacilityLevel`, `annualCostCapCents`, `entryCategory` | id, order, tier | exatamente uma `entryCategory` true |
| `catalog:countries` | `country` | `order`, `namePtBr`, `nameEn`, `isoAlpha2` (`[A-Z]{2}`) | id, order, isoAlpha2 | `id` = `country:` + ISO em minúsculas |
| `catalog:investor_profiles` | `investor_profile` | `order`, `namePtBr`, `nameEn`, `categoryReferences`: lista de `{categoryId, capitalCents, targetConstructorsPosition}` | id, order | uma referência por categoria existente; meta ≤ `gridSize` da categoria |
| `catalog:investors` | `investor` | `order`, `namePtBr`, `nameEn`, `initialOfferProfileId` (ID de perfil ou `null`) | id, order | cada perfil recebe exatamente uma oferta inicial |
| `catalog:facilities` | `facility` | `order`, `namePtBr`, `nameEn`, `maxLevel`, `mandatoryCore`, `baseBuildCents`, `baseMonthlyMaintenanceCents` | id, order | `maxLevel` ≤ níveis existentes; obrigatórias com `maxLevel` ≥ maior `minimumCoreFacilityLevel`; ao menos uma obrigatória |
| `catalog:facility_levels` | `facility_level` | `level`, `incrementalBuildBp`, `buildDays` (schemaVersion 2) | id, level | `id` = `facility_level:<level>`; níveis contíguos 1..N |
| `catalog:identity_symbols` | `symbol` | `order`, `namePtBr`, `nameEn`, `geometryKey` (enum), `colorSlots` | id, order, geometryKey | — |
| `catalog:livery_templates` | `livery` | `order`, `namePtBr`, `nameEn`, `patternKey` (enum), `colorSlots` | id, order, patternKey | — |
| `catalog:career_defaults` | `career_defaults` | `entryCategoryId`, `initialSeason`, `startMonth`, `startDay`, `initialReputation` (0–100) | id | exatamente 1 registro; aponta para a categoria de entrada; dia válido no mês (fevereiro com 28, sem ano civil) |

Semântica de campos que pode causar confusão:

- **`gridSize`:** número de **equipes** da categoria (16/14/12), não de carros. É o mesmo limite das metas de construtores.
- **`incrementalBuildBp`:** pontos-base sobre o preço base do **nível 1** (não sobre o nível anterior). Exemplo: 11.250 = 112,5%. O percentual inteiro da v1 não representava 112,5%, 187,5% e 225%.
- **`reserveSlotsPerTeam`:** pilotos reservas por equipe, 2 (GP-02). É limite de vagas; quem decide que a segunda pode ficar vazia é a entrega de elenco.
- **`colorSlots`:** sempre `["primary", "secondary"]`, as duas cores escolhidas pelo jogador (validação das cores no DEV-006). Não há catálogo de cores.
- **`geometryKey`:** um de `chevron, diamond, hexagon, orbit, wing, bolt, shield, apex`.
- **`patternKey`:** um de `solid, stripe, diagonal, split`. Os dois são chaves técnicas estáveis, sem asset renderizado nesta entrega.
- **`namePtBr`/`nameEn`:** nomes de exibição. Não existe mecanismo de localização aqui (DEV-009). Nomes próprios podem ser iguais nos dois idiomas.

### 3.2 Catálogos do DEV-012

Um catálogo pode ter mais de um tipo de registro; o prefixo do ID escolhe o esquema. Todo registro traz `sources`.

| Catálogo | Prefixos (registros) | Regras de conjunto |
| --- | --- | --- |
| `sponsor_slots` | `sponsor_slot` (7) | um principal e seis secundários |
| `commercial_references` | `commercial_reference` (3) | uma por categoria; `paymentSplitBp` soma 10.000 (schemaVersion 2: sem `paymentModes`; `finalStatus` e `finalBlockedBy` separam a parte final) |
| `race_economy` | `race_economy` (3) | uma por categoria; prêmios da 1ª à 10ª estritamente decrescentes; mínimo menor que máximo |
| `investor_settlement` | `investor_settlement` (1) | seis penalidades crescentes |
| `reputation` | `reputation_rule` (1), `reputation_band` (5), `reputation_event` (9) | faixas contíguas cobrindo 0–100 |
| `investor_profile_eligibility` | `investor_profile_eligibility` (2) | perfil existente e único |
| `inflation` | `inflation` (1) | — |
| `credit` | `credit` (1) | `insolvencyDays` maior que `crisisDays` (schemaVersion 2: `minimumPrincipalCents`, `maxActiveLoans`, `crisisDays`, `insolvencyDays`) |
| `cost_cap_scope` | `cost_cap_policy` (1), `cost_cap_class` (7) | — |
| `facility_policy` | `facility_policy` (1) | — (schemaVersion 2: venda e cancelamento simples, `saleForbiddenFor`, `saleInflationCorrection`) |
| `facility_capacities` | `facility_staffing_policy` (1), `facility_capacity` (10) | um registro por nível existente; departamentos existentes; jovens até o limite da academia |
| `staff_functions` | `department` (6), `staff_function` (7) | departamento existente |
| `staff_salary_references` | `staff_salary_reference` (7) | uma por função; inicial < intermediário < especialista |
| `driver_attributes` | `driver_attribute` (16) | mínimo menor que máximo; dois com declínio físico |
| `driver_salary_bands` | `driver_salary_band` (5), `driver_salary_policy` (1), `driver_bonus_policy` (1) | faixas crescentes |
| `driver_development` | `driver_development_policy` (1), `driver_growth_limit` (5) | idades contíguas; só a última faixa sem `maxAge` |
| `contract_rules` | `contract_rules` (1) | mínimo de temporadas até o máximo |
| `academy` | `academy` (1) | idade mínima até a máxima |
| `promotion_rules` | `promotion_rules` (1) | uma reserva por categoria acima da entrada, sem repetição |

### 3.3 Catálogos da CONT-001

| Catálogo | Prefixo (registros) | Campos (além de `id`) | Regras de conjunto |
| --- | --- | --- | --- |
| `sponsor_sectors` | `sponsor_sector` (12) | `order`, `namePtBr`, `nameEn`, `status` | nomes e ordem únicos; cinco patrocinadores por setor |
| `sponsors` | `sponsor` (60) | `order`, `name`, `sectorId`, `countryId`, `status` | setor e país existentes; nome único e diferente do nome e do ID de todo investidor |

Só patrocinador `active` recebe oferta. O nome é igual nos dois idiomas.

**`status` e `blockedBy`.** `active` exige `blockedBy` vazio. `dormant` exige ao menos um motivo e significa valor aprovado para consulta, **sem efeito** até a decisão ou versão indicada: nenhum código de produção pode ler um dado dormente (teste T11). Quando só um valor do registro está dormente, ele é um objeto próprio com `value`, `status` e `blockedBy` (`retirementLikelyFromAge`) ou, na divisão do pagamento comercial, um par próprio: `paymentSplitBp` está ativo e só a parte `final` segue dormente, em `finalStatus`.

**`sources`.** IDs do [registro de decisões](REGISTRO-DE-DECISOES.md) ou das decisões consolidadas no GDD e na DEV-012. O esquema confere só o formato; o teste golden confere a existência. O motivo de bloqueio é um ID de questão ou decisão, ou a versão que ativa (`0.4.0`).

**Formato x conteúdo.** Campos `*FormulaId`, `*Base` e `terminationRounding` são identificadores: dizem qual regra vale, e a fórmula fica no código da entrega que a usa.

## 4. Conteúdo (catalogVersion 2.8.0)

Origem: [DEV-004.md](entregas/DEV-004.md) §4 e [DEV-012.md](entregas/DEV-012.md) §4 e §5.1. Os testes golden (`test_dev004_t07_golden.gd` e `test_dev012_t04_golden.gd`) conferem cada valor.

### 4.1 Migrados da v1

Sete dos nove catálogos têm os mesmos bytes da v1. Mudaram:

| Catálogo | Mudança | Origem |
| --- | --- | --- |
| `categories` | nomes Empire Bronze, Silver e Gold nos dois idiomas; `minimumCoreFacilityLevel` 1/3/5 (era 1/2/3); `reserveSlotsPerTeam` 2 (era 1) | NOME-001, 029E.2.13, GP-02 |
| `facility_levels` | `incrementalBuildBp` no lugar de `incrementalBuildPercent`; custos 100/112,5/150/187,5/225/300/375/450/600/750% | 029E.2.13 |

| Catálogo | Registros | Conteúdo |
| --- | ---: | --- |
| Categorias | 3 | `category:f3000` Empire Bronze (entrada, tier 1, 16 equipes, mínimo 1, teto US$ 25 mi); `category:f2000` Empire Silver (14, mínimo 3, US$ 75 mi); `category:f1000` Empire Gold (12, mínimo 5, US$ 200 mi). Todas com 2 titulares, 2 reservas, 2 carros e 24 corridas |
| Países | 32 | BR, AR, CL, CO, MX, US, CA, GB, IE, FR, ES, PT, IT, DE, NL, BE, CH, AT, SE, FI, NO, DK, PL, CZ, JP, KR, CN, IN, AU, NZ, ZA, AE, com nomes reais pt-BR/en. Seleção inicial expansível. País não dá bônus, custo, restrição nem dificuldade (016.29) |
| Perfis de investidor | 5 | Conservador, Moderado, Competitivo, Ambicioso, Elite, com capital e meta por categoria (tabela abaixo) |
| Investidores | 15 | Cinco com oferta inicial: Arvenor Capital (conservador), Velmora Participações (moderado), Torvian Ventures (competitivo), Naverix Investimentos (ambicioso), Orvantis Capital (elite). Dez sem oferta (`null`): Selvarin Capital, Merovex Partners, Caldorin Investimentos, Bravelyn Holdings, Alveriq Ventures, Novarven Partners, Quintorel Capital, Dravessa Participações, Veridorn Investments, Lorvatek Holdings |
| Instalações | 14 | Sede, fábrica, garagem e almoxarifado obrigatórias (almoxarifado até nível 5; demais até 10), túnel, supercomputador, centro de treinamento e sete centros de pesquisa, com os custos do GDD. Obrigatórias no nível 1: US$ 1.400.000 de construção e US$ 28.000/mês de manutenção (totais derivados, não gravados) |
| Níveis | 10 | (pontos-base, dias): (10.000, 15), (11.250, 20), (15.000, 25), (18.750, 30), (22.500, 40), (30.000, 50), (37.500, 60), (45.000, 75), (60.000, 90), (75.000, 120). Acumulado das obrigatórias (derivado): US$ 1,4 mi no nível 1, US$ 5,075 mi no 3 e US$ 10,85 mi no 5 |
| Símbolos | 8 | Chevron, Losango, Hexágono, Órbita, Asa, Raio, Escudo, Ápice |
| Pinturas | 4 | Sólida, Faixa, Diagonal, Dividida |
| Padrões de carreira | 1 | `career_defaults:standard`: categoria de entrada Empire Bronze, temporada 1, 1º de janeiro (014.06), reputação 10 |
| **Subtotal** | **92** | 3 + 32 + 5 + 15 + 14 + 10 + 8 + 4 + 1 |

Capital inicial (US$) e meta de construtores por perfil:

| Perfil | Empire Bronze | Empire Silver | Empire Gold |
| --- | --- | --- | --- |
| Conservador | 10.000.000 / 12º | 30.000.000 / 11º | 80.000.000 / 9º |
| Moderado | 15.000.000 / 9º | 45.000.000 / 8º | 120.000.000 / 7º |
| Competitivo | 20.000.000 / 6º | 60.000.000 / 5º | 160.000.000 / 5º |
| Ambicioso | 25.000.000 / 3º | 75.000.000 / 3º | 200.000.000 / 2º |
| Elite | 30.000.000 / 1º | 90.000.000 / 1º | 240.000.000 / 1º |

Os valores de capital e meta são referências do perfil, não ofertas automáticas nem garantia de capital, e não se repetem no investidor. A fórmula de ofertas fica para a entrega que a usa.

### 4.2 Novos

107 registros. Valores completos nos arquivos; aqui, o que cada um guarda e a situação.

| Catálogo | Conteúdo | Situação |
| --- | --- | --- |
| `sponsor_slots` | Principal; asa dianteira, asa traseira, sidepods, cobertura do motor, uniformes e capacetes | ativo |
| `commercial_references` | Principal, secundário e transmissão por categoria (US$ 3 mi, 600 mil e 2 mi; 9, 1,8 e 6 mi; 25, 5 e 16 mi) | ativo; divisão 45/40/15, 35/50/15 e 25/60/15, com a parte final dormente (GP-06) |
| `race_economy` | Prêmio por corrida (1ª à 10ª) e extremos do prêmio de construtores | dormente (GP-06, 0.4.0) |
| `investor_settlement` | Bônus de 5% por posição até 25%; multa de 5/10/20/30/40/50% | dormente (GP-06, Q02) |
| `reputation` | Escala 0–100, multiplicador 0,75 + 0,005 por ponto, cinco faixas e nove eventos | só a insolvência (−10) ativa; os demais dormentes (Q02, Q03, GP-06) |
| `investor_profile_eligibility` | Ambicioso 30, Elite 50; os demais livres | ativo, só como dado: a regra em uso é `investor_access.gd` (TD-14) e um teste exige igualdade |
| `inflation` | 3% ao ano sobre ofertas novas, preços, salários de referência e teto | ativo |
| `credit` | 1% ao mês, 12/24/36 meses, limite de 30%, mínimo de US$ 10.000, no máximo 20 ativos, crise aos 90 e insolvência aos 120 dias, 90 dias de recuperação | ativo; a recuperação ainda não tem código (PEND-016-01) |
| `cost_cap_scope` | Nove classes. Dentro: desenvolvimento, operação de corrida (**com pneus**), salários de engenharia, fabricação e operação esportiva. Fora: instalações, pilotos, demais departamentos, Marketing, multas de rescisão e transferência e mensalidades da academia | ativo |
| `facility_policy` | Manutenção = base × nível operacional; obra paga à vista; nível anterior opera durante a melhoria | ativo, com venda 60% e cancelamento 50% (DEV-018 F4, F5); só a correção da venda pela inflação, `saleInflationCorrection`, segue dormente (Q02) |
| `facility_capacities` | Vagas por nível e, por nível, engenheiros por centro (5 a 50) e jovens financiados (1, 2, 3, 4…) | ativo |
| `staff_functions` | Seis departamentos e sete funções; Mecânico e Engenheiro de corrida em **Operação esportiva** (DP-07) | ativo |
| `staff_salary_references` | Salário mensal das faixas 1 a 5: inicial, intermediário e especialista são a 1, a 3 e a 5; a 2 e a 4 (`band2MonthlyCents`, `band4MonthlyCents`) são os pontos médios, conferidos na leitura (DEV-019+020 H2) | ativo |
| `driver_attributes` | 16 atributos 0–100; declínio físico em Reflexos e Resistência física | ativo |
| `driver_salary_bands` | US$ 10, 25, 60, 150 e 350 mil por mês; reserva 40% | ativo; bônus dormentes (GP-06, 0.4.0) |
| `driver_development` | Incerteza ±5, declínio aos 33 (1 a 3), tetos de ganho 6/4/3/2/1 por idade; pesos do treino 80% e 40%, aprendizado de 75% mais 0,5% por ponto e proximidade do potencial, de 20% a 100% em 10 pontos; aposentadoria de 5% aos 35, mais 5 pontos por ano, até 75% (`retirementCurve`) | ativo; `retirementLikelyFromAge` dormente (V2-B12), e a curva não o ativa |
| `contract_rules` | 1 a 5 temporadas; multa de 25% pelo tempo restante, com um só arredondamento no valor final (GP-03) | ativo |
| `academy` | 16 a 23 anos, US$ 15 mil por mês por jovem, até 4, compensação de 150%; até 24 observados e 3 mínimos no filtro (T-14) | ativo |
| `promotion_rules` | Pontos de acesso 25/15/5, corte de 50, reservas de US$ 5 e 15 mi | dormente (Q02, 0.4.0) |

### 4.3 Patrocinadores (CONT-001)

12 setores e 60 marcas fictícias, cinco por setor, todos ativos. Os nomes são conteúdo autoral do FEM-CCH.

### 4.4 Mercado de profissionais (DEV-019+020 e CONT-002)

| Catálogo | Registros | Conteúdo |
| --- | ---: | --- |
| `market_rules` | 3 | `market_rules:standard`, dos funcionários: pesos do escore 60/25/15 (029F.24), limite de 1,5 vez o pedido, fator de 0,9 a 1,1 (031B.17), 15 livres por função (3 por faixa) e idade de 22 a 60 anos. Os pesos têm de somar 100%, e as três divisões do escore, dar exatas: um valor que deixe resto é recusado com `score_not_exact`. `driver_market_rules:standard`, dos pilotos (DEV-022): 30 livres, 6 por faixa salarial, intervalo dos atributos de cada faixa (30–50, 40–60, 50–70, 60–80 e 70–90), ganho de até 15 pontos até o potencial e idade até 36 anos. A idade mínima e a incerteza vêm de `driver_development`. `youth_market_rules:standard`, dos jovens (DEV-023): 12, de 16 ou 17 anos, atributos de 25 a 45 e ganho de 10 a 40 pontos até o potencial |
| `person_names` | 32 | Um por país (`person_names:<país>`): 30 prenomes e 30 sobrenomes, sem repetição na lista, e as combinações proibidas em `forbiddenCombinations`, como pares `{given, family}` (1.494 ao todo). São recusados: lista vazia (`wrong_item_count`), par com nome fora das listas (`name_not_in_library`), par repetido (`duplicate_value`) e prenome sem nenhum sobrenome permitido (`given_name_without_family`). Polônia e República Tcheca têm também `familyNamesFeminine`, 30 formas na mesma ordem de `familyNames`: valem para os 15 últimos prenomes, e os pares proibidos desses prenomes usam a forma feminina. Conteúdo da [CONT-002](entregas/CONT-002.md) rev. 2.1 |

### 4.5 Rivais (DEV-025A)

Conteúdo da [CONT-003](entregas/CONT-003.md), sem alteração de valor. Regras em [DEV-025A §4.1](entregas/DEV-025A.md).

| Catálogo | Registros | Conteúdo |
| --- | ---: | --- |
| `rival_teams` | 41 | Uma por equipe (`rival_team:<slug>`): nome, igual nos dois idiomas, categoria, perfil de administração, investidor, reputação inicial, país, cores, símbolo, pintura, ano de fundação e histórico em pt-BR e inglês |
| `management_profiles` | 6 | Formadora, comercial, conservadora, agressiva, inovadora e equilibrada, com nome nos dois idiomas |
| `rival_world_rules` | 1 | `rival_world_rules:standard`: ocupação das vagas por perfil (50% a 100%, em pontos-base), centros de pesquisa iniciais, perfis com centro de treinamento, pesos das faixas de funcionários e titulares por categoria e quantas faixas abaixo fica o reserva. Cada linha de pesos soma 100% |
| `rival_decision_rules` | 1 | `rival_decision_rules:standard` (DEV-025B §4.1): limites da revisão mensal (2 níveis acima do mínimo, 4 centros de pesquisa, 1 proposta a funcionário e 1 a piloto, 1 obra, 1 perda), fator de 9.000 a 11.000 bp, reposição até 15 por função e 30 pilotos, dívida de 12 parcelas a 100 bp e, por perfil, reserva em meses, acréscimo e duração da oferta e peso de 0 a 10 de cada instalação. Os limites de uma unidade são fixos no esquema, porque o código só os atende com 1 |

**Total: 355 registros.**

**Fora do conjunto de propósito** (nem como zero, nulo ou provisório): os itens da DEV-012 §6 e os retirados da §5.1, entre eles operação por GP, juros de mora, preço de pneu, quadro iniciante, pesos de atributos e os arredondamentos de inflação, juros e parcelas. Entram na versão de catálogo que a decisão indicar.

**Originalidade (030.25):** os nomes de categorias, investidores, patrocinadores, símbolos e pinturas são conteúdo autoral proposto, sem verificação jurídica, e precisam de revisão de originalidade antes da publicação comercial. Os nomes de países são reais e não são marcas.

## 5. Inventário e etapas

| Catálogo | Contagem aprovada | Situação | Fase | Fonte |
| --- | ---: | --- | --- | --- |
| Categorias | 3 | **Entregue** | DEV-004, DEV-012 | DEV-004 §4.1, GDD, DEV-012 §7.5 |
| Países (opções iniciais) | 32 | **Entregue** | DEV-004 | DEV-004 §4.2 (expansível) |
| Perfis de investidor | 5 | **Entregue** | DEV-004 | DEV-004 §4.3, GDD |
| Investidores (identidades) | 15 (5 ofertas iniciais) | **Entregue** | DEV-004 | DEV-004 §4.3, 030.16 |
| Instalações | 14 | **Entregue** | DEV-004 | DEV-004 §4.4, GDD |
| Níveis de instalação | 10 | **Entregue** | DEV-004, DEV-012 | GDD, DEV-012 §7.5 |
| Símbolos de identidade | 8 | **Entregue** (chave técnica, sem asset) | DEV-004 | DEV-004 §4.6 |
| Modelos de pintura | 4 | **Entregue** (chave técnica, sem asset) | DEV-004 | DEV-004 §4.6 |
| Padrões de carreira | 1 | **Entregue** | DEV-004 | DEV-004 §4.7 |
| Dezenove catálogos de regras e economia (§4.2) | 107 | **Entregue** | DEV-012 | DEV-012 §4 e §5.1 |
| Setores e patrocinadores | 12 e 60 | **Entregue** | DEV-015 | CONT-001 |
| Equipes (incluindo o jogador) | 42 (16/14/12), 84 titulares, até 84 reservas (GP-02) | Pendente | Conforme o plano | GDD |
| Circuitos permanentes / calendários | 48 / 3 × 24 | Pendente | Conforme o plano | GDD |
| Fornecedores de materiais | 12 | Pendente | Conforme o plano | GDD |
| Fabricantes externos | 15 (5 por categoria) | Pendente | Conforme o plano | GDD |
| Pneus | 3 (1 por categoria) | Pendente | Conforme o plano | GDD |
| Funcionários e pilotos | Gerados por bibliotecas | Pendente | Conforme o plano | GDD |
| Componentes, materiais, tecnologias, quotas, regulamentação e parâmetros da DEV-012 §6 | — | Pendente | Conforme o plano | GDD |

Os catálogos pendentes não existem como arquivos vazios nem como placeholders (032B.06): cada um entra na fase que depende dele, com nomes autorados antes da implementação correspondente. Parâmetro não aprovado é pendência, nunca valor padrão silencioso.

## 6. Como alterar o conteúdo

1. A mudança de valor ou nome precisa de revisão aprovada (o executor não decide).
2. Alterar o JSON e, se mudou conteúdo, subir `catalogVersion` (SemVer). Exceção: correção só de texto de exibição numa versão que ainda não saiu em APK mantém a versão, porque o texto não entra no save e nenhum aplicativo distribuído tem o conjunto antigo (PEND-DEV012-03, aprovada pelo criador em 24/12/2026). IDs existentes não mudam sem migração explícita.
   Registrar a nova versão e suas invariantes em `catalog_content_rules.gd` na mesma revisão. Sem isso, o leitor recusa o conjunto com `unsupported_catalog_version`. Definir também `compatibleFrom` e `recognizedOrigins` e conferir que nenhum valor de abertura mudou (§1.1).
3. Atualizar os testes golden e este documento.
4. Rodar `tools/run_tests.sh`: as etapas 4 e 5 validam os catálogos reais e o pacote exportado.
