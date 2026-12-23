# Catálogos de dados

Revisão 1.0 | 07/12/2026 | Origem: DEV-004 ([especificação](entregas/DEV-004.md)) | Conjunto `catalogVersion` 1.0.0, `schemaVersion` 1

Este documento descreve o formato e o conteúdo dos catálogos estáticos versionados. Ele não cria regra de jogo: os valores vêm do [`GDD-CONSOLIDADO.md`](GDD-CONSOLIDADO.md) e da especificação DEV-004, e os nomes de exibição inéditos são conteúdo autoral delegado ao ChatGPT.

## 1. Organização

| Item | Valor |
| --- | --- |
| Pasta | `data/catalogs/v1/` (só os dez arquivos abaixo; a allowlist é verificada pelo teste DEV-002 T11) |
| Manifest | `manifest.json`: versão do conjunto e as nove entradas `{catalogId, file, schemaVersion}`. Não se registra a si mesmo |
| Leitor | `persistence/catalogs/catalog_file_reader.gd` (`open_default()`), implementa `CatalogReaderPort` |
| Validação pura | `core/domain/catalogs/catalog_schema.gd` (esquemas e decodificação) e `catalog_set_validator.gd` (referências e regras do conjunto) |
| JSON estrito | `persistence/catalogs/strict_json_parser.gd` |
| Ferramenta | `tools/validate_catalogs.gd` (etapa 4 do runner/CI) e `tools/verify_catalog_pck.sh` (etapa 5: PCK exportado com os dois presets Android, leitura a partir dele, tipo e valor conferidos e controle negativo) |

### Versões

- **`catalogVersion`** (`"1.0.0"`, SemVer técnica, no manifest): versão do conteúdo do conjunto. É independente da versão do app, do GDD e do `schemaVersion`. Não substitui a identidade estável dos registros.
- **Invariantes por versão de conteúdo** (`core/domain/catalogs/catalog_content_rules.gd`): só é publicada uma `catalogVersion` com invariantes registradas. Para a 1.0.0, elas são:
  - contagens 3/32/5/15/14/10/8/4/1;
  - exatamente as quatro instalações obrigatórias (`headquarters`, `factory`, `garage`, `warehouse`), sem extras;
  - `maxLevel` 5 no almoxarifado e 10 nas demais;
  - entrada `category:f3000`;
  - cinco ofertas iniciais, uma por perfil.

  Uma versão sem invariantes registradas gera `NOT_IMPLEMENTED` (`unsupported_catalog_version`), então trocar o texto do manifest não contorna a validação. O esquema genérico continua separado e reutilizável. Nomes e preços não são repetidos no código: eles ficam nos testes golden.
- **`schemaVersion`** (`1`, inteiro, em cada arquivo e em cada entrada do manifest): versão do formato. As duas precisam coincidir. Versão positiva desconhecida gera `NOT_IMPLEMENTED`. Ausente, zero, negativa, fracionária ou de tipo errado gera `INVALID_STATE`. Não há migração (DEV-008): o dado incompatível é preservado e o erro é devolvido.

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
| Inteiro pequeno (`order`, `tier`, níveis, dias, mês, posição, percentual) | número JSON inteiro canônico: sem fração, sem expoente, sem `-0`, sem zero à esquerda, sem `+`, −(2^53 − 1) ≤ n ≤ 2^53 − 1 (comparação direta nos dois sinais) | `int` (TYPE_INT) |
| Dinheiro (todo campo terminado em `Cents`) | **string** decimal canônica de int64 em centavos (`"2500000000"` = US$ 25 mi) | `int` (TYPE_INT), int64 exato |
| Texto (nomes, IDs, enums, ISO) | string JSON | `String` |
| Booleano | `true`/`false` | `bool` |
| Referência opcional | ID ou `null` explícito | `String` ou `null` |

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
| Conjunto (manifest + nove) | 8 MiB, verificado antes de decodificar |
| Aninhamento | 32 níveis |
| Elementos por array / registros por catálogo | 10.000 |
| Membros por objeto | 256 |
| String (chave ou valor) | 4.096 bytes **brutos** do arquivo entre as aspas; as aspas delimitadoras não contam. Cada escape conta o que ocupa no arquivo: 2 bytes (`\n`), 6 (`\u00e9`) ou 12 (par surrogate) |
| Nome de exibição | 1–160 caracteres; sem espaço nas pontas; sem C0, DEL, C1, U+2028 ou U+2029. Acentos válidos |
| ID | `StableId` (até 128), exatamente `prefixo:slug`, com slug em `[a-z0-9][a-z0-9_]*` |
| `order` | 1–10.000, único no catálogo |

Faixas numéricas por campo estão em `catalog_schema.gd`. São limites de sanidade de formato, e o conteúdo aprovado fica bem dentro delas. Os limites para nomes criados pelo jogador não são definidos aqui (DEV-006).

### Erros

O leitor publica tudo ou nada: qualquer defeito em qualquer arquivo reprova os nove catálogos, e um leitor já publicado não muda.

- `read_catalog` e `get_record`:
  - `INVALID_ARGUMENT` para ID inválido;
  - `NOT_FOUND` para catálogo ou registro inexistente.
- `open_default` e `open_with_source`:
  - `INVALID_STATE` para arquivo ausente, corrompido ou grande demais, tipo, faixa, enum, referência ou manifest incoerente;
  - `NOT_IMPLEMENTED` para versão de esquema positiva desconhecida.

O diagnóstico tem a forma `{"reason", "catalogId", "recordId", "field", "file"}`, mais `"offset"` em erros de JSON. O `reason` é um código estável, por exemplo `duplicate_key`, `money_not_canonical`, `reference_not_found` ou `parent_traversal`. Conteúdo do arquivo (valores, chaves desconhecidas, IDs malformados) não é copiado para o diagnóstico.

### Segurança de IO

- Lê somente a allowlist fixa (manifest + nove arquivos) em `res://data/catalogs/v1/`, com raiz constante.
- O manifest precisa coincidir exatamente com a tabela. São rejeitados: caminho absoluto, `..`, barra invertida, esquema (`res://`, `user://`, URL), subpasta, extensão errada, arquivo não autorizado, duplicata, entrada faltante ou extra, e referência ao próprio manifest.
- Nenhum `FileAccess` usa caminho derivado de ID recebido de fora. Sem escrita, sem `user://`, sem rede, sem `JSON`/`Expression`/carga dinâmica.

## 3. Esquemas (schemaVersion 1)

Todos os registros têm `id` (`StableId` com o prefixo do catálogo). A ordem de apresentação é o array autorado e o campo `order` (ou `level`), nunca a iteração de `Dictionary`. Campos exatos: ausente ou extra reprova.

| Catálogo | Prefixo | Campos (além de `id`) | Únicos | Regras de conjunto |
| --- | --- | --- | --- | --- |
| `catalog:categories` | `category` | `order`, `namePtBr`, `nameEn`, `tier`, `gridSize`, `titularSlotsPerTeam`, `reserveSlotsPerTeam`, `carsPerTeam`, `racesPerSeason`, `minimumCoreFacilityLevel`, `annualCostCapCents`, `entryCategory` | id, order, tier | exatamente uma `entryCategory` true |
| `catalog:countries` | `country` | `order`, `namePtBr`, `nameEn`, `isoAlpha2` (`[A-Z]{2}`) | id, order, isoAlpha2 | `id` = `country:` + ISO em minúsculas |
| `catalog:investor_profiles` | `investor_profile` | `order`, `namePtBr`, `nameEn`, `categoryReferences`: lista de `{categoryId, capitalCents, targetConstructorsPosition}` | id, order | uma referência por categoria existente; meta ≤ `gridSize` da categoria |
| `catalog:investors` | `investor` | `order`, `namePtBr`, `nameEn`, `initialOfferProfileId` (ID de perfil ou `null`) | id, order | cada perfil recebe exatamente uma oferta inicial |
| `catalog:facilities` | `facility` | `order`, `namePtBr`, `nameEn`, `maxLevel`, `mandatoryCore`, `baseBuildCents`, `baseMonthlyMaintenanceCents` | id, order | `maxLevel` ≤ níveis existentes; obrigatórias com `maxLevel` ≥ maior `minimumCoreFacilityLevel`; ao menos uma obrigatória |
| `catalog:facility_levels` | `facility_level` | `level`, `incrementalBuildPercent`, `buildDays` | id, level | `id` = `facility_level:<level>`; níveis contíguos 1..N |
| `catalog:identity_symbols` | `symbol` | `order`, `namePtBr`, `nameEn`, `geometryKey` (enum), `colorSlots` | id, order, geometryKey | — |
| `catalog:livery_templates` | `livery` | `order`, `namePtBr`, `nameEn`, `patternKey` (enum), `colorSlots` | id, order, patternKey | — |
| `catalog:career_defaults` | `career_defaults` | `entryCategoryId`, `initialSeason`, `startMonth`, `startDay`, `initialReputation` (0–100) | id | exatamente 1 registro; aponta para a categoria de entrada; dia válido no mês (fevereiro com 28, sem ano civil) |

Semântica de campos que pode causar confusão:

- **`gridSize`:** número de **equipes** da categoria (16/14/12), não de carros. É o mesmo limite das metas de construtores.
- **`incrementalBuildPercent`:** percentual inteiro sobre o preço base do **nível 1** (não sobre o nível anterior). Exemplo: 75 = 75%.
- **`colorSlots`:** sempre `["primary", "secondary"]`, as duas cores escolhidas pelo jogador (validação das cores no DEV-006). Não há catálogo de cores.
- **`geometryKey`:** um de `chevron, diamond, hexagon, orbit, wing, bolt, shield, apex`.
- **`patternKey`:** um de `solid, stripe, diagonal, split`. Os dois são chaves técnicas estáveis, sem asset renderizado nesta entrega.
- **`namePtBr`/`nameEn`:** nomes de exibição. Não existe mecanismo de localização aqui (DEV-009). Nomes próprios podem ser iguais nos dois idiomas.

## 4. Conteúdo (catalogVersion 1.0.0)

Origem: [DEV-004.md](entregas/DEV-004.md) §4. Os valores aprovados seguem o `GDD-CONSOLIDADO.md` e são reproduzidos sem alteração. Os testes golden (`tests/integration/test_dev004_t07_golden.gd`) conferem cada valor.

> [NOME-001](NOME-001.md) · A tabela usa os nomes vigentes. Os rótulos gravados no catálogo v1 continuam os originais. A DEV-012 deve aplicar os novos nomes em pt-BR e en, preservando IDs e compatibilidade dos saves.

| Catálogo | Registros | Conteúdo |
| --- | ---: | --- |
| Categorias | 3 | `category:f3000` Empire Bronze (entrada, tier 1, 16 equipes, mínimo 1, teto US$ 25 mi); `category:f2000` Empire Silver (14, mínimo 2, US$ 75 mi); `category:f1000` Empire Gold (12, mínimo 3, US$ 200 mi). Todas com 2 titulares, 1 reserva, 2 carros e 24 corridas |
| Países | 32 | BR, AR, CL, CO, MX, US, CA, GB, IE, FR, ES, PT, IT, DE, NL, BE, CH, AT, SE, FI, NO, DK, PL, CZ, JP, KR, CN, IN, AU, NZ, ZA, AE, com nomes reais pt-BR/en. Seleção inicial expansível. País não dá bônus, custo, restrição nem dificuldade (016.29) |
| Perfis de investidor | 5 | Conservador, Moderado, Competitivo, Ambicioso, Elite, com capital e meta por categoria (tabela abaixo) |
| Investidores | 15 | Cinco com oferta inicial: Arvenor Capital (conservador), Velmora Participações (moderado), Torvian Ventures (competitivo), Naverix Investimentos (ambicioso), Orvantis Capital (elite). Dez sem oferta (`null`): Selvarin Capital, Merovex Partners, Caldorin Investimentos, Bravelyn Holdings, Alveriq Ventures, Novarven Partners, Quintorel Capital, Dravessa Participações, Veridorn Investments, Lorvatek Holdings |
| Instalações | 14 | Sede, fábrica, garagem e almoxarifado obrigatórias (almoxarifado até nível 5; demais até 10), túnel, supercomputador, centro de treinamento e sete centros de pesquisa, com os custos do GDD. Obrigatórias no nível 1: US$ 1.400.000 de construção e US$ 28.000/mês de manutenção (totais derivados, não gravados) |
| Níveis | 10 | (percentual, dias): (100, 15), (75, 20), (100, 25), (125, 30), (150, 40), (200, 50), (250, 60), (300, 75), (400, 90), (500, 120) |
| Símbolos | 8 | Chevron, Losango, Hexágono, Órbita, Asa, Raio, Escudo, Ápice |
| Pinturas | 4 | Sólida, Faixa, Diagonal, Dividida |
| Padrões de carreira | 1 | `career_defaults:standard`: categoria de entrada Empire Bronze, temporada 1, 1º de janeiro (014.06), reputação 10 |
| **Total** | **92** | 3 + 32 + 5 + 15 + 14 + 10 + 8 + 4 + 1 |

Capital inicial (US$) e meta de construtores por perfil:

| Perfil | Empire Bronze | Empire Silver | Empire Gold |
| --- | --- | --- | --- |
| Conservador | 10.000.000 / 12º | 30.000.000 / 11º | 80.000.000 / 9º |
| Moderado | 15.000.000 / 9º | 45.000.000 / 8º | 120.000.000 / 7º |
| Competitivo | 20.000.000 / 6º | 60.000.000 / 5º | 160.000.000 / 5º |
| Ambicioso | 25.000.000 / 3º | 75.000.000 / 3º | 200.000.000 / 2º |
| Elite | 30.000.000 / 1º | 90.000.000 / 1º | 240.000.000 / 1º |

Os valores de capital e meta são referências do perfil, não ofertas automáticas nem garantia de capital, e não se repetem no investidor. A fórmula de ofertas, a inflação e a reputação ficam para entregas posteriores.

**Originalidade (030.25):** os nomes de categorias, investidores, símbolos e pinturas são conteúdo autoral proposto, sem verificação jurídica, e precisam de revisão de originalidade antes da publicação comercial. Os nomes de países são reais e não são marcas.

## 5. Inventário e etapas

| Catálogo | Contagem aprovada | Situação | Fase | Fonte |
| --- | ---: | --- | --- | --- |
| Categorias | 3 | **Entregue** | DEV-004 | DEV-004 §4.1, GDD |
| Países (opções iniciais) | 32 | **Entregue** | DEV-004 | DEV-004 §4.2 (expansível) |
| Perfis de investidor | 5 | **Entregue** | DEV-004 | DEV-004 §4.3, GDD |
| Investidores (identidades) | 15 (5 ofertas iniciais) | **Entregue** | DEV-004 | DEV-004 §4.3, 030.16 |
| Instalações | 14 | **Entregue** | DEV-004 | DEV-004 §4.4, GDD |
| Níveis de instalação | 10 | **Entregue** | DEV-004 | DEV-004 §4.5, GDD |
| Símbolos de identidade | 8 | **Entregue** (chave técnica, sem asset) | DEV-004 | DEV-004 §4.6 |
| Modelos de pintura | 4 | **Entregue** (chave técnica, sem asset) | DEV-004 | DEV-004 §4.6 |
| Padrões de carreira | 1 | **Entregue** | DEV-004 | DEV-004 §4.7 |
| Equipes (incluindo o jogador) | 42 (16/14/12), 84 titulares, 42 reservas | Pendente | Conforme o plano | GDD |
| Circuitos permanentes / calendários | 48 / 3 × 24 | Pendente | Conforme o plano | GDD |
| Patrocinadores | 60 | Pendente | Conforme o plano | GDD |
| Fornecedores de materiais | 12 | Pendente | Conforme o plano | GDD |
| Fabricantes externos | 15 (5 por categoria) | Pendente | Conforme o plano | GDD |
| Pneus | 3 (1 por categoria) | Pendente | Conforme o plano | GDD |
| Funcionários e pilotos | Gerados por bibliotecas | Pendente | Conforme o plano | GDD |
| Departamentos, componentes, materiais, tecnologias, quotas, regulamentação e economia completa | — | Pendente | Conforme o plano | GDD |

Os catálogos pendentes não existem como arquivos vazios nem como placeholders (032B.06): cada um entra na fase que depende dele, com nomes autorados antes da implementação correspondente. Parâmetro não aprovado é pendência, nunca valor padrão silencioso.

## 6. Como alterar o conteúdo

1. A mudança de valor ou nome precisa de revisão aprovada (o executor não decide).
2. Alterar o JSON e, se mudou conteúdo, subir `catalogVersion` (SemVer). IDs existentes não mudam sem migração explícita.
   Registrar a nova versão e suas invariantes em `catalog_content_rules.gd` na mesma revisão. Sem isso, o leitor recusa o conjunto com `unsupported_catalog_version`.
3. Atualizar os testes golden e este documento.
4. Rodar `tools/run_tests.sh`: as etapas 4 e 5 validam os catálogos reais e o pacote exportado.
