extends RefCounted
## FIXTURE DE TESTE — utilitários dos testes DEV-004: abre o leitor real sobre
## uma fonte em memória e confere código e motivo de rejeição.
## Só existe em tests/fixtures; nunca é referenciado pelo runtime.

const Result := preload("res://core/contracts/result.gd")
const Reader := preload("res://persistence/catalogs/catalog_file_reader.gd")
const MemorySource := preload("res://tests/fixtures/catalogs/memory_catalog_source.gd")


static func real_source() -> RefCounted:
	return MemorySource.from_real_files()


static func open(source: RefCounted) -> Result:
	return Reader.open_with_source(source)


## Abre o leitor e confere que o conjunto inteiro foi rejeitado com `code` e
## `reason` (e, se informado, o arquivo relativo do diagnóstico).
static func expect_reject(t, source: RefCounted, code: String, reason: String, message: String, file: String = "") -> void:
	var r := open(source)
	t.fails(r, code, message)
	if r.is_ok:
		return
	t.eq(str(r.context.get("reason", "")), reason, message + " (motivo)")
	if file != "":
		t.eq(str(r.context.get("file", "")), "data/catalogs/v1/" + file, message + " (arquivo)")


## Fonte real com uma substituição de texto; falha o teste se o trecho não
## existir exatamente uma vez.
static func mutated(t, file_name: String, old: String, new_text: String) -> RefCounted:
	var s := real_source()
	t.is_true(s.replace_once(file_name, old, new_text), "fixture: trecho único em %s: %s" % [file_name, old.c_escape()])
	return s


## Documento mínimo válido de um catálogo com o texto de itens indicado.
static func with_items_json(t, file_name: String, catalog_id: String, items_json: String) -> RefCounted:
	var s := real_source()
	s.set_text(file_name, '{"schemaVersion": 1, "payload": {"catalogId": "%s", "items": %s}}' % [catalog_id, items_json])
	return s
