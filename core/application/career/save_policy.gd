extends RefCounted
## Política de momento seguro para salvar (DEV-008 §2). Pura: decide a
## partir de um contexto explícito; não grava nada.
##
## Salvamento MANUAL: só em gerenciamento (fora de sessão esportiva ativa —
## pausar uma sessão não a torna segura) e com a sessão de carreira não
## bloqueada. Contexto:
##   {sessionBlocked: bool, sportingSessionActive: bool, paused: bool}
##
## Salvamento AUTOMÁTICO: somente depois de um resultado de corrida
## confirmado, com as consequências já aplicadas atomicamente, e uma única
## vez por evento. Evento:
##   {kind: "race_result_confirmed", eventId: String, consequencesApplied: bool}
## Nesta entrega não existem corridas: o app nunca chama `autosave_due`;
## a política é exercitada por fixtures (T05). Não há salvamento no boot,
## criação, edição, navegação, pausa, segundo plano ou fechamento.

const Result := preload("res://core/contracts/result.gd")

const AUTOSAVE_EVENT := "race_result_confirmed"


static func manual_allowed(context: Dictionary) -> Result:
	if context.get("sessionBlocked", true) != false:
		return _no("session_blocked")
	if context.get("sportingSessionActive", true) != false:
		return _no("sporting_session_active")
	if context.get("paused", false) != false:
		return _no("sporting_session_paused")
	return Result.success(null)


## true só para um evento confirmado, com consequências aplicadas e ainda
## não salvo (`last_event_id` é o último evento que gerou salvamento).
static func autosave_due(event: Dictionary, last_event_id: Variant) -> bool:
	if event.get("kind") != AUTOSAVE_EVENT or event.get("consequencesApplied") != true:
		return false
	var id: Variant = event.get("eventId")
	return typeof(id) == TYPE_STRING and not (id as String).is_empty() and id != last_event_id


static func _no(reason: String) -> Result:
	return Result.failure(Result.INVALID_STATE, {"reason": reason})
