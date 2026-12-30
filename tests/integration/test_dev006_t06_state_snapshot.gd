extends RefCounted
## DEV-006 T06 — estado e snapshot: ida e volta pendente e criado, restauração
## em sessão nova, v1 (DEV-005) convertido explicitamente, versão
## incompatível, falsificação de preço/saldo/meta/IDs/níveis/país/contador e
## isolamento das cópias. O replay do DEV-005 (T07/T13) segue intacto.

const Result := preload("res://core/contracts/result.gd")
const CareerSession := preload("res://core/application/career/career_session.gd")
const F := preload("res://tests/fixtures/career/career_fixtures.gd")
const Legacy := preload("res://tests/fixtures/modules/legacy_snapshots.gd")
const ExactCompare := preload("res://core/domain/values/exact_compare.gd")


func _restore(snap: Variant) -> Result:
	return CareerSession.restore(snap, F.reader(), F.rng(1))


func test_roundtrip_pending_and_created(t) -> void:
	var pending := F.session()
	# UX-INV-01: Ambicioso exige 30
	F.set_draft(pending, F.ready_patch(F.options(pending), 2, ["facility:research_power"]))
	for s in [pending, F.created_session(2, ["facility:research_body", "facility:research_auxiliary"])]:
		var snap: Dictionary = s.capture_snapshot().value
		t.eq(snap["schemaVersion"], 6, "snapshot v6 (DEV-026A)")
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
	var v1 := Legacy.as_v1(s.capture_snapshot().value)
	var r := _restore(v1)
	t.ok(r, "snapshot v1 (DEV-005) aceito")
	var st := F.state(r.value)
	t.eq(st["draft"]["researchCenterIds"], [], "conversão acrescenta seleção vazia (sem inventar escolhas)")
	t.eq(st["draft"]["name"], "Legado", "dados v1 preservados")
	t.eq(r.value.capture_snapshot().value["schemaVersion"], 6, "nova captura já sai na versão atual (v6)")
	var bad_v1 := v1.duplicate(true)
	bad_v1["payload"]["state"]["draft"]["researchCenterIds"] = []
	t.fails(_restore(bad_v1), Result.INVALID_STATE, "v1 com campo v2: formato antigo inválido")
	var created_v1 := Legacy.as_v1(F.created_session().capture_snapshot().value)
	t.fails(_restore(created_v1), Result.INVALID_STATE, "v1 não tem fase team_created")
	for current: Dictionary in [Legacy.as_v2(s.capture_snapshot().value), Legacy.as_v3(s.capture_snapshot().value), s.capture_snapshot().value]:
		var missing := current.duplicate(true)
		missing["payload"]["state"]["draft"].erase("researchCenterIds")
		t.fails(_restore(missing), Result.INVALID_STATE, "v%d sem o campo novo: rejeitado" % missing["schemaVersion"])
	var v7: Dictionary = s.capture_snapshot().value.duplicate(true)
	v7["schemaVersion"] = 7
	t.fails(_restore(v7), Result.NOT_IMPLEMENTED, "versão desconhecida")


## C02: rascunho v1 que a regra do DEV-005 aceitava e a política atual recusa
## é incompatibilidade EXPLÍCITA — sem limpar, sem normalizar, snapshot
## original intacto, motivo acionável e diagnóstico sem o texto bruto.
func test_c02_v1_name_incompatible_is_explicit(t) -> void:
	var s := F.session()
	F.set_draft(s, {"name": "Legado", "countryId": "country:br"})
	var base := Legacy.as_v1(s.capture_snapshot().value)
	var cases := [["Au\u200brora", "name_format_character"], ["\u202eAurora", "name_format_character"],
			["\u00a0Equipe", "name_untrimmed"], ["\u00ad", "name_format_character"],
			["\ufe0f", "name_no_visible_content"], ["\u0301Aurora", "name_misplaced_modifier"],
			["A\u200d B", "name_format_character"]]
	for c in cases:
		var label := (c[0] as String).c_escape()
		var v1 := base.duplicate(true)
		v1["payload"]["state"]["draft"]["name"] = c[0]
		var before := v1.duplicate(true)
		var r := _restore(v1)
		t.fails(r, Result.INVALID_STATE, "v1 incompatível recusado: %s" % label)
		t.eq(r.context.get("reason"), "v1_name_incompatible", "motivo explícito: %s" % label)
		t.eq(r.context.get("cause"), c[1], "causa da política: %s" % label)
		t.eq(r.context.get("field"), "state.draft.name", "campo: %s" % label)
		t.eq(r.context.get("action"), "keep_snapshot_start_new_career", "ação sugerida: %s" % label)
		t.eq(r.context.keys(), ["reason", "field", "cause", "action"], "sem texto bruto no diagnóstico: %s" % label)
		t.is_true(ExactCompare.equals(v1, before), "snapshot original não alterado: %s" % label)
	var old_invalid := base.duplicate(true)
	old_invalid["payload"]["state"]["draft"]["name"] = "Eq\u0007uipe"
	var ri := _restore(old_invalid)
	t.eq(ri.context.get("reason"), "name_control_character", "nome já inválido em v1 mantém o motivo original")
	t.ok(_restore(base), "v1 conforme à política atual continua compatível")
	t.eq(s.capture_snapshot().value["payload"]["state"]["draft"]["name"], "Legado", "sessão existente intacta")


## C02: caminhos de diagnóstico não ecoam chave arbitrária recebida.
func test_c02_diagnostic_paths_have_no_raw_keys(t) -> void:
	var evil := "\u202eevil\u0007key"
	t.eq(ExactCompare.first_difference({evil: 1}, {"a": 1}), "$.{key}", "chave String não segura vira {key}")
	t.eq(ExactCompare.first_difference({7: 1}, {"a": 1}), "$.{int}", "chave não String vira {tipo}")
	t.eq(ExactCompare.first_difference({"team": {"name": 1}}, {"team": {"name": 2}}), "$.team.name", "chave segura preservada")
	t.eq(ExactCompare.first_difference({"k".repeat(65): 1}, {"a": 1}), "$.{key}", "chave longa demais")
	var s := F.session()
	var snap: Dictionary = s.capture_snapshot().value.duplicate(true)
	snap["payload"]["state"][evil] = 1
	var r := _restore(snap)
	t.eq([r.context.get("reason"), r.context.get("field")], ["unexpected_field", "state"], "campo extra sem ecoar a chave")
	var env: Dictionary = s.capture_snapshot().value.duplicate(true)
	env[evil] = 1
	r = _restore(env)
	t.eq([r.context.get("reason"), r.context.get("field")], ["unexpected_field", "snapshot"], "envelope sem ecoar a chave")
	var created: Dictionary = F.created_session().capture_snapshot().value.duplicate(true)
	created["payload"]["state"]["finance"]["ledger"][0][evil] = 1
	r = _restore(created)
	t.fails(r, Result.INVALID_STATE, "livro-caixa com chave extra recusado")
	t.is_false(str(r.context).contains("evil"), "diagnóstico do estado criado sem a chave bruta: %s" % str(r.context).c_escape())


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
