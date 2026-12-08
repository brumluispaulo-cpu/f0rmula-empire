extends SceneTree
## TEC-002 — capturas reais da entrada experimental (renderização Compatibility).
## As ações são feitas pelos controles reais da tela (como o criador faria pelo
## toque); nada é preenchido pela prévia em si. Fora do APK (tests/ da prévia).
## Uso: godot --path . --rendering-driver opengl3 --resolution LxA \
##        --script res://preview/tec002_dev006/tests/capture_preview.gd -- --out=DIR [--insets=E,T,D,B]

const SafeArea := preload("res://ui/layout/safe_area.gd")
const UiButton := preload("res://ui/components/ui_button.gd")
const Screen := preload("res://ui/screens/team_creation/team_creation_screen.gd")
const PreviewScene := preload("res://preview/tec002_dev006/preview_main.tscn")

var p
var out := ""
var prefix := ""


func _initialize() -> void:
	var args := {}
	for a in OS.get_cmdline_user_args():
		var kv := a.trim_prefix("--").split("=", true, 1)
		args[kv[0]] = kv[1] if kv.size() > 1 else "true"
	out = str(args.get("out", "."))
	prefix = str(args.get("prefix", "TEC-002"))
	p = PreviewScene.instantiate()
	if args.has("diag-dir"):
		p.diagnostics_test_dir = str(args["diag-dir"])  # TEC-002.1: diagnóstico ativo nas capturas
	root.add_child(p)
	if args.has("insets"):
		var v: PackedStringArray = str(args["insets"]).split(",")
		p.set_insets_override(SafeArea.from_logical(v[0].to_float(), v[1].to_float(), v[2].to_float(), v[3].to_float()))
	_run.call_deferred()


func _frames(n: int = 6) -> void:
	for i in n:
		await process_frame


func _shot(name: String) -> void:
	await _frames(8)
	await RenderingServer.frame_post_draw
	var img := root.get_texture().get_image()
	var path := out.path_join("%s-%s-%dx%d.png" % [prefix, name, img.get_width(), img.get_height()])
	print("[tec002-capture] ", path, " err=", img.save_png(path))


func _btn(text: String, nth: int = 0) -> UiButton:
	var found: Array = []
	var stack: Array = [p.screen]
	while not stack.is_empty():
		var n: Node = stack.pop_back()
		if n is UiButton and n.text == text:
			found.append(n)
		stack.append_array(n.get_children())
	found.sort_custom(func(a, b): return a.get_global_rect().position.y < b.get_global_rect().position.y)
	return found[nth]


func _press(b: UiButton) -> void:
	b.activated.emit()
	await _frames(3)


func _run() -> void:
	await _shot("01-inicio-identidade-vazia")
	var s: Screen = p.screen
	s.name_field.input.text = "Equipe Celular"
	s.name_field.input.text_changed.emit("Equipe Celular")
	await _press(_btn("Brasil"))
	for f in [["primaryColor", "#0E7490"], ["secondaryColor", "#FDE68A"]]:
		s.color_fields[f[0]].input.text = f[1]
		s.color_fields[f[0]].input.text_changed.emit(f[1])
	await _press(_btn("Órbita"))
	await _press(_btn("Faixa"))
	await _shot("02-identidade-preenchida")
	s.go_to_step(Screen.Step.INVESTOR)
	await _press(_btn("Escolher", 1))
	await _shot("03-investidor")
	s.go_to_step(Screen.Step.INFRASTRUCTURE)
	await _frames()
	await _shot("04-infraestrutura")
	s.go_to_step(Screen.Step.SUMMARY)
	await _frames()
	await _shot("05-resumo")
	s.confirm_button.activated.emit()
	await _shot("06-confirmacao")
	s.dialog.confirm_button.activated.emit()
	await _shot("07-equipe-criada")
	p.restart_button.activated.emit()
	await _shot("08-reiniciar-confirmacao")
	p.restart_dialog.confirm_button.activated.emit()
	await _shot("09-apos-reinicio")
	if p.diagnostics != null:
		p.diag_button.activated.emit()
		await _shot("10-diagnostico-painel")
		p.diag_panel.share_button.activated.emit()
		await _shot("11-diagnostico-relatorio")
		p.diag_panel.clear_button.activated.emit()
		await _shot("12-diagnostico-limpar-confirmacao")
	quit(0)
