extends RefCounted
## DEV-005 T13 — integração: catálogo real, criar sessão, consultar opções,
## escolher e limpar rascunho, capturar e restaurar, repetir comandos e
## confirmar equivalência. Sem UI, IO de save nem estado final de carreira.

const Result := preload("res://core/contracts/result.gd")
const F := preload("res://tests/fixtures/career/career_fixtures.gd")
const H := preload("res://core/application/career/career_handlers.gd")
const Composition := preload("res://ui/composition/career_composition.gd")


func test_end_to_end_flow(t) -> void:
	var created := Composition.create_new("career:flow", 31337)
	t.ok(created, "sessão criada pela composição real")
	var s: RefCounted = created.value
	var opts := F.options(s)
	t.eq(opts["initialInvestors"].size(), 5, "opções lidas do catálogo real")
	var patch := F.full_patch(opts)
	t.ok(F.set_draft(s, patch), "rascunho escolhido")
	t.ok(s.execute(F.cmd(H.CMD_CLEAR_DRAFT)), "rascunho limpo")
	t.ok(F.set_draft(s, {"name": patch["name"], "investorId": patch["investorId"]}), "nova escolha parcial")
	var snap: Dictionary = s.capture_snapshot().value
	var restored: RefCounted = Composition.restore(snap).value
	t.eq(restored.capture_snapshot().value, snap, "restaurada reproduz o snapshot exato")
	var rest := [{"countryId": patch["countryId"]}, {"symbolId": patch["symbolId"], "liveryId": patch["liveryId"]},
			{"primaryColor": patch["primaryColor"], "secondaryColor": patch["secondaryColor"]}]
	for p: Dictionary in rest:
		t.ok(F.set_draft(s, p), "original: %s" % [p.keys()])
		t.ok(F.set_draft(restored, p), "restaurada: %s" % [p.keys()])
	t.eq(F.state(restored), F.state(s), "equivalência após repetir os comandos")
	t.eq(F.state(s)["draft"], patch, "rascunho completo nas duas")
	var final := F.state(s)
	t.eq([final["phase"], final["team"], final["finance"], final["facilities"], final["nextEntitySequence"]],
			["setup_pending", null, null, [], 1], "sem estado final de carreira: rascunho não é equipe constituída")
	t.eq(s.last_sequence(), 6, "seis comandos confirmados")
	t.fails(s.execute(F.cmd("career:create_team")), Result.NOT_IMPLEMENTED, "criação final fica para o DEV-006")
