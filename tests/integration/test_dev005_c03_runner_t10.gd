extends RefCounted
## DEV-005-C03 (auditoria, rodada 1) — evidência do runner: falha do `tee`
## (log não gravado), diretório de log indisponível e modo inválido reprovam
## mesmo com comando exit 0 e marcador "-"; erros intencionais da suíte
## (modo captured) continuam tolerados. E a restrição da exceção do
## DEV-003-T10 ao script autorizado (não ao diretório).

const FAKE := "tests/fixtures/runner/fake_godot.sh"
const R := "res:/" + "/"  # evita referências literais fictícias neste arquivo
const T10 := preload("res://tests/integration/test_dev003_t10_scope.gd")


func _root() -> String:
	return ProjectSettings.globalize_path("res://")


## Executa um script bash gravado em arquivo temporário. OS.execute com
## captura de saída passa por um shell externo que expandiria `$VAR` antes do
## bash; o arquivo evita qualquer interpolação. Retorna [código, saída].
func _sh(body: String) -> Array:
	var path := ProjectSettings.globalize_path("user://c03_probe.sh")
	var f := FileAccess.open(path, FileAccess.WRITE)
	f.store_string("set -u\ncd '%s'\n%s\n" % [_root(), body])
	f.close()
	var out: Array = []
	var code := OS.execute("bash", [path], out, true)
	return [code, "\n".join(PackedStringArray(out))]


func _stage_line(marker: String, mode: String, behavior: String = "ok") -> String:
	var args := "--headless --editor --import --quit" if marker == "-" else "--script res://tests/smoke/bootstrap_test.gd"
	return "source tools/run_stage.sh\nFAKE_SMOKE=%s FAKE_IMPORT=%s run_stage probe 20 '%s' %s -- %s %s 2>&1" % [
			behavior, behavior, marker, mode, FAKE, args]


func test_c03_tee_failure_fails_even_with_exit0(t) -> void:
	for marker in ["-", "[smoke] RESULTADO: SUCESSO"]:
		# O arquivo de log da etapa é um link para /dev/full: o tee falha (ENOSPC).
		var r := _sh("export RUN_LOG_DIR=\"$(mktemp -d)\"\nln -s /dev/full \"$RUN_LOG_DIR/probe.log\"\n" + _stage_line(marker, "scan"))
		t.eq(r[0], 1, "tee falhou, comando exit 0, marcador '%s': reprova" % marker)
		t.is_true(r[1].contains("falha ao gravar o log da etapa"), "motivo explícito (marcador '%s'): %s" % [marker, r[1].right(160)])
		t.is_false(r[1].contains("[runner] OK"), "sem aprovação (marcador '%s')" % marker)


func test_c03_unavailable_log_dir_fails(t) -> void:
	# O pai é um arquivo comum: o diretório de log não pode existir.
	var r := _sh("export RUN_LOG_DIR=\"$(mktemp)/sub\"\n" + _stage_line("-", "scan"))
	t.eq(r[0], 1, "diretório de log indisponível reprova (marcador '-', exit 0)")
	t.is_true(r[1].contains("diretório de log indisponível"), "motivo explícito")
	t.is_false(r[1].contains("[runner] OK"), "sem aprovação")
	t.is_false(r[1].contains("fake_godot: etapa"), "comando nem chega a rodar sem destino de log")


func test_c03_invalid_mode_and_limit_fail(t) -> void:
	var r := _sh("export RUN_LOG_DIR=\"$(mktemp -d)\"\n" + _stage_line("-", "scna"))
	t.eq(r[0], 1, "modo inválido reprova")
	t.is_true(r[1].contains("modo inválido"), "motivo do modo")
	var r2 := _sh("export RUN_LOG_DIR=\"$(mktemp -d)\"\nsource tools/run_stage.sh\nrun_stage probe abc - scan -- %s --headless --editor --import --quit 2>&1" % FAKE)
	t.eq(r2[0], 1, "timeout não numérico reprova")
	t.is_true(r2[1].contains("timeout inválido"), "motivo do timeout")


func test_c03_positive_controls(t) -> void:
	var r := _sh("export RUN_LOG_DIR=\"$(mktemp -d)\"\n" + _stage_line("-", "scan") + "\ntest -s \"$RUN_LOG_DIR/probe.log\" && echo LOG_GRAVADO")
	t.eq(r[0], 0, "importação com log gravado aprova")
	t.is_true(r[1].contains("LOG_GRAVADO"), "log da etapa gravado no diretório")
	var r2 := _sh("export RUN_LOG_DIR=\"$(mktemp -d)\"\n" + _stage_line("[smoke] RESULTADO: SUCESSO", "captured", "script_error"))
	t.eq(r2[0], 0, "erros intencionais capturados pela suíte continuam tolerados")


func test_t10_exception_restricted_to_authorized_script(t) -> void:
	var t10 = T10.new()
	t.is_true(t10.call("is_composition_exempt", R + "ui/composition/career_composition.gd"), "script autorizado isento")
	for p in [R + "ui/composition/rogue.gd", R + "ui/composition/sub/career_composition.gd",
			R + "ui/composition/career_composition.gd.bak", R + "ui/components/career_composition.gd"]:
		t.is_false(t10.call("is_composition_exempt", p), "%s não é isento" % p)
	var rogue := "extends RefCounted\nconst X := preload(\"" + R + "persistence/catalogs/catalog_file_reader.gd\")\n"
	var problems: Array = t10.call("ui_component_problems", R + "ui/composition/rogue.gd", rogue)
	t.is_true(problems.size() >= 1, "composição indevida em ui/composition/ é reprovada: %s" % [problems])
	var authorized: Array = t10.call("ui_component_problems", R + "ui/composition/career_composition.gd",
			FileAccess.get_file_as_string(R + "ui/composition/career_composition.gd"))
	t.eq(authorized, [], "script autorizado continua aceito")
