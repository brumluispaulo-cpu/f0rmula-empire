extends RefCounted
## DEV-006 T06 — estado e snapshot: ida e volta pendente e criado, restauração
## em sessão nova, v1 (DEV-005) convertido explicitamente, versão
## incompatível, falsificação de preço/saldo/meta/IDs/níveis/país/contador e
## isolamento das cópias. O replay do DEV-005 (T07/T13) segue intacto.

const Result := preload("res://core/contracts/result.gd")
const CareerSession := preload("res://core/application/career/career_session.gd")
const F := preload("res://tests/fixtures/career/career_fixtures.gd")


func _restore(snap: Variant) -> Result:
	return CareerSession.restore(snap, F.reader(), F.rng(1))


func test_roundtrip_pending_and_created(t) -> void:
	var pending := F.session()
	F.set_draft(pending, F.ready_patch(F.options(pending), 3, ["facility:research_power"]))
	for s in [pending, F.created_session(2, ["facility:research_body", "facility:research_auxiliary"])]:
		var snap: Dictionary = s.capture_snapshot().value
		t.eq(snap["schemaVersion"], 2, "snapshot v2")
		var r := _restore(snap)
		t.ok(r, "restaura (%s)" % snap["payload"]["state"]["phase"])
		t.eq(r.value.capture_snapshot().value, snap, "ida e volta exata (%s)" % snap["payload"]["state"]["phase"])
		t.eq(F.state(r.value), F.state(s), "mesmo estado em sessão nova")
	var restored_pending = _restore(pending.capture_snapshot().value).value
	t.ok(F.confirm(restored_pending), "confirmação depois de restaurar o rascunho")
	t.ok(F.confirm(pending), "e na original")
	t.eq(F.state(restored_pending), F.state(pending), "mesmo resultado (determinístico, sem RNG)")


func test_v1_snapshot_upgraded_explicitly(t) -> void:
	var s := F.session()
	F.set_draft(s, {"name": "Legado", "countryId": "country:br"})
	var v1: Dictionary = s.capture_snapshot().value.duplicate(true)
	v1["schemaVersion"] = 1
	v1["payload"]["state"]["draft"].erase("researchCenterIds")
	var r := _restore(v1)
	t.ok(r, "snapshot v1 (DEV-005) aceito")
	var st := F.state(r.value)
	t.eq(st["draft"]["researchCenterIds"], [], "conversão acrescenta seleção vazia (sem inventar escolhas)")
	t.eq(st["draft"]["name"], "Legado", "dados v1 preservados")
	t.eq(r.value.capture_snapshot().value["schemaVersion"], 2, "nova captura já sai v2")
	var bad_v1 := v1.duplicate(true)
	bad_v1["payload"]["state"]["draft"]["researchCenterIds"] = []
	t.fails(_restore(bad_v1), Result.INVALID_STATE, "v1 com campo v2: formato antigo inválido")
	var created_v1: Dictionary = F.created_session().capture_snapshot().value.duplicate(true)
	created_v1["schemaVersion"] = 1
	t.fails(_restore(created_v1), Result.INVALID_STATE, "v1 não tem fase team_created")
	var missing: Dictionary = s.capture_snapshot().value.duplicate(true)
	missing["payload"]["state"]["draft"].erase("researchCenterIds")
	t.fails(_restore(missing), Result.INVALID_STATE, "v2 sem o campo novo: rejeitado")
	var v3: Dictionary = s.capture_snapshot().value.duplicate(true)
	v3["schemaVersion"] = 3
	t.fails(_restore(v3), Result.NOT_IMPLEMENTED, "versão desconhecida")


func test_created_state_forgeries_rejected(t) -> void:
	var good: Dictionary = F.created_session(1, ["facility:research_aero"]).capture_snapshot().value
	var forgeries := [
		["preço de instalação", func(st: Dictionary) -> void: st["facilities"][0]["costCents"] = 1],
		["saldo", func(st: Dictionary) -> void: st["finance"]["cashCents"] += 1],
		["capital recebido", func(st: Dictionary) -> void: st["finance"]["capitalReceivedCents"] = 99],
		["meta do investidor", func(st: Dictionary) -> void: st["team"]["initialInvestor"]["targetConstructorsPosition"] = 1],
		["capital do investidor", func(st: Dictionary) -> void: st["team"]["initialInvestor"]["capitalCents"] = 3000000000],
		["ID da equipe", func(st: Dictionary) -> void: st["team"]["id"] = "team:9"],
		["ID de instalação", func(st: Dictionary) -> void: st["facilities"][1]["id"] = "facility_instance:99"],
		["nível", func(st: Dictionary) -> void: st["facilities"][2]["level"] = 2],
		["país inexistente", func(st: Dictionary) -> void: st["team"]["countryId"] = "country:zz"],
		["contador", func(st: Dictionary) -> void: st["nextEntitySequence"] = 50],
		["livro-caixa", func(st: Dictionary) -> void: st["finance"]["ledger"][1]["amountCents"] = 0],
		["instalação indisponível", func(st: Dictionary) -> void: st["facilities"].append({"id": "facility_instance:7",
				"facilityId": "facility:wind_tunnel", "level": 1, "costCents": 120000000, "acquiredSeason": 1, "acquiredMonth": 1, "acquiredDay": 1})],
		["obrigatória removida", func(st: Dictionary) -> void: st["facilities"].remove_at(3)],
		["investidor sem oferta", func(st: Dictionary) -> void: st["team"]["initialInvestor"]["investorId"] = "investor:selvarin"],
		["nome com bidi", func(st: Dictionary) -> void: st["team"]["name"] = "\u202eX"],
		["rascunho junto", func(st: Dictionary) -> void: st["draft"] = {}],
		["data", func(st: Dictionary) -> void: st["facilities"][0]["acquiredDay"] = 2],
		["tipo float", func(st: Dictionary) -> void: st["finance"]["cashCents"] = float(st["finance"]["cashCents"])],
		["campo extra", func(st: Dictionary) -> void: st["team"]["bonusCents"] = 0],
	]
	for f in forgeries:
		var bad := good.duplicate(true)
		f[1].call(bad["payload"]["state"])
		var r := _restore(bad)
		t.is_false(r.is_ok, "falsificação rejeitada: %s" % f[0])
		t.eq(r.value, null, "nenhuma sessão: %s" % f[0])
	t.ok(_restore(good), "controle: original restaura")


func test_copies_are_isolated(t) -> void:
	var s := F.created_session()
	var st := F.state(s)
	st["finance"]["cashCents"] = 0
	st["facilities"].clear()
	t.eq(F.state(s)["facilities"].size(), 5, "estado interno intacto")
	var snap: Dictionary = s.capture_snapshot().value
	snap["payload"]["state"]["team"]["name"] = "Mutado"
	t.is_false(F.state(s)["team"]["name"] == "Mutado", "snapshot é cópia")
