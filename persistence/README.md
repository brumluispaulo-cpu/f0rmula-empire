# persistence/

Adaptadores de IO: saves compactados, versionados e transacionais em user://, cinco slots, duas cópias de recuperação.

Reservado pela arquitetura aprovada (ARQUITETURA-TECNICA.md). Os saves ficam para o DEV-008.

**Exceção autorizada no DEV-004:** `catalogs/` contém o adaptador de **leitura** dos catálogos estáticos de `res://data/catalogs/v1/`. Ele não implementa saves, não escreve arquivos e não lê `user://`.

| Arquivo | Papel |
| --- | --- |
| `catalogs/catalog_file_reader.gd` | Leitor de produção (`open_default()`), implementa `CatalogReaderPort`; publica o conjunto inteiro ou nada |
| `catalogs/catalog_manifest.gd` | Manifest e allowlist fixa de arquivos |
| `catalogs/res_catalog_source.gd` | Fonte somente leitura com raiz constante `res://data/catalogs/v1` |
| `catalogs/strict_json_parser.gd` | Decodificador JSON estrito (fronteira do adaptador) |

Detalhes: [`docs/CATALOGOS.md`](../docs/CATALOGOS.md). A allowlist de arquivos desta pasta é verificada pelo teste DEV-002 T11.
