# persistence/

Adaptadores de IO: saves compactados, versionados e transacionais em user://, cinco slots, duas cópias de recuperação.

**Saves locais (DEV-008), em `saves/`:** contrato completo em [`docs/SALVAMENTOS.md`](../docs/SALVAMENTOS.md).

| Arquivo | Papel |
| --- | --- |
| `saves/local_slot_store.gd` | Serviço de slots: implementa `SnapshotStorePort`; listagem, carga com recuperação explícita e exclusão transacional; raiz `user://careers` |
| `saves/local_save_fs.gd` | Único ponto de E/S de saves (escrita, leitura, rename, remoção) |
| `saves/save_file_format.gd` | Formato físico v1: cabeçalho de 112 bytes, hashes SHA-256, DEFLATE |
| `saves/plain_codec.gd` | Codec binário de dados simples, sem perda de int64, tipos ou Unicode |

**Exceção autorizada no DEV-004:** `catalogs/` contém o adaptador de **leitura** dos catálogos estáticos de `res://data/catalogs/v2/`. Ele não implementa saves, não escreve arquivos e não lê `user://`.

| Arquivo | Papel |
| --- | --- |
| `catalogs/catalog_file_reader.gd` | Leitor de produção (`open_default()`), implementa `CatalogReaderPort`; publica o conjunto inteiro ou nada |
| `catalogs/catalog_manifest.gd` | Manifest e allowlist fixa de arquivos |
| `catalogs/res_catalog_source.gd` | Fonte somente leitura com raiz constante `res://data/catalogs/v2` |
| `catalogs/strict_json_parser.gd` | Decodificador JSON estrito (fronteira do adaptador) |

Detalhes: [`docs/CATALOGOS.md`](../docs/CATALOGOS.md). A allowlist de arquivos desta pasta é verificada pelo teste DEV-002 T11.
