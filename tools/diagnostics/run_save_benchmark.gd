extends SceneTree
## Medição da DEV-026A §4.10 no contêiner, mediana de 5. Uso:
##   godot --headless --path . --script res://tools/diagnostics/run_save_benchmark.gd -- [light|heavy] [repetições]

const SaveProbe := preload("res://tools/diagnostics/save_probe.gd")


func _initialize() -> void:
	await process_frame  # a árvore só existe depois do primeiro quadro
	var args := OS.get_cmdline_user_args()
	var kinds: Array = [args[0]] if args.size() > 0 else ["light", "heavy"]
	var times: int = int(args[1]) if args.size() > 1 else 5
	for kind: String in kinds:
		var probe: SaveProbe = SaveProbe.begin(kind, "%s_%d" % [SaveProbe.ROOT, OS.get_process_id()]).value
		var rows := {}
		for i in times:
			var one: Dictionary = await probe.measure(root)
			if not probe.problem.is_empty():
				print("[d04] FALHA: ", probe.problem)
				quit(1)
				return
			for id: String in one:
				rows.get_or_add(id, []).append(one[id])
		print("[d04] %s, %.2f MB" % [kind, probe.size() / 1048576.0])
		for id: String in SaveProbe.ROWS:
			print("[d04]   %-11s mediana %5.0f ms (de %.0f a %.0f; %d medições)" % [id, SaveProbe.median(rows[id]), rows[id].min(), rows[id].max(), times])
	quit()
