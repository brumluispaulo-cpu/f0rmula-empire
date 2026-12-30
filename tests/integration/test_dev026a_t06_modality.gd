extends RefCounted
## DEV-026A T06 — modalidade no snapshot v6 (§4.6, A07): entra na conversão, não
## muda depois da criação, e a desconhecida é de outra versão, não estrago.

const Composition := preload("res://ui/composition/career_composition.gd")
const Coordinator := preload("res://ui/composition/save_coordinator.gd")
const D := preload("res://tests/fixtures/modules/due_modules.gd")
const FormatV1 := preload("res://tests/fixtures/saves/format_v1.gd")
const Legacy := preload("res://tests/fixtures/modules/legacy_saves.gd")
const LegacySnapshots := preload("res://tests/fixtures/modules/legacy_snapshots.gd")
const PL := preload("res://tests/fixtures/saves/pers_lab.gd")
const Result := preload("res://core/contracts/result.gd")
const SF := preload("res://tests/fixtures/saves/save_fixture.gd")


func _state_of(e: Dictionary) -> Array:
	var root := SF.new_root()
	PL.plant(root, 1, "a", FormatV1.encode(1, 1, 1, e).value)
	var info: Dictionary = SF.store(root).inspect("slot:1").value
	SF.wipe(root)
	return [info["state"], info["reason"]]


func test_new_and_converted_careers(t) -> void:
	for e: Dictionary in [SF.created_snapshot(2670), Composition.restore(Legacy.envelope("D20_TEAM")).value.capture_snapshot().value]:
		t.eq([e["schemaVersion"], e["payload"]["state"]["modality"], e["payload"]["creation"]["modality"]], [6, "formula", "formula"], "estado e prova")
	t.eq(SF.draft_snapshot(2670)["payload"]["state"]["modality"], "formula", "rascunho")


func test_old_save_with_the_field_is_tampered(t) -> void:
	for part: String in ["state", "creation"]:
		var e: Dictionary = LegacySnapshots.as_v5(SF.created_snapshot(2671))
		t.eq(_state_of(e), ["ok", ""], "controle")
		e["payload"][part]["modality"] = "formula"
		t.eq(_state_of(e), ["corrupt", "snapshot_modality_unexpected"], "v5 com o campo em " + part)
	for name: String in ["V2_TEAM", "V4_TEAM"]:
		var e := Legacy.envelope(name)
		e["payload"]["state"]["modality"] = "stock"
		t.eq(_state_of(e), ["corrupt", "snapshot_modality_unexpected"], name)


func test_unknown_is_from_another_version(t) -> void:
	var e := SF.created_snapshot(2672)
	e["payload"]["state"]["modality"] = "stock"
	e["payload"]["creation"]["modality"] = "stock"
	t.eq(_state_of(e), ["incompatible", "snapshot_modality_unknown"], "preservada")
	# Uma categoria maior pode passar dos tetos deste jogo, que dariam corrompida.
	var many: Array = []
	many.resize(200000)
	many.fill(1)
	e["payload"]["modules"]["market"]["data"]["offers"] = many
	var r := Composition.restore(e)
	t.eq([r.code, r.context["reason"]], [Result.NOT_IMPLEMENTED, "modality_unknown"], "conferida antes dos tetos (M8)")
	t.eq(_state_of(e), ["incompatible", "snapshot_modality_unknown"], "e das seções")


func test_missing_or_changed(t) -> void:
	for case: Array in [["state", 7], ["state", null], ["creation", "stock"]]:
		var e := SF.created_snapshot(2673)
		e["payload"][case[0]]["modality"] = case[1]
		t.is_true(_state_of(e)[0] in ["corrupt", "incompatible"], "%s = %s: %s" % [case[0], case[1], _state_of(e)])
	var gone := SF.created_snapshot(2673)
	gone["payload"]["state"].erase("modality")
	t.eq(_state_of(gone)[0], "corrupt", "campo a menos")


func test_shown_on_the_card(t) -> void:
	var lines := Coordinator.summary_lines(SF.validated(SF.created_snapshot(2674)).summary())
	t.is_true(str(lines[-1]).begins_with("Fórmula Empire • Empire Bronze"), str(lines))
