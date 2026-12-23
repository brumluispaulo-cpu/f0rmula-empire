# DEV-010-M — Relatório de entrega: marca Motorsport Empire no aplicativo

> [NOME-001](../NOME-001.md) · **Correspondência histórica.** O texto registra a nomenclatura da época. Hoje, o jogo é **Motorsport Empire** e a modalidade é **Fórmula Empire**. F3000 → Empire Bronze, F2000 → Empire Silver e F1000 → Empire Gold. Os nomes citados em evidências e decisões anteriores permanecem como registrados.

Status: **implementado; parecer do #115 atendido (evidências §2.5 e §4), aguardando CI, auditoria e autorização.** Sem merge, keystore, build nem APK | Alvo: v0.1.0 (antes da F4, calendário A) | Data: 21/12/2026
Branch: `dev/010-m-motorsport-empire` | Base: `main` @ `408f021` (#108 integrado, CI da `main` [50706283756](https://github.com/brumluispaulo-cpu/F-rmula-1000-manager/actions/runs/50706283756) verde); atualizada com a `main` @ `ee826dc` (#113, CI [50710581146](https://github.com/brumluispaulo-cpu/F-rmula-1000-manager/actions/runs/50710581146) verde) e @ `adba8b9` (#114, documental) | Executor: Claude Code (FEM-CCD)
Especificação: [DEV-010-M.md](DEV-010-M.md), reauditada em AUD-DEV-010-M-R2 ([#108](https://github.com/brumluispaulo-cpu/F-rmula-1000-manager/pull/108#issuecomment-7898418579)), com O1 e O2 aplicadas por autorização do criador (21/12/2026)

## 1. Resumo

| Item | Situação |
| --- | --- |
| Marca | "Motorsport Empire" em `config/name` (A3), `config/description`, diagnóstico DEV-001, `package/name` dos dois presets e as quatro chaves nos dois idiomas |
| Preservados | Pacote `com.motorsportempire.manager` (D1-b), nomes dos presets (I26), `version/name` 0.1.0, `version/code=1` (PD-09), `config/version`, cena principal, símbolos F1000, fixtures técnicas, complemento "Fórmula 3000" |
| Fora do escopo, não tocados | `core/`, `simulation/`, `persistence/`, `data/`, regras, permissões, filtros, lógica de ferramentas |
| Testes | `run_tests.sh` **469/469** (10.359 asserções; +4 testes e +224 asserções do novo `test_dev010m_brand.gd`). `test_android_tools.sh` com SDK real **366/366**. shellcheck 0.11.0 sem avisos. Doctor com saída 0 |
| APK | Não gerado. A C09 da F4 deve citar o SHA da `main` com esta entrega integrada (DEV-010-M §1.3) |

## 2. Alterações

| Arquivo | Alteração | Origem |
| --- | --- | --- |
| `project.godot` | `config/name="Motorsport Empire"`; em `config/description`, só o nome | §2.1, A3 |
| `ui/boot/boot.gd` (`STATUS_TEXT`), `ui/boot/boot.tscn` (`Center/StatusLabel`) | "Motorsport Empire — DEV-001 / Fundação em desenvolvimento" | §2.1 |
| `export_presets.cfg` | `package/name="Motorsport Empire"` nos presets 0 e 1. Nada mais | §2.2 |
| `localization/pt_br.gd`, `localization/en.gd` | `app.name`, `credits.project` e `app.brand_note` = "Motorsport Empire"; `team_creation.subtitle` = "Motorsport Empire — nova carreira na Fórmula 3000" / "Motorsport Empire — new career in Formula 3000" | §2.3 |
| `tests/smoke/bootstrap_test.gd` | `EXPECTED_STATUS` (linha 12) e a asserção de `config/name` (37–38) com o novo nome e nova mensagem | §3, A3 |
| `tests/integration/test_t11_scope_regression.gd` | `EXPECTED_STATUS` (linha 7). A igualdade do texto de estado continua | §3 |
| `tests/integration/test_dev007_t02_menu.gd` | Linha 115: exige "Motorsport Empire" nos créditos e a **ausência** de "nome de trabalho", "Fórmula 1000" e "Formula Empire". Retorno, sessão e demais asserções preservados | §3 |
| `ui/screens/credits/credits_screen.gd` (3), `tools/android/verify_android_apk.sh` (2) | Só comentário | §3 |
| `tests/integration/test_dev010m_brand.gd` (novo) | Verificações da §4, descritas na §3 deste relatório | §4, O2 |

**Preservados conforme a §3 e a O1** (busca final em [`busca-residuos.log`](evidencias/DEV-010-M/busca-residuos.log)):
- o comentário da linha 2 de `project.godot`;
- as fixtures `ui_preview` (vitrine DEV-003);
- os comentários de `ui/theme/*.gd`;
- a amostra UTF-8 `"Fórmula 1000"` de `tests/unit/test_dev008_t02_codec.gd` 32 (O1);
- as fixtures de pacote do `test_android_tools.sh`.

Fora isso, nenhuma ocorrência dos nomes anteriores sobra fora de `docs/`.

**Ícone e splash (§2.4):** `project.godot` e `export_presets.cfg` não definem ícone nem splash, e não há arte com a marca anterior. Fica o padrão do motor, como limitação temporária registrada (PD-05/AC-06). Nenhuma arte foi criada.

## 3. Testes novos (`test_dev010m_brand.gd`, §4 e O2)

| Teste | O que prova |
| --- | --- |
| `test_presets_and_project_identity` | Nos dois presets: `package/name` igual à marca, pacote D1-b, `version/name` 0.1.0 e `version/code` 1; nomes dos presets mantidos. No projeto: `config/name`, `config/description`, `config/version` e a cena principal real |
| `test_brand_keys_in_both_languages` | As quatro chaves com o texto exato da tabela em pt-BR e en, e nenhum valor das tabelas com nome anterior |
| `test_runtime_switch_and_reopen` | Telas reais, sem atalho. (1) Em pt-BR: menu e créditos mostram a marca **exatamente uma vez** (contagem de ocorrências, não `has`), sem nome anterior; Nova carreira → slot → criação com o subtítulo pt-BR. (2) Em Configurações, troca para en e aplica, com a criação viva; o idioma é gravado em `user://_test_saves/<id>/preferences`; menu, créditos e subtítulo da criação aparecem em en. (3) **Reabertura:** um novo app lê o mesmo arquivo de preferências, aplica en sem carreira, e menu e créditos continuam com a marca em en. (4) O diretório de teste é apagado; o `user://` de produção não é tocado (O2) |

| `test_brand_once_unclipped_landscape` (parecer do #115, §4) | Em pt-BR e en, em paisagem: 960×540 com texto grande (pior caso) e 960×540, 1280×720 e 1920×1080 com texto normal, com idioma e tamanho gravados em `user://_test_saves/` e conferidos no efeito aplicado. No menu, a marca aparece **exatamente uma vez** no `shell.header` e na tela toda; nos créditos, exatamente uma vez. **Sem corte:** o rótulo com o texto exato da marca tem 1 linha, todas as linhas visíveis, a largura do texto na fonte efetiva cabe na largura do rótulo, o rótulo está inteiro dentro da janela e nenhum ancestral com `clip_contents` o recorta. Medidas em [`marca-paisagem.log`](evidencias/DEV-010-M/marca-paisagem.log): pior caso 332 px de texto num rótulo de 928 px (menu, fonte 36) e 220 px em 878 px (créditos, fonte 24) |

**Mutação dirigida** ([`mutacao.log`](evidencias/DEV-010-M/mutacao.log)): com `credits.project` (en) de volta ao texto antigo e `package/name` do preset 0 de volta a "Fórmula 1000 DEV", os três testes novos falharam pelo motivo esperado (465/468). Os arquivos foram restaurados e a suíte voltou a 468/468. Para o teste de contagem e corte ([`marca-paisagem.log`](evidencias/DEV-010-M/marca-paisagem.log)): com a marca acrescentada ao subtítulo do menu em en e um caso extra de 150×540, falharam a contagem (2 em vez de 1, em todas as resoluções en, nos dois testes de tela) e o corte a 150×540 (2 linhas nos créditos, 220 px de texto em 148–168 px de rótulo, rótulo fora da janela no menu). Restaurado e conferido com `git status`.

## 4. Persistência (§2.5)

- **Android:** `user://` vem de `Context.getFilesDir()` e depende só do pacote, que não mudou. Mudar `config/name` não desloca preferências nem saves. A verificação no aparelho (atualização com o mesmo pacote e assinatura) fica para a F4/F5, porque ainda não existe APK.
- **Desktop:** sem `use_custom_user_dir`, o diretório passa de `app_userdata/Fórmula 1000` para `app_userdata/Motorsport Empire`, mudança aceita pelo criador. **Registro em ambiente isolado** ([`user-dir-desktop.log`](evidencias/DEV-010-M/user-dir-desktop.log), parecer do #115): com `XDG_DATA_HOME`, `XDG_CONFIG_HOME`, `XDG_CACHE_HOME` e `HOME` num diretório temporário, a versão anterior (`ee826dc`) resolve `user://` em `…/godot/app_userdata/Fórmula 1000/` e grava preferências reais (idioma en) pelo `PreferencesStore` de produção em `user://preferences`. A versão nova resolve `user://` em `…/godot/app_userdata/Motorsport Empire/`, lê `state=missing` com os padrões (pt-BR) e não grava nada. Depois disso, o diretório anterior está intacto (hash SHA-256 da árvore idêntico antes e depois), o novo não tem arquivo de preferências (sem migração), e a versão anterior, reaberta, continua lendo idioma en. O diretório temporário foi apagado. A suíte só usa `user://_test_saves/` e apaga tudo ao fim. Ela passou com o novo `config/name`, criando e removendo os dados de teste no caminho novo. Nenhum teste ou ferramenta depende do caminho antigo (busca por `app_userdata`: nenhuma ocorrência fora de `docs/`). O diretório antigo, se existir numa máquina de desenvolvimento, não é apagado nem migrado.

## 5. Regressão ([`run-tests-resumo.log`](evidencias/DEV-010-M/run-tests-resumo.log), [`android-tools-resumo.log`](evidencias/DEV-010-M/android-tools-resumo.log))

- `tools/run_tests.sh`: saída 0.
  - Smoke: `nome do projeto = Motorsport Empire` e o texto de estado novo.
  - 79 arquivos, **469/469**, 10.359 asserções, 0 erros e 0 avisos fora de testes.
  - Catálogos (92 registros), PCK dos dois presets e controle negativo.
  - O diagnóstico de encerramento (21 ObjectDB / 11 recursos) é o mesmo da R-DEV010-GODOT-01.
- `test_android_tools.sh` com `F1000_ANDROID_INTEGRATION=1`, no ambiente preparado na F4 (#113): **38 casos, 366/366** (execução do commit `e9b817d`; a rodada do parecer só mudou `tests/integration/test_dev010m_brand.gd` e documentos, nada em `tools/`).
- shellcheck 0.11.0 sem avisos em `tools/android/`. `android_doctor.sh`: saída 0, `RESULTADO: PRONTO`.

## 6. Revisão complementar (REF-001)

O zip CCGS 1.3.0 não estava disponível nesta sessão (limitação registrada). A revisão seguiu os eixos `code-review`, `godot-gdscript-specialist`, `localize` e `ux-review`.

| Eixo | Conferência | Resultado |
| --- | --- | --- |
| `code-review` | O diff só toca arquivos listados na §2 e na §3; nenhum caminho proibido | Sem achado |
| `godot-gdscript-specialist` | Teste novo tipado (`Array`, `String` e `Dictionary` explícitos), mesmo padrão das suítes DEV-009 (fixtures `Fx`, `SF`, `Store` e `Spy`) e `await h.settle()` depois de cada ação de UI | Um ajuste feito na escrita: navegar para a criação quando ela já é a rota atual é recusado pelo router (a falha apareceu na primeira execução). O helper agora navega só quando a rota é outra |
| `localize` | Paridade de chaves e marcadores coberta pelo `test_dev009_t04_localization` (que passou); as quatro chaves são idênticas à tabela | Sem achado |
| `ux-review` | "Motorsport Empire" (17 caracteres) é mais curto que o "Formula Empire Manager" já provado na simulação da DEV-010. Os testes de layout DEV-008/DEV-009 passaram nos perfis e tamanhos da suíte. Rodada do parecer: contagem exata e ausência de corte medidas em paisagem, pt-BR e en (§3). A verificação visual no aparelho fica para a F4/F5 | Sem achado |
| `godot-gdscript-specialist` (rodada do parecer) | Primeira versão passava o perfil LARGE ao harness, mas o `textSize` gravado ("normal") prevalece ao aplicar as preferências: a medida a 960×540 saía igual à do perfil normal (fonte 30). Corrigido gravando `textSize` por caso e conferindo no efeito aplicado; a fonte passou a 36 no menu | Corrigido antes do commit |

O runner mostra frames de `test_dev010m_brand` nos backtraces dos erros intencionais do seu autoteste. Já acontecia antes, com `test_dev009_t06_layout`: é o último teste de UI com `await` pendente, e não há erro do teste novo.

## 7. Pendências

| ID | Item |
| --- | --- |
| F4 | C07 (keystore), C09 (SHA da `main` com esta entrega), C10 (aparelho). Verificação do rótulo no manifesto e no launcher, e da persistência no aparelho |
| N2, OBS-DEV010-01 | Continuam a decidir (DEV-010) |
| I27 | O registro normativo da D04-R e das decisões de marca (030.01 → Motorsport Empire) nos documentos técnicos continua fora desta entrega |
