extends RefCounted
## Fachada dos nomes do catálogo (DEV-027A §4.4): guarda a resposta de
## `career:get_catalog_names` da sessão aberta e devolve o nome no idioma atual.
## Trocar de idioma não repete a consulta; trocar de sessão, sim.
## Código sem nome vira NO_NAME, nunca o código, e fica em `missing()`, que o
## teste de cada tela exige vazio.

const Query := preload("res://core/contracts/query.gd")
const Result := preload("res://core/contracts/result.gd")
const H := preload("res://core/application/career/career_handlers.gd")
const Locale := preload("res://ui/screens/ui_locale.gd")

const NO_NAME := "—"

var _session: WeakRef = null  # não prolonga a vida da sessão trocada
var _names: Dictionary = {}
var _missing: Dictionary = {}


## Passa a responder pela sessão dada. Devolve false se a consulta falhar: nenhum
## nome da sessão anterior fica valendo, e a próxima chamada tenta de novo.
func use(session: RefCounted) -> bool:
	if session != null and _session != null and _session.get_ref() == session:
		return true
	_session = null
	_names = {}
	if session == null:
		return false
	var r: Result = session.query(Query.create(H.QRY_GET_CATALOG_NAMES).value)
	if not r.is_ok:
		return false
	_names = r.value["names"]
	_session = weakref(session)
	return true


func name_of(code: String) -> String:
	var text := Locale.catalog_name(_names.get(code, {}))
	if text.is_empty():
		_missing[code] = true
		return NO_NAME
	return text


## Códigos pedidos que não tinham nome, sem repetição e em ordem.
func missing() -> Array:
	var codes := _missing.keys()
	codes.sort()
	return codes
