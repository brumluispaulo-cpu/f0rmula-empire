extends RefCounted
## Fonte de produção dos catálogos: lê somente arquivos da allowlist em
## res://data/catalogs/v1/ (somente leitura). A raiz é constante: não há
## caminho configurável, nem leitura de user:// ou de caminho absoluto.
##
## Contrato de fonte (o mesmo da fonte de teste em tests/fixtures/catalogs/):
##   read_bytes(file_name: String, max_bytes: int) -> Result
##   Sucesso: PackedByteArray. Falha: NOT_FOUND (arquivo ausente),
##   INVALID_STATE (tamanho acima do limite, verificado antes de ler; erro de
##   leitura) ou INVALID_ARGUMENT (nome fora da allowlist).

const Result := preload("res://core/contracts/result.gd")
const CatalogManifest := preload("res://persistence/catalogs/catalog_manifest.gd")

const ROOT := "res://data/catalogs/v1"


func read_bytes(file_name: String, max_bytes: int) -> Result:
	if not CatalogManifest.allowed_files().has(file_name):
		return Result.failure(Result.INVALID_ARGUMENT, {"reason": "file_not_allowlisted"})
	var path := ROOT.path_join(file_name)
	if not FileAccess.file_exists(path):
		return Result.failure(Result.NOT_FOUND, {"reason": "file_missing"})
	var f := FileAccess.open(path, FileAccess.READ)
	if f == null:
		return Result.failure(Result.INVALID_STATE, {"reason": "read_error", "error": FileAccess.get_open_error()})
	var length := f.get_length()
	if length > max_bytes:
		f.close()
		return Result.failure(Result.INVALID_STATE, {"reason": "file_too_large", "size": length, "limit": max_bytes})
	var bytes := f.get_buffer(length)
	var error := f.get_error()
	f.close()
	if bytes.size() != length or (error != OK and error != ERR_FILE_EOF):
		return Result.failure(Result.INVALID_STATE, {"reason": "read_error", "error": error})
	return Result.success(bytes)
