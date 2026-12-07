extends RefCounted
## DEV-005 T12 — R-DEV004-07: o runner real (tools/run_tests.sh +
## tools/run_stage.sh) com um Godot FALSO (tests/fixtures/runner/fake_godot.sh)
## reprova erro, travamento (timeout), marcador ausente, marcador de falha e
## sucesso falso com SCRIPT ERROR; erros intencionais da suíte (modo
## "captured") não reprovam; controle positivo por etapa. O controle positivo
## do runner completo é a própria execução real no CI.

const FAKE := "tests/fixtures/runner/fake_godot.sh"


func _root() -> String:
	return ProjectSettings.globalize_path("res://")


## Roda o runner completo com o Godot falso. Retorna [código, saída].
func _runner(env: String) -> Array:
	var out: Array = []
	var cmd := "cd '%s' && %s GODOT=%s RUN_LOG_DIR=$(mktemp -d) bash tools/run_tests.sh 2>&1" % [_root(), env, FAKE]
	var code := OS.execute("bash", ["-c", cmd], out, true)
	return [code, "\n".join(PackedStringArray(out))]


## Roda uma única etapa protegida. Retorna [código, saída].
func _stage(mode: String, marker: String, behavior: String, limit: int = 20) -> Array:
	var out: Array = []
	var cmd := "cd '%s' && source tools/run_stage.sh && FAKE_SMOKE=%s run_stage probe %d '%s' %s -- %s --script res://tests/smoke/bootstrap_test.gd 2>&1" % [
			_root(), behavior, limit, marker, mode, FAKE]
	var code := OS.execute("bash", ["-c", cmd], out, true)
	return [code, "\n".join(PackedStringArray(out))]


func test_stage_positive_control(t) -> void:
	var r := _stage("scan", "[smoke] RESULTADO: SUCESSO", "ok")
	t.eq(r[0], 0, "etapa saudável aprovada")
	t.is_true(r[1].contains("[runner] OK: etapa 'probe'"), "marcador de aprovação da etapa")


func test_stage_failures(t) -> void:
	var cases := [
		["scan", "exit1", "terminou com código 1"],
		["scan", "no_marker", "sem o marcador de sucesso"],
		["scan", "fail_marker", "sem o marcador de sucesso"],
		["scan", "script_error", "registrou SCRIPT ERROR"],
		["captured", "no_marker", "sem o marcador de sucesso"],
		["captured", "exit1", "terminou com código 1"],
	]
	for c in cases:
		var r := _stage(c[0], "[smoke] RESULTADO: SUCESSO", c[1])
		t.eq(r[0], 1, "%s/%s reprova" % [c[0], c[1]])
		t.is_true(r[1].contains(c[2]), "%s/%s motivo '%s'" % [c[0], c[1], c[2]])
		t.is_true(r[1].contains("fake_godot: etapa smoke"), "%s/%s: log completo da etapa preservado" % [c[0], c[1]])


func test_stage_timeout(t) -> void:
	var t0 := Time.get_ticks_msec()
	var r := _stage("scan", "[smoke] RESULTADO: SUCESSO", "hang", 2)
	t.eq(r[0], 1, "etapa travada reprova")
	t.is_true(r[1].contains("excedeu 2s"), "motivo: timeout")
	t.is_true(Time.get_ticks_msec() - t0 < 20000, "etapa morta pelo timeout (sem esperar o travamento)")


func test_captured_mode_tolerates_intentional_errors(t) -> void:
	var r := _stage("captured", "[smoke] RESULTADO: SUCESSO", "script_error")
	t.eq(r[0], 0, "erros capturados pela suíte não reprovam no modo captured")


func test_full_runner_fails_on_each_guard(t) -> void:
	var cases := [
		["FAKE_IMPORT=exit1", "FALHA (importação)"],
		["FAKE_SMOKE=hang RUN_TIMEOUT_SMOKE=2", "FALHA (smoke)"],
		["FAKE_TESTS=no_marker", "FALHA (testes)"],
		["FAKE_TESTS=fail_marker", "FALHA (testes)"],
		["FAKE_CATALOGS=script_error", "FALHA (catálogos)"],
	]
	for c in cases:
		var r := _runner(c[0])
		t.eq(r[0], 1, "%s: runner reprova" % c[0])
		t.is_true(r[1].contains(c[1]), "%s: etapa identificada (%s)" % [c[0], c[1]])
		t.is_false(r[1].contains("tools/run_tests.sh: SUCESSO"), "%s: nenhum sucesso falso" % c[0])


func test_runner_wires_every_godot_stage(t) -> void:
	var sh := FileAccess.get_file_as_string("res://tools/run_tests.sh")
	for stage in ["run_stage import", "run_stage smoke", "run_stage tests", "run_stage catalogs"]:
		t.is_true(sh.contains(stage), "etapa protegida: %s" % stage)
	t.is_true(sh.contains("verify_catalog_pck.sh"), "etapa 5 preservada com seus próprios timeouts")
	t.is_false(sh.contains("/dev/null"), "nenhuma saída descartada")
	t.is_true(FileAccess.get_file_as_string("res://tools/run_stage.sh").contains("timeout --kill-after"), "timeout com kill")
