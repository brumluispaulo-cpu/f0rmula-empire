extends RefCounted
## DEV-028B T10 — equipes rivais (DEV-028A §4.7 e DEV-028B §4.7, A11): só o que
## `rivals:teams` e `rivals:team` trazem, nenhum dinheiro, e o piloto só para leitura.

const Lab := preload("res://tests/fixtures/ui/staff_lab.gd")
const R := preload("res://tests/fixtures/modules/rivals_lab.gd")
const UiBadge := preload("res://ui/components/ui_badge.gd")
const Text := preload("res://ui/screens/app_text.gd")
const S := preload("res://core/domain/catalogs/catalog_schema.gd")
const P := Lab.P
const RIVALS := "rivals"


static func _career() -> RefCounted:
	var s := R.career()
	Lab.C.go_to(s, Lab.D.at(1, 3, 2))
	return s


static func _teams(s: RefCounted) -> Array:
	return P.ask(s, "rivals:teams", {"categoryId": P.F.state(s)["categoryId"]}).value


func test_from_the_functions_to_the_driver(t) -> void:
	var s := _career()
	var lab = await Lab.open(s)
	await lab.go("market")
	t.is_true("\n".join(lab.lines(lab.row(RIVALS))).contains("Equipes da Empire Bronze"), "no fim das funções")
	t.eq(lab.panel().lists[-1].rows()[0].item_id, RIVALS, "a última linha")
	await lab.tap(RIVALS)
	var teams := _teams(s)
	t.is_true(teams.size() > 0 and teams.size() < 41, "controle: só as da categoria")
	t.eq(lab.panel().lists[0].rows().map(func(r) -> String: return r.item_id), teams.map(func(r: Dictionary) -> String: return r["teamId"]), "todas as da categoria")
	var id: String = teams[2]["teamId"]
	await lab.tap(id)
	var team: Dictionary = P.ask(s, "rivals:team", {"teamId": id}).value
	var shown: String = lab.text()
	for line: String in [team["name"], team["historyPtBr"], lab.home._names.name_of(team["countryId"]), lab.home._names.name_of(team["symbolId"]), lab.home._names.name_of(team["managementProfileId"]),
			"Reputação: " + Text.tenths(team["reputationTenths"]), team["primaryColor"], team["secondaryColor"]]:
		t.is_true(shown.contains(line) and not line.is_empty(), "'%s' no perfil" % line)
	var symbol: Dictionary = P.payload(S.IDENTITY_SYMBOLS)["items"].filter(func(i: Dictionary) -> bool: return i["id"] == team["symbolId"])[0]
	t.eq((lab.node("Symbol") as Variant).key, symbol["geometryKey"], "o símbolo desenhado")
	t.eq(lab.panel().lists[0].rows().size(), 4, "os quatro pilotos")
	t.is_false(shown.contains("US$") or lab.node("Send") != null or lab.node("Compare") != null, "sem dinheiro, proposta ou comparação")
	for i in 4:
		var driver: Dictionary = team["drivers"][i]
		await lab.tap(driver["personId"])
		shown = lab.text()
		t.is_true(shown.contains("%s %s" % [driver["name"]["given"], driver["name"]["family"]]) and shown.contains("%d anos" % driver["age"]) and shown.contains("Titular" if driver["role"] == P.TITULAR else "Reserva"), "quem é")
		t.eq(lab.lines(lab.node("AttributesCard")).filter(func(l: String) -> bool: return l.is_valid_int()), driver["attributes"].map(func(a: Dictionary) -> String: return str(a["value"])), "as 16 estimativas")
		for banned in ["potencial", "US$", "Faixa", "31/12", "nesta temporada", "não evoluem"]:
			t.is_false(shown.contains(banned), "piloto rival sem '%s'" % banned)
		t.is_true(["Terminate", "Send", "Compare", "GoToAction"].all(func(n: String) -> bool: return lab.node(n) == null), "só leitura")
		await lab.back()
		t.is_true(lab.panel().place == "rival" and lab.row(driver["personId"]).has_focus(), "voltar: à equipe, na mesma pessoa")
	await lab.back()
	t.is_true(lab.panel().place == RIVALS and lab.row(id).has_focus(), "à lista")
	await lab.back()
	t.is_true(lab.panel().place == "staff" and lab.row(RIVALS).has_focus(), "às funções")
	t.is_true(lab.home._names.missing().is_empty(), "nenhum nome faltou")
	lab.close()


## O jogador não encontra rival na comparação.
func test_not_in_the_comparison(t) -> void:
	var s := _career()
	var theirs := {}
	for r: Dictionary in _teams(s):
		for c: Dictionary in P.people(s)["contracts"]:
			if c["teamId"] == r["teamId"]:
				theirs[c["personId"]] = true
	var lab = await Lab.open(s)
	await lab.go("market", P.drivers(s)[0]["personId"])
	await lab.press("Compare")
	var listed: Array = []
	for l in lab.panel().compare_view.lists:
		listed.append_array(l.rows().map(func(r) -> String: return r.item_id))
	t.is_true(theirs.size() > 0 and listed.size() == P.drivers(s).size() - 1 and not listed.any(func(id: String) -> bool: return theirs.has(id)), "só livres e elenco")
	lab.close()


func test_status(t) -> void:
	var s := _career()
	var lab = await Lab.open(s)
	var expected := {"healthy": ["Saudável", UiBadge.Status.POSITIVE], "attention": ["Atenção", UiBadge.Status.WARNING], "crisis": ["Crise", UiBadge.Status.CRITICAL], null: ["—", null]}
	for status: Variant in expected:
		lab.spy.replace["rivals:team"] = func(v: Dictionary) -> Dictionary: return v.merged({"financialStatus": status}, true)
		await lab.go("market")
		await lab.tap(RIVALS)
		await lab.tap(_teams(s)[0]["teamId"])
		var badge = lab.node("Status")
		t.eq([lab.lines(lab.node("StatusCard"))[1], badge.status if badge != null else null], expected[status], str(status))
	lab.close()


## PEND-028B-06: o elenco muda entre uma consulta e outra. A tela acha o piloto pela
## pessoa, e não pela posição; quem saiu da equipe volta à equipe, com aviso.
func test_the_driver_moved(t) -> void:
	var s := _career()
	var lab = await Lab.open(s)
	await lab.go("market")
	await lab.tap(RIVALS)
	await lab.tap(_teams(s)[0]["teamId"])
	var drivers: Array = P.ask(s, "rivals:team", {"teamId": _teams(s)[0]["teamId"]}).value["drivers"]
	var full := func(d: Dictionary) -> String: return "%s %s" % [d["name"]["given"], d["name"]["family"]]
	await lab.tap(drivers[3]["personId"])
	var left := [drivers[0]["personId"]]
	lab.spy.replace["rivals:team"] = func(v: Dictionary) -> Dictionary:
		return v.merged({"drivers": v["drivers"].filter(func(d: Dictionary) -> bool: return not left.has(d["personId"]))}, true)
	lab.panel().reload()
	await lab.settle()
	t.is_true(lab.panel().place == "rival_driver" and lab.text().contains(full.call(drivers[3])), "outro saiu: continua o mesmo piloto")
	left.append(drivers[3]["personId"])
	lab.panel().reload()
	await lab.settle()
	t.eq(lab.panel().place, "rival", "ele saiu: volta à equipe")
	t.is_true(lab.text().contains(Text.t("people.unavailable")) and not lab.text().contains(full.call(drivers[3])), "com o aviso, sem ele")
	t.eq(lab.panel().lists[0].rows().size(), 2, "e a lista atual")
	lab.close()


func test_before_they_are_born(t) -> void:
	# Um save de antes da DEV-025A: as rivais nascem no avanço seguinte.
	var s: RefCounted = R.M.restore(R.before_rivals(R.M.created(R.without_rivals()).capture_snapshot().value), R.registry()).value
	t.eq(_teams(s), [], "controle: ainda não nasceram")
	var lab = await Lab.open(s)
	await lab.go("market")
	await lab.tap(RIVALS)
	t.is_true(lab.text().contains("As equipes rivais aparecem depois do próximo avanço."), "aviso no lugar da lista")
	t.is_true(lab.panel().lists.is_empty(), "sem lista")
	await lab.back()
	t.eq(lab.panel().place, "staff", "e volta")
	lab.close()
