# data/

Catálogos e configurações JSON versionados (schemaVersion, IDs permanentes, validação de referências).

Reservado pela arquitetura aprovada (ARQUITETURA-TECNICA.md). Contém somente:

- `catalogs/v2/manifest.json` — versão do conjunto (`catalogVersion` 2.6.0) e as 32 entradas `{catalogId, file, schemaVersion}`;
- `catalogs/v2/*.json` — 32 catálogos (306 registros): os nove do DEV-004 (categorias, países, perfis de investidor, investidores, instalações, níveis, símbolos, pinturas e padrões de carreira), os dezenove do DEV-012 (economia, instalações e pessoas), os dois da CONT-001 (setores e patrocinadores) e os dois da DEV-019+020 (regras do mercado e nomes de pessoas, da CONT-002);
- `catalogs/v1/` — conjunto 1.0.0 do DEV-004, só como histórico: nenhum código de produção o lê e ele fica fora do pacote exportado.

Formato, esquemas, conteúdo e inventário: [`docs/CATALOGOS.md`](../docs/CATALOGOS.md). Os arquivos são dados estáticos (não estado de carreira), lidos somente por `persistence/catalogs/`. A pasta não tem `.gdignore`: os JSON da v2 entram no pacote exportado (verificado por `tools/verify_catalog_pck.sh`). Qualquer outro arquivo aqui reprova o teste de escopo (DEV-002 T11).
