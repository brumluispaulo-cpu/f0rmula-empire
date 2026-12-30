extends RefCounted
## DEV-026A T09 — desempenho (§4.10, A10): saves sintéticos do tamanho do mundo de
## 42 equipes, pelo mesmo código da tela de diagnóstico da D-04. Vale a menor de até
## SAMPLES medições (PERF-TESTS-01). O caso de transição, sem meta, fica no relatório.
##
## No save pesado, a tela Início escreve os 13.000 lançamentos do razão numa lista, e
## aberta ainda atrasa o salvamento (PEND-026A-04). Aqui ele é medido sem ela; os
## tempos com ela estão no relatório.

const SaveProbe := preload("res://tools/diagnostics/save_probe.gd")
const SlotStore := preload("res://persistence/saves/local_slot_store.gd")

const SAMPLES := 5


func _check(t, kind: String, rows: Array) -> void:
	var probe: SaveProbe = SaveProbe.begin(kind, "%s_teste_%s" % [SaveProbe.ROOT, kind]).value
	var host := Node.new()
	var tree: SceneTree = Engine.get_main_loop()
	await tree.process_frame  # rodando sozinho, a árvore só existe depois do primeiro quadro
	tree.root.add_child(host)
	var best := {}
	for i in SAMPLES:
		var one: Dictionary = await probe.measure(host, false, rows.has("load_screen"))
		t.eq(probe.problem, "", "medição sem recusa")
		for id: String in one:
			best[id] = minf(best.get(id, INF), one[id])
		if not probe.problem.is_empty() or rows.all(func(id: String) -> bool: return best[id] <= SaveProbe.ROWS[id]):
			break
	host.free()
	print("[dev026a] %s, %.1f MB: %s ms" % [kind, probe.size() / 1048576.0, best])
	for id: String in rows:
		t.is_true(best.get(id, INF) <= SaveProbe.ROWS[id], "%s, %s: %.0f ms (meta %d)" % [kind, id, best.get(id, INF), SaveProbe.ROWS[id]])
	t.is_true(probe.size() > 3 * 1024 * 1024, "do tamanho do mundo de 42 equipes")
	t.is_false(DirAccess.dir_exists_absolute(probe._root), "nada fica no disco")


func test_light(t) -> void:
	await _check(t, "light", ["save", "first_save", "load", "load_screen"])


func test_heavy(t) -> void:
	await _check(t, "heavy", ["save", "first_save", "load"])


## A medição nunca escreve na pasta das carreiras do jogador.
func test_never_in_the_player_folder(t) -> void:
	for root: String in [SlotStore.DEFAULT_ROOT, SlotStore.DEFAULT_ROOT + "/x", "user://a/../careers", "user://", "res://x", "/tmp/x"]:
		t.eq(SaveProbe.begin("light", root).context.get("reason"), "player_folder", root)
	t.is_true(not SaveProbe.ROOT.begins_with(SlotStore.DEFAULT_ROOT), "pasta própria")


## Fora de qualquer fluxo do jogador: o aplicativo não cita as ferramentas, e os
## presets de produção não as empacotam.
func test_not_in_the_app(t) -> void:
	var citing: Array[String] = []
	for dir: String in ["core", "modules", "persistence", "ui", "simulation", "localization"]:
		_cites("res://" + dir, citing)
	t.eq(citing, [], "nenhum arquivo do aplicativo cita a medição")
	var presets := FileAccess.get_file_as_string("res://export_presets.cfg")
	t.eq([presets.count("exclude_filter="), presets.count("tools/*")], [2, 2], "tools/ fora dos dois pacotes")
	t.is_false(FileAccess.get_file_as_string("res://project.godot").contains("diagnostic"), "nem o projeto")


func _cites(dir: String, out: Array[String]) -> void:
	for d in DirAccess.get_directories_at(dir):
		_cites(dir + "/" + d, out)
	for f in DirAccess.get_files_at(dir):
		var text := FileAccess.get_file_as_string(dir + "/" + f) if f.get_extension() in ["gd", "tscn"] else ""
		if text.contains("tools/diagnostics") or text.contains("diagnostico_d04"):
			out.append(dir + "/" + f)
