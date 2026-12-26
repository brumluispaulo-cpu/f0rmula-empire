extends RefCounted

const NAMES := ["runs", "seasons", "timing", "reference", "events"]
var files := {}
var _stage := ""
var _target := ""


func begin(path: String) -> bool:
	_target = ProjectSettings.globalize_path(path)
	if DirAccess.dir_exists_absolute(_target) or FileAccess.file_exists(_target):
		return false
	_stage = _target + ".staging-" + str(OS.get_process_id())
	if DirAccess.make_dir_absolute(_stage) != OK:
		_stage = ""
		return false
	for name in NAMES:
		var file := FileAccess.open(_stage.path_join(name + ".csv"), FileAccess.WRITE)
		if file == null:
			finish(false)
			return false
		files[name] = file
	return true


func finish(valid: bool) -> bool:
	if _stage.is_empty():
		return false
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
			ok = marker.store_string(JSON.stringify({"schema": 1, "sha256": hashes}, "\t", true) + "\n")
			marker.flush()
			ok = marker.get_error() == OK and ok
			marker.close()
		else:
			ok = false
	if ok and not DirAccess.dir_exists_absolute(_target) and not FileAccess.file_exists(_target):
		if DirAccess.rename_absolute(_stage, _target) == OK:
			_stage = ""
			return true
	for name in NAMES:
		DirAccess.remove_absolute(_stage.path_join(name + ".csv"))
	DirAccess.remove_absolute(_stage.path_join("complete.json"))
	DirAccess.remove_absolute(_stage)
	_stage = ""
	return false
