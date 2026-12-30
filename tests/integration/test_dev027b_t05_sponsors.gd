extends RefCounted
## DEV-027B T05 — campos novos de `commercial:offers` e `commercial:contracts`: o que a
## oferta promete é o que o razão recebe. M3.

const Terms := preload("res://core/domain/commercial/sponsor_terms.gd")
const SimDate := preload("res://core/domain/time/sim_date.gd")
const C := preload("res://tests/fixtures/modules/commercial_lab.gd")
const D := preload("res://tests/fixtures/modules/due_modules.gd")
const F := preload("res://tests/fixtures/career/career_fixtures.gd")
const M := preload("res://tests/fixtures/modules/sample_modules.gd")


static func _offers(s: RefCounted, slot: int) -> Array:
	return C.ask(s, "offers").value["slots"][slot]["offers"]


func _signs_as_promised(t, s: RefCounted, slot: int, label: String) -> void:
	var offer: Dictionary = _offers(s, slot)[0]
	var plan: Dictionary = offer["plan"]
	t.ok(C.accept(s, offer["id"]), "%s: assina" % label)
	var contract: Dictionary = C.ask(s, "contracts").value[-1]
	var paid := C.ledger(s, "sponsor_income", contract["id"])
	var schedule: Array = contract["schedule"]
	t.eq([C.total(paid), schedule.size(), contract["finalShareCents"], contract["remainingCents"]],
			[plan["dueNowCents"], plan["installments"], plan["finalShareCents"], C.total(schedule)], "%s: entra agora, parcelas e parte final" % label)
	t.eq([plan["installmentCents"], plan["lastInstallmentCents"]], [0, 0] if schedule.is_empty() else [schedule[0]["amountCents"], schedule[-1]["amountCents"]], "%s: parcela" % label)
	t.eq(plan["dueNowCents"] + C.total(schedule) + plan["finalShareCents"], offer["season1ValueCents"], "%s: a soma é o valor da temporada" % label)
	t.eq([offer["endSeason"], contract["endSeason"]], [offer["durationSeasons"], offer["durationSeasons"]], "%s: última temporada" % label)


func test_january_middle_and_december(t) -> void:
	var s := C.career()
	C.go_to(s, D.at(1, 1, 1))
	_signs_as_promised(t, s, 0, "janeiro")
	C.go_to(s, D.at(7, 20, 9))
	_signs_as_promised(t, s, 1, "julho")
	C.go_to(s, D.at(12, 31, 23))
	t.eq(_offers(s, 2)[0]["plan"]["installments"], 0, "em dezembro, tudo no ato")
	_signs_as_promised(t, s, 2, "dezembro")


## Oferta criada num mês e lida em outro: vale a data de hoje (M3). No jogo ela vence
## no fim do mês; aqui a validade é esticada para a regra aparecer.
func test_plan_is_for_today(t) -> void:
	var slice := C.slice()
	var offer := {"id": "sponsor_offer:1", "slotId": C.SLOTS[0], "sponsorId": "sponsor:s001", "durationSeasons": 1, "annualValueCents": 240000000,
			"season1ValueCents": 240000000, "createdAt": D.at(3, 1), "expiresAt": D.at(12, 31, 23)}
	var view := {"career": {"team": {}, "categoryId": "category:f3000"}.merged(D.at(6, 10)), "section": {"offers": [offer], "nextOffersAt": null}}
	var got: Dictionary = C.CommercialModule._offers(view, F.qry("commercial:offers"), slice).value["slots"][0]["offers"][0]["plan"]
	var wanted: Dictionary = Terms.plan(offer["season1ValueCents"], slice["references"]["category:f3000"], D.at(6, 10)).value
	t.eq([got["installments"], got["dueNowCents"]], [6, wanted["dueNowCents"]], "pelo mês de hoje")


func test_remaining_every_month(t) -> void:
	var s := C.career()
	C.go_to(s, D.at(1, 1, 1))
	C.accept(s, _offers(s, 0)[0]["id"])
	var contract: Dictionary = C.ask(s, "contracts").value[0]
	var whole: int = contract["season1ValueCents"] - contract["finalShareCents"]
	for month in range(1, 13):
		C.go_to(s, D.at(month, 2))
		var now: Dictionary = C.ask(s, "contracts").value[0]
		t.eq(now["remainingCents"], whole - C.total(C.ledger(s, "sponsor_income", contract["id"])), "mês %d" % month)
	t.eq(C.ask(s, "contracts").value[0]["remainingCents"], 0, "em dezembro, nada falta")


func test_next_offers(t) -> void:
	var s := C.career()
	for month in range(1, 13):
		C.go_to(s, D.at(month, 1))
		C.go_to(s, D.at(month, 10))
		t.eq(C.ask(s, "offers").value["nextOffersAt"], null if month == 12 else D.at(month + 1, 1), "mês %d" % month)
	var before := M.fingerprint(s)
	C.ask(s, "offers")
	C.ask(s, "contracts")
	t.eq(M.fingerprint(s), before, "só leitura")


## Save anterior ao módulo: a primeira geração é no dia seguinte.
func test_career_older_than_the_module(t) -> void:
	for case: Array in [[D.at(1, 1), D.at(1, 2)], [D.at(12, 31), null]]:
		var s := C.career()
		C.go_to(s, case[0])
		var snapshot: Dictionary = s.capture_snapshot().value
		snapshot["payload"]["modules"]["commercial"]["data"] = C.CommercialModule.TeamCommercial.initial_section(SimDate.of(D.now(s)).value)
		var view := {"career": F.state(s), "section": snapshot["payload"]["modules"]["commercial"]["data"]}
		t.eq(C.CommercialModule._offers(view, F.qry("commercial:offers"), C.slice()).value["nextOffersAt"], case[1], "aberto em %s" % case[0])
