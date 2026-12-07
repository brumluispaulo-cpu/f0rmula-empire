extends "res://tests/experiments/circuit_designer/designer.gd"
## Exercita o mesmo callback usado pelo diálogo de importação, em headless.

const Context := preload("res://tests/support/test_context.gd")
const ErrorCapture := preload("res://tests/support/error_capture.gd")


func _start() -> void:
	var capture = ErrorCapture.install()
	super._start()
	var t := Context.new()
	_exercise_import(t)
	var errors: Array = capture.global_errors()
	capture.uninstall()
	for message in t.failures:
		printerr(message)
	for message in errors:
		printerr(message)
	var passed := t.failures.is_empty() and errors.is_empty()
	print("%s importação do designer (%d asserções, %d erros de execução)" % [
		"PASS" if passed else "FAIL", t.assertions, errors.size(),
	])
	quit(0 if passed else 1)


func _exercise_import(t: Context) -> void:
	_file.file_mode = FileDialog.FILE_MODE_OPEN_FILE
	_select_file(ROOT + "circuits/tecnico.json")
	t.eq(_title.text, "Serra do Basalto", "importação válida atualiza o designer")
	if _track == null:
		t.is_true(false, "circuito não carregado")
		return
	var previous := _track
	var path := "user://lab002-import-%d.json" % OS.get_process_id()
	var inputs := [
		'{"name":"A","n\\u0061me":"B"}'.to_utf8_buffer(),
		'{"a":1,}'.to_utf8_buffer(),
		'{"a":1}garbage'.to_utf8_buffer(),
		'{"a":'.to_utf8_buffer(),
		'{"schemaVersion":1}'.to_utf8_buffer(),
	]
	# Prefixo/sufixo válidos com bytes UTF-8 inválidos dentro de strings.
	for corrupt in [[0xc0, 0xaf], [0xed, 0xa0, 0x80], [0xf4, 0x90, 0x80, 0x80], [0xe2, 0x82]]:
		var bytes := '{"a":"'.to_utf8_buffer()
		bytes.append_array(PackedByteArray(corrupt))
		bytes.append_array('"}'.to_utf8_buffer())
		inputs.append(bytes)
	var with_nul := previous.json_text().to_utf8_buffer()
	with_nul.append(0)
	with_nul.append_array("garbage".to_utf8_buffer())
	inputs.append(with_nul)
	for i in range(inputs.size()):
		var file := FileAccess.open(path, FileAccess.WRITE)
		t.is_true(file != null, "cria fixture temporário")
		if file == null:
			return
		file.store_buffer(inputs[i])
		file.close()
		if i >= 5 and i < inputs.size() - 1:
			var error := Geometry.load_json(path)
			t.fails(error, Result.INVALID_ARGUMENT, "rejeita UTF-8 inválido")
			t.eq(error.context.get("reason"), "arquivo deve usar UTF-8 válido", "erro de codificação explícito")
		_select_file(path)
		t.is_true(_track == previous, "falha preserva o circuito ativo")
		t.eq(_title.text, "Serra do Basalto", "falha preserva o título exibido")
		t.is_true(_status.text != "Geometria validada", "falha informa o erro")
	DirAccess.remove_absolute(path)
	_select_file(ROOT + "circuits/misto.json")
	t.eq(_title.text, "Vale das Brisas", "nova importação válida após as falhas")
