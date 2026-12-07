extends RefCounted
## FIXTURE DE TESTE — fonte de catálogos em memória para o leitor do DEV-004.
## Só existe em tests/fixtures; nunca é referenciada pelo runtime.
## Começa com cópias em memória dos arquivos reais (data/catalogs/v1) e permite
## substituir o texto de um arquivo, removê-lo ou simular erro de leitura,
## sem jamais alterar os arquivos reais.
## Mesmo contrato da fonte de produção: read_bytes(file_name, max_bytes) -> Result.

const Result := preload("res://core/contracts/result.gd")
const CatalogManifest := preload("res://persistence/catalogs/catalog_manifest.gd")

const REAL_ROOT := "res://data/catalogs/v1"

var files: Dictionary = {}          # file_name -> PackedByteArray
var failing: Dictionary = {}        # file_name -> true (simula erro de leitura)
var requested: Array[String] = []   # nomes pedidos pelo leitor, em ordem


## Fonte com cópias dos dez arquivos reais.
static func from_real_files() -> RefCounted:
	var s := new()
	for name in CatalogManifest.allowed_files():
		s.files[name] = FileAccess.get_file_as_bytes(REAL_ROOT.path_join(name))
	return s


func text(file_name: String) -> String:
	return (files[file_name] as PackedByteArray).get_string_from_utf8()


func set_text(file_name: String, content: String) -> void:
	files[file_name] = content.to_utf8_buffer()


func set_bytes(file_name: String, content: PackedByteArray) -> void:
	files[file_name] = content


## Substitui exatamente uma ocorrência de `old` (falha alta se não houver
## exatamente uma, para o teste não passar sem aplicar a adulteração).
func replace_once(file_name: String, old: String, new_text: String) -> bool:
	var t := text(file_name)
	if t.count(old) != 1:
		return false
	set_text(file_name, t.replace(old, new_text))
	return true


func remove(file_name: String) -> void:
	files.erase(file_name)


func read_bytes(file_name: String, max_bytes: int) -> Result:
	requested.append(file_name)
	if failing.has(file_name):
		return Result.failure(Result.INVALID_STATE, {"reason": "read_error"})
	if not files.has(file_name):
		return Result.failure(Result.NOT_FOUND, {"reason": "file_missing"})
	var b: PackedByteArray = files[file_name]
	if b.size() > max_bytes:
		return Result.failure(Result.INVALID_STATE, {"reason": "file_too_large"})
	return Result.success(b.duplicate())
