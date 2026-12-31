extends RefCounted
## DEV-027B T07 — a obra que passa de 31/12 pergunta, sem proibir (T-08), e o contrato que
## acaba na temporada avisa 90 e 30 dias antes (T-11). M6, M7, M8 e M18.

const Co := preload("res://tests/fixtures/ui/company_app.gd")
const C := preload("res://tests/fixtures/modules/commercial_lab.gd")
const D := preload("res://tests/fixtures/modules/due_modules.gd")
const L := preload("res://tests/fixtures/modules/facilities_lab.gd")
const PendingItems := preload("res://core/application/notices/pending_items.gd")
const Tokens := preload("res://ui/theme/ui_tokens.gd")
const UiBadge := preload("res://ui/components/ui_badge.gd")


func test_work_past_the_season(t) -> void:
	for language: Array in [["pt_BR", "Termina em %s; esta versão para em 31/12. Continuar?"], ["en", "Finishes on %s; this version stops on December 31. Continue?"]]:
		for case: Array in [[15, 0, 1, 12, 30], [16, 0, 1, 12, 31], [17, 0, 2, 1, 1], [31, 23, 2, 1, 15]]:
			var s := Co.career()
			C.go_to(s, D.at(12, case[0], case[1]))
			var c = await Co.open(s, "facilities", Vector2i(1280, 720), Tokens.Profile.NORMAL, language[0])
			await c.tap(L.TRAINING)
			await c.press("OrderWork")
			var label := "%s, pedido em %d/12, %dh" % [language[0], case[0], case[1]]
			var ends: Dictionary = {"season": case[2], "month": case[3], "day": case[4]}
			if case[2] == 1:
				t.eq(c.asked(), [], "%s: sem pergunta" % label)
			else:
				t.eq([c.asked()[1], c.commands], [language[1] % c.home().Text.date_long(ends), []], "%s: pergunta" % label)
				await c.confirm()
			var at: Dictionary = L.ask(c.session(), "works").value[0]["completesAt"]
			t.eq([at["season"], at["month"], at["day"], c.commands.size()], [case[2], case[3], case[4], 1], "%s: aceita" % label)
			t.eq(c.asked(), [], "%s: um diálogo só" % label)
			c.close()


## O nível e o texto são os de `contract_notice`; quem acaba depois não avisa.
func test_contract_notice(t) -> void:
	var s := Co.career()
	C.go_to(s, D.at(1, 2))
	var by_end := {}
	for slot: Dictionary in C.ask(s, "offers").value["slots"]:
		for offer: Dictionary in slot["offers"]:
			if not by_end.has(offer["endSeason"]) and not by_end.values().has(slot["slotId"]):
				t.ok(C.accept(s, offer["id"]), "assina")
				by_end[offer["endSeason"]] = slot["slotId"]
				break
	t.is_true(by_end.size() >= 2 and by_end.has(1), "um acaba na temporada, outro não: %s" % by_end)
	for case: Array in [[10, 1, ""], [10, 2, "info"], [11, 30, "info"], [12, 1, "important"], [12, 31, "important"]]:
		C.go_to(s, D.at(case[0], case[1]))
		var c = await Co.open(Co.copy(s), "contracts")
		for season: int in by_end:
			var level: String = PendingItems.contract_notice(D.now(s), season)["level"]
			var label := "%d/%d, até a temporada %d" % [case[1], case[0], season]
			t.eq(level, case[2] if season == 1 else "", label)
			var badge: Variant = c.row(by_end[season]).badge
			t.eq(null if badge == null else [badge.text, badge.status], null if level == "" else ["Vence em 31/12", UiBadge.Status.NEUTRAL if level == "info" else UiBadge.Status.WARNING],
					"%s: na lista" % label)
			await c.tap(by_end[season])
			t.eq([c.node("Ending") != null, c.all_text().contains("A renovação chega com a virada de temporada, em versão futura")], [level != "", level != ""], "%s: no detalhe" % label)
			t.eq([c.node("Accept"), c.node("Decline")], [null, null], "%s: o espaço continua ocupado, sem rescisão" % label)
			t.is_true(c.home().handle_back(), "volta")
			await c.settle()
		c.close()
