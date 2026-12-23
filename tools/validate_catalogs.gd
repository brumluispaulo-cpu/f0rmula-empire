extends SceneTree
## Validação headless dos catálogos reais (DEV-004 §6). Usa o mesmo leitor de
## produção (open_default) e imprime versão, contagens, IDs e resultado por
## catálogo. Saída 0 = conjunto válido; 1 = inválido.
## Uso: godot --headless --path . --script res://tools/validate_catalogs.gd
## Ferramenta de desenvolvimento: nunca carregada pelo aplicativo.

const Reader := preload("res://persistence/catalogs/catalog_file_reader.gd")
const Schema := preload("res://core/domain/catalogs/catalog_schema.gd")


func _initialize() -> void:
	var r = Reader.open_default()
	if not r.is_ok:
		print("[catalogs] INVÁLIDO: código=%s motivo=%s catálogo=%s registro=%s campo=%s arquivo=%s" % [
			r.code, r.context.get("reason", ""), r.context.get("catalogId", ""), r.context.get("recordId", ""),
			r.context.get("field", ""), r.context.get("file", "")])
		print("[catalogs] RESULTADO: FALHA")
		quit(1)
		return
	var reader = r.value
	print("[catalogs] catalogVersion %s" % reader.catalog_version())
	var total := 0
	for id: String in reader.catalog_ids():
		var items: Array = reader.read_catalog(id).value["payload"]["items"]
		total += items.size()
		print("[catalogs] OK %s (schemaVersion %d): %d registros — %s" % [id, Schema.schema_version(id), items.size(), ", ".join(PackedStringArray(items.map(func(i): return i["id"])))])
	print("[catalogs] TOTAL: %d catálogos, %d registros" % [reader.catalog_ids().size(), total])
	print("[catalogs] RESULTADO: SUCESSO")
	quit(0)
