# data/

Catálogos e configurações JSON versionados (schemaVersion, IDs permanentes, validação de referências).

Reservado pela arquitetura aprovada (ARQUITETURA-TECNICA.md). Desde o DEV-004 contém somente:

- `catalogs/v1/manifest.json` — versão do conjunto (`catalogVersion`) e as nove entradas `{catalogId, file, schemaVersion}`;
- `catalogs/v1/*.json` — nove catálogos mínimos (92 registros): categorias, países, perfis de investidor, investidores, instalações, níveis, símbolos, pinturas e padrões de carreira.

Formato, esquemas, conteúdo e inventário: [`docs/CATALOGOS.md`](../docs/CATALOGOS.md). Os arquivos são dados estáticos (não estado de carreira), lidos somente por `persistence/catalogs/`. A pasta não tem `.gdignore`: os JSON entram no pacote exportado (verificado por `tools/verify_catalog_pck.sh`). Qualquer outro arquivo aqui reprova o teste de escopo (DEV-002 T11).
