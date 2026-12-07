extends SceneTree
## Verificação de empacotamento dos catálogos (DEV-004 §2, T10). Roda num
## projeto vazio temporário (criado por tools/verify_catalog_pck.sh), monta o
## PCK exportado e abre o leitor de produção a partir dele: prova que os JSON
## de data/catalogs/v1 estão no pacote e que os testes não estão.
## Saída 0 = ok; 1 = falha. Ferramenta de desenvolvimento.


func _initialize() -> void:
	var args := OS.get_cmdline_user_args()
	if args.size() != 1:
		print("[pck] uso: -- <arquivo.pck>")
		quit(1)
		return
	var failures: Array[String] = []
	if not ProjectSettings.load_resource_pack(args[0], true):
		failures.append("PCK não montado")
	else:
		for f in ["manifest.json", "categories.json", "countries.json", "investor_profiles.json", "investors.json",
				"facilities.json", "facility_levels.json", "identity_symbols.json", "livery_templates.json", "career_defaults.json"]:
			if not FileAccess.file_exists("res://data/catalogs/v1/" + f):
				failures.append("ausente no PCK: " + f)
		if FileAccess.file_exists("res://tests/run_tests.gd"):
			failures.append("testes incluídos no PCK")
		var reader_script = load("res://persistence/catalogs/catalog_file_reader.gd")
		var r = reader_script.open_default() if reader_script != null else null
		if r == null or not r.is_ok:
			failures.append("leitor não abre a partir do PCK: %s" % (r.context if r != null else "script ausente"))
		else:
			var total := 0
			for id: String in r.value.catalog_ids():
				total += (r.value.read_catalog(id).value["payload"]["items"] as Array).size()
			print("[pck] leitor a partir do PCK: catalogVersion %s, %d registros" % [r.value.catalog_version(), total])
			if total != 92:
				failures.append("contagem inesperada no PCK: %d" % total)
	for f in failures:
		print("[pck] FALHA: ", f)
	print("[pck] RESULTADO: %s" % ("SUCESSO" if failures.is_empty() else "FALHA"))
	quit(0 if failures.is_empty() else 1)
