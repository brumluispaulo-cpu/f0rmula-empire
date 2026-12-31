extends RefCounted
## DEV-027B T11 — Empresa nos tamanhos, idiomas, margens e dados extremos da VISUAL-020
## §8: sem corte nem rolagem horizontal, alvos de toque, primeira dobra em 960 × 540, e
## nenhum código à vista. M1, M22.

const Co := preload("res://tests/fixtures/ui/company_app.gd")
const Base := preload("res://tests/integration/test_dev030a_t11_layout.gd")
const C := preload("res://tests/fixtures/modules/commercial_lab.gd")
const D := preload("res://tests/fixtures/modules/due_modules.gd")
const K := preload("res://tests/fixtures/modules/credit_lab.gd")
const L := preload("res://tests/fixtures/modules/facilities_lab.gd")
const Lab := preload("res://tests/fixtures/time/advance_lab.gd")
const Harness := preload("res://tests/support/ui_harness.gd")
const SafeArea := preload("res://ui/layout/safe_area.gd")
const Tokens := preload("res://ui/theme/ui_tokens.gd")
const Command := preload("res://core/contracts/command.gd")

const BIG := 99999999999  # US$ 999.999.999,99
const LOANS := 20
const KEEP := ["minimumPrincipalCents"]
const NEGATIVE := ["marginCents", "capMarginCents", "freeCashCents", "netCents", "expensesCents", "closingCashCents"]


## Toda quantia das respostas vira o extremo de nove dígitos, com sinal onde pode haver, e
## os empréstimos viram LOANS.
class Extreme:
	extends "res://tests/fixtures/ui/company_app.gd".Watched

	func query(q: Query) -> Result:
		var r := super(q)
		if not r.is_ok or q.type.begins_with("calendar") or not typeof(r.value) in [TYPE_ARRAY, TYPE_DICTIONARY]:
			return r
		var value: Variant = r.value.duplicate(true)
		_swell(value)
		if q.type == "economy:loans":
			var one: Dictionary = value[0]
			value = range(LOANS).map(func(i: int) -> Dictionary: return one.merged({"id": "loan:%d" % (i + 1)}, true))
		return Result.success(value)

	func _swell(value: Variant) -> void:
		if value is Array:
			for item: Variant in value:
				_swell(item)
		elif value is Dictionary:
			for key: Variant in value:
				if key is String and key.ends_with("Cents") and value[key] is int and not KEEP.has(key):
					value[key] = -BIG if NEGATIVE.has(key) else BIG
				else:
					_swell(value[key])


## 5/10: 7 contratos, 14 instalações, vencida, obra e empréstimo.
static func _session() -> RefCounted:
	var s := Co.career([L.AERO])
	C.go_to(s, D.at(1, 2))
	Lab.sign_all(s)
	K.take(s, 10000000, 36)
	C.go_to(s, D.at(10, 5))
	L.build(s, L.TRAINING)
	Lab.owe(s, "impagavel", Lab.UNPAYABLE, D.at(10, 6))
	for month in [11, 12]:
		Lab.owe(s, "mais:%d" % month, 100, D.at(month, 10))
	C.go_to(s, D.at(10, 7))
	return s


static func _codes(c: RefCounted) -> Array:
	var code := RegEx.create_from_string("[a-z]+[_:][a-z]+|company\\.|—|<null>|%[sd]")
	return c.texts().filter(func(text: String) -> bool: return code.search(text) != null)


func _walk(t, language: String, sizes: Array) -> void:
	var checks := Base.new()
	var s := _session()
	for size: Array in sizes:
		var c = await Co.open(s, "finances", size[0], size[1], language)
		c.a.app.set_insets(SafeArea.from_logical(48, 8, 16, 24))
		await c.show(Extreme.new(s, []))
		var label := "%s, %s, %d" % [language, size[0], size[1]]
		var look := func(what: String) -> void:
			await c.settle()
			checks._check(t, c.home(), "%s, %s" % [label, what])
			t.eq(_codes(c), [], "%s, %s: nenhum código" % [label, what])
			for b: Button in Harness.find_all(c.panel(), "Button"):
				if b.is_visible_in_tree() and b.get(&"title_label") != null:
					t.is_true(b.size.y >= Tokens.TOUCH_TARGET_PRIMARY - 0.5, "%s: linha de lista com 64" % what)
		c.home().open_area("company", "finances")
		await look.call("Resumo")
		t.is_true(c.node("LateCard") != null and c.node("OverdueCard") != null, "com aviso")
		await c.press("AllDue")
		await look.call("vencimentos")
		await c.section("movements")
		for part in ["income", "expenses"]:
			if c.row(part) != null:
				await c.tap(part)
		await look.call("Movimentações")
		await c.section("loans")
		t.eq(c.node("ActiveLoans").rows().size(), LOANS, "20 empréstimos")
		await look.call("Empréstimos")
		await c.tap("loan:20")
		await look.call("empréstimo")
		await c.tab("facilities")
		t.eq(c.node("Owned").rows().size() + c.node("ToBuild").rows().size(), 14, "14 instalações")
		await look.call("Instalações")
		for id: String in [L.TRAINING, L.AERO, "facility:garage", "facility:warehouse"]:
			await c.tap(id)
			await look.call(id)
			c.home().handle_back()
			await c.settle()
		await c.tab("contracts")
		t.eq(c.node("Slots").rows().size(), 7, "7 contratos")
		await look.call("Contratos")
		await c.tap("sponsor_slot:main")
		await look.call("contrato")
		c.close()


func test_sizes_in_portuguese(t) -> void:
	await _walk(t, "pt_BR", Base.SIZES)


func test_sizes_in_english(t) -> void:
	await _walk(t, "en", Base.SIZES)


## O que precisa aparecer sem rolar, nos dois tamanhos de texto (§4.7).
func test_first_fold(t) -> void:
	var checks := Base.new()
	var calm := Co.career()
	var late := Co.career()
	Lab.owe(late, "impagavel", Lab.UNPAYABLE, D.at(1, 2))
	C.go_to(late, D.at(1, 3))
	for language in ["pt_BR", "en"]:
		for profile in [Tokens.Profile.NORMAL, Tokens.Profile.LARGE]:
			var label := "%s, %d" % [language, profile]
			var c = await Co.open(calm, "finances", Vector2i(960, 540), profile, language)
			var text := func(key: String) -> String: return c.home().Text.t(key)
			t.eq(checks._in_first_fold(c.home(), [text.call("company.cash"), text.call("company.cap")]), [], "%s: caixa e teto, separados" % label)
			t.is_true(c.node("CashCard") != c.node("CapCard") and not c.texts(c.node("CashCard")).has(text.call("company.cap")), "%s: dois cartões" % label)
			await c.tab("facilities")
			t.eq(checks._in_first_fold(c.home(), [c.node("Owned").rows()[0].title_label.text, c.node("Owned").rows()[0].details_label.text]), [], "%s: a primeira instalação" % label)
			await c.tab("contracts")
			t.eq(checks._in_first_fold(c.home(), [c.node("Slots").rows()[0].title_label.text, c.node("Slots").rows()[0].details_label.text]), [], "%s: o primeiro espaço" % label)
			await c.show(late)
			await c.tab("finances")
			t.eq(checks._in_first_fold(c.home(), [text.call("economy.stage.alert")]), [], "%s: o aviso" % label)
			c.close()


## Os oito botões têm 64 de altura, e os diálogos cabem.
func test_actions_and_dialogs(t) -> void:
	for language in ["pt_BR", "en"]:
		for profile in [Tokens.Profile.NORMAL, Tokens.Profile.LARGE]:
			var s := Co.career([L.AERO])
			K.take(s, 1000000)
			L.upgrade(s, "facility:factory")
			var c = await Co.open(s, "finances", Vector2i(960, 540), profile, language)
			for step: Array in [["finances", "", "TakeLoan"], ["finances", K.loans(s)[0]["id"], "RepayLoan"], ["facilities", L.AERO, "SellLevel"], ["facilities", "facility:garage", "OrderWork"],
					["facilities", "facility:factory", "CancelWork"], ["contracts", "sponsor_slot:main", "Accept"], ["contracts", "sponsor_slot:main", "Decline"]]:
				await c.tab("contracts" if step[0] == "facilities" else "facilities")
				await c.tab(step[0])
				if step[0] == "finances":
					await c.section("loans")
				if step[1] != "":
					await c.tap(step[1])
				t.is_true(c.node(step[2]).button.size.y >= Tokens.TOUCH_TARGET_PRIMARY - 0.5, "%s com 64" % step[2])
				if not step[2] in ["RepayLoan", "OrderWork"]:
					await c.press(step[2])
					var d = c.dialog()
					var screen := Rect2(Vector2.ZERO, Vector2(960, 540))
					for part: Control in [d.title_label, d.cancel_button, d.confirm_button]:
						t.is_true(Harness.contains(screen, Harness.rect(part)), "%s, %d, %s: %s dentro da tela" % [language, profile, step[2], part.name])
					t.eq(d.title_label.get_visible_line_count(), d.title_label.get_line_count(), "título inteiro")
					d.cancel()
			c.close()
