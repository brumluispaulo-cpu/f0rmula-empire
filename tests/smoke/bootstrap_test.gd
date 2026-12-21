extends SceneTree
## Smoke test headless do DEV-001 (sem plugins externos), ampliado no DEV-007:
## a cena principal passa a ser o controlador raiz real (menu); a cena de
## diagnóstico do DEV-001 continua verificada explicitamente, com as mesmas
## 12 verificações (7 de configuração + 5 de abertura/estado), e o novo boot
## real ganha as suas.
## Uso: godot --headless --path . --script res://tests/smoke/bootstrap_test.gd
## Código de saída: 0 = sucesso, 1 = falha.

const MAIN_SCENE := "res://ui/composition/app_root.tscn"
const DIAGNOSTIC_SCENE := "res://ui/boot/boot.tscn"
const EXPECTED_STATUS := "Motorsport Empire — DEV-001 / Fundação em desenvolvimento"

var _failures: Array[String] = []


func _initialize() -> void:
	print("[smoke] Godot ", Engine.get_version_info().string)
	_check_project_settings()
	await _check_diagnostic_scene()
	await _check_real_boot()
	_finish()


func _check(condition: bool, description: String) -> void:
	if condition:
		print("[smoke] OK   ", description)
	else:
		print("[smoke] FAIL ", description)
		_failures.append(description)


func _check_project_settings() -> void:
	var version := Engine.get_version_info()
	_check(version.major == 4 and version.minor == 7 and version.patch == 2 \
			and version.status == "stable", "motor é 4.7.2-stable")
	_check(ProjectSettings.get_setting("application/config/name") == "Motorsport Empire",
			"nome do projeto = Motorsport Empire (DEV-010-M, A3)")
	_check(ProjectSettings.get_setting("application/run/main_scene") == MAIN_SCENE,
			"cena principal = " + MAIN_SCENE)
	_check(ProjectSettings.get_setting("rendering/renderer/rendering_method") == "gl_compatibility",
			"renderizador desktop = Compatibility")
	_check(ProjectSettings.get_setting("rendering/renderer/rendering_method.mobile") == "gl_compatibility",
			"renderizador mobile = Compatibility")
	_check(ProjectSettings.get_setting("display/window/handheld/orientation") == DisplayServer.SCREEN_LANDSCAPE,
			"orientação = paisagem")
	_check(ProjectSettings.get_setting("display/window/size/viewport_width") == 1280 \
			and ProjectSettings.get_setting("display/window/size/viewport_height") == 720,
			"viewport base = 1280x720")


func _check_diagnostic_scene() -> void:
	var packed := load(DIAGNOSTIC_SCENE) as PackedScene
	_check(packed != null, "cena raiz carrega")
	if packed == null:
		return
	var instance := packed.instantiate()
	_check(instance is Control, "cena raiz instancia como Control")
	if instance == null:
		return
	root.add_child(instance)
	await process_frame
	_check(instance.is_inside_tree(), "cena raiz está na árvore")
	_check(instance.has_method("get_status_text"), "cena expõe get_status_text()")
	if instance.has_method("get_status_text"):
		var text: String = instance.get_status_text()
		_check(text == EXPECTED_STATUS, "texto de estado = \"%s\" (obtido: \"%s\")" % [EXPECTED_STATUS, text])
	instance.queue_free()
	await process_frame


## Boot real (DEV-007): a cena principal abre no menu, sem sessão, sem criar
## carreira automaticamente e com as seis opções na ordem do GDD.
func _check_real_boot() -> void:
	var packed := load(MAIN_SCENE) as PackedScene
	_check(packed != null, "boot real: cena principal carrega")
	if packed == null:
		return
	var app := packed.instantiate()
	_check(app is Control, "boot real: instancia como Control")
	root.add_child(app)
	await process_frame
	await process_frame
	_check(app.call("current_route_id") == "main_menu", "boot real: abre no menu principal")
	_check(app.get("session") == null, "boot real: nenhuma carreira criada na abertura")
	var menu: Variant = app.get("screen")
	var ids: Array = (menu.get("buttons") as Dictionary).keys() if menu != null else []
	_check(ids == ["continue", "new", "load", "settings", "tutorial", "credits"], "boot real: seis opções na ordem (%s)" % [ids])
	_check(menu != null and not menu.call("is_enabled", "continue") and menu.call("is_enabled", "new"),
			"boot real: Continuar bloqueado e Nova carreira disponível")
	app.queue_free()
	await process_frame


func _finish() -> void:
	if _failures.is_empty():
		print("[smoke] RESULTADO: SUCESSO")
		quit(0)
	else:
		print("[smoke] RESULTADO: FALHA (%d)" % _failures.size())
		quit(1)
