extends RefCounted
## Coordenação de salvamentos do controlador raiz (DEV-008 §§1–2). Fica na
## composição (arquivo exato autorizado): conhece o serviço de slots da
## persistência e a sessão viva, mas não navega nem monta telas.
##
## - Vínculo da sessão: slot reservado só em memória ao criar; snapshot e
##   ValidatedSnapshot do último salvamento/carregamento para o estado "alterações
##   não salvas" (comparação exata do snapshot lógico; navegar não suja).
## - Salvar: política de momento seguro (SavePolicy) + captura da sessão +
##   gravação transacional; reentrância recusada; falha preserva o último
##   salvamento íntegro e fica visível no estado.
##   Captura e gravação usam o mesmo ValidatedSnapshot: uma validação só.
## - Cartões dos slots e resumos: derivados de snapshots validados, nunca de
##   metadados soltos.
## - Slot com cópia de outra versão ou carreira em mais de um slot (DEV-026A §4.8):
##   avisos antes de abrir e troca para um slot vazio; quem decide é o serviço.
## Sem armazenamento (`store == null`), tudo fica indisponível e o app segue
## o comportamento do DEV-007 (carreira só em memória).

const Result := preload("res://core/contracts/result.gd")
const SavePolicy := preload("res://core/application/career/save_policy.gd")
const ValidatedSnapshot := preload("res://core/domain/career/validated_snapshot.gd")
const ExactCompare := preload("res://core/domain/values/exact_compare.gd")
const Store := preload("res://persistence/saves/local_slot_store.gd")
const Text := preload("res://ui/screens/app_text.gd")

const STATE_STATUS := {"empty": "neutral", "ok": "success", "recoverable": "warning", "incompatible": "warning",
		"corrupt": "critical", "deleting": "warning", "io_error": "critical"}

var store = null
var slot := ""
var saved: ValidatedSnapshot = null
var saved_generation := 0
var last_error := ""
## C02: o rename aconteceu, mas a releitura falhou e a reconciliação não
## confirmou: não se sabe se o novo save está publicado.
var indeterminate := false
## C06: gravação cujo commit não pôde ser confirmado ({snapshot, generation}).
## Mantida até reconciliação comprovada, gravação confirmada ou novo vínculo.
var _pending := {}
## C03: carregado de um snapshot convertido só em memória; nada gravado.
## DEV-011: vale para schema, versão de catálogo ou seção de módulo.
var migrated := false
var _saving := false
## Última prova de que a sessão é igual a `saved` (PERF-025): {session: WeakRef,
## saved}. Vale enquanto nenhum comando for confirmado nela (is_dirty).
var _proof := {}


func _init(slot_store = null) -> void:
	store = slot_store


func available() -> bool:
	return store != null


func bind_new(slot_id: String) -> void:
	slot = slot_id
	saved = null
	saved_generation = 0
	last_error = ""
	_clear_pending()
	migrated = false


## `validated` = o que a carga validou, na versão atual; `session`, se dada, foi
## aberta sobre ele e portanto é igual a ele, sem capturar nem comparar. Para um arquivo convertido, a comparação de "alterações não salvas" usa o convertido, e
## o estado diz que a versão anterior foi convertida só em memória; nada é
## gravado até o jogador salvar (C03).
func bind_loaded(slot_id: String, envelope: Dictionary, generation: int, validated: ValidatedSnapshot, session = null) -> void:
	slot = slot_id
	saved = validated
	saved_generation = generation
	last_error = ""
	_clear_pending()  # vínculo novo com o que está de fato no disco
	migrated = was_converted(envelope, validated.envelope())
	if session != null:
		_prove(session)


## Houve conversão na carga? Compara só os eixos de versão: schema, catálogo
## corrente e seções (versão ou presença). Ordem de chaves não conta.
static func was_converted(envelope: Dictionary, normalized: Dictionary) -> bool:
	return not ExactCompare.equals(_version_axes(envelope), _version_axes(normalized))


static func _version_axes(snapshot: Dictionary) -> Dictionary:
	var payload: Dictionary = snapshot.get("payload", {})
	var sections := {}
	for id: String in payload.get("modules", {}):
		sections[id] = payload["modules"][id].get("sectionVersion")
	return {"schema": snapshot.get("schemaVersion"), "catalog": (payload.get("state", {}) as Dictionary).get("catalogVersion"),
			"sections": sections}


func clear() -> void:
	bind_new("")


func binding() -> Dictionary:
	return {"slot": slot, "saved": saved, "gen": saved_generation, "error": last_error, "ind": indeterminate,
			"mig": migrated, "pending": _pending.duplicate()}


func restore_binding(b: Dictionary) -> void:
	slot = b["slot"]
	saved = b["saved"]
	saved_generation = b["gen"]
	last_error = b["error"]
	indeterminate = b["ind"]
	migrated = b["mig"]
	_pending = b.get("pending", {})


func known_ids() -> Array:
	return store.known_career_ids() if store != null else []


## Progresso que se perderia ao descartar a sessão. Sem armazenamento,
## toda sessão conta como não salva (comportamento do DEV-007).
func is_dirty(session) -> bool:
	if session == null:
		return false
	if store == null or saved == null:
		return true
	if indeterminate:
		return true  # R-DEV008-02: incerteza exige confirmação mesmo com snapshot igual
	if session.is_blocked() or session.last_sequence() != saved.confirmed_sequence():
		return true  # a sequência faz parte do snapshot
	if _is_proven(session):
		return false
	var cap: Result = session.capture_snapshot()
	if not cap.is_ok or not ExactCompare.equals(cap.value, saved.envelope()):
		return true
	_prove(session)
	return false


## O estado confirmado de uma sessão só muda com a sequência. Sequência igual não
## basta entre sessões: duas cópias da mesma carreira podem ter seguido caminhos
## diferentes com o mesmo número de comandos.
func _is_proven(session) -> bool:
	return not _proof.is_empty() and _proof["session"].get_ref() == session and is_same(_proof["saved"], saved)


func _prove(session) -> void:
	_proof = {"session": weakref(session), "saved": saved}


## {visible, text, canSave, state, savedOn} para as telas de criação e Início. `state`
## (DEV-030A §4.8), do mais forte ao mais fraco: unavailable, blocked, uncertain, failed,
## never, dirty, migrated, clean. `savedOn`: data do jogo no último save confirmado, ou null.
func status(session) -> Dictionary:
	if session == null:
		return {"visible": false}
	if store == null or slot.is_empty():
		return {"visible": true, "text": Text.t("save.unavailable"), "canSave": false, "storage": false, "state": "unavailable", "savedOn": null}
	var n := Store.slot_index(slot)
	var policy := SavePolicy.manual_allowed(_context(session))
	var state: String
	var text: String
	if indeterminate:
		state = "uncertain"
		text = Text.t("save.indeterminate")
	elif not last_error.is_empty():
		state = "failed"
		text = Text.t("save.failed") % Text.reason(last_error)
	elif saved == null:
		state = "never"
		text = Text.t("save.never") % n
	elif is_dirty(session):
		state = "dirty"
		text = Text.t("save.dirty") % n
	elif migrated:
		state = "migrated"
		text = Text.t("save.migrated") % n
	else:
		state = "clean"
		text = Text.t("save.clean") % [n, saved_generation]
	if not policy.is_ok:
		state = "blocked"
		text = Text.t("save.blocked") % Text.reason(policy.context["reason"])
	return {"visible": true, "text": text, "canSave": policy.is_ok and not _saving, "state": state, "savedOn": _saved_on()}


func _saved_on() -> Variant:
	if saved == null:
		return null
	var at := saved.summary()
	return {"season": at["season"], "month": at["month"], "day": at["day"]}


## Salvamento manual. Falha: o último salvamento íntegro continua. `target`: outro
## slot, vazio, que o jogador aceitou (free_slot); gravado, a sessão passa a ser dele.
func save(session, target: String = "") -> Result:
	if store == null or slot.is_empty() or session == null:
		return Result.failure(Result.INVALID_STATE, {"reason": "no_slot"})
	if _saving:
		return Result.failure(Result.INVALID_STATE, {"reason": "save_in_progress"})
	var policy := SavePolicy.manual_allowed(_context(session))
	if not policy.is_ok:
		return policy
	_saving = true
	if indeterminate:
		_resolve_pending()  # C06: confirma a gravação incerta antes de seguir
	var cap: Result = session.capture_validated()
	var r: Result = cap
	var to := slot if target.is_empty() else target
	if cap.is_ok:
		r = store.write_snapshot(to, cap.value, "" if saved == null else slot)
	_saving = false
	if r.is_ok or r.context.get("indeterminate") == true:
		slot = to
	if not r.is_ok and r.context.get("indeterminate") == true:
		_pending = {"snapshot": cap.value, "generation": r.context.get("generation")}
		r = _reconcile(cap.value, r)
		if not r.is_ok:
			indeterminate = true
	if r.is_ok:
		saved = cap.value
		saved_generation = r.value["generation"]
		last_error = ""
		migrated = false
		_prove(session)
		_clear_pending()  # gravação confirmada: a incerteza anterior foi superada
	else:
		# Falha antes do commit não resolve uma incerteza anterior (C06).
		last_error = str(r.context.get("reason", "erro"))
	return r


## Tenta confirmar a gravação pendente relendo o slot. Só a prova (mesma
## geração e igualdade exata) encerra o estado indeterminado.
func _resolve_pending() -> void:
	if _pending.is_empty():
		return
	var ok := _reconcile(_pending["snapshot"], Result.failure(Result.INTERNAL_ERROR,
			{"reason": "commit_unverified", "indeterminate": true, "generation": _pending["generation"]}))
	if ok.is_ok:
		saved = _pending["snapshot"]
		saved_generation = ok.value["generation"]
		_clear_pending()


func _clear_pending() -> void:
	indeterminate = false
	_pending = {}


## C02: após `commit_unverified`, relê o slot. Se a cópia principal é
## exatamente o que se gravou, o salvamento está confirmado; senão o
## resultado continua indeterminado (sem prometer que não foi publicado).
func _reconcile(snapshot: ValidatedSnapshot, failed: Result) -> Result:
	var again: Result = store.load_slot(slot, 0, true)
	if again.is_ok and again.value["generation"] == failed.context.get("generation") \
			and ExactCompare.equals(again.value["envelope"], snapshot.envelope()):
		return Result.success({"generation": again.value["generation"], "commit": again.value["commit"]})
	return failed


## Slot vazio que pode receber a sessão quando o dela tem uma cópia de outra versão;
## "" se não é o caso, se não há vazio, ou se a carreira está em outro slot que ainda
## recebe gravações (a sessão não teria onde ser salva).
func free_slot() -> String:
	if store == null or slot.is_empty():
		return ""
	var infos: Array = store.list_slots()
	var mine: Dictionary = infos[Store.slot_index(slot) - 1]
	if not mine["locked"] or infos.any(func(i: Dictionary) -> bool:
			return saved != null and i["slot"] != slot and not i["locked"] and i["careerId"] == saved.career_id()):
		return ""
	for info: Dictionary in infos:
		if info["state"] == "empty":
			return info["slot"]
	return ""


## O slot como na listagem, com `sharedWith`; {} se não existe.
func slot_info(slot_id: String) -> Dictionary:
	var n := Store.slot_index(slot_id)
	return store.list_slots()[n - 1] if store != null and n > 0 else {}


## O que o jogador precisa saber antes de abrir o slot (DEV-026A §4.8); [] se nada.
func load_notices(info: Dictionary) -> Array:
	var others: Array = info["sharedWith"]
	if info["locked"]:
		return [Text.t("slots.locked_load") if others.is_empty() else Text.t("slots.locked_unsavable") % _numbers(others)]
	if others.is_empty():
		return []
	var lines: Array = [Text.t("slots.shared_choice")]
	for one: Dictionary in [info] + others.map(slot_info):
		var summary: Array = summary_lines(one["summary"])
		lines.append(Text.t("slots.shared_line") % [Store.slot_index(one["slot"]), summary[-1] if not summary.is_empty() else "—",
				one["loadCommit"]])
	return ["\n".join(lines)]


static func _numbers(slots: Array) -> String:
	return ", ".join(slots.map(func(id: String) -> String: return str(Store.slot_index(id))))


func _context(session) -> Dictionary:
	# Corridas ainda não existem: nenhuma sessão esportiva ativa ou pausada.
	return {"sessionBlocked": session.is_blocked(), "sportingSessionActive": false, "paused": false}


## Cartões da tela de slots e mensagem geral.
func slot_cards(mode: String, session) -> Dictionary:
	var cards: Array = []
	var empty := 0
	for info: Dictionary in store.list_slots():
		if info["state"] == "empty":
			empty += 1
		cards.append(_card(info, mode, session))
	var message := Text.t("slots.all_full") if mode == "new" and empty == 0 else ""
	return {"cards": cards, "message": message}


func _card(info: Dictionary, mode: String, session) -> Dictionary:
	var n := Store.slot_index(info["slot"])
	var lines: Array = []
	lines.append_array(summary_lines(info["summary"]))
	var newest: bool = info["state"] == "ok" or (info["locked"] and info["newestLoads"])
	if info["loadGeneration"] > 0 and newest:
		lines.append(Text.t("slots.copy") % info["loadGeneration"])
	if info["olderValid"] and not newest:
		lines.append(Text.t("slots.older_copy") % info["loadGeneration"])
	if info["locked"]:
		lines.append(Text.t("slots.locked"))
	if not (info["sharedWith"] as Array).is_empty():
		lines.append(Text.t("slots.shared") % _numbers(info["sharedWith"]))
	if info["slot"] == slot and session != null:
		lines.append(Text.t("slots.in_use_dirty") if is_dirty(session) else Text.t("slots.in_use"))
	return {"slot": info["slot"], "number": n, "stateText": Text.t("slots.state_" + (info["state"] if info["state"] == "ok" or not newest else "locked")),
			"stateStatus": STATE_STATUS.get(info["state"], "neutral"), "lines": lines,
			"actions": _actions(info, mode)}


func _actions(info: Dictionary, mode: String) -> Array:
	var out: Array = []
	var gen: int = info["loadGeneration"]
	match info["state"]:
		"empty":
			if mode == "new":
				out.append({"id": "use", "label": Text.t("slots.use")})
		"ok":
			if mode == "load":
				out.append({"id": "load", "label": Text.t("slots.load")})
		"recoverable":
			if mode == "load":
				out.append({"id": "recover", "label": Text.t("slots.recover") % gen})
		"incompatible":
			if mode == "load" and info["newestLoads"]:
				out.append({"id": "load", "label": Text.t("slots.load")})
			elif mode == "load" and info["olderValid"]:
				out.append({"id": "load_older", "label": Text.t("slots.load_older") % gen})
	if info["state"] == "deleting":
		out.append({"id": "delete", "label": Text.t("slots.finish_delete"), "critical": true})
	elif info["state"] != "empty":
		out.append({"id": "delete", "label": Text.t("slots.delete"), "critical": true})
	return out


## Linhas do cartão a partir do resumo compacto do slot (C05: DTO, sem
## sessão retida). Resumo vazio ou inválido: nenhuma linha.
static func summary_lines(summary: Variant) -> Array:
	if typeof(summary) != TYPE_DICTIONARY or (summary as Dictionary).is_empty():
		return []
	var d: Dictionary = summary
	var date := Text.t("home.date") % [d["season"], d["day"], d["month"]]
	var where := "%s • %s · %s" % [Text.t("modality." + d["modality"]), Text.catalog_name(d, "category"), date]
	if d["phase"] == "team_created":
		return [d["name"], Text.t("slots.phase_created"), where]
	return [d["name"] if d["name"] != null else Text.t("slots.draft_unnamed"), Text.t("slots.phase_draft"), where]


## Alvo de "Continuar" (C02): {state: none | uncertain | found, info}.
func last_info() -> Dictionary:
	return store.continue_target() if store != null else {"state": "none"}
