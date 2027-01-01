extends RefCounted
## DEV-028C T10 — pendências da academia e atalhos (§4.9, A11). Alvos de M22, M24 e M28.

const Y := preload("res://tests/fixtures/ui/youth_lab.gd")
const Pending := preload("res://core/application/notices/pending_items.gd")
const A := Y.A
const C := Y.C
const D := Y.D
const P := Y.P
const IDS := ["youth_untrained", "youth_place", "youth_can_sign"]
const GONE := "Este item não está mais disponível"


static func _items(s: RefCounted) -> Dictionary:
	var out := {}
	for i: Dictionary in Pending.list(Pending.read(s).value):
		if IDS.has(i["id"]):
			out[i["id"]] = [i["level"], i["args"]["count"], i["target"]["itemId"]]
	return out


func test_each_subject(t) -> void:
	var s := P.career()
	C.go_to(s, D.at(1, 3))
	t.eq(_items(s), {}, "sem centro, nada")
	s = A.career(3)
	var old: Array = A.birthdays(s).slice(0, 2).map(func(x: Array) -> String: return x[0])
	t.eq(_items(s), {"youth_place": ["info", 3, "youths"]}, "três vagas")
	A.fund(s, old[0])
	t.eq(_items(s), {"youth_place": ["info", 2, "youths"]}, "duas")
	Y.adults(s, 1)
	t.eq(_items(s), {"youth_place": ["info", 2, "youths"], "youth_can_sign": ["info", 1, old[0]]}, "um pode assinar: ele")
	A.fund(s, old[1])
	A.fund(s, A.youth_ids(s).filter(func(id: String) -> bool: return not old.has(id))[0])
	Y.adults(s, 2)
	t.eq(_items(s), {"youth_can_sign": ["info", 2, "funded"]}, "cheio; dois podem assinar: a seção")
	P.offer_driver(s, old[1], "titular", A.row(s, old[1])["titularMonthlyCents"])
	t.eq(_items(s), {"youth_can_sign": ["info", 1, old[0]]}, "com proposta pendente, sai da conta")


func test_untrained(t) -> void:
	var s := A.career(2)
	var ids := A.youth_ids(s)
	A.fund(s, ids[0])
	t.is_false(_items(s).has("youth_untrained"), "em dia")
	Y.miss_fee(s, 3)
	t.eq(_items(s)["youth_untrained"], ["important", 1, ids[0]], "um")
	t.eq(Pending.list(Pending.read(s).value).map(func(i: Dictionary) -> String: return i["id"])[0], "debt", "a conta vencida vem antes")
	Y.money(s)
	C.go_to(s, D.at(3, 2, 5))
	t.is_false(_items(s).has("youth_untrained"), "some quando quita")
	A.fund(s, ids[1])
	Y.miss_fee(s, 4, "ralo2")
	t.eq(_items(s)["youth_untrained"], ["important", 2, "funded"], "vários")


## A vaga só chama enquanto há treino na temporada, e a cotação só é pedida se precisa.
func test_place_until_the_last_training(t) -> void:
	for case: Array in [[D.at(11, 30, 23), true], [D.at(12, 1, 0), false], [D.at(12, 2), false]]:
		var s := A.career(1)
		C.go_to(s, case[0])
		t.eq(_items(s).has("youth_place"), case[1], "em %s" % case[0])
	var full := A.career(1)
	A.fund(full, A.youth_ids(full)[0])
	var spy := Y.Lab.Spy.new(full)
	Pending.read(spy)
	t.eq(spy.queries.count("academy:quote"), 0, "sem vaga, nem pergunta")


func test_texts_at_home(t) -> void:
	for language: Array in [["pt_BR", ["Jovens sem treino: 2", "A mensalidade de 1 mar venceu sem pagamento", "1 vaga livre na academia"]], ["en", ["Youths without training: 2", "The fee due on 1 Mar was not paid", "1 free academy place"]]]:
		var s := A.career(3)
		for i in 2:
			A.fund(s, A.youth_ids(s)[i])
		Y.miss_fee(s, 3)
		var lab = await Y.open(s, Vector2i(1280, 720), 0, language[0])
		await lab.go("start", "", "notifications")
		for line: String in language[1]:
			t.is_true(lab.text().contains(line), "%s: %s" % [line, lab.text()])
		lab.close()


func test_open_item(t) -> void:
	var s := A.career()
	var ids := A.youth_ids(s)
	A.fund(s, ids[3])
	var lab = await Y.open(s)
	for case: Array in [["", "youths"], ["youths", "youths"], ["funded", "funded"], ["watched", "watched"]]:
		var view = await Y.go(lab, case[0])
		t.eq([view.section, view.person_id, view.detail], [case[1], "", null], "'%s'" % case[0])
	for case: Array in [[ids[0], "youths"], [ids[3], "funded"]]:
		var view = await Y.go(lab, case[0])
		t.eq(view.person_id, case[0], "detalhe")
		await lab.back()
		t.eq([view.section, view.person_id], [case[1], ""], "voltar: %s" % case[1])
	await Y.go(lab, "funded")
	P.hire_driver(s, "reserve")
	for gone: String in ["person:99999", P.ask(s, "people:drivers").value[0]["personId"]]:
		t.is_false(lab.panel().open_item(gone), "não é jovem")
		await lab.settle()
		t.is_true(Y.academy(lab).section == "youths" and lab.text().contains(GONE) and Y.shown(lab).size() == 12, "Jovens, com o aviso")
	lab.close()


## O menu volta à última seção; o atalho vazio abre Jovens. As outras abas guardam a delas.
func test_last_section(t) -> void:
	var s := A.career()
	var lab = await Y.open(s)
	await Y.go(lab)
	await lab.pick("funded")
	t.is_false(lab.panel().handle_back(), "trocar de seção não cria passo")
	lab.home.open_area("people", "staff")
	await lab.settle()
	t.eq([lab.panel().academy, lab.panel().section], [null, "roster"], "Funcionários na seção dela")
	lab.home.open_area("people", "academy")
	await lab.settle()
	t.eq(Y.academy(lab).section, "funded", "pela aba")
	lab.home.open_area("start")
	lab.home.open_area("people", "academy")
	await lab.settle()
	t.eq(Y.academy(lab).section, "funded", "pelo menu, também depois de sair")
	await Y.go(lab)
	t.eq(Y.academy(lab).section, "youths", "pelo atalho, Jovens")
	lab.close()


func test_status_in_each_section(t) -> void:
	var s := A.career()
	var two: Array = A.birthdays(s).slice(0, 2).map(func(x: Array) -> String: return x[0])
	var minor: String = A.youth_ids(s).filter(func(id: String) -> bool: return A.birthdays(s).all(func(b: Array) -> bool: return b[0] != id))[0]
	A.fund(s, two[0])
	A.fund(s, minor)
	Y.adults(s, 2)
	var lab = await Y.open(s)
	var status := func(id: String) -> String: return lab.row(id).badge.text if lab.row(id).badge != null else ""
	await Y.go(lab)
	t.eq([two[0], two[1], minor].map(status), ["Financiado", "Pode assinar", "Financiado"], "Jovens")
	await lab.pick("funded")
	t.eq([status.call(two[0]), status.call(minor)], ["Pode assinar", "Financiado"], "Financiados diz quem pode assinar")
	A.run(s, "watch", {"personId": A.youth_ids(s).filter(func(id: String) -> bool: return A.row(s, id)["band"] == null and id != minor)[0]})
	await lab.pick("watched")
	t.eq(lab.panel().lists[0].rows()[0].badge.text, "Observado", "Observados")
	lab.close()


## Depois de avançar, a lista e o detalhe são os de agora (M23).
func test_after_advancing(t) -> void:
	var s := A.career()
	var id: String = A.youth_ids(s)[0]
	A.fund(s, id)
	var lab = await Y.open(s)
	await Y.go(lab, id)
	t.is_true(lab.text().contains("Pago até hoje"), "antes")
	C.go_to(s, D.at(3, 2))
	lab.home.reload()
	await lab.settle()
	t.is_true(lab.text().contains("Pago até hoje: %s" % preload("res://ui/screens/app_text.gd").currency(A.row(s, id)["funding"]["paidFeesCents"])) and lab.text().contains("Mensalidade de 1 mar"), "relido")
	lab.close()
