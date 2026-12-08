extends RefCounted
## TEC-002.1 — armazenamento local do diagnóstico (só na prévia).
##
## Eventos em JSON Lines, um por linha, gravados e descarregados (flush) a
## cada evento: o que já foi registrado sobrevive a um fechamento inesperado.
## Uma linha cortada por queda do processo é ignorada na leitura e contada.
## Limites: arquivos de até `max_file_bytes`, no máximo `max_files` arquivos
## (os mais antigos são apagados), linha de até MAX_LINE_BYTES. Fica na pasta
## interna e privada do app (user://); nada sai do aparelho sem ação manual.
## `estado.json` guarda o contador de aberturas e se a última terminou de
## forma limpa, para detectar fechamento inesperado na abertura seguinte.
## Seguro para várias threads (Mutex recursivo do Godot).
##
## Esquema (C04): pasta própria por versão do esquema e campo "esquema" em
## cada linha e no estado. Registros de versões anteriores (gravados antes das
## listas fechadas) NUNCA são lidos nem exportados: ficam fora da pasta atual,
## são só contados e são apagados pela limpeza.

const SCHEMA := 2
const DEFAULT_DIR := "user://tec002_diagnostico_v2"
## Pastas de esquemas anteriores (TEC-002.1 até a rodada 1 da auditoria).
const LEGACY_DIRS: Array[String] = ["user://tec002_diagnostico"]
const MAX_FILE_BYTES := 256 * 1024
const MAX_FILES := 4
const MAX_LINE_BYTES := 2048
const STATE_FILE := "estado.json"
const EVENT_PREFIX := "eventos-"
const EVENT_SUFFIX := ".jsonl"
const EXPORT_DIR := "exportacao"
## Sufixo do ZIP em montagem; nunca é listado como relatório válido.
const PARTIAL_SUFFIX := ".parcial"

var dir := ""
var enabled := false
var max_file_bytes := MAX_FILE_BYTES
var max_files := MAX_FILES
## Número desta abertura do app (1, 2, ...), persistido em estado.json.
var launch_number := 0
## Como terminou a abertura anterior: {} se não houve; senão
## {"abertura": n, "encerramento_limpo": bool, "ultimo_ciclo": "...", "utc": "..."}.
var previous_launch: Dictionary = {}
var error := ""
var legacy_dirs: Array[String] = LEGACY_DIRS.duplicate()
## Linhas da pasta atual sem o esquema atual: ignoradas e só contadas.
var foreign_lines := 0

var _file: FileAccess = null
var _file_index := 0
var _seq := 0
var _mutex := Mutex.new()
var _writing := false
## Gravações aninhadas descartadas (um erro do motor durante uma gravação).
var dropped_nested := 0
## Falha ao gravar estado.json (o registro de eventos segue; ver status).
var state_error := ""


## Trava única do diagnóstico, compartilhada com o logger: uma só ordem de
## travamento entre threads, sem risco de impasse (deadlock).
func lock_object() -> Mutex:
	return _mutex


func open(path: String = DEFAULT_DIR) -> bool:
	dir = path
	if DirAccess.make_dir_recursive_absolute(dir) != OK:
		error = "não foi possível criar %s" % dir
		return false
	var state := _read_state()
	if state.has("abertura"):
		previous_launch = {"abertura": int(state.get("abertura", 0)), "encerramento_limpo": bool(state.get("encerramento_limpo", false)),
				"ultimo_ciclo": str(state.get("ultimo_ciclo", "")), "utc": str(state.get("utc", ""))}
	launch_number = int(state.get("abertura", 0)) + 1
	var files := event_files()
	_file_index = 1 if files.is_empty() else _index_of(files[-1])
	if not _open_current():
		return false
	enabled = true
	mark_lifecycle("inicio", false)
	return true


## Grava um evento. Nunca lança erro para o chamador; falhas desligam o registro.
func append(kind: String, data: Dictionary = {}) -> void:
	_mutex.lock()
	if _writing:
		# Erro do motor emitido no meio desta gravação, na mesma thread:
		# gravar agora intercalaria linhas. Só conta.
		dropped_nested += 1
		_mutex.unlock()
		return
	_writing = true
	if enabled:
		_seq += 1
		var ev := {"esquema": SCHEMA, "seq": _seq, "abertura": launch_number, "t_ms": Time.get_ticks_msec(),
				"utc": Time.get_datetime_string_from_system(true), "tipo": kind, "dados": data}
		var line := JSON.stringify(ev)
		if line.to_utf8_buffer().size() > MAX_LINE_BYTES:
			ev["dados"] = {"truncado": true, "bytes_originais": line.to_utf8_buffer().size()}
			line = JSON.stringify(ev)
		if _file.get_length() + line.to_utf8_buffer().size() + 1 > max_file_bytes:
			_rotate()
		if _file != null:
			if _file.store_line(line):  # bool desde o Godot 4.5
				_file.flush()
			else:
				error = "falha ao gravar o registro (armazenamento cheio ou indisponível)"
				enabled = false
	_writing = false
	_mutex.unlock()


## Atualiza estado.json (ciclo de vida e se o encerramento foi limpo).
## Grava num temporário e renomeia: uma queda no meio não corrompe o estado.
func mark_lifecycle(event_name: String, clean_exit: bool) -> void:
	_mutex.lock()
	var path := dir.path_join(STATE_FILE)
	var tmp := path + ".tmp"
	var f := FileAccess.open(tmp, FileAccess.WRITE)
	var ok := f != null and f.store_string(JSON.stringify({"esquema": SCHEMA, "abertura": launch_number, "encerramento_limpo": clean_exit,
			"ultimo_ciclo": event_name, "utc": Time.get_datetime_string_from_system(true)}))
	if f != null:
		f.flush()
		f.close()
	ok = ok and DirAccess.rename_absolute(tmp, path) == OK
	state_error = "" if ok else "estado.json não gravado (%s)" % event_name
	_mutex.unlock()


func close() -> void:
	_mutex.lock()
	if enabled:
		append("fim", {"motivo": "encerramento normal"})
		mark_lifecycle("fim", true)
		if _file != null:  # a gravação de "fim" pode ter parado o registro (C05)
			_file.close()
		_file = null
		enabled = false
	_mutex.unlock()


## Apaga eventos, exportações (inclusive parciais) e registros de esquemas
## anteriores, e recomeça o registro desta abertura. Devolve true só se tudo
## foi apagado E o registro reabriu; senão false, com o motivo em `error`.
## Com falha de exclusão, não cria arquivo novo acima do limite (C05).
func clear() -> bool:
	_mutex.lock()
	if _file != null:
		_file.close()
		_file = null
	var failed := 0
	for f in event_files() + _export_dir_files():
		if not _remove(f):
			failed += 1
	if not clear_legacy():
		failed += 1
	var left := event_files()
	_file_index = 1 if left.is_empty() else _index_of(left[-1]) + 1
	_seq = 0
	previous_launch = {}
	error = "" if failed == 0 else "%d item(ns) não apagado(s)" % failed
	var reopened := false
	if left.size() >= max_files:
		enabled = false
		error += "; registro parado para não passar do limite"
	elif _open_current():
		enabled = true
		reopened = true
		append("registros_limpos", {"pelo_jogador": true, "falhas": failed})
		mark_lifecycle("registros_limpos", false)
	elif error.is_empty():
		error = "registro não reaberto após a limpeza"
	_mutex.unlock()
	return failed == 0 and reopened


## Bytes de registros de esquemas anteriores ainda no aparelho (não exportados).
func legacy_bytes() -> int:
	var total := 0
	for d in legacy_dirs:
		total += _dir_bytes(d)
	return total


## Apaga as pastas de esquemas anteriores. Verdadeiro se não restou nenhuma.
func clear_legacy() -> bool:
	var ok := true
	for d in legacy_dirs:
		if DirAccess.dir_exists_absolute(d) and not _remove_tree(d):
			ok = false
	return ok


func _dir_bytes(path: String) -> int:
	var d := DirAccess.open(path)
	if d == null:
		return 0
	var total := 0
	for sub in d.get_directories():
		total += _dir_bytes(path.path_join(sub))
	for f in d.get_files():
		var h := FileAccess.open(path.path_join(f), FileAccess.READ)
		if h != null:
			total += h.get_length()
	return total


func _remove_tree(path: String) -> bool:
	var d := DirAccess.open(path)
	if d == null:
		return not DirAccess.dir_exists_absolute(path)
	var ok := true
	for sub in d.get_directories():
		ok = _remove_tree(path.path_join(sub)) and ok
	for f in d.get_files():
		ok = _remove(path.path_join(f)) and ok
	return DirAccess.remove_absolute(path) == OK and ok


## Todos os arquivos da pasta de exportação, inclusive parciais.
func _export_dir_files() -> Array[String]:
	var out: Array[String] = []
	var d := DirAccess.open(dir.path_join(EXPORT_DIR))
	if d != null:
		for f in d.get_files():
			out.append(dir.path_join(EXPORT_DIR).path_join(f))
	return out


## Remoção de arquivo (ponto de substituição nos testes). Verdadeiro se o
## arquivo não existe mais.
func _remove(path: String) -> bool:
	return DirAccess.remove_absolute(path) == OK or not FileAccess.file_exists(path)


func event_files() -> Array[String]:
	var out: Array[String] = []
	var d := DirAccess.open(dir)
	if d == null:
		return out
	for f in d.get_files():
		if f.begins_with(EVENT_PREFIX) and f.ends_with(EVENT_SUFFIX):
			out.append(dir.path_join(f))
	out.sort()
	return out


func export_files() -> Array[String]:
	var out: Array[String] = []
	var d := DirAccess.open(dir.path_join(EXPORT_DIR))
	if d == null:
		return out
	for f in d.get_files():
		if not f.ends_with(PARTIAL_SUFFIX):
			out.append(dir.path_join(EXPORT_DIR).path_join(f))
	out.sort()
	return out


func total_bytes() -> int:
	var total := 0
	for f in event_files():
		var h := FileAccess.open(f, FileAccess.READ)
		if h != null:
			total += h.get_length()
	return total


func capacity_bytes() -> int:
	return max_file_bytes * max_files


## Lê todos os eventos (do mais antigo ao mais novo). Linhas inválidas (por
## exemplo, cortadas por uma queda) são ignoradas e contadas.
func read_events() -> Dictionary:
	_mutex.lock()
	if _file != null:
		_file.flush()
	var events: Array = []
	var corrupted := 0
	var foreign := 0
	for f in event_files():
		var h := FileAccess.open(f, FileAccess.READ)
		if h == null:
			continue
		while not h.eof_reached():
			var line := h.get_line()
			if line.strip_edges().is_empty():
				continue
			var json := JSON.new()  # parse() de instância: linha inválida não gera erro no motor
			if json.parse(line) != OK or typeof(json.data) != TYPE_DICTIONARY:
				corrupted += 1
			elif int((json.data as Dictionary).get("esquema", 0)) != SCHEMA:
				foreign += 1  # linha de outro esquema: nunca lida nem exportada
			else:
				events.append(json.data)
	foreign_lines = foreign
	_mutex.unlock()
	return {"eventos": events, "linhas_invalidas": corrupted, "linhas_de_outro_esquema": foreign}


func _read_state() -> Dictionary:
	var path := dir.path_join(STATE_FILE)
	if not FileAccess.file_exists(path):
		return {}
	var json := JSON.new()
	if json.parse(FileAccess.get_file_as_string(path)) == OK and typeof(json.data) == TYPE_DICTIONARY:
		if int((json.data as Dictionary).get("esquema", 0)) == SCHEMA:
			return json.data
		return {}  # estado de outro esquema: ignorado
	return {"abertura": 0, "encerramento_limpo": false, "ultimo_ciclo": "estado ilegível"}


func _index_of(path: String) -> int:
	return path.get_file().trim_prefix(EVENT_PREFIX).trim_suffix(EVENT_SUFFIX).to_int()


func _current_path() -> String:
	return dir.path_join("%s%06d%s" % [EVENT_PREFIX, _file_index, EVENT_SUFFIX])


func _open_current() -> bool:
	var path := _current_path()
	_file = FileAccess.open(path, FileAccess.READ_WRITE) if FileAccess.file_exists(path) else FileAccess.open(path, FileAccess.WRITE_READ)
	if _file == null:
		error = "não foi possível abrir %s" % path
		enabled = false
		return false
	# Linha cortada por uma queda anterior: termina-a para não colar o próximo evento nela.
	var n := _file.get_length()
	if n > 0:
		_file.seek(n - 1)
		if _file.get_8() != 10:
			_file.seek_end()
			_file.store_8(10)
			_file.flush()
	_file.seek_end()
	return true


func _rotate() -> void:
	_file.close()
	_file = null
	# Abre espaço ANTES de criar o arquivo novo: o limite nunca é ultrapassado.
	var files := event_files()
	while files.size() >= max_files:
		if not _remove(files.pop_front()):
			# Sem apagar o mais antigo, o limite seria ultrapassado: o registro para.
			error = "limite de armazenamento: arquivo antigo não apagado"
			enabled = false
			return
	_file_index += 1
	_open_current()
