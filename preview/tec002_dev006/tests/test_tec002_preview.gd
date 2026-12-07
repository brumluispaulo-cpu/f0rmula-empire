extends RefCounted
## TEC-002 — entrada experimental de validação do DEV-006 (só na branch
## tech/002-dev006-preview). Confere: sessão real nova pela composição de
## produção (sem dados preenchidos), faixa de identificação, fluxo completo
## pela tela real, reinício com confirmação e perda explícita de estado, área
## segura, e isolamento da configuração (cena principal da main e presets 0/1
## intactos; preset experimental com feature, pacote distinto, API 29,
## arm64-v8a e nenhuma permissão).

const Harness := preload("res://tests/support/ui_harness.gd")
const SafeArea := preload("res://ui/layout/safe_area.gd")
const UiButton := preload("res://ui/components/ui_button.gd")
const Screen := preload("res://ui/screens/team_creation/team_creation_screen.gd")
const F := preload("res://tests/fixtures/career/career_fixtures.gd")
const Checker := preload("res://tools/dependency_checker.gd")
const PREVIEW_SCRIPT := "res://preview/tec002_dev006/preview_main.gd"
const PREVIEW_SCENE := "res://preview/tec002_dev006/preview_main.tscn"
const PreviewScene := preload("res://preview/tec002_dev006/preview_main.tscn")


func _open(size: Vector2i = Vector2i(1280, 720)) -> Array:
	var h = Harness.create(size)
	var p = PreviewScene.instantiate()
	h.host.add_child(p)
	await h.settle(6)
	return [h, p]


func _buttons(root: Node, text: String) -> Array:
	return Harness.find_all(root, "VBoxContainer").filter(func(b): return b is UiButton and b.text == text)


func _press(h, b: UiButton) -> void:
	b.activated.emit()
	await h.settle(3)


func test_starts_real_empty_session_with_banner(t) -> void:
	var o: Array = await _open()
	var h = o[0]
	var p = o[1]
	t.eq(p.banner_title.text, "TESTE DEV-006 — sem salvamento", "faixa de identificação")
	t.is_true(p.banner_info.text.contains("career:tec002-preview") and p.banner_info.text.contains("20261207"),
			"ID e seed de teste exibidos: %s" % p.banner_info.text)
	t.is_true(p.screen is Screen and p.screen.session == p.session, "tela real com a sessão criada pela prévia")
	var st := F.state(p.session)
	t.eq(st["phase"], "setup_pending", "sessão nova, equipe ainda não criada")
	t.eq(st["careerId"], "career:tec002-preview", "careerId de teste")
	for k in ["name", "countryId", "primaryColor", "secondaryColor", "symbolId", "liveryId", "investorId"]:
		t.eq(st["draft"][k], null, "rascunho vazio, sem preenchimento automático (%s)" % k)
	t.eq(st["draft"]["researchCenterIds"], [], "nenhum centro pré-escolhido")
	t.eq(p.session_count, 1, "primeira sessão")
	h.dispose()


func test_full_flow_then_restart_with_confirmation(t) -> void:
	var o: Array = await _open()
	var h = o[0]
	var p = o[1]
	var screen: Screen = p.screen
	var first = p.session
	screen.name_field.input.grab_focus()
	h.type_text("Equipe Celular")
	await h.settle(3)
	await _press(h, _buttons(screen, "Brasil")[0])
	for f in [["primaryColor", "#112233"], ["secondaryColor", "#F0F0F0"]]:
		screen.color_fields[f[0]].input.text = f[1]
		screen.color_fields[f[0]].input.text_changed.emit(f[1])
	await _press(h, _buttons(screen, "Órbita")[0])
	await _press(h, _buttons(screen, "Faixa")[0])
	screen.go_to_step(Screen.Step.INVESTOR)
	await h.settle(3)
	var choose := _buttons(screen, "Escolher")
	t.eq(choose.size(), 5, "cinco investidores")
	await _press(h, choose[2])
	screen.go_to_step(Screen.Step.SUMMARY)
	await h.settle(3)
	screen.confirm_button.activated.emit()
	await h.settle(3)
	screen.dialog.confirm_button.activated.emit()
	await h.settle(4)
	t.eq(F.state(first)["phase"], "team_created", "equipe criada pela sessão real")
	t.eq(F.state(first)["team"]["name"], "Equipe Celular", "nome confirmado")
	# Reiniciar: cancelar mantém; confirmar descarta e começa do zero.
	await _press(h, p.restart_button)
	t.is_true(p.restart_dialog.is_open(), "reiniciar pede confirmação")
	t.is_true(p.restart_dialog.message_label.text.contains("perdido") and p.restart_dialog.message_label.text.contains("Nada é salvo"),
			"perda de estado explícita")
	p.restart_dialog.cancel()
	await h.settle(3)
	t.is_true(p.session == first and F.state(first)["phase"] == "team_created", "cancelar mantém a sessão")
	await _press(h, p.restart_button)
	p.restart_dialog.confirm_button.activated.emit()
	await h.settle(6)
	t.is_true(p.session != first, "sessão nova após confirmar")
	t.eq(p.session_count, 2, "segunda sessão")
	t.eq(F.state(p.session)["phase"], "setup_pending", "nova sessão sem equipe")
	t.eq(F.state(p.session)["draft"]["name"], null, "rascunho vazio após reiniciar")
	t.is_true(p.screen != screen and p.screen.session == p.session and not p.screen.is_created(), "tela nova sobre a sessão nova")
	t.is_true(p.banner_info.text.contains("sessão nº 2"), "faixa indica a nova sessão")
	t.eq(p.holder.get_children().filter(func(c): return c is Screen).size(), 1, "uma única tela ativa")
	h.dispose()


func test_safe_area_respected(t) -> void:
	var o: Array = await _open(Vector2i(1600, 720))
	var h = o[0]
	var p = o[1]
	p.set_insets_override(SafeArea.from_logical(48, 0, 32, 16))
	await h.settle(6)
	var safe := Rect2(48, 0, 1600 - 48 - 32, 720 - 16)
	var banner: Control = p.find_child("PreviewBanner", true, false)
	t.is_true(Harness.contains(safe, Harness.rect(banner)), "faixa dentro da área segura: %s" % Harness.rect(banner))
	t.is_true(Harness.contains(safe, Harness.rect(p.screen)), "tela dentro da área segura: %s" % Harness.rect(p.screen))
	t.is_true(Harness.rect(p.restart_button).size.y >= 48, "botão de reinício com alvo de toque ≥ 48")
	t.is_true(Harness.rect(p.screen).position.y >= Harness.rect(banner).end.y - 0.5, "tela abaixo da faixa, sem sobreposição")
	h.dispose()


func test_insets_before_entering_tree(t) -> void:
	var h = Harness.create(Vector2i(1280, 720))
	var p = PreviewScene.instantiate()
	p.set_insets_override(SafeArea.from_logical(30, 10, 20, 5))  # antes de _ready: sem erro
	h.host.add_child(p)
	await h.settle(6)
	t.eq(p.safe_margin.get_theme_constant("margin_left"), 30, "margem guardada aplicada no _ready")
	t.eq(p.safe_margin.get_theme_constant("margin_top"), 10, "margem superior aplicada")
	h.dispose()


func test_configuration_isolated(t) -> void:
	t.eq(ProjectSettings.get_setting("application/run/main_scene"), "res://ui/boot/boot.tscn", "sem a feature, a cena principal continua o boot")
	var proj := FileAccess.get_file_as_string("res://project.godot")
	t.is_true(proj.contains("run/main_scene.tec002_preview=\"%s\"" % PREVIEW_SCENE), "troca da cena só sob a feature tec002_preview")
	var cfg := ConfigFile.new()
	t.eq(cfg.load("res://export_presets.cfg"), OK, "presets carregam")
	for s in ["preset.0", "preset.1"]:
		t.eq(cfg.get_value(s, "custom_features"), "", "%s sem a feature experimental" % s)
		t.eq(cfg.get_value(s + ".options", "package/unique_name"), "dev.formula1000.bootstrap", "%s com o pacote original" % s)
	t.eq(cfg.get_value("preset.2", "name"), "Android Debug TEC-002 (prévia DEV-006)", "preset experimental")
	t.eq(cfg.get_value("preset.2", "custom_features"), "tec002_preview", "feature experimental")
	t.eq(cfg.get_value("preset.2", "exclude_filter"), "docs/*, tests/*, tools/*, .github/*, preview/tec002_dev006/tests/*",
			"fixtures e testes da prévia fora do APK experimental")
	var o := "preset.2.options"
	t.eq(cfg.get_value(o, "package/unique_name"), "dev.formula1000.tec002preview", "pacote distinto do bootstrap")
	t.eq(cfg.get_value(o, "gradle_build/min_sdk"), "29", "API 29 mantida")
	t.is_true(cfg.get_value(o, "architectures/arm64-v8a") and not cfg.get_value(o, "architectures/armeabi-v7a")
			and not cfg.get_value(o, "architectures/x86") and not cfg.get_value(o, "architectures/x86_64"), "somente arm64-v8a")
	for perm in ["internet", "access_network_state", "access_wifi_state"]:
		t.eq(cfg.get_value(o, "permissions/" + perm), false, "sem permissão %s" % perm)


func test_preview_uses_only_real_pieces_and_nothing_references_it(t) -> void:
	var code := Checker.strip_comments(FileAccess.get_file_as_string(PREVIEW_SCRIPT))
	t.is_true(code.contains("Composition.create_new(PREVIEW_CAREER_ID, PREVIEW_SEED)"), "sessão pela composição de produção")
	for forbidden in ["res://tests/", "Flaky", "FileAccess", "DirAccess", "ResourceSaver", "set_draft", "CMD_", "execute(",
			"user://", "HTTP", "randi", "randf", "Time."]:
		t.is_false(code.contains(forbidden), "prévia não usa %s" % forbidden)
	var sources := Checker.collect_project_sources()
	for path: String in sources:
		if path.begins_with("res://tests/") or path.begins_with("res://preview/"):
			continue
		t.is_false((sources[path] as String).contains("res://preview/"), "%s não referencia a prévia" % path)
