extends RefCounted
## Sistema de arquivos local dos saves (DEV-008 §4). Único ponto que toca o
## disco para saves; o serviço de slots só fala com esta interface, o que
## permite injetar falhas em testes (tests/fixtures/saves/faulty_fs.gd).
##
## Todas as operações devolvem Error (OK em sucesso) ou um Result; nenhuma
## lança. `rename` usa DirAccess.rename_absolute: no Linux/Android é
## rename(2) no mesmo diretório — atômico e substitui o destino (verificado
## no binário 4.7.2). `write` faz store_buffer + flush + close e confere o
## erro; o motor não expõe fsync, então não há garantia contra perda de
## energia física.

const Result := preload("res://core/contracts/result.gd")


func make_dir(path: String) -> Error:
	if DirAccess.dir_exists_absolute(path):
		return OK
	return DirAccess.make_dir_recursive_absolute(path)


func dir_exists(path: String) -> bool:
	return DirAccess.dir_exists_absolute(path)


func file_exists(path: String) -> bool:
	return FileAccess.file_exists(path)


func write(path: String, bytes: PackedByteArray) -> Error:
	var f := FileAccess.open(path, FileAccess.WRITE)
	if f == null:
		return FileAccess.get_open_error()
	var ok := f.store_buffer(bytes)
	f.flush()
	var err := f.get_error()
	f.close()
	if not ok:
		return ERR_FILE_CANT_WRITE
	return err


## Lê no máximo `max_bytes`; arquivo maior é recusado antes de alocar.
func read(path: String, max_bytes: int) -> Result:
	var f := FileAccess.open(path, FileAccess.READ)
	if f == null:
		return Result.failure(Result.INTERNAL_ERROR, {"reason": "open_failed", "error": FileAccess.get_open_error()})
	var n := f.get_length()
	if n > max_bytes:
		f.close()
		return Result.failure(Result.INVALID_STATE, {"reason": "file_too_large"})
	var b := f.get_buffer(n)
	var err := f.get_error()
	f.close()
	if b.size() != n or (err != OK and err != ERR_FILE_EOF):
		return Result.failure(Result.INTERNAL_ERROR, {"reason": "read_failed"})
	return Result.success(b)


func rename(from: String, to: String) -> Error:
	return DirAccess.rename_absolute(from, to)


func remove(path: String) -> Error:
	if not FileAccess.file_exists(path):
		return OK
	return DirAccess.remove_absolute(path)
