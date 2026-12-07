extends RefCounted
## DEV-002-C03 — validação estrita: término absoluto, sem aceitar quebras de
## linha finais, CR, espaços, tabulações ou caracteres adicionais.

const StableId := preload("res://core/domain/values/stable_id.gd")
const Money := preload("res://core/domain/values/money.gd")
const Int64 := preload("res://core/domain/values/int64.gd")
const Command := preload("res://core/contracts/command.gd")
const Query := preload("res://core/contracts/query.gd")

const SUFFIXES: Array[String] = ["\n", "\r\n", "\r", " ", "\t", "\n\n", "\u0000", "x"]
const PREFIXES: Array[String] = ["\n", "\r\n", " ", "\t"]


func test_stable_id_rejects_line_endings_and_extras(t) -> void:
	t.ok(StableId.validate("fixture:alpha"), "base válida")
	for suf in SUFFIXES:
		if suf == "x":
			continue  # "fixture:alphax" é um ID válido diferente
		t.is_false(StableId.is_valid("fixture:alpha" + suf), "ID + %s rejeitado" % suf.c_escape())
	for pre in PREFIXES:
		t.is_false(StableId.is_valid(pre + "fixture:alpha"), "%s + ID rejeitado" % pre.c_escape())
	t.is_false(StableId.is_valid("a\nb"), "quebra de linha no meio")


func test_money_rejects_line_endings_and_extras(t) -> void:
	t.ok_value(Money.parse_decimal("1.00", true), 100, "base válida")
	for suf in SUFFIXES:
		t.is_false(Money.parse_decimal("1.00" + suf, true).is_ok, "1.00 + %s rejeitado" % suf.c_escape())
	for pre in PREFIXES:
		t.is_false(Money.parse_decimal(pre + "1.00", true).is_ok, "%s + 1.00 rejeitado" % pre.c_escape())
	t.is_false(Money.parse_decimal("-1\n", true).is_ok, "negativo com LF")


func test_int64_text_rejects_line_endings_and_extras(t) -> void:
	t.ok_value(Int64.parse_canonical_string("5"), 5, "base válida")
	for suf in SUFFIXES:
		t.is_false(Int64.parse_canonical_string("5" + suf).is_ok, "5 + %s rejeitado" % suf.c_escape())
	for pre in PREFIXES:
		t.is_false(Int64.parse_canonical_string(pre + "5").is_ok, "%s + 5 rejeitado" % pre.c_escape())
	t.is_false(Int64.parse_canonical_string("9223372036854775807\n").is_ok, "MAX com LF")


func test_command_and_query_types_strict(t) -> void:
	t.is_false(Command.create("fixture.increment\n").is_ok, "tipo de comando com LF")
	t.is_false(Command.create("fixture.increment\r\n").is_ok, "tipo de comando com CRLF")
	t.is_false(Query.create("fixture.counter\n").is_ok, "tipo de consulta com LF")
