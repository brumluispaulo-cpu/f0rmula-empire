extends "res://core/contracts/ports/catalog_reader_port.gd"
## FAKE DE TESTE (DEV-005) — embrulha um leitor real e permite: trocar a versão
## de conteúdo, editar o payload de um catálogo, forçar erro de leitura ou
## devolver um Result malformado. Só em tests/fixtures.

var inner = null
var version_override: Variant = null
var edits: Dictionary = {}          # catalog_id -> Callable(payload: Dictionary)
var read_errors: Dictionary = {}    # catalog_id -> Result
var malformed: Dictionary = {}      # catalog_id -> Variant devolvido no lugar de Result
var reads: int = 0


static func wrap(reader) -> RefCounted:
	var w := new()
	w.inner = reader
	return w


func catalog_version() -> String:
	if version_override != null:
		return version_override
	return inner.catalog_version()


func read_catalog(catalog_id: String) -> Result:
	reads += 1
	if malformed.has(catalog_id):
		return malformed[catalog_id]
	if read_errors.has(catalog_id):
		return read_errors[catalog_id]
	var r: Result = inner.read_catalog(catalog_id)
	if r.is_ok and edits.has(catalog_id):
		(edits[catalog_id] as Callable).call(r.value["payload"])
	return r
