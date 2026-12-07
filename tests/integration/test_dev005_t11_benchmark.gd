extends RefCounted
## DEV-005 T11 — R01: o benchmark é reproduzível, rotula dados sintéticos,
## mede as quatro operações separadamente e reporta mediana/p95/máximo.
## Aqui roda com poucas repetições (verificação de funcionamento); a medição
## de referência (>= 100 repetições) está no DEV-005-RELATORIO.

const Bench := preload("res://tools/benchmark/session_benchmark.gd")


func test_benchmark_runs_and_reports_metrics(t) -> void:
	var out := Bench.run(5, 1, ["carreira_real", "sintetico_4x3_2x5"])
	for name: String in out:
		var r: Dictionary = out[name]
		t.eq(r["ops"].keys(), ["execute", "query", "capture_snapshot", "restore"], "%s: quatro operações medidas separadamente" % name)
		t.is_true(r["size"]["bytes"] > 0 and r["size"]["records"] > 0, "%s: tamanho e registros informados" % name)
		for op: String in r["ops"]:
			var st: Dictionary = r["ops"][op]
			t.is_false(st.has("error"), "%s.%s sem erro" % [name, op])
			t.eq(st.get("n"), 5, "%s.%s: repetições" % [name, op])
			t.is_true(st["median_us"] <= st["p95_us"] and st["p95_us"] <= st["max_us"], "%s.%s: mediana <= p95 <= máximo" % [name, op])
	t.is_true(out["sintetico_4x3_2x5"]["label"].begins_with("SINTÉTICO"), "dados sintéticos rotulados")
	t.is_true(out["carreira_real"]["label"].contains("real"), "cenário real rotulado")


func test_synthetic_data_is_deterministic_and_plain(t) -> void:
	var a := Bench.synthetic_state(42, 3, 1, 20)
	t.eq(a, Bench.synthetic_state(42, 3, 1, 20), "mesmos parâmetros, mesmos dados")
	t.eq((a["teams"] as Array).size(), 42, "42 equipes")
	var slots := 0
	for team: Dictionary in a["teams"]:
		slots += (team["slots"] as Array).size()
	t.eq(slots, 126, "126 vagas")


func test_stats(t) -> void:
	var s := Bench.stats([5, 1, 3, 2, 4, 100, 6, 7, 8, 9])
	t.eq([s["median_us"], s["p95_us"], s["max_us"], s["n"]], [6, 100, 100, 10], "estatísticas de ordem")
