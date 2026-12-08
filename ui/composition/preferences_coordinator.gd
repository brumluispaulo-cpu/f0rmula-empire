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
	confirmed = (r["prefs"] as Dictionary).duplicate()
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
		temporary = false
		return Result.success(confirmed.duplicate())
	last_error = str(r.context.get("reason", ""))
	if r.context.get("indeterminate") == true:
		confirmed = v.value  # pode ter sido publicado: vale na sessão, sem prometer gravação
		indeterminate = true
		temporary = false
	return r


## Sem armazenamento: vale só nesta sessão.
func apply_temporary(draft: Dictionary) -> Result:
	var v := Prefs.validate(draft)
	if not v.is_ok:
		return v
	confirmed = v.value
	temporary = true
	last_error = ""
	return Result.success(confirmed.duplicate())


## Chave de texto da situação atual (apresentação na tela).
func status_key() -> String:
	if indeterminate:
		return "settings.state_indeterminate"
	if temporary:
		return "settings.state_temporary"
	match file_state:
		"ok":
			return "settings.state_saved"
		"missing":
			return "settings.state_defaults"
		"recovered", "corrupt", "unknown_version", "io_error":
			return "settings.file_" + file_state
	return "settings.storage_unavailable"
