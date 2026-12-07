extends RefCounted
## Publica o conjunto com um único rename de diretório no mesmo pai.

const NAMES := ["decisions", "monthly", "timing", "history"]

var _stage := ""
var _destination := ""
var files: Dictionary = {}


func begin(destination: String) -> bool:
	_destination = ProjectSettings.globalize_path(destination)
	if DirAccess.dir_exists_absolute(_destination) or FileAccess.file_exists(_destination):
		return false
	var parent := DirAccess.open(_destination.get_base_dir())
	if parent == null:
		return false
	var temporary := _destination.get_file() + ".staging-" + str(OS.get_process_id())
	if parent.make_dir(temporary) != OK:
		return false
	_stage = _destination.get_base_dir().path_join(temporary)
	for name in NAMES:
		var file := FileAccess.open(_stage.path_join(name + ".csv"), FileAccess.WRITE)
		if file == null:
			finish(false)
			return false
		files[name] = file
	return true


func finish(valid: bool) -> bool:
	var ok := valid
	for file in files.values():
		file.flush()
		ok = file.get_error() == OK and ok
		file.close()
	files.clear()
	if ok:
		var hashes := {}
		for name in NAMES:
			var hash_value := FileAccess.get_sha256(_stage.path_join(name + ".csv"))
			ok = not hash_value.is_empty() and ok
			hashes[name] = hash_value
		var marker := FileAccess.open(_stage.path_join("complete.json"), FileAccess.WRITE) if ok else null
		if marker != null:
			ok = marker.store_string(JSON.stringify({"schema": 2, "sha256": hashes}, "\t", true) + "\n")
			marker.flush()
			ok = marker.get_error() == OK and ok
			marker.close()
		else:
			ok = false
	if ok and not DirAccess.dir_exists_absolute(_destination) and not FileAccess.file_exists(_destination):
		if DirAccess.rename_absolute(_stage, _destination) == OK:
			_stage = ""
			return true
	for name in NAMES:
		DirAccess.remove_absolute(_stage.path_join(name + ".csv"))
	DirAccess.remove_absolute(_stage.path_join("complete.json"))
	DirAccess.remove_absolute(_stage)
	_stage = ""
	return false
