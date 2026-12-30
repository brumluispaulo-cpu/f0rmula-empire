extends RefCounted
## DEV-027A T06/T07 — textos por módulo: busca nas duas tabelas sem olhar o prefixo,
## erros de montagem (fragmento de fora inteiro, os outros valendo), fachada dos
## motivos, e as chaves migradas com o texto idêntico ao anterior.

const LocalizationSetup := preload("res://ui/composition/localization_setup.gd")
const Locale := preload("res://ui/screens/ui_locale.gd")
const Text := preload("res://ui/screens/app_text.gd")
const Reason := preload("res://ui/screens/reason_text.gd")
const Checker := preload("res://tools/dependency_checker.gd")

const MIGRATED := "res://tests/fixtures/ui/migrated_texts.json"
const BASE := {
	"pt_BR": {"APP": {"home.title": "Início", "home.only_pt": "só pt", "io.unknown": "erro inesperado.", "reason.shared": "Do aplicativo."}, "CREATION": {"next": "Próximo"}},
	"en": {"APP": {"home.title": "Home", "io.unknown": "unexpected error.", "reason.shared": "From the app."}, "CREATION": {"next": "Next"}},
}


static func _fragments(pt: Dictionary, en: Dictionary) -> Dictionary:
	return {"pt_BR": pt, "en": en}


func test_lookup_in_both_tables(t) -> void:
	var built := LocalizationSetup.assemble(BASE, _fragments(
			{"home": {"home.next_race": "Próxima corrida", "home.count": "%d itens"}}, {"home": {"home.next_race": "Next race", "home.count": "%d items"}}))
	t.eq(built["problems"], [] as Array[String], "sem erro")
	Locale.install(built["tables"], "en")
	t.eq([Text.t("home.title"), Text.t("home.next_race")], ["Home", "Next race"], "home.* em APP e no fragmento, as duas achadas")
	t.eq(Text.t("home.only_pt"), "só pt", "ausente em en, em APP: pt-BR")
	(built["tables"]["en"]["MODULES"] as Dictionary).erase("home.next_race")
	t.eq(Text.t("home.next_race"), "Próxima corrida", "ausente em en, no fragmento: pt-BR")
	t.eq(Text.t("home.nothing"), "", "ausente em tudo: vazio")


func test_reasons_by_code(t) -> void:
	Locale.install(LocalizationSetup.assemble(BASE, _fragments({"a": {"a.reason.full": "Cheio."}}, {"a": {"a.reason.full": "Full."}}))["tables"], "en")
	t.eq([Reason.text("full"), Reason.text("shared")], ["Full.", "From the app."], "do fragmento e do aplicativo")
	for unknown: Variant in ["codigo_inventado", "", null, 3]:
		t.eq(Reason.text(unknown), "unexpected error.", "%s: genérico, nunca o código" % [unknown])


func test_bad_fragment_stays_out(t) -> void:
	var good := {"good": {"good.a": "A %s"}}
	for case: Array in [
		["prefixo errado", {"bad": {"other.x": "x"}}, {"bad": {"other.x": "x"}}, "prefixo errado"],
		["repetida com APP", {"home": {"home.title": "x"}}, {"home": {"home.title": "x"}}, "já existe em APP"],
		["marcador diferente", {"bad": {"bad.x": "%s"}}, {"bad": {"bad.x": "%d"}}, "marcadores diferentes"],
		["idioma ausente", {"bad": {"bad.x": "x"}}, {}, "falta o idioma en"],
		["falta em en", {"bad": {"bad.x": "x", "bad.y": "y"}}, {"bad": {"bad.x": "x"}}, "falta bad.y"],
		["sobra em en", {"bad": {"bad.x": "x"}}, {"bad": {"bad.x": "x", "bad.y": "y"}}, "bad.y não existe"],
		["motivo com dono em APP", {"bad": {"bad.reason.shared": "x"}}, {"bad": {"bad.reason.shared": "x"}}, "já tem dono"],
		["motivo com dono em outro fragmento", {"bad": {"bad.reason.mine": "x"}, "good": {"good.a": "A %s", "good.reason.mine": "meu"}},
				{"bad": {"bad.reason.mine": "x"}, "good": {"good.a": "A %s", "good.reason.mine": "mine"}}, "já tem dono"],
	]:
		var built := LocalizationSetup.assemble(BASE, _fragments(good.merged(case[1], true), good.merged(case[2], true)))
		var problems: Array = built["problems"]
		t.is_true(not problems.is_empty() and problems.all(func(p: String) -> bool: return p.contains(case[3])), "%s: %s" % [case[0], problems])
		var modules: Dictionary = built["tables"]["pt_BR"]["MODULES"]
		t.is_true(modules.has("good.a"), "%s: o fragmento bom vale" % case[0])
		t.is_true(modules.keys().all(func(k: String) -> bool: return k.begins_with("good.")), "%s: nada do ruim entra" % case[0])
	t.eq(BASE["pt_BR"]["APP"]["home.title"], "Início", "as tabelas de origem não mudam")


## Dois fragmentos só repetem uma chave se um deles errar o prefixo.
func test_repeated_between_fragments(t) -> void:
	var both := {"a": {"a.x": "um"}, "b": {"a.x": "dois"}}
	var built := LocalizationSetup.assemble(BASE, _fragments(both, both))
	t.is_true(built["problems"].any(func(p: String) -> bool: return p.contains("a.x já existe em MODULES")), str(built["problems"]))
	t.eq(built["tables"]["pt_BR"]["MODULES"], {"a.x": "um"}, "vale só o dono")


## Três textos mandavam pagar o que o jogo paga sozinho: mudaram na DEV-027B §4.6. Os
## outros continuam iguais à cópia, que não é regravada.
const CHANGED := {
	"economy.stage.alert": {"pt_br": "Em atraso: há contas vencidas. Elas são pagas sozinhas, da mais antiga para a mais nova, quando houver caixa.",
			"en": "Overdue: there are unpaid bills. They are paid automatically, oldest first, as soon as there is cash."},
	"economy.reason.financial_crisis": {"pt_br": "A equipe está em crise financeira. Este gasto volta quando as contas vencidas forem pagas.",
			"en": "The team is in financial crisis. This spending returns once the overdue bills are paid."},
	"economy.reason.overdue_installments": {"pt_br": "Este empréstimo tem parcela vencida. Dá para quitar depois que ela for paga.",
			"en": "This loan has an overdue installment. You can repay it once that is paid."},
}


func test_migrated_texts_are_identical(t) -> void:
	var frozen: Dictionary = JSON.parse_string(FileAccess.get_file_as_string(MIGRATED))
	t.eq(frozen.size(), 80, "chaves migradas")
	t.eq(CHANGED.keys().filter(func(key: String) -> bool: return not frozen.values().any(func(e: Dictionary) -> bool: return e["new"] == key)), [], "as mudadas são migradas")
	var tables := LocalizationSetup.tables()
	for old: String in frozen:
		var entry: Dictionary = frozen[old]
		for pair: Array in [["pt_BR", "pt_br"], ["en", "en"]]:
			t.eq(tables[pair[0]]["MODULES"].get(entry["new"]), CHANGED.get(entry["new"], entry)[pair[1]], "%s (%s)" % [entry["new"], pair[0]])
			t.is_false(tables[pair[0]]["APP"].has(old), "%s saiu de APP (%s)" % [old, pair[0]])
	var kept: Array = tables["pt_BR"]["APP"].keys().filter(func(k: String) -> bool: return k.begins_with("reason."))
	kept.sort()
	t.eq(kept, ["reason.career_ended", "reason.compose_failed", "reason.identity_failed", "reason.refresh_failed", "reason.state_unreadable"],
			"em APP só os motivos do aplicativo e do núcleo")
	var sources := Checker.collect_project_sources()
	for path: String in sources:
		if path.begins_with("res://ui/") or path.begins_with("res://localization/"):
			var code := Checker.strip_comments(sources[path])
			for old: String in frozen:
				t.is_false(code.contains("\"%s\"" % old), "%s ainda usa %s" % [path, old])
			for prefix in ["\"home.ledger_\"", "\"staff.", "\"driver."]:
				t.is_false(code.contains(prefix), "%s ainda monta %s" % [path, prefix])
