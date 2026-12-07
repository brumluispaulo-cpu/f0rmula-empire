extends RefCounted
## DEV-006 T02 — identidade: nulos, espaços Unicode, bidi/formatos invisíveis,
## controles, texto internacional válido, comprimento, referências, cores
## canônicas e contraste como AVISO (não bloqueio). Resolve R-DEV005-01.

const Result := preload("res://core/contracts/result.gd")
const NamePolicy := preload("res://core/domain/career/team_name_policy.gd")
const ColorAdvice := preload("res://core/domain/career/color_advice.gd")
const F := preload("res://tests/fixtures/career/career_fixtures.gd")


func test_valid_international_names_stored_verbatim(t) -> void:
	var names := ["Équipe São Paulo", "東京レーシング", "Команда Север", "فريق الصحراء", "Ομάδα Αθήνα",
			"می\u200cخواهم", "Equipe 🏎️", "👩\u200d🔧 Racing", "Equipe é", "A", "x".repeat(160)]
	var s := F.session()
	for n: String in names:
		t.ok(NamePolicy.check(n), "nome válido: %s" % n.c_escape())
		t.ok(F.set_draft(s, {"name": n}), "aceito pela sessão: %s" % n.c_escape())
		t.eq(F.state(s)["draft"]["name"], n, "guardado sem normalização: %s" % n.c_escape())


func test_invalid_names(t) -> void:
	var cases := [
		["", "empty_name"], ["   ", "name_untrimmed"], ["\u3000", "name_untrimmed"],
		["\u00a0Equipe", "name_untrimmed"], ["Equipe\u2003", "name_untrimmed"], [" Equipe", "name_untrimmed"],
		["Eq\u0007uipe", "name_control_character"], ["Eq\u0085uipe", "name_control_character"], ["A\nB", "name_control_character"],
		["Eq\u2028uipe", "name_control_character"], ["\u202eAurora", "name_format_character"], ["Au\u200brora", "name_format_character"],
		["\u2066Aurora\u2069", "name_format_character"], ["Aurora\u200e", "name_format_character"], ["Au\ufeffrora", "name_format_character"],
		["Au\u2060rora", "name_format_character"], ["ㅤ", "name_format_character"], ["A\u200d", "name_format_character"],
		["\u200cA", "name_format_character"], ["A\u200d\u200dB", "name_format_character"], ["x".repeat(161), "name_too_long"],
	]
	var s := F.session()
	for c in cases:
		var r := NamePolicy.check(c[0])
		t.fails(r, Result.INVALID_ARGUMENT, "nome inválido %s" % (c[0] as String).c_escape())
		t.eq(r.context.get("reason"), c[1], "motivo de %s" % (c[0] as String).c_escape())
		var rs := F.set_draft(s, {"name": c[0]})
		t.fails(rs, Result.INVALID_ARGUMENT, "sessão recusa %s" % (c[0] as String).c_escape())
		t.eq(rs.context.keys(), ["reason", "field"], "diagnóstico só com motivo e caminho (sem o texto bruto)")
	for bad in [5, &"Aurora", ["A"]]:
		t.fails(NamePolicy.check(bad), Result.INVALID_ARGUMENT, "tipo errado: %s" % var_to_str(bad))
	t.ok(F.set_draft(s, {"name": null}), "null limpa o nome")


func test_references_and_colors(t) -> void:
	var s := F.session()
	var o := F.options(s)
	t.fails(F.set_draft(s, {"countryId": "country:zz"}), Result.NOT_FOUND, "país inexistente")
	t.fails(F.set_draft(s, {"symbolId": o["countries"][0]["id"]}), Result.NOT_FOUND, "símbolo de tipo errado")
	t.fails(F.set_draft(s, {"primaryColor": "#0e7490"}), Result.INVALID_ARGUMENT, "minúsculas não são convertidas")
	t.ok(F.set_draft(s, {"primaryColor": "#0E7490", "secondaryColor": "#0E7490"}), "cores iguais aceitas")


func test_color_warnings_do_not_block(t) -> void:
	t.eq(ColorAdvice.warnings("#000000", "#FFFFFF"), [], "alto contraste: sem aviso")
	t.eq(ColorAdvice.warnings("#123456", "#123456")[0]["reason"], "colors_identical", "iguais")
	t.eq(ColorAdvice.warnings("#1D4ED8", "#1E40AF")[0]["reason"], "colors_low_contrast", "baixo contraste")
	t.eq(ColorAdvice.warnings(null, "#FFFFFF"), [], "sem cor: sem aviso")
	t.is_true(absf(ColorAdvice.contrast_ratio("#000000", "#FFFFFF") - 21.0) < 0.01, "razão WCAG 21:1")
	var s := F.session()
	var p := F.ready_patch(F.options(s), 0)
	p["primaryColor"] = "#1D4ED8"
	p["secondaryColor"] = "#1D4ED8"
	F.set_draft(s, p)
	var q := F.quote(s)
	t.eq(q["warnings"][0]["reason"], "colors_identical", "aviso na cotação")
	t.is_true(q["canConfirm"], "aviso não bloqueia a confirmação")
	t.ok(F.confirm(s), "equipe criada com cores iguais (sem regra de negócio inventada)")
