extends RefCounted
## DEV-004-C04 — guarda estática da verificação do PCK. A execução real (os dois
## presets, a leitura a partir do pacote e o controle negativo) roda na etapa
## 5 do runner (tools/verify_catalog_pck.sh); este teste impede que a
## ferramenta volte a esconder logs, perca um preset, o controle negativo ou a
## checagem de tipo e valor.


func _text(path: String) -> String:
	return FileAccess.get_file_as_string(path)


func test_c04_both_android_presets_exported_as_pack_only(t) -> void:
	var sh := _text("res://tools/verify_catalog_pck.sh")
	var cfg := _text("res://export_presets.cfg")
	for preset in ["Android Debug (Gradle, API 29)", "Android Debug (template, teste rapido)"]:
		t.is_true(cfg.contains('name="%s"' % preset), "preset existe: " + preset)
		t.is_true(sh.contains('"%s"' % preset), "script exporta o preset: " + preset)
	t.is_true(sh.contains("--export-pack"), "somente PCK")
	t.is_false(sh.contains("--export-debug") or sh.contains("--export-release"), "nenhum APK é gerado")


func test_c04_no_hidden_logs_and_no_false_success(t) -> void:
	var sh := _text("res://tools/verify_catalog_pck.sh")
	t.is_false(sh.contains("/dev/null"), "saídas não são descartadas")
	t.is_true(sh.contains("log completo"), "logs completos em falha")
	t.is_true(sh.contains("[pck] RESULTADO: SUCESSO") and sh.contains("SCRIPT ERROR"), "sucesso exige linha final e ausência de erro de script")
	t.is_true(sh.contains("timeout"), "chamadas ao Godot com limite de tempo")
	t.is_true(sh.contains("controle negativo") and sh.contains("2500000001"), "controle negativo presente")
	for name in ["teto", "filtro-v1-gradle", "filtro-v1-template", "arquivo-ausente", "arquivo-extra", "versao", "total"]:
		t.is_true(sh.contains("launch %s " % name), "controle negativo %s (DEV-012 T13, T16)" % name)


func test_c04_checker_verifies_type_value_and_completion(t) -> void:
	var gd := _text("res://tools/pck_catalog_check.gd")
	t.is_true(gd.contains("TYPE_INT") and gd.contains("2500000000"), "tipo e valor do teto de category:f3000")
	t.is_true(gd.contains('"2.2.0"') and gd.contains("EXPECTED_OFFERS := 5"), "versão de conteúdo e cinco ofertas")
	t.is_true(gd.contains("_completed"), "marcador de conclusão contra verificações puladas")
	t.is_true(gd.contains("MUST_BE_PRESENT") and gd.contains("MUST_BE_ABSENT"), "ausências com controle positivo")
