extends SceneTree
## Ponto de entrada do benchmark R01 (DEV-005). Uso:
##   godot --headless --path . --script res://tools/benchmark/run_session_benchmark.gd -- [repetições]
## Imprime uma tabela por cenário (mediana/p95/máximo em microssegundos) e a
## memória estática do processo antes/depois, quando o monitor está disponível.

const Bench := preload("res://tools/benchmark/session_benchmark.gd")

const SCENARIOS := ["carreira_real", "sintetico_42x3_1x20", "sintetico_42x3_10x20", "sintetico_42x3_30x20"]


func _initialize() -> void:
	var args := OS.get_cmdline_user_args()
	var reps := int(args[0]) if args.size() > 0 else 100
	var info := Engine.get_version_info()
	print("[bench] Godot %s | %s | %s | %d núcleos | repetições %d, aquecimento 10" % [
			info.string, OS.get_name(), OS.get_processor_name(), OS.get_processor_count(), reps])
	var mem_before := Performance.get_monitor(Performance.MEMORY_STATIC)
	var results := Bench.run(reps, 10, SCENARIOS)
	for name: String in SCENARIOS:
		var r: Dictionary = results[name]
		print("[bench] %s — %s — %d bytes (var_to_bytes), %d registros" % [name, r["label"], r["size"]["bytes"], r["size"]["records"]])
		for op: String in r["ops"]:
			var st: Dictionary = r["ops"][op]
			if st.has("error"):
				print("[bench]   %-16s ERRO %s" % [op, st["error"]])
			else:
				print("[bench]   %-16s mediana %8d us | p95 %8d us | máx %8d us | n=%d" % [op, st["median_us"], st["p95_us"], st["max_us"], st["n"]])
	var mem_after := Performance.get_monitor(Performance.MEMORY_STATIC)
	print("[bench] memória estática: antes %.1f MiB, depois %.1f MiB (monitor MEMORY_STATIC; 0 = indisponível)" % [
			mem_before / 1048576.0, mem_after / 1048576.0])
	print("[bench] RESULTADO: CONCLUÍDO")
	quit(0)
