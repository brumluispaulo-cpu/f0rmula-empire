extends RefCounted
## DEV-025A T15 — o jogador não cria equipe com o nome de uma rival; carreira que já o
## tinha continua abrindo. Alvo da M29.

const Result := preload("res://core/contracts/result.gd")
const Text := preload("res://ui/screens/team_creation/team_creation_text.gd")
const D := preload("res://tests/fixtures/modules/due_modules.gd")
const F := preload("res://tests/fixtures/career/career_fixtures.gd")
const M := preload("res://tests/fixtures/modules/sample_modules.gd")
const R := preload("res://tests/fixtures/modules/rivals_lab.gd")


func test_refused_on_quote_and_confirm(t) -> void:
	for team_name: String in ["Arrecife Racing", "ARRECIFE racing", "arrecife racing"]:
		var s := M.session(R.registry())
		t.ok(F.set_draft(s, F.ready_patch(F.options(s), 1).merged({"name": team_name}, true)), "%s: o rascunho guarda" % team_name)
		var quote := F.quote(s)
		t.eq([quote["canConfirm"], quote["problems"]], [false, [{"reason": "team_name_taken", "field": "draft.name"}]], "%s: cotação" % team_name)
		var r := F.confirm(s)
		t.eq([r.code, r.context.get("reason"), F.state(s)["phase"]], [Result.INVALID_STATE, "team_name_taken", "setup_pending"], "%s: confirmação" % team_name)
		var again := M.restore(s.capture_snapshot().value, R.registry())
		t.ok(again, "%s: o rascunho reabre" % team_name)
		t.eq(F.quote(again.value)["problems"].size(), 1, "e continua recusado")
	var s := M.session(R.registry())
	F.set_draft(s, F.ready_patch(F.options(s), 1).merged({"name": "Arrecife Racing 2"}, true))
	t.eq(F.quote(s)["problems"], [], "nome parecido é aceito")


## A regra vale ao criar, nunca ao abrir (M29).
func test_existing_career_with_that_name_opens(t) -> void:
	var e := R.created()
	for part: String in ["state", "creation"]:
		e["payload"][part]["team"]["name"] = "Arrecife Racing"
	var opened := M.restore(e, R.registry())
	t.ok(opened, "abre")
	t.ok(D.turn(opened.value), "e joga")
	t.ok(M.restore(opened.value.capture_snapshot().value, R.registry()), "e salva")


func test_the_message_exists_in_both_languages(t) -> void:
	t.eq(Text.reason("team_name_taken"), "Já existe uma equipe rival com esse nome. Escolha outro.", "pt-BR")
	for file in ["pt_br", "en"]:
		t.is_true(FileAccess.get_file_as_string("res://localization/%s.gd" % file).contains("\"reason.team_name_taken\""), file)
