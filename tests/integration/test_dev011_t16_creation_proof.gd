extends RefCounted
## DEV-011 T16 — A1 e A2: prova da criação, as 16 adulterações da NT (P3),
## custo em bytes, evidências persistidas (B3), origem (B4, R3), categoria (R2)
## e independência das cópias.

const Composition := preload("res://ui/composition/career_composition.gd")
const Result := preload("res://core/contracts/result.gd")
const M := preload("res://tests/fixtures/modules/sample_modules.gd")
const F := preload("res://tests/fixtures/career/career_fixtures.gd")
const Lab := preload("res://tests/fixtures/modules/slot_lab.gd")
const SF := preload("res://tests/fixtures/saves/save_fixture.gd")
const Saves := preload("res://tests/fixtures/modules/legacy_saves.gd")
const Codec := preload("res://persistence/saves/plain_codec.gd")


func _evolved(reg: RefCounted) -> Dictionary:
	var s := M.created(reg)
	M.evolve(s)
	return s.capture_snapshot().value


func _why(r: Result) -> Array:
	return [r.code, r.context.get("reason"), r.context.get("field")]


## As 16 da NT-011-012 §P3 (12 no estado, quatro na prova), sobre um estado
## evoluído em todos os campos e com os cinco responsáveis presentes.
func test_nt_p3_tampering(t) -> void:
	var reg := M.full_registry()
	var good := _evolved(reg)
	t.ok(M.restore(good, reg), "controle")
	var cases := {
		"data antes da criação": func(s, _c) -> void: s["season"] = 0,
		"data inválida": func(s, _c) -> void: s["day"] = 31,
		"reputação 100,1": func(s, _c) -> void: s["reputation"] = 1001,
		"categoria inexistente": func(s, _c) -> void: s["categoryId"] = "category:f9",
		"caixa sem lançamento": func(s, _c) -> void: s["finance"]["cashCents"] += 1,
		"lançamento da abertura": func(s, _c) -> void: s["finance"]["ledger"][0]["amountCents"] += 1,
		"numeração repetida": func(s, _c) -> void: s["finance"]["ledger"][-1]["entry"] = 1,
		"capital recebido": func(s, _c) -> void: s["finance"]["capitalReceivedCents"] += 1,
		"nível 11": func(s, _c) -> void: s["facilities"][0]["level"] = 11,
		"ID repetido": func(s, _c) -> void: s["facilities"][1]["id"] = s["facilities"][0]["id"],
		"obrigatória ausente": func(s, _c) -> void: s["facilities"].remove_at(0),
		"contador regressivo": func(s, _c) -> void: s["nextEntitySequence"] = 2,
		"prova com custo falso": func(_s, c) -> void: c["facilities"][0]["costCents"] += 1,
		"prova com outro investidor": func(_s, c) -> void: c["team"]["initialInvestor"]["capitalCents"] += 1,
		"prova ausente": func(_s, _c) -> void: pass,
		"prova de outra carreira": func(_s, c) -> void: c["careerId"] = "career:outra",
	}
	t.eq(cases.size(), 16, "as 16")
	for name: String in cases:
		var bad := good.duplicate(true)
		cases[name].call(bad["payload"]["state"], bad["payload"]["creation"])
		if name == "prova ausente":
			bad["payload"]["creation"] = null
		t.fails(M.restore(bad, reg), Result.INVALID_STATE, name)


func test_more_tampering(t) -> void:
	var reg := M.full_registry()
	var good := _evolved(reg)
	var today: Dictionary = good["payload"]["state"]
	var cases := {
		"lançamento futuro": func(s: Dictionary) -> void: s["finance"]["ledger"][-1]["season"] += 1,
		"lançamentos fora de ordem": func(s: Dictionary) -> void:
			s["finance"]["ledger"][-1]["day"] = 1,
		"lançamento com chave extra": func(s: Dictionary) -> void: s["finance"]["ledger"][-1]["x"] = 1,
		"referência não alocada": func(s: Dictionary) -> void: s["finance"]["ledger"][-1]["referenceId"] = "facility_instance:999",
		"valor float": func(s: Dictionary) -> void: s["finance"]["ledger"][-1]["amountCents"] = -300.0,
		"soma estoura": func(s: Dictionary) -> void: s["finance"]["ledger"][-1]["amountCents"] = 9223372036854775807,
		"tipo de instalação repetido": func(s: Dictionary) -> void: s["facilities"][-1]["facilityId"] = s["facilities"][0]["facilityId"],
		"ID acima do contador": func(s: Dictionary) -> void: s["facilities"][-1]["id"] = "facility_instance:%d" % s["nextEntitySequence"],
		"ID da abertura em obra nova": func(s: Dictionary) -> void: s["facilities"][-1]["id"] = "facility_instance:1",
		"custo da abertura": func(s: Dictionary) -> void: s["facilities"][0]["costCents"] += 1,
		"aquisição futura": func(s: Dictionary) -> void: s["facilities"][-1]["acquiredSeason"] += 1,
		"nome da equipe": func(s: Dictionary) -> void: s["team"]["name"] = "Outra",
		"rascunho junto": func(s: Dictionary) -> void: s["draft"] = {},
		"reputação float": func(s: Dictionary) -> void: s["reputation"] = 350.0,
	}
	t.is_true(today["finance"]["ledger"][-1]["day"] > 1, "o último lançamento permite recuar o dia")
	for name: String in cases:
		var bad := good.duplicate(true)
		cases[name].call(bad["payload"]["state"])
		t.fails(M.restore(bad, reg), Result.INVALID_STATE, name)
	var draft: Dictionary = F.session().capture_snapshot().value
	draft["payload"]["creation"] = good["payload"]["creation"].duplicate(true)
	t.eq(M.restore(draft).context.get("reason"), "setup_has_creation", "rascunho com prova")


## B3 (a) e (b): campo evoluído exige módulo registrado E seção presente.
func test_evidence_per_field(t) -> void:
	var evolutions := {
		"calendar": ["state.day", func(s: Dictionary) -> void: s["day"] += 1],
		"commercial": ["state.reputation", func(s: Dictionary) -> void: s["reputation"] += 1],
		M.SEASON: ["state.categoryId", func(s: Dictionary) -> void: s["categoryId"] = M.other_category(s["categoryId"])],
		"economy": ["state.finance", func(s: Dictionary) -> void:
			s["finance"]["cashCents"] += 5
			s["finance"]["ledger"].append({"entry": s["finance"]["ledger"].size() + 1, "kind": "synthetic", "referenceId": s["team"]["id"],
					"amountCents": 5, "season": s["season"], "month": s["month"], "day": s["day"]})],
		"facilities": ["state.facilities", func(s: Dictionary) -> void: s["facilities"][0]["level"] = 2],
	}
	for id: String in evolutions:
		var all := M.responsible()
		var without := all.filter(func(d: Dictionary) -> bool: return d["moduleId"] != id)
		if id == "facilities":
			without[0]["subscribes"] = {}  # economy assina evento de facilities
		var complete := M.full_registry()
		var snap: Dictionary = M.created(complete).capture_snapshot().value
		evolutions[id][1].call(snap["payload"]["state"])
		t.eq(snap["payload"]["modules"][id]["data"], {}, "seção vazia")
		t.ok(M.restore(snap, complete), "%s: seção vazia, mas presente e válida" % id)
		var refused := [Result.INVALID_STATE, "change_without_owner", evolutions[id][0]]
		var absent := snap.duplicate(true)
		absent["payload"]["modules"].erase(id)
		t.eq(_why(M.restore(absent, complete)), refused, "%s: registrado, seção ausente" % id)
		t.eq(_why(M.restore(absent, M.registry(without, M.owners()))), refused, "%s: módulo não registrado" % id)


## R4: a seção não é sintetizada para legitimar uma evolução sem explicação.
func test_initial_section_not_called_for_refused_base(t) -> void:
	var calls := [0]
	var counting := func(_view) -> Result:
		calls[0] += 1
		return Result.success({})
	var reg := M.registry([M.calendar(), M.descriptor("commercial", {"initialSection": counting})])
	var snap: Dictionary = M.created(reg).capture_snapshot().value
	snap["payload"]["modules"].erase("commercial")
	calls[0] = 0
	var evolved := snap.duplicate(true)
	evolved["payload"]["state"]["reputation"] += 1
	var bad_proof := snap.duplicate(true)
	bad_proof["payload"]["creation"]["finance"]["cashCents"] += 1
	var origin := snap.duplicate(true)
	origin["payload"]["creation"]["catalogVersion"] = "9.9.9"
	for bad in [evolved, bad_proof, origin]:
		t.is_false(M.restore(bad, reg).is_ok, "recusado")
	t.eq(calls[0], 0, "initialSection não é chamada quando a prova, a base ou a origem são recusadas")
	t.ok(M.restore(snap, reg), "base não evoluída")
	t.eq(calls[0], 1, "chamada uma vez, depois da base validada")


## R2: sem responsável associado, categoria diferente da prova é inválida.
func test_category_change_without_responsible(t) -> void:
	var production_owners := M.registry(M.responsible())
	var snap: Dictionary = M.created(production_owners).capture_snapshot().value
	snap["payload"]["state"]["categoryId"] = M.other_category(snap["payload"]["state"]["categoryId"])
	t.eq(_why(M.restore(snap, production_owners)), [Result.INVALID_STATE, "change_without_owner", "state.categoryId"],
			"associação de produção")
	t.ok(M.restore(snap, M.full_registry()), "controle: associação com responsável fictício")


## B4: origem fora da lista reconhecida (DEV-012: 1.0.0 e as seguintes) é preservada.
func test_unknown_origin_through_slots(t) -> void:
	var good := SF.created_snapshot(9)
	var version: String = good["payload"]["state"]["catalogVersion"]
	for origin in ["9.9.9", "0.9.0", "2.0.1"]:
		var bad := good.duplicate(true)
		bad["payload"]["creation"]["catalogVersion"] = origin
		var lab = Lab.open()
		var got: Dictionary = lab.probe(good, bad)
		t.eq([got["state"], got["reason"], got["write"], got["files_same"]],
				["incompatible", "snapshot_unknown_creation_origin", "slot_incompatible", true], "origem %s preservada" % origin)
		lab.close()
	var both := good.duplicate(true)
	both["payload"]["creation"]["catalogVersion"] = "9.9.9"
	both["payload"]["state"]["catalogVersion"] = "0.9.0"
	t.eq(M.restore(both, M.production()).context.get("reason"), "catalog_version_mismatch", "a versão corrente é resolvida antes da origem")
	var lab = Lab.open()
	t.ok(lab.store.write_snapshot("slot:1", good), "grava")
	var loaded: Result = lab.store.load_slot("slot:1")
	t.ok(lab.store.write_snapshot("slot:1", Composition.open(loaded.value["validated"]).value.capture_snapshot().value), "regrava depois de reabrir")
	t.eq(lab.store.load_slot("slot:1").value["envelope"]["payload"]["creation"], good["payload"]["creation"], "origem e prova sem reescrita")
	t.eq(good["payload"]["creation"]["catalogVersion"], version, "versão da abertura")
	lab.close()


func test_copies_are_independent_and_small(t) -> void:
	var s := M.created(null)
	var snap: Dictionary = s.capture_snapshot().value
	snap["payload"]["state"]["team"]["name"] = "Mudado"
	t.is_false(snap["payload"]["creation"]["team"]["name"] == "Mudado", "estado e prova sem referência comum")
	t.is_false(s.capture_snapshot().value["payload"]["state"]["team"]["name"] == "Mudado", "nem com a sessão")
	for name in ["V2_TEAM", "V2_TEAM_FULL"]:
		var old := Saves.envelope(name)
		var before: int = (Codec.encode(old).value as PackedByteArray).size()
		var after: int = (Codec.encode(M.restore(old).value.capture_snapshot().value).value as PackedByteArray).size()
		t.is_true(after > before and after < 2 * before + 100, "%s: %d -> %d bytes (dobro, no máximo)" % [name, before, after])
		print("[dev011] %s: %d -> %d bytes lógicos" % [name, before, after])
