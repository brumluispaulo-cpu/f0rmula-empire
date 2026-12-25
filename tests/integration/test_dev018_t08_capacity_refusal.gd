extends RefCounted
## DEV-018 T08 — um assinante sintético de `facilities.capacity_reduced` recusa a
## venda: nível, crédito, obrigações e IDs voltam como estavam (B2, A07).

const Result := preload("res://core/contracts/result.gd")
const C := preload("res://tests/fixtures/modules/commercial_lab.gd")
const D := preload("res://tests/fixtures/modules/due_modules.gd")
const L := preload("res://tests/fixtures/modules/facilities_lab.gd")
const M := preload("res://tests/fixtures/modules/sample_modules.gd")

const EVENT := "facilities.capacity_reduced"


## Módulo de pessoas fictício: ocupa vagas até o nível `needs[tipo]`.
func _people(needs: Dictionary) -> Dictionary:
	return M.descriptor("people", {"initialSection": func(_v: Dictionary) -> Result: return Result.success({"seen": []}),
			"subscribes": {EVENT: func(ctx: Dictionary, e: Dictionary) -> Result:
				if e["payload"]["level"] < needs.get(e["payload"]["facilityId"], 0):
					return Result.failure(Result.INVALID_STATE, {"reason": "capacity_occupied"})
				ctx["section"]["seen"].append(e["payload"])
				return M.outcome(ctx["section"])}})


func test_refusal_undoes_everything(t) -> void:
	var s := L.career([L.AERO, "facility:research_body"], [_people({L.AERO: 1, "facility:garage": 2})])
	L.upgrade(s, L.AERO)
	C.go_to(s, D.at(1, 25))
	var aero: String = L.of(s, L.AERO)["id"]
	t.ok(L.sell(s, L.AERO), "nível 2 não está ocupado")
	var before := M.fingerprint(s)
	t.eq(L.why(L.sell(s, L.AERO)), [Result.INVALID_STATE, "capacity_occupied"], "nível 1 ocupado")
	t.eq(M.fingerprint(s), before, "nada mudou: nem seção, nem base, nem razão, nem obrigações")
	t.eq(L.upkeep(s, aero), L.months(2, 600000), "a manutenção segue")
	t.ok(L.sell(s, "facility:research_body"), "outra instalação, sem ninguém")
	t.eq(D.section(s, "people")["seen"].map(func(p: Dictionary) -> Array: return [p["facilityId"], p["level"]]), [[L.AERO, 1], ["facility:research_body", 0]], "avisos: nível que resta, 0 = removida")
	t.eq(L.ask(s, "quote", {"instanceId": aero}).value["saleReason"], null, "a cotação não sabe das vagas (§4.6)")
