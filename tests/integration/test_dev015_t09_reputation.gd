extends RefCounted
## DEV-015 T09 — reputação por evento sintético: insolvência aplicada, dormentes
## recusados, piso em zero, e o efeito nas ofertas (A08, A12).

const Result := preload("res://core/contracts/result.gd")
const CommercialModule := preload("res://modules/commercial/commercial_module.gd")
const C := preload("res://tests/fixtures/modules/commercial_lab.gd")
const D := preload("res://tests/fixtures/modules/due_modules.gd")
const F := preload("res://tests/fixtures/career/career_fixtures.gd")
const M := preload("res://tests/fixtures/modules/sample_modules.gd")

const INSOLVENCY := {"eventId": "reputation_event:insolvency_not_settled"}


func _emit(s: RefCounted, payload: Dictionary) -> Result:
	return s.execute(F.cmd("diary:reputation", payload))


func test_insolvency(t) -> void:
	var s := C.career()
	var before: Dictionary = C.ask(s, "reputation").value
	t.eq([before["tenths"], before["value"], before["band"]["namePtBr"], before["multiplierBp"]], [100, "10.0", "Desconhecida", 8000], "abertura")
	t.eq(before["activeEvents"], [{"eventId": INSOLVENCY["eventId"], "deltaTenths": -100}], "um só evento ativo")
	for i in 2:
		t.ok(_emit(s, INSOLVENCY), "insolvência %d" % i)
		t.eq([F.state(s)["reputation"], C.ask(s, "reputation").value["multiplierBp"]], [0, 7500], "0,0: nunca negativa")
	t.eq(C.log_of(s, "reputation_changed").map(func(e: Array) -> Dictionary: return e[1]),
			[INSOLVENCY.merged({"fromTenths": 100, "toTenths": 0}), INSOLVENCY.merged({"fromTenths": 0, "toTenths": 0})], "evento publicado")
	t.eq(C.section(s)["offers"][0]["annualValueCents"], 240000000, "oferta já feita não muda")
	C.run_to(s, D.at(2, 1))
	t.eq(C.section(s)["offers"][0]["annualValueCents"], 225000000, "a próxima usa a reputação atual")
	t.ok(M.restore(s.capture_snapshot().value, C.registry()), "e o save reabre")


func test_dormant_and_unknown(t) -> void:
	var s := C.career()
	var before: Dictionary = s.capture_snapshot().value
	for id: String in C.slice()["events"]:
		if id != INSOLVENCY["eventId"]:
			var r := _emit(s, {"eventId": id})
			t.eq([r.code, C.reason(r)], [Result.NOT_IMPLEMENTED, "reputation_event_dormant"], id)
	for c: Array in [[{"eventId": "reputation_event:x"}, "reputation_event_unknown"], [{}, "unexpected_field"], [{"eventId": 3}, "unexpected_field"],
			[INSOLVENCY.merged({"deltaTenths": 1000}), "unexpected_field"]]:
		t.eq(C.reason(_emit(s, c[0])), c[1], str(c[0]))
	t.eq(s.capture_snapshot().value, before, "nada muda")


## Na produção ninguém publica reputação e não há comando que a mude.
func test_no_source_in_production(t) -> void:
	t.eq(CommercialModule.REPUTATION_SOURCES, [] as Array[String], "sem origem")
	t.eq(CommercialModule.descriptor(C.slice())["commands"].keys(), ["commercial:accept_offer", "commercial:decline_offer"], "só dois comandos")
