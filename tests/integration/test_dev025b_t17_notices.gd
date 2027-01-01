extends RefCounted
## DEV-025B T17 — o aviso de quem o jogador perdeu: para o turno à 1h, uma vez, e só
## quando a perda acontece. Alvos das M18, M29, M39 e M40.

const SimInstant := preload("res://core/domain/time/sim_instant.gd")
const TurnSummary := preload("res://core/application/time/turn_summary.gd")
const C := preload("res://tests/fixtures/modules/commercial_lab.gd")
const D := preload("res://tests/fixtures/modules/due_modules.gd")
const F := preload("res://tests/fixtures/career/career_fixtures.gd")
const M := preload("res://tests/fixtures/modules/sample_modules.gd")
const P := preload("res://tests/fixtures/modules/people_lab.gd")
const R := preload("res://tests/fixtures/modules/rivals_lab.gd")
const V := preload("res://tests/fixtures/modules/review_lab.gd")


## Carreira em 14/1 com um mecânico do jogador e uma proposta de rival por ele.
func _wanted(times: int) -> Array:
	var s := R.career()
	C.go_to(s, D.at(1, 1, 1))
	P.hire(s, P.MECHANIC)
	C.go_to(s, D.at(1, 14, 5))
	var mine: Dictionary = P.people(s)["contracts"].filter(func(c: Dictionary) -> bool: return c["teamId"] == F.state(s)["team"]["id"])[0]
	var to := V.with_seat(s, P.MECHANIC)
	return [V.with_offers(s, [[to, mine["personId"], "", mine["monthlyCents"] * times]]), mine, to]


func test_loss_stops_the_turn_once(t) -> void:
	var case := _wanted(4)
	var s: RefCounted = case[0]
	var due: Dictionary = P.ask(s, "market:next_due").value
	t.eq(due["items"].map(func(i: Dictionary) -> bool: return i["mandatory"]), [false], "a proposta da rival não se anuncia (M39)")
	t.eq(P.ask(s, "market:offers").value["pending"], [], "nem aparece")
	t.eq([D.turn(s).value["stoppedBy"], D.now(s)], ["mandatory", D.at(1, 15, 1)], "para à 1h (M18, M40)")
	var notice: Dictionary = P.ask(s, "market:notices").value[0]
	t.eq([notice["kind"], notice["personId"], notice["teamId"], notice["dueAt"]], ["person_lost", case[1]["personId"], case[2], D.at(1, 15, 1)], "quem e para onde")
	t.eq(notice["amountCents"], P.L.entries(s, "transfer_income")[0][0], "e a multa recebida")
	t.is_false(notice.has("done"), "sem campo interno")
	t.eq([D.turn(s).value["stoppedBy"], P.ask(s, "market:notices").value.size()], ["limit", 1], "uma vez só")
	t.ok(M.restore(s.capture_snapshot().value, R.registry()), "salva e reabre com o aviso dado")
	C.go_to(s, D.at(2, 1, 1))
	t.eq([P.ask(s, "market:notices").value, P.market(s)["notices"], P.market(s)["losses"]], [[], [], []], "no mês seguinte sai")


## Salvo entre a perda e o aviso: à 0h já perdeu, e a parada continua por vir.
func test_saved_between(t) -> void:
	var s: RefCounted = _wanted(4)[0]
	C.go_to(s, D.at(1, 15))
	t.eq([P.market(s)["notices"][0]["done"], P.ask(s, "market:notices").value], [false, []], "antes de vencer, a consulta não mostra")
	t.eq(P.ask(s, "market:next_due").value, {"at": D.at(1, 15, 1), "phase": "notice", "items": [{"key": "person_lost:%s" % P.market(s)["notices"][0]["personId"],
			"mandatory": true}]}, "vencimento obrigatório")
	s = M.restore(s.capture_snapshot().value, R.registry()).value
	t.eq([D.turn(s).value["stoppedBy"], D.now(s)], ["mandatory", D.at(1, 15, 1)], "para depois de reabrir")


## Quem fica não para nada nem deixa rastro.
func test_who_stays(t) -> void:
	var case := _wanted(1)
	var s: RefCounted = case[0]
	# Abaixo do pedido da faixa a resposta não depende do sorteio.
	var e: Dictionary = s.capture_snapshot().value
	e["payload"]["modules"]["market"]["data"]["offers"][0]["monthlyCents"] = 1
	s = M.restore(e, R.registry()).value
	t.eq(D.turn(s).value["stoppedBy"], "limit", "não para")
	t.eq([P.market(s)["notices"], P.market(s)["losses"], P.market(s)["answers"].size(), P.market(s)["offers"]], [[], [], 1, []], "sem rastro; a resposta é a dele, de janeiro")


## O resumo do turno diz que foi uma pessoa, e não um pagamento.
func test_summary(t) -> void:
	var steps := [{"items": [{"module": "market", "key": "person_lost:person:1", "mandatory": true}, {"module": "market", "key": "market_replenish", "mandatory": false}]}]
	t.eq(TurnSummary._mandatory(steps, null), ["person_lost"], "motivo próprio")
	for table: Dictionary in preload("res://ui/composition/localization_setup.gd").tables().values():
		t.is_true(not (table["MODULES"].get("home.stop_person_lost", "") as String).is_empty(), "com texto")
