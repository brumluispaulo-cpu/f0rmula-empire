extends RefCounted
## FIXTURE DE TESTE (DEV-028C) — a carreira do academy_lab.gd aberta na aba Academia, e as
## situações que as telas dela mostram: 18 anos, mensalidade vencida, obra do centro.

const Lab := preload("res://tests/fixtures/ui/staff_lab.gd")
const A := preload("res://tests/fixtures/modules/academy_lab.gd")
const C := A.C
const D := A.D
const E := A.E
const L := A.L
const M := A.M
const P := A.P


static func open(s: RefCounted, size: Vector2i = Vector2i(1280, 720), profile: int = Lab.Tokens.Profile.NORMAL, language: String = "pt_BR") -> RefCounted:
	return await Lab.open(s, size, profile, language)


static func go(lab, item: String = "") -> Control:
	await lab.go("people", item, "academy")
	return lab.panel().academy


static func academy(lab) -> Control:
	return lab.panel().academy


static func name_of(y: Dictionary) -> String:
	return "%s %s" % [y["name"]["given"], y["name"]["family"]]


## Códigos das linhas à mostra, sem a do filtro.
static func shown(lab) -> Array:
	var out: Array = []
	for l in lab.panel().lists:
		out.append_array(l.rows().map(func(r) -> String: return r.item_id))
	out.erase("filter")
	return out


static func set_filter(s: RefCounted, minimums: Array) -> void:
	A.run(s, "set_filter", {"minimums": minimums.map(func(m: Array) -> Dictionary: return {"attributeId": A.ids([m[0]])[0], "minEstimate": m[1]})})


## Até o dia em que os `count` mais velhos já fizeram 18; devolve os códigos deles.
static func adults(s: RefCounted, count: int = 1) -> Array:
	var oldest: Array = A.birthdays(s).slice(0, count)
	C.go_to(s, A.day(oldest[-1][1]))
	return oldest.map(func(x: Array) -> String: return x[0])


## O caixa todo gasto na véspera: a mensalidade do dia 1 de `month` vence sem pagamento.
static func miss_fee(s: RefCounted, month: int, key: String = "ralo") -> void:
	C.go_to(s, D.at(month - 1, 27))
	E.emit(s, [["obligation_requested", E.commitment(key, [E.due(E.balance(s)["cashCents"], D.at(month - 1, 28))])]])
	C.go_to(s, D.at(month, 1, 5))


static func money(s: RefCounted, cents: int = 10000000000) -> void:
	E.emit(s, [["income_requested", E.charge("sponsor_income", cents, "aporte2")]])


## As mensalidades do jovem em `economy:obligations`, somadas por situação.
static func owed(s: RefCounted, person_id: String, status: String) -> int:
	var funding: Dictionary = A.PeopleSection.find(A.section(s)["fundings"], "personId", person_id)
	return P.ask(s, "economy:obligations").value.filter(func(o: Dictionary) -> bool:
		return o["requester"] == "academy" and o["key"] == funding["id"] and o["status"] == status).reduce(func(n: int, o: Dictionary) -> int: return n + o["amountCents"], 0)
