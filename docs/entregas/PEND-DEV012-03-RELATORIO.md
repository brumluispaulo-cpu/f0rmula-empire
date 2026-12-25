# PEND-DEV012-03 — Relatório de entrega: nomes em inglês dos catálogos

Status: **parecer favorável (FEM-CCH, 24/12/2026); aguarda autorização do criador** | Alvo: v0.2.0 | Data: 24/12/2026
Branch: `dev/pend-dev012-03` | Base: `main` @ `245f485`, atualizada por merge até `85ddec3` | Executor: FEM-CCD (Claude Code)
Autorização: criador, 24/12/2026, nove itens da revisão publicada no PR #147 | Origem: [DEV-012-RELATORIO §11](DEV-012-RELATORIO.md)

## 1. Resultado

Nove nomes em inglês corrigidos. IDs, nomes em português, ordem e valores não mudaram.

| Registro | Antes | Agora |
| --- | --- | --- |
| `driver_attribute:tyre_management` | Tyre management | Tire management |
| `cost_cap_class:race_operation` | Race operations (logistics, tyres) | Race operations (logistics, tires) |
| `reputation_band:world_reference` | World reference | World-renowned |
| `staff_function:administrative` | Administrative | Administrative staff |
| `staff_function:commercial` | Commercial | Commercial staff |
| `staff_function:driver_development` | Driver development | Driver development staff |
| `sponsor_sector:beverages` | Soft drinks | Non-alcoholic beverages |
| `sponsor_sector:logistics` | Logistics and transport | Logistics and transportation |
| `reputation_band:unknown` | Unknown | Little-known |

Só o último aparece hoje na interface: em inglês, a tela Início passa a mostrar "Little-known" ao lado da reputação inicial. Os departamentos `Commercial` e `Driver development` ficam como estão; a correção é das funções.

O ID `driver_attribute:tyre_management` mantém a grafia britânica de propósito: é identificador e não aparece para o jogador.

## 2. Versão do catálogo: continua 2.1.0

1. **Não afeta saves.** Nome de exibição não é gravado: o teste confere uma carreira com ofertas e contrato assinado.
2. **Não há registro de aplicativo distribuído com a 2.1.0 anterior.** Ela entrou na `main` com o PR #150, no mesmo dia; o repositório não tem release nem tag posterior, e a versão do app continua 0.1.2.
3. **Subir teria custo sem benefício.** Uma 2.1.1 exigiria regra e listas de compatibilidade novas, e os saves de desenvolvimento 2.1.0 abririam com aviso de versão anterior sem que nada neles tivesse mudado.

`schemaVersion` também não muda, porque a forma é a mesma. A regra de `CATALOGOS.md` §6 mandava subir a versão em toda mudança de conteúdo; acrescentei a exceção para este caso. **O parecer do #157 recomenda aprová-la; a decisão é do criador.** Depois de um APK com a 2.1.0, correção de texto volta a subir a versão.

## 3. Arquivos

| Arquivo | Mudança |
| --- | --- |
| Cinco catálogos em `data/catalogs/v2/` | Nove linhas `nameEn` |
| `test_pend_dev012_03_names.gd` (novo) | Golden dos nove nomes, com ID e português; nenhum `nameEn` com "tyre"; nenhum nome no save |
| `test_dev015_t05_contracts.gd` | Faixa esperada: `Unknown` → `Little-known` |
| `CONT-001.md` (rev. 1.4), `CATALOGOS.md` §6, `DEV-012-RELATORIO.md` §11, `REFERENCIAS-EXTERNAS.md` | Tabela de setores, exceção da versão, pendência resolvida, registro de uso |

## 4. Verificação

- **Mutações:** desfazer a troca em três catálogos, um por vez. As três são detectadas.
- **Suíte completa:** pela OPS-CI-02, roda no último commit, e o SHA com a linha RESUMO ficam em comentário no PR. O CI do GitHub está suspenso.

## 5. Revisão complementar

CCGS 1.3.0: nenhum arquivo do pacote lido, porque o zip está indisponível nesta sessão (limitação registrada). Revisão própria:

| Eixo | Resultado |
| --- | --- |
| `localize` | Grafia americana em todos os `nameEn`; os nove nomes conferidos com o português |
| `ux-review` | "Little-known" tem o mesmo tamanho de "Desconhecida", que já cabe na tela Início |
| `code-review` | Diff dos catálogos restrito às nove linhas; nenhum código de produção alterado |
