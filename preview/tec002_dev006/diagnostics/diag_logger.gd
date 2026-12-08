extends Logger
## TEC-002.1 — captura de erros, avisos e exceções do motor e do GDScript para
## o diagnóstico local (só na prévia). Registrado com OS.add_logger.
##
## Chamado por várias threads (documentação do Godot 4.7, Logger): usa a mesma
## trava do armazenamento (uma só ordem de travamento, sem impasse); uma chamada
## que ocorra enquanto outra está gravando é descartada e contada, para evitar
## recursão (um erro ao gravar geraria outro registro).
## Limite de MAX_PER_MINUTE registros por minuto; o excedente é só contado.
## Mensagens comuns (print) não são registradas; só as de erro (stderr).
## Nunca grava o texto das mensagens (C01): só categoria (lista fechada),
## caminho de script existente no projeto (fonte do motor vira "[motor]"),
## linha e nome de função só de script confiável.

const MAX_PER_MINUTE := 60
const MAX_FRAMES := 8
const TYPE_NAMES := ["erro", "aviso", "script", "shader"]

var store = null    # diag_store.gd
var privacy = null  # diag_privacy.gd
var suppressed := 0
var dropped_reentrant := 0

var _mutex := Mutex.new()
var _busy := false
var _window_start_ms := 0
var _window_count := 0


func setup(diag_store, diag_privacy) -> void:
	# Chamado antes de OS.add_logger: ainda não há chamadas concorrentes.
	_mutex = diag_store.lock_object()
	store = diag_store
	privacy = diag_privacy


func _log_error(function: String, file: String, line: int, code: String, rationale: String,
		_editor_notify: bool, error_type: int, script_backtraces: Array[ScriptBacktrace]) -> void:
	if not _enter():
		return
	var stack: Array = []
	for bt in script_backtraces:
		if bt == null:
			continue
		for i in mini(bt.get_frame_count(), MAX_FRAMES):
			var frame_path: String = privacy.safe_path(bt.get_frame_file(i))
			stack.append({"arquivo": frame_path, "linha": bt.get_frame_line(i),
					"funcao": privacy.safe_ident(bt.get_frame_function(i), frame_path)})
	var kind := "excecao" if error_type == ERROR_TYPE_SCRIPT else ("aviso" if error_type == ERROR_TYPE_WARNING else "erro")
	var path: String = privacy.safe_path(file)
	# Lista fechada: categoria, caminho validado, linha e função; nunca o texto.
	store.append(kind, {"origem": TYPE_NAMES[clampi(error_type, 0, 3)], "categoria": privacy.engine_category(code + " " + rationale),
			"funcao": privacy.safe_ident(function, path), "arquivo": path, "linha": line,
			"caracteres": code.length() + rationale.length(), "pilha": stack})
	_leave()


func _log_message(message: String, error: bool) -> void:
	if not error or not _enter():
		return
	store.append("mensagem_erro", {"categoria": privacy.engine_category(message), "caracteres": message.length()})
	_leave()


func _enter() -> bool:
	_mutex.lock()
	if store == null or privacy == null:
		_mutex.unlock()
		return false
	if _busy:
		dropped_reentrant += 1
		_mutex.unlock()
		return false
	var now := Time.get_ticks_msec()
	if now - _window_start_ms >= 60000:
		if suppressed > 0 and _window_count >= MAX_PER_MINUTE:
			_busy = true
			store.append("registros_suprimidos", {"quantidade": suppressed, "limite_por_minuto": MAX_PER_MINUTE})
			_busy = false
			suppressed = 0
		_window_start_ms = now
		_window_count = 0
	if _window_count >= MAX_PER_MINUTE:
		suppressed += 1
		_mutex.unlock()
		return false
	_window_count += 1
	_busy = true
	return true  # o Mutex segue travado até _leave


func _leave() -> void:
	_busy = false
	_mutex.unlock()
