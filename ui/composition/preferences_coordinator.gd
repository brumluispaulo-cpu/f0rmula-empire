extends RefCounted
## Preferências do aplicativo na composição (DEV-009 §1–2). Guarda as
## preferências EFETIVAS (`confirmed`) e a situação do arquivo; a tela de
## Configurações só edita um rascunho e pede "Aplicar".
##
## Semântica de Aplicar:
## - sucesso: gravado e conferido; passa a valer.
## - falha antes do commit: nada muda (valem as anteriores); o rascunho fica
##   na tela para tentar de novo.
## - indeterminado (`commit_unverified`): relê o arquivo; se ele confere, é
##   sucesso. Senão as novas preferências passam a valer na sessão, com o
##   aviso de que a gravação não foi confirmada (Aplicar de novo resolve).
## - sem armazenamento: só `apply_temporary`, com aviso explícito de que
##   valem até fechar o aplicativo e não foram gravadas.
## - arquivo atual inválido ou de versão desconhecida: gravar exige
##   confirmação (`replace_invalid`); ele é guardado, nunca apagado.
## - releitura sem acesso (A01): a última classificação comprovada do arquivo
##   continua valendo (aviso e confirmação), e a falha de leitura é sinalizada
##   à parte (`read_failed`).
## Preferências nunca gravam, carregam nem alteram carreira ou salvamento.

const Result := preload("res://core/contracts/result.gd")
const Prefs := preload("res://core/contracts/preferences.gd")

var store  # PreferencesStore ou null (sem armazenamento)
var confirmed: Dictionary = Prefs.defaults()
## ok | missing | recovered | corrupt | unknown_version | io_error | unavailable
var file_state := "unavailable"
var last_error := ""
var indeterminate := false
var temporary := false
var _current_kind := "missing"
## A01: a última releitura falhou por acesso; `file_state` e `_current_kind`
## guardam a última classificação comprovada.
var read_failed := false
## Preferências que a classificação do arquivo põe em vigor (padrões, as
## anteriores recuperadas ou as gravadas). Os avisos só dizem "valem os
## padrões/as anteriores" quando as efetivas são exatamente estas.
var _file_prefs: Dictionary = Prefs.defaults()
## Preferências da gravação incerta ainda não comprovada (C02).
var _pending: Dictionary = {}


func _init(pref_store = null) -> void:
	store = pref_store


## Lê o arquivo na abertura do aplicativo. Nunca grava.
func startup() -> Dictionary:
	if store == null:
		file_state = "unavailable"
		confirmed = Prefs.defaults()
		return confirmed.duplicate()
	var r: Dictionary = store.load_prefs()
	file_state = r["state"]
	_current_kind = r["currentKind"]
	read_failed = false
	confirmed = (r["prefs"] as Dictionary).duplicate()
	_file_prefs = confirmed.duplicate()
	return confirmed.duplicate()


func available() -> bool:
	return store != null


## Gravar substituiria um arquivo atual inválido ou de versão desconhecida.
func needs_replace_confirmation() -> bool:
	return store != null and _current_kind in ["corrupt", "unknown_version"]


func apply(draft: Dictionary, replace_invalid: bool = false) -> Result:
	var v := Prefs.validate(draft)
	if not v.is_ok:
		return v
	if store == null:
		return Result.failure(Result.INVALID_STATE, {"reason": "storage_unavailable", "indeterminate": false})
	if indeterminate:
		_reconcile_pending()  # C02: tenta comprovar a gravação incerta anterior
	if needs_replace_confirmation() and not replace_invalid:
		return Result.failure(Result.INVALID_STATE, {"reason": "invalid_file_present", "indeterminate": false})
	var r: Result = store.save_prefs(v.value, replace_invalid)
	if not r.is_ok and r.context.get("indeterminate") == true:
		var check: Dictionary = store.load_prefs()
		if check["state"] == "ok" and Prefs.equals(check["prefs"], v.value):
			r = Result.success(v.value)  # releitura comprovou o commit
	if r.is_ok:
		confirmed = v.value
		file_state = "ok"
		_current_kind = "ok"
		last_error = ""
		indeterminate = false
		_pending = {}
		temporary = false
		read_failed = false
		_file_prefs = v.value.duplicate()
		return Result.success(confirmed.duplicate())
	last_error = str(r.context.get("reason", ""))
	if r.context.get("indeterminate") == true:
		confirmed = v.value  # pode ter sido publicado: vale na sessão, sem prometer gravação
		indeterminate = true
		_pending = v.value.duplicate()
		temporary = false
	else:
		# C02: falha ANTES do commit desta tentativa. As preferências efetivas e
		# uma incerteza anterior ficam como estavam; só a situação do arquivo é
		# relida (C01/C03: nunca confirmação obsoleta).
		_refresh_file_state()
	return r


## Gravação incerta anterior: a releitura do arquivo a comprova ou não.
func _reconcile_pending() -> void:
	if _pending.is_empty():
		return
	var check: Dictionary = store.load_prefs()
	if check["state"] == "ok" and Prefs.equals(check["prefs"], _pending):
		_file_prefs = _pending.duplicate()
		indeterminate = false
		_pending = {}
		file_state = "ok"
		_current_kind = "ok"
		read_failed = false


## Relê só a situação do arquivo (estado e tipo do atual), sem trocar as
## preferências efetivas. A01: uma releitura inconclusiva (sem acesso) não
## apaga a última classificação comprovada; só marca `read_failed`.
func _refresh_file_state() -> void:
	var r: Dictionary = store.load_prefs()
	if r["state"] == "io_error" and file_state != "io_error":
		read_failed = true
		return
	file_state = r["state"]
	_current_kind = r["currentKind"]
	read_failed = false
	_file_prefs = (r["prefs"] as Dictionary).duplicate()


## C03: depois de uma falha de acesso ao armazenamento, o jogador pode aplicar
## só nesta sessão (com confirmação). Não vale para recusas que pedem outra
## decisão (arquivo inválido sem confirmação, cópias guardadas cheias).
func offers_temporary() -> bool:
	if store == null:
		return true
	return not last_error.is_empty() and not last_error in ["invalid_file_present", "rejected_full"]


## Sem armazenamento (ou após falha de acesso): vale só nesta sessão. Não
## apaga avisos de arquivo nem uma incerteza anterior.
func apply_temporary(draft: Dictionary) -> Result:
	var v := Prefs.validate(draft)
	if not v.is_ok:
		return v
	confirmed = v.value
	temporary = true
	last_error = ""
	return Result.success(confirmed.duplicate())


## Situação para a tela: [{key, level}] na ordem de importância. A falha da
## última tentativa vem à parte (`last_error`).
func status_entries() -> Array:
	var out: Array = []
	if indeterminate:
		out.append({"key": "settings.state_indeterminate", "level": "warning"})
	if temporary:
		out.append({"key": "settings.state_temporary" + ("_retry" if store != null else ""), "level": "warning"})
	match file_state:
		"ok":
			if not temporary and not indeterminate:
				out.append({"key": "settings.state_saved", "level": "success"})
		"missing":
			if not temporary:
				out.append({"key": "settings.state_defaults", "level": "neutral"})
		"recovered", "corrupt", "unknown_version", "io_error", "preserved":
			# A01: o texto só afirma quais valores valem quando é verdade.
			var in_force := not temporary and Prefs.equals(confirmed, _file_prefs)
			out.append({"key": "settings.file_" + file_state + ("" if in_force else "_kept"), "level": "warning"})
		_:
			out.append({"key": "settings.storage_unavailable", "level": "warning"})
	if read_failed:
		out.append({"key": "settings.file_read_failed", "level": "warning"})
	return out


## A02: "Aplicar" fica ativo sem alterações quando as preferências efetivas
## ainda não estão comprovadamente gravadas e há armazenamento para tentar.
func can_reapply() -> bool:
	return indeterminate or (temporary and store != null)
