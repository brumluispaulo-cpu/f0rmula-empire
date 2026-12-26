# AUD-DEV-009-R2 — Parecer final sobre A01 e A02

09/12/2026 · FEM-CDX · Fórmula Empire Manager

**Parecer favorável à integração do DEV-009 no SHA `e1eeebf8c95d69f8b7dbdae32d85c7be6119b350`, mediante autorização expressa do criador.** A01 e A02 foram reproduzidas no controle do PR #59 e verificadas como corrigidas em execução independente. O DEV-009 continua aberto até integração e CI da main.

## Base e conclusão do executor

| Item | Evidência |
| --- | --- |
| Implementação | [PR #43](https://github.com/brumluispaulo-cpu/F-rmula-1000-manager/pull/43), HEAD `e1eeebf8c95d69f8b7dbdae32d85c7be6119b350`, único commit após o SHA utilizado como controle |
| Controle | [PR #59](https://github.com/brumluispaulo-cpu/F-rmula-1000-manager/pull/59), `6d5720e252d9b39d4d3107761aa92b059c59e7fd` |
| Main e base do relatório | [`1cff3aa8c739a1915582a625268d15b18a5e3f9a`](https://github.com/brumluispaulo-cpu/F-rmula-1000-manager/commit/1cff3aa8c739a1915582a625268d15b18a5e3f9a) |
| Estado do Claude Code | A resposta documenta a entrega de A01/A02, seguida de confirmação de que o pedido reenviado já estava atendido e de que nenhum novo commit era necessário. [Discussão do #43](https://github.com/brumluispaulo-cpu/F-rmula-1000-manager/pull/43#issuecomment-7540075206) |
| CI associada ao HEAD auditado | [Push 48226351462](https://github.com/brumluispaulo-cpu/F-rmula-1000-manager/actions/runs/48226351462) e [PR 48226360270](https://github.com/brumluispaulo-cpu/F-rmula-1000-manager/actions/runs/48226360270), ambos concluídos com sucesso |
| Instruções e dependências | [AGENTS.md no #46](https://github.com/brumluispaulo-cpu/F-rmula-1000-manager/blob/41af7c345c0e62da2cb1b82eb4afcb69f2436329/AGENTS.md), [CLAUDE.md](https://github.com/brumluispaulo-cpu/F-rmula-1000-manager/blob/e1eeebf8c95d69f8b7dbdae32d85c7be6119b350/CLAUDE.md), [especificação](https://github.com/brumluispaulo-cpu/F-rmula-1000-manager/blob/e1eeebf8c95d69f8b7dbdae32d85c7be6119b350/docs/entregas/DEV-009.md), [#59](https://github.com/brumluispaulo-cpu/F-rmula-1000-manager/pull/59) e [#64](https://github.com/brumluispaulo-cpu/F-rmula-1000-manager/pull/64) |

`AGENTS.md` está no PR documental #46, fora do checkout auditado. Os ensaios usaram worktrees destacadas e escritor único, Linux headless, Godot `4.7.2.stable.official.ed1daf0bf` com SHA-256 `8d106cbe6144c2dc7e881d61d2429c1a8a76e6b22ef48bd5e48dcf934953f71e`, e diretórios XDG separados por execução. As verificações de diff e limpeza passaram. A comparação com a main não identificou alteração em `persistence/saves/`, catálogos, presets, `project.godot`, workflow ou artes.

## Reprodução independente

O mesmo script externo foi aplicado aos dois SHAs. Criou cinco slots de carreira com snapshots reais de teste, registrou o conteúdo inicial de cada slot e escreveu um `settings.json` canônico com `schemaVersion: 4`. Abriu Configurações pela rota real, escolheu 60 FPS, acionou Aplicar, injetou falha de leitura ou gravação antes de confirmar substituição e confirmou a aplicação só na sessão. Após devolver acesso, observou a ação Aplicar sem mudar o rascunho e, quando habilitada, confirmou a nova tentativa. O oráculo comparou bytes e a releitura do arquivo, além dos avisos, da confirmação e da preferência efetiva. [Teste dirigido do executor](https://github.com/brumluispaulo-cpu/F-rmula-1000-manager/blob/e1eeebf8c95d69f8b7dbdae32d85c7be6119b350/tests/integration/test_dev009_t03_settings_ui.gd#L417)

| Checagem | Controle `6d5720e` | HEAD `e1eeebf` |
| --- | --- | --- |
| A01, falha de releitura | A UI troca `unknown_version` por `io_error` e afirma que valem os padrões, apesar dos 60 FPS efetivos | Mantém `unknown_version`, mostra aviso separado de releitura e informa aplicação só na sessão, sem afirmar o padrão |
| A01, falha de gravação | Mantém `unknown_version`, mas ainda afirma que valem os padrões com 60 FPS efetivos | Mostra aviso de versão desconhecida e modo temporário, sem alegar falha de leitura nem afirmar o padrão |
| A02, retomar gravação | Aplicar continua desabilitado, disco conserva o arquivo de versão 4, com 30 FPS em seus bytes | Aplicar fica ativo sem edição, exige nova confirmação, grava 60 FPS e guarda o original byte a byte em `settings.rejected.json` |
| Preservação em ambos os tipos de falha | Arquivo original e cinco slots iguais byte a byte após a aplicação temporária | Arquivo original e cinco slots iguais byte a byte após a aplicação temporária. Após regravar, versão original preservada no rejeitado e cinco slots ainda idênticos |

O código retém a última classificação quando o acesso à releitura falha e limpa o aviso de leitura após resultado conclusivo. As mensagens são derivadas das preferências efetivas. O botão se mantém ativo para repetir uma gravação temporária com store disponível e exige confirmação para substituir arquivo de versão desconhecida. Os testes específicos também cobrem classificação após acesso restabelecido, avisos em cinco estados e ausência de promessa de gravação quando não há store. [Coordenador](https://github.com/brumluispaulo-cpu/F-rmula-1000-manager/blob/e1eeebf8c95d69f8b7dbdae32d85c7be6119b350/ui/composition/preferences_coordinator.gd) · [Composição](https://github.com/brumluispaulo-cpu/F-rmula-1000-manager/blob/e1eeebf8c95d69f8b7dbdae32d85c7be6119b350/ui/composition/app_root.gd#L310)

## Testes executados

| Verificação | Resultado |
| --- | --- |
| T02–T07 em execução separada, pelo runner do projeto | **41/41 testes, 1.370 asserções**, 0 erros externos, 0 avisos |
| Controle e correção, via rota real | Dois cenários por SHA, 0 erros de execução, todos os oráculos de comparação confirmados |
| Regressão oficial `GODOT=/opt/godot/4.7.2/Godot_v4.7.2-stable_linux.x86_64 tools/run_tests.sh` | **465/465 testes, 10.132 asserções, 78 arquivos**. Importação, smoke, 92 registros, dois PCKs e controle negativo aprovados. Saída 0. |
| Prova de escopo | `git diff --check 1cff3aa..HEAD` saída 0. Checkouts de teste limpos em relação aos respectivos SHAs. |

O Godot emitiu, no encerramento da suíte completa, diagnóstico de 21 instâncias ObjectDB e 11 recursos em uso, depois do resumo de testes. A execução adicional do runner no SHA anterior registrou exatamente os mesmos números e passou 461 testes e 10.044 asserções. Os diagnósticos não apareceram nas execuções dirigidas. A comparação não indica agravamento nas contagens por A01/A02.

O teste headless injeta falhas e não mede integridade sob queda de energia, fsync, uso concorrente, IME ou desempenho físico. Esses limites seguem para o teste Android nas condições pertinentes. As mutações adicionais relatadas pelo executor e o REF-001 ficaram fora da execução independente.

## Handoff gráfico e impacto no DEV-010

A lacuna de localização do #64 fica sanada. A branch `art/010-padronizacao-ativos`, SHA `cf2c073d41c78a22ed94d7435f6a38e003e737b8`, fornece a documentação PROD-002/PROD-002D e ambos os ZIPs em Base64. A decodificação foi feita fora do runtime. Os hashes coincidem com o handoff e o teste ZIP passou. Cada manifesto cobre integralmente suas 10 entradas de conteúdo, verificadas por SHA-256. [PROD-002](https://github.com/brumluispaulo-cpu/F-rmula-1000-manager/blob/cf2c073d41c78a22ed94d7435f6a38e003e737b8/docs/PROD-002-IDENTIDADE-VISUAL.md) · [PROD-002D](https://github.com/brumluispaulo-cpu/F-rmula-1000-manager/blob/cf2c073d41c78a22ed94d7435f6a38e003e737b8/docs/PROD-002D-HANDOFF-IMPLEMENTACAO.md) · [Handoff](https://github.com/brumluispaulo-cpu/F-rmula-1000-manager/tree/cf2c073d41c78a22ed94d7435f6a38e003e737b8/artwork/handoff)

| Pacote | SHA-256 | Conteúdo e limite |
| --- | --- | --- |
| PROD-002B identidade lote 1 | `e6da9c77384f6612d165434ab89765e4dc905bb317ac1fda7cfc4371f86799de` | Marca principal SVG/PNG e `icone_android_512.png` RGBA 512×512. O README o identifica como proposta. Não há splash dedicado ou camadas de ícone adaptativo. |
| PROD-002C categorias | `50a20899533b25efd0a184b8af7f3c3c772b1050880cdf436a02bb1964118e3a` | Bronze, Silver e Gold em SVG e PNG. São derivados para revisão, fora do redesign permitido no DEV-010. |

O handoff descreve VIS-001 como tarefa proposta e mantém pendentes revisão visual, licença e validação no Godot. Os ZIPs não são ativos já incorporados no HEAD do DEV-009. O fallback de PD-05 continua aplicável. Qualquer futura integração visual sobre menu, criação e textos deve partir de uma base que já inclua o DEV-009 ou declarar a dependência, pois os dois trabalhos alcançam as mesmas superfícies. Para o APK v0.1.0 vale a grafia `Formula Empire Manager` e a lista estrita de alterações do DEV-010. [#64](https://github.com/brumluispaulo-cpu/F-rmula-1000-manager/pull/64) · [Especificação DEV-010](https://github.com/brumluispaulo-cpu/F-rmula-1000-manager/pull/53)

**Bloqueios remanescentes do DEV-010.** C01 passa a ter parecer favorável para o SHA fixado, mas requer autorização, integração do #43 e novo CI da main. Também seguem os portões de integração dos registros #48/#55 e da especificação #53, autorização da implementação, configuração auditada de pacote e versão, preparação da máquina que vai compilar e chave estável de teste. As lacunas do #64 sobre paisagem fixa, exposição transitória da senha e conferência dos hashes de entrega permanecem. O teste físico é exigido para aceite. A01/A02 e a localização dos ZIPs deixam de ser pendências desta auditoria.

Nenhum código de produção foi alterado. A auditoria não fez merge, não gerou APK e não iniciou outra implementação.

## Evidências reproduzíveis

Abaixo estão os resumos e scripts externos usados na auditoria. Em cada checkout, exportar `XDG_DATA_HOME`, `XDG_CONFIG_HOME` e `XDG_CACHE_HOME` para subdiretórios graváveis exclusivos. Preparar imports com `godot --headless --path . --editor --import --quit` e executar `godot --headless --path . --script /caminho/absoluto/reproducao.gd`. Para T02–T07, executar `direcionados.gd` pelo mesmo comando no SHA corrigido. A reprodução imprime observações, inclusive o comportamento antigo esperado. Sua saída 0 indica execução sem erros do motor, e o parecer decorre dos oráculos comparados na tabela anterior.

### Execução oficial

```text
[runner] OK: etapa 'import'
[smoke] RESULTADO: SUCESSO
[runner] OK: etapa 'smoke'
[tests] RESUMO: 78 arquivos, 465 testes, 465 aprovados, 0 falhos, 10132 asserções, 0 erros fora de testes, 0 avisos
WARNING: 21 ObjectDB instances were leaked at exit (run with `--verbose` for details).
ERROR: 11 resources still in use at exit (run with --verbose for details).
[runner] OK: etapa 'tests'
[catalogs] TOTAL: 9 catálogos, 92 registros
[runner] OK: etapa 'catalogs'
[pck] preset: Android Debug (Gradle, API 29) (somente PCK, sem APK)
[pck] category:f3000.annualCostCapCents = 2500000000 (TYPE_INT)
[pck] leitor a partir do PCK: catalogVersion 1.0.0, 92 registros, 5 ofertas iniciais
[pck] RESULTADO: SUCESSO
[pck] preset: Android Debug (template, teste rapido) (somente PCK, sem APK)
[pck] category:f3000.annualCostCapCents = 2500000000 (TYPE_INT)
[pck] leitor a partir do PCK: catalogVersion 1.0.0, 92 registros, 5 ofertas iniciais
[pck] RESULTADO: SUCESSO
[pck] controle negativo: teto de category:f3000 alterado na cópia
[pck] leitor a partir do PCK: catalogVersion 1.0.0, 92 registros, 5 ofertas iniciais
[pck] FALHA: annualCostCapCents de category:f3000 = 2500000001 (esperado 2500000000)
[pck] RESULTADO: FALHA
[pck] controle negativo: falha detectada pelo motivo esperado
[pck] verify_catalog_pck.sh: SUCESSO
== tools/run_tests.sh: SUCESSO
```

### T02–T07, recorte A01/A02

```text
{ "name": "test_dev009_t03_settings_ui::test_a01_file_texts_follow_effective_prefs", "passed": true, "assertions": 35, "failures": [] }
{ "name": "test_dev009_t03_settings_ui::test_a01_read_failure_cleared_by_conclusive_reread", "passed": true, "assertions": 4, "failures": [] }
{ "name": "test_dev009_t03_settings_ui::test_a01_unknown_version_kept_after_read_or_write_failure", "passed": true, "assertions": 46, "failures": [] }
{ "name": "test_dev009_t03_settings_ui::test_a02_no_storage_keeps_apply_disabled", "passed": true, "assertions": 3, "failures": [] }
T02–T07: 41 testes, 0 falhas, 1370 asserções, 0 erros fora de testes, 0 avisos
```

<details>
<summary>Saída do controle 6d5720e</summary>

```json
{
  "errors": [],
  "results": {
    "read": {
      "archived_original": false,
      "disk_state": "unknown_version",
      "edited": false,
      "initial": "unknown_version",
      "notices": [
        "Preferências aplicadas só nesta sessão: não foram gravadas e voltam ao anterior ao fechar o aplicativo.",
        "Não foi possível ler o arquivo de preferências; valem os padrões."
      ],
      "original_preserved": true,
      "persisted_fps": 30,
      "replace_before_failure": true,
      "retry_enabled": false,
      "slot_files": 5,
      "slots_after_retry_equal": true,
      "slots_before_retry_equal": true,
      "state": "io_error",
      "temporary_fps": 60
    },
    "write": {
      "archived_original": false,
      "disk_state": "unknown_version",
      "edited": false,
      "initial": "unknown_version",
      "notices": [
        "Preferências aplicadas só nesta sessão: não foram gravadas e voltam ao anterior ao fechar o aplicativo.",
        "O arquivo de preferências é de outra versão do jogo; valem os padrões. Ele não será substituído sem a sua confirmação."
      ],
      "original_preserved": true,
      "persisted_fps": 30,
      "replace_before_failure": true,
      "retry_enabled": false,
      "slot_files": 5,
      "slots_after_retry_equal": true,
      "slots_before_retry_equal": true,
      "state": "unknown_version",
      "temporary_fps": 60
    }
  }
}
```

</details>

<details>
<summary>Saída do SHA corrigido e1eeebf</summary>

```json
{
  "errors": [],
  "results": {
    "read": {
      "archived_original": true,
      "disk_state": "unknown_version",
      "edited": false,
      "initial": "unknown_version",
      "notices": [
        "Preferências aplicadas só nesta sessão: não foram gravadas e voltam ao anterior ao fechar o aplicativo. Toque em Aplicar para tentar gravá-las.",
        "O arquivo de preferências é de outra versão do jogo. Ele não será substituído sem a sua confirmação.",
        "Não foi possível reler o arquivo de preferências agora; a situação mostrada dele é a última confirmada."
      ],
      "original_preserved": true,
      "persisted_fps": 60,
      "replace_before_failure": true,
      "retry_enabled": true,
      "retry_requires_replace": true,
      "slot_files": 5,
      "slots_after_retry_equal": true,
      "slots_before_retry_equal": true,
      "state": "unknown_version",
      "temporary_fps": 60
    },
    "write": {
      "archived_original": true,
      "disk_state": "unknown_version",
      "edited": false,
      "initial": "unknown_version",
      "notices": [
        "Preferências aplicadas só nesta sessão: não foram gravadas e voltam ao anterior ao fechar o aplicativo. Toque em Aplicar para tentar gravá-las.",
        "O arquivo de preferências é de outra versão do jogo. Ele não será substituído sem a sua confirmação."
      ],
      "original_preserved": true,
      "persisted_fps": 60,
      "replace_before_failure": true,
      "retry_enabled": true,
      "retry_requires_replace": true,
      "slot_files": 5,
      "slots_after_retry_equal": true,
      "slots_before_retry_equal": true,
      "state": "unknown_version",
      "temporary_fps": 60
    }
  }
}
```

</details>

<details>
<summary>reproducao.gd</summary>

```gdscript
extends SceneTree

const App := preload("res://tests/fixtures/app/app_fixture.gd")
const Save := preload("res://tests/fixtures/saves/save_fixture.gd")
const Faulty := preload("res://tests/fixtures/saves/faulty_fs.gd")
const Spy := preload("res://tests/fixtures/prefs/spy_effects.gd")
const Store := preload("res://persistence/preferences/preferences_store.gd")
const Prefs := preload("res://core/contracts/preferences.gd")
const Capture := preload("res://tests/support/error_capture.gd")
const Locale := preload("res://ui/composition/localization_setup.gd")

func _initialize() -> void:
	var capture = Capture.install()
	var results: Dictionary = {}
	for failure in ["read", "write"]:
		Locale.install()
		results[failure] = await reproduce(failure)
	var errors: Array = capture.global_errors()
	capture.uninstall()
	print(JSON.stringify({"results": results, "errors": errors}))
	quit(0 if errors.is_empty() else 1)

func reproduce(failure: String) -> Dictionary:
	var root := Save.new_root()
	var prefs_dir := root.path_join("preferences")
	DirAccess.make_dir_recursive_absolute(prefs_dir)
	var original: PackedByteArray = (Store.encode(Prefs.defaults()).value as PackedByteArray).get_string_from_ascii().replace('"schemaVersion": 1', '"schemaVersion": 4').to_ascii_buffer()
	var current := prefs_dir.path_join("settings.json")
	Save.write_bytes(current, original)
	var saves = Save.store(root)
	for slot in range(1, 6):
		saves.write_snapshot("slot:%d" % slot, Save.draft_snapshot(9200 + slot, "Auditoria %d" % slot))
	var initial := snapshot(root)
	var fs := Faulty.new()
	var spy := Spy.new()
	var store := Store.new(fs, prefs_dir)
	var fixture: Array = await App.open_with_prefs(store, spy, Vector2i(1280, 720), App.Tokens.Profile.NORMAL, null, saves)
	var harness = fixture[0]
	var ui = fixture[1]
	var app = ui.app
	await ui.menu_press(harness, "settings")
	var result := {"initial": app.prefs.file_state, "slot_files": initial.size()}
	await press(harness, app.screen.buttons["maxFps|60"])
	await press(harness, app.screen.apply_button)
	result["replace_before_failure"] = app.dialog.is_open()
	fs.deny = [failure]
	await press(harness, app.dialog.confirm_button)
	await press(harness, app.screen.temporary_button)
	await press(harness, app.dialog.confirm_button)
	result["temporary_fps"] = spy.last()["maxFps"]
	result["state"] = app.prefs.file_state
	result["notices"] = app.screen.status_badges.map(func(b): return b.text)
	fs.deny = []
	result["original_preserved"] = Save.read_bytes(current) == original
	result["disk_state"] = store.load_prefs()["state"]
	result["slots_before_retry_equal"] = snapshot(root) == initial
	result["edited"] = app.screen.is_edited()
	result["retry_enabled"] = not app.screen.apply_button.disabled
	if result["retry_enabled"]:
		await press(harness, app.screen.apply_button)
		result["retry_requires_replace"] = app.dialog.is_open()
		if app.dialog.is_open():
			await press(harness, app.dialog.confirm_button)
	result["persisted_fps"] = store.load_prefs()["prefs"]["maxFps"]
	result["archived_original"] = FileAccess.file_exists(prefs_dir.path_join("settings.rejected.json")) and Save.read_bytes(prefs_dir.path_join("settings.rejected.json")) == original
	result["slots_after_retry_equal"] = snapshot(root) == initial
	harness.dispose()
	Save.wipe(root)
	return result

func press(harness, button) -> void:
	button.activated.emit()
	await harness.settle(3)

func snapshot(root: String) -> Dictionary:
	var files := {}
	for slot in range(1, 6):
		var dir := root.path_join("slot_%d" % slot)
		for file in DirAccess.get_files_at(dir):
			files["%d/%s" % [slot, file]] = Save.read_bytes(dir.path_join(file))
	return files
```

</details>

<details>
<summary>direcionados.gd</summary>

```gdscript
extends SceneTree
const Capture := preload("res://tests/support/error_capture.gd")
const Runner := preload("res://tests/support/suite_runner.gd")

func _initialize() -> void:
	var capture = Capture.install()
	var total := 0
	var failed := 0
	var assertions := 0
	for file in DirAccess.get_files_at("res://tests/integration/"):
		if not file.begins_with("test_dev009_") or not file.ends_with(".gd"):
			continue
		for result in await Runner.run_script("res://tests/integration/" + file, capture):
			total += 1
			assertions += result.assertions
			if not result.passed:
				failed += 1
			print(result)
	var outside: Array = capture.global_errors()
	print("T02–T07: %d testes, %d falhas, %d asserções, %d erros fora de testes, %d avisos" % [total, failed, assertions, outside.size(), capture.warnings])
	capture.uninstall()
	quit(0 if total > 0 and failed == 0 and outside.is_empty() else 1)
```

</details>
