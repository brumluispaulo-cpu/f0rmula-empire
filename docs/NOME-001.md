# NOME-001 — Identidade de Motorsport Empire

Decisão de Luis Paulo em 22/12/2026 às 07:07 · Revisão documental de ChatGPT

**Motorsport Empire** é o jogo. **Fórmula Empire** é a primeira modalidade. Na criação de equipe, o jogador começa na **Empire Bronze**. As regras de promoção, o número de equipes e os valores de cada categoria permanecem iguais.

## Correspondência de nomes

| Categoria vigente | Nível | Equipes | Formas anteriores e abreviações | Rótulos do catálogo v1 (pt-BR / en) | ID preservado |
| --- | --- | ---: | --- | --- | --- |
| Empire Bronze | Entrada | 16 | Fórmula 3000, F3000, F Bronze, Bronze | Fórmula Horizonte / Horizon Formula | `category:f3000` |
| Empire Silver | Intermediária | 14 | Fórmula 2000, F2000, F Silver, Silver | Fórmula Vetor / Vector Formula | `category:f2000` |
| Empire Gold | Elite | 12 | Fórmula 1000, F1000, F Gold, Gold | Fórmula Vértice / Vertex Formula | `category:f1000` |

Quando “Fórmula 1000” identifica o **projeto**, a correspondência é Motorsport Empire. A mesma expressão como **categoria** indica Empire Gold. Nos registros de marca, “Formula Empire Manager”, “Fórmula Empire Manager” e o antigo uso de “Fórmula Empire” para o jogo designam fases anteriores. “Empire Formula” corresponde à modalidade Fórmula Empire.

Os títulos do [GDD consolidado](GDD-CONSOLIDADO.md) e do [GDD mestre](GDD-MESTRE.md) seguem a decisão atual. Citações históricas, pareceres, resultados, textos de builds anteriores e o [registro de decisões](REGISTRO-DE-DECISOES.md) mantêm a redação de origem. Os códigos de decisão, como `F1000-032B`, identificam rodadas.

## DEV-012 · Nomes apresentados ao jogador

**Requisito para implementação futura.** Esta decisão resolve a escolha de nomes de DV-05 e DP-04 da [especificação DEV-012, revisão 1.1](https://github.com/brumluispaulo-cpu/F-rmula-1000-manager/blob/16478c4c52c5e983f502e8b508a95f65dc6595e6/docs/entregas/DEV-012.md). Incorporar o requisito quando o [PR #85](https://github.com/brumluispaulo-cpu/F-rmula-1000-manager/pull/85) for compatibilizado com a base. A alteração em código, testes e catálogos pertence à DEV-012.

| Superfície | Comportamento exigido |
| --- | --- |
| Catálogos | Preservar o histórico de `data/catalogs/v1/categories.json`. No conjunto v2, usar os três nomes vigentes em `namePtBr` e `nameEn`, pelos mesmos IDs e na mesma ordem. |
| Criação de equipe | A referência do APK 0.1.2 é “Motorsport Empire — nova carreira na Fórmula 3000”. Em `localization/pt_br.gd`, exigir “Motorsport Empire — nova carreira na Empire Bronze”. Em `localization/en.gd`, exigir “Motorsport Empire — new career in Empire Bronze”. Manter a chave `team_creation.subtitle`. |
| Demais superfícies | Conferir menu, criação, resumo, Início, cartões de salvamento e textos acessíveis em ambos os idiomas. Onde a modalidade for apresentada, usar Fórmula Empire. Onde a categoria vier de uma carreira, resolver o ID pelo catálogo, sem fixar a categoria de entrada. |

**Aceite da DEV-012**

1. Conferir os três IDs, ordem, nomes, grades e paridade dos idiomas. Manter valores econômicos, referências e testes de integridade. Atualizar as expectativas de exibição sem enfraquecer as demais verificações.
2. Testar a criação e a leitura de saves 0.1.x antes e depois da reassociação de TD-03, inclusive rascunho e equipe criada. A exibição não altera o ID salvo. Verificar ausência de gravação automática e preservação das cópias incompatíveis.
3. Verificar textos em pt-BR e en, inclusive em 960 × 540 e com texto grande. Reprovar nomes antigos visíveis ao jogador. Distinguir os testes automatizados da validação física em Android. Não usar a mudança de nome para migrar o pacote ou criar um novo aplicativo.

## Inventário técnico para decisão posterior

Base [`a852edd`](https://github.com/brumluispaulo-cpu/F-rmula-1000-manager/tree/a852edde5da0a0dbc0feede49185cf1ddb1599de). Busca nos 386 arquivos de texto da base, incluindo testes, scripts e evidências. A tabela indica os arquivos com ocorrências, sem contar as referências acrescentadas por este próprio documento. Imagens e arquivos de UID do Godot ficam fora da busca textual. Nenhuma renomeação técnica está autorizada.

| Código | Referência preservada |
| --- | --- |
| B, S, G | `category:f3000`, `category:f2000`, `category:f1000`, respectivamente |
| R | Nome do repositório `F-rmula-1000-manager` em URLs e referências |
| P | Pacote Android vigente `com.motorsportempire.manager` |
| H | Referências anteriores ou de teste a `com.formulaempire.manager`, `dev.formula1000.bootstrap` e `dev.formula1000.uipreview` |
| D | Códigos de decisão com prefixo `F1000-` seguido de número |
| T | Prefixos técnicos como `F1000_`, `formula1000-` e caminhos de ferramentas e artefatos |

### Arquivos com referências técnicas (108)

| Caminho na base | Códigos |
| --- | --- |
| `README.md` | P, H, T |
| `core/domain/catalogs/catalog_content_rules.gd` | B |
| `data/catalogs/v1/career_defaults.json` | B |
| `data/catalogs/v1/categories.json` | B, S, G |
| `data/catalogs/v1/investor_profiles.json` | B, S, G |
| `docs/ARQUITETURA-TECNICA.md` | D, T |
| `docs/CATALOGOS.md` | B, S, G |
| `docs/ESTADO-DA-CARREIRA.md` | B |
| `docs/GDD-CONSOLIDADO.md` | D, T |
| `docs/GDD-MESTRE.md` | D, T |
| `docs/PLANO-DE-DESENVOLVIMENTO.md` | D, T |
| `docs/REFERENCIAS-EXTERNAS.md` | P, T |
| `docs/REGISTRO-DE-DECISOES.md` | D, T |
| `docs/entregas/DEV-001-AUDITORIA.md` | R, H, T |
| `docs/entregas/DEV-001-RELATORIO.md` | H, T |
| `docs/entregas/DEV-002-AUDITORIA.md` | R |
| `docs/entregas/DEV-002-RELATORIO.md` | R |
| `docs/entregas/DEV-002.md` | D, T |
| `docs/entregas/DEV-003-AUDITORIA.md` | R |
| `docs/entregas/DEV-003-RELATORIO.md` | R, H, T |
| `docs/entregas/DEV-004-AUDITORIA.md` | R |
| `docs/entregas/DEV-004-RELATORIO.md` | B, S, R |
| `docs/entregas/DEV-004.md` | B, S, G |
| `docs/entregas/DEV-005-AUDITORIA.md` | R |
| `docs/entregas/DEV-005-RELATORIO.md` | R |
| `docs/entregas/DEV-005.md` | B |
| `docs/entregas/DEV-006-AUDITORIA.md` | R |
| `docs/entregas/DEV-006-RELATORIO.md` | R |
| `docs/entregas/DEV-007-AUDITORIA.md` | R |
| `docs/entregas/DEV-007-RELATORIO.md` | R |
| `docs/entregas/DEV-007.md` | D, T |
| `docs/entregas/DEV-008-AUDITORIA.md` | R |
| `docs/entregas/DEV-008-RELATORIO.md` | R |
| `docs/entregas/DEV-009-AUDITORIA.md` | R |
| `docs/entregas/DEV-009-RELATORIO.md` | R |
| `docs/entregas/DEV-010-DECISOES-COMPLEMENTARES.md` | H |
| `docs/entregas/DEV-010-M-RELATORIO.md` | R, P, T |
| `docs/entregas/DEV-010-M.md` | R, P, T |
| `docs/entregas/DEV-010-RELATORIO.md` | P, H, T |
| `docs/entregas/DEV-010.md` | R, P, H, T |
| `docs/entregas/IA-001.md` | R |
| `docs/entregas/TECH-DEBT-0.1.md` | S |
| `docs/entregas/evidencias/DEV-010-M/android-tools-resumo.log` | P, T |
| `docs/entregas/evidencias/DEV-010-M/run-tests-resumo.log` | B |
| `docs/entregas/evidencias/DEV-010-spec/doctor-config.log` | H |
| `docs/entregas/evidencias/DEV-010-spec/reconferencia-1.4.log` | T |
| `docs/entregas/evidencias/DEV-010-spec/simulacao-1.3-completa.diff` | H, T |
| `docs/entregas/evidencias/DEV-010-spec/simulacao-1.4-api33.diff` | H, T |
| `docs/entregas/evidencias/DEV-010-spec/simulacao.diff` | H, T |
| `docs/entregas/evidencias/DEV-010/F4-preparacao/doctor-aviso-429.log` | P, T |
| `docs/entregas/evidencias/DEV-010/F4-preparacao/doctor-saida0.log` | P, T |
| `docs/entregas/evidencias/DEV-010/F4-preparacao/setup-5a.log` | T |
| `docs/entregas/evidencias/DEV-010/F4-preparacao/testes.log` | T |
| `docs/entregas/evidencias/DEV-010/android-tools-resumo.log` | T |
| `docs/entregas/evidencias/DEV-010/doctor-config.log` | P |
| `docs/entregas/evidencias/DEV-010/run-tests-resumo.log` | B, S, G, P |
| `docs/entregas/evidencias/TECH-DEBT-0.1/sonda.gd.txt` | S |
| `docs/entregas/evidencias/TECH-DEBT-0.1/suite-resumo.log` | B, T |
| `docs/tech/ANDROID-BUILD-MANUAL.md` | H, T |
| `docs/tech/P1-2-CI-ESPACO-EM-DISCO.md` | R |
| `docs/tech/TEC-001-RELATORIO.md` | B, R, H, T |
| `docs/tech/evidencias/P1-2/reproducao-107.log` | B |
| `docs/tech/evidencias/TEC-001/00-build-console.log` | H, T |
| `docs/tech/evidencias/TEC-001/01-doctor.log` | H, T |
| `docs/tech/evidencias/TEC-001/04-export-gradle.log` | H, T |
| `docs/tech/evidencias/TEC-001/05-verify.log` | H, T |
| `docs/tech/evidencias/TEC-001/build-info.txt` | T |
| `docs/tech/evidencias/TEC-001/emulador-android10.log` | T |
| `docs/tech/evidencias/TEC-001/falha-real-maven-429-export-gradle.log` | H, T |
| `docs/tech/evidencias/TEC-001/mutacoes-ferramentas.md` | T |
| `docs/tech/evidencias/TEC-001/regressao-run_tests.log` | B, S, G |
| `docs/tech/evidencias/TEC-001/rodada-2/00-build-console.log` | T |
| `docs/tech/evidencias/TEC-001/rodada-2/01-doctor.log` | H, T |
| `docs/tech/evidencias/TEC-001/rodada-2/04-export-gradle.log` | H, T |
| `docs/tech/evidencias/TEC-001/rodada-2/05-verify.log` | H, T |
| `docs/tech/evidencias/TEC-001/rodada-2/RESULTADO.txt` | T |
| `docs/tech/evidencias/TEC-001/rodada-2/SHA256SUMS` | T |
| `docs/tech/evidencias/TEC-001/rodada-2/build-info.txt` | T |
| `docs/tech/evidencias/TEC-001/rodada-2/formula1000-dev-debug-gradle.apk.sha256` | T |
| `docs/tech/evidencias/TEC-001/rodada-2/negativo-neg-dist.log` | T |
| `docs/tech/evidencias/TEC-001/rodada-2/regressao-run_tests.log` | B, S, G |
| `export_presets.cfg` | P, T |
| `tests/integration/test_dev004_c03_content_rules.gd` | B, S |
| `tests/integration/test_dev004_c04_pck_tooling.gd` | B |
| `tests/integration/test_dev004_t02_reading.gd` | B |
| `tests/integration/test_dev004_t06_references.gd` | B, S, G |
| `tests/integration/test_dev004_t07_golden.gd` | B, S, G |
| `tests/integration/test_dev004_t12_port_consumer.gd` | B |
| `tests/integration/test_dev005_t02_init.gd` | B |
| `tests/integration/test_dev005_t05_queries.gd` | B |
| `tests/integration/test_dev006_t05_confirm.gd` | B |
| `tests/integration/test_dev010m_brand.gd` | P |
| `tests/unit/test_dev004_t03_structure.gd` | B |
| `tests/unit/test_dev004_t05_money.gd` | G |
| `tests/unit/test_dev005_t03_state.gd` | B |
| `tests/unit/test_dev006_t04_quote.gd` | B |
| `tools/README.md` | B |
| `tools/android/README.md` | T |
| `tools/android/android_common.sh` | P, T |
| `tools/android/android_doctor.sh` | T |
| `tools/android/android_setup.sh` | T |
| `tools/android/build_android_apk.sh` | T |
| `tools/android/device_smoke_test.sh` | T |
| `tools/android/tests/test_android_tools.sh` | P, T |
| `tools/android/verify_android_apk.sh` | T |
| `tools/pck_catalog_check.gd` | B |
| `tools/verify_catalog_pck.sh` | B |
| `ui/theme/theme_factory.gd` | T |
