extends RefCounted
## Coordenação de salvamentos do controlador raiz (DEV-008 §§1–2). Fica na
## composição (arquivo exato autorizado): conhece o serviço de slots da
## persistência e a sessão viva, mas não navega nem monta telas.
##
## - Vínculo da sessão: slot reservado só em memória ao criar; snapshot e
##   cópia do último salvamento/carregamento para o estado "alterações não
##   salvas" (comparação exata do snapshot lógico; navegar não suja).
## - Salvar: política de momento seguro (SavePolicy) + captura da sessão +
##   gravação transacional; reentrância recusada; falha preserva o último
##   salvamento íntegro e fica visível no estado.
## - Cartões dos slots e resumos: derivados de snapshots validados
##   (restauração completa), nunca de metadados soltos.
## Sem armazenamento (`store == null`), tudo fica indisponível e o app segue
## o comportamento do DEV-007 (carreira só em memória).

const Result := preload("res://core/contracts/result.gd")
const Query := preload("res://core/contracts/query.gd")
const H := preload("res://core/application/career/career_handlers.gd")
const SavePolicy := preload("res://core/application/career/save_policy.gd")
const ExactCompare := preload("res://core/domain/values/exact_compare.gd")
const Store := preload("res://persistence/saves/local_slot_store.gd")
const Text := preload("res://ui/screens/app_text.gd")

const STATE_STATUS := {"empty": "neutral", "ok": "success", "recoverable": "warning", "incompatible": "warning",
		"corrupt": "critical", "deleting": "warning", "io_error": "critical"}

var store = null
var slot := ""
var saved: Variant = null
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
## sequence, saved}. Vale enquanto nenhum comando for confirmado nela.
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


## `normalized` = snapshot da sessão logo após a restauração (versão atual).
## Para um arquivo convertido, a comparação de "alterações não salvas" usa o normalizado, e
## o estado diz que a versão anterior foi convertida só em memória; nada é
## gravado até o jogador salvar (C03).
func bind_loaded(slot_id: String, envelope: Dictionary, generation: int, normalized: Dictionary) -> void:
	slot = slot_id
	saved = normalized.duplicate(true)
	saved_generation = generation
	last_error = ""
	_clear_pending()  # vínculo novo com o que está de fato no disco
	migrated = was_converted(envelope, normalized)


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
			"mig": migrated, "pending": _pending.duplicate(true)}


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
	if session.is_blocked() or session.last_sequence() != saved["payload"]["confirmedSequence"]:
		return true  # a sequência faz parte do snapshot
	if _is_proven(session):
		return false
	var cap: Result = session.capture_snapshot()
	if not cap.is_ok or not ExactCompare.equals(cap.value, saved):
		return true
	_prove(session)
	return false


## O estado confirmado de uma sessão só muda com a sequência. Sequência igual não
## basta entre sessões: duas cópias da mesma carreira podem ter seguido caminhos
## diferentes com o mesmo número de comandos.
func _is_proven(session) -> bool:
	return not _proof.is_empty() and _proof["session"].get_ref() == session and is_same(_proof["saved"], saved) \
			and _proof["sequence"] == session.last_sequence()


func _prove(session) -> void:
	_proof = {"session": weakref(session), "sequence": session.last_sequence(), "saved": saved}


## {visible, text, canSave} para as telas de criação e Início.
func status(session) -> Dictionary:
	if session == null:
		return {"visible": false}
	if store == null or slot.is_empty():
		return {"visible": true, "text": Text.t("save.unavailable"), "canSave": false, "storage": false}
	var n := Store.slot_index(slot)
	var policy := SavePolicy.manual_allowed(_context(session))
	var text: String
	if indeterminate:
		text = Text.t("save.indeterminate")
	elif not last_error.is_empty():
		text = Text.t("save.failed") % Text.reason(last_error)
	elif saved == null:
		text = Text.t("save.never") % n
	elif is_dirty(session):
		text = Text.t("save.dirty") % n
	elif migrated:
		text = Text.t("save.migrated") % n
	else:
		text = Text.t("save.clean") % [n, saved_generation]
	if not policy.is_ok:
		text = Text.t("save.blocked") % Text.reason(policy.context["reason"])
	return {"visible": true, "text": text, "canSave": policy.is_ok and not _saving}


## Salvamento manual. Falha: o último salvamento íntegro continua.
func save(session) -> Result:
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
	var cap: Result = session.capture_snapshot()
	var r: Result = cap
	if cap.is_ok:
		r = store.write_snapshot(slot, cap.value)
	_saving = false
	if not r.is_ok and r.context.get("indeterminate") == true:
		_pending = {"snapshot": (cap.value as Dictionary).duplicate(true), "generation": r.context.get("generation")}
		r = _reconcile(cap.value, r)
		if not r.is_ok:
			indeterminate = true
	if r.is_ok:
		saved = (cap.value as Dictionary).duplicate(true)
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
func _reconcile(snapshot: Dictionary, failed: Result) -> Result:
	var again: Result = store.load_slot(slot)
	if again.is_ok and again.value["generation"] == failed.context.get("generation") \
			and ExactCompare.equals(again.value["envelope"], snapshot):
		return Result.success({"generation": again.value["generation"], "commit": again.value["commit"]})
	return failed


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
	if info["loadGeneration"] > 0 and info["state"] == "ok":
		lines.append(Text.t("slots.copy") % info["loadGeneration"])
	if info["olderValid"]:
		lines.append(Text.t("slots.older_copy") % info["loadGeneration"])
	if info["slot"] == slot and session != null:
		lines.append(Text.t("slots.in_use_dirty") if is_dirty(session) else Text.t("slots.in_use"))
	return {"slot": info["slot"], "number": n, "stateText": Text.t("slots.state_" + info["state"]),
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
			if mode == "load" and info["olderValid"]:
				out.append({"id": "load_older", "label": Text.t("slots.load_older") % gen})
	if info["state"] == "deleting":
		out.append({"id": "delete", "label": Text.t("slots.finish_delete"), "critical": true})
	elif info["state"] != "empty":
		out.append({"id": "delete", "label": Text.t("slots.delete"), "critical": true})
	return out


## Resumo compacto e defensivo de uma sessão validada (C05): nome do
## rascunho ou da equipe, fase, categoria e data; {} se algo falhar. A
## listagem guarda só isto e descarta a sessão.
static func summarize(session: Variant) -> Dictionary:
	if typeof(session) != TYPE_OBJECT or session == null or not session.has_method("query"):
		return {}
	var st: Result = session.query(Query.create(H.QRY_GET_STATE).value)
	if not st.is_ok:
		return {}
	var state: Dictionary = st.value
	var out := {"phase": str(state.get("phase", "")), "season": int(state.get("season", 0)),
			"day": int(state.get("day", 0)), "month": int(state.get("month", 0)), "name": null, "categoryPtBr": "", "categoryEn": ""}
	if out["phase"] == "team_created":
		var o: Result = session.query(Query.create(H.QRY_GET_OVERVIEW).value)
		if not o.is_ok:
			return {}
		out["name"] = str(o.value["team"]["name"])
		out["categoryPtBr"] = str(o.value["category"]["namePtBr"])
		out["categoryEn"] = str(o.value["category"]["nameEn"])
	else:
		var opts: Result = session.query(Query.create(H.QRY_GET_CREATION_OPTIONS).value)
		if opts.is_ok:
			out["categoryPtBr"] = str(opts.value["entryCategory"]["namePtBr"])
			out["categoryEn"] = str(opts.value["entryCategory"]["nameEn"])
		var name: Variant = (state.get("draft", {}) as Dictionary).get("name")
		out["name"] = str(name) if name != null else null
	return out


## Linhas do cartão a partir do resumo compacto do slot (C05: DTO, sem
## sessão retida). Resumo vazio ou inválido: nenhuma linha.
static func summary_lines(summary: Variant) -> Array:
	if typeof(summary) != TYPE_DICTIONARY or (summary as Dictionary).is_empty():
		return []
	var d: Dictionary = summary
	var date := Text.t("home.date") % [d["season"], d["day"], d["month"]]
	if d["phase"] == "team_created":
		return [d["name"], Text.t("slots.phase_created"), "%s · %s" % [Text.catalog_name(d, "category"), date]]
	return [d["name"] if d["name"] != null else Text.t("slots.draft_unnamed"), Text.t("slots.phase_draft"),
			"%s · %s" % [Text.catalog_name(d, "category"), date]]


## Alvo de "Continuar" (C02): {state: none | uncertain | found, info}.
func last_info() -> Dictionary:
	return store.continue_target() if store != null else {"state": "none"}
