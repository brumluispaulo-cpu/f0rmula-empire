extends RefCounted
## DEV-026A T01 — uma validação de domínio por salvamento e uma por carga até a
## tela pronta (§4.1 e §4.2, A02), e ValidatedSnapshot criado num lugar só.

const CareerSnapshot := preload("res://core/domain/career/career_snapshot.gd")
const Coordinator := preload("res://ui/composition/save_coordinator.gd")
const Faulty := preload("res://tests/fixtures/saves/faulty_fs.gd")
const Fx := preload("res://tests/fixtures/app/app_fixture.gd")
const F := preload("res://tests/fixtures/career/career_fixtures.gd")
const RealStore := preload("res://persistence/saves/local_slot_store.gd")
const Composition := preload("res://ui/composition/career_composition.gd")
const SF := preload("res://tests/fixtures/saves/save_fixture.gd")
const ValidatedSnapshot := preload("res://core/domain/career/validated_snapshot.gd")


func test_one_per_save(t) -> void:
	var root := SF.new_root()
	var co := Coordinator.new(SF.store(root))
	co.bind_new("slot:1")
	var s := SF.session(2621)
	for i in 5:  # do primeiro arquivo à rotação das três cópias
		F.set_draft(s, {"name": "Vez %d" % i})
		var before := CareerSnapshot.validations
		t.ok(co.save(s), "salva")
		t.eq(CareerSnapshot.validations - before, 1, "salvamento %d: uma validação" % (i + 1))
		t.eq([co.slot_info("slot:1")["summary"]["name"], CareerSnapshot.validations - before], ["Vez %d" % i, 1], "e o cartão não valida")
		t.eq([co.is_dirty(s), CareerSnapshot.validations - before], [false, 1], "nem o estado \"salvo\"")
	SF.wipe(root)


func test_one_per_load_until_the_screen(t) -> void:
	for created: bool in [true, false]:
		var root := SF.new_root()
		SF.store(root).write_snapshot("slot:1", SF.created_snapshot(2622) if created else SF.draft_snapshot(2622))
		# Um serviço novo, como ao abrir o jogo, que ainda não conhece o arquivo.
		var o: Array = await Fx.open(Vector2i(1280, 720), Fx.Tokens.Profile.NORMAL, null, SF.store(root))
		var app = o[1].app
		var fresh = SF.store(root)
		app.saves.store = fresh
		var before := CareerSnapshot.validations
		app.career.load_from_slot("slot:1", 0)
		await o[0].settle(4)
		t.eq([app.current_route_id(), CareerSnapshot.validations - before], ["manager_home" if created else "team_creation", 1],
				"carregar até a tela pronta: uma validação")
		t.eq([app.saves.is_dirty(app.session), CareerSnapshot.validations - before], [false, 1], "igual ao salvo, sem capturar de novo")
		o[0].dispose()
		SF.wipe(root)


## Sem o validador da fixture: o serviço de produção não aceita dado por validar.
func test_store_takes_only_a_validated_snapshot(t) -> void:
	var root := SF.new_root()
	var st = RealStore.new(Faulty.new(), root, Composition.slot_validator(), Composition.slot_index())
	var e := SF.created_snapshot(2623)
	for value: Variant in [e, null, "x", RefCounted.new()]:
		t.eq(st.write_snapshot("slot:1", value).context.get("reason"), "snapshot_not_validated", type_string(typeof(value)))
	t.is_false(FileAccess.file_exists(SF.file(root, 1, "copy_a.f1s")), "nada gravado")
	t.ok(st.write_snapshot("slot:1", SF.validated(e)), "o validado grava")
	SF.wipe(root)


func test_validated_content_is_sealed(t) -> void:
	var v: ValidatedSnapshot = SF.validated(SF.created_snapshot(2624))
	var state: Dictionary = v.envelope()["payload"]["state"]
	t.is_true(v.envelope().is_read_only() and state.is_read_only() and state["finance"]["ledger"].is_read_only()
			and state["finance"]["ledger"][0].is_read_only(), "travado até o fundo")
	t.eq([v.career_id(), v.summary()["modality"]], [state["careerId"], "formula"], "resumo")


## Só CareerSnapshot cria o objeto, e ninguém codifica com objetos.
func test_static_one_creator(t) -> void:
	var creators: Array[String] = []
	var with_objects: Array[String] = []
	for dir: String in ["core", "modules", "persistence", "ui", "simulation"]:
		for path: String in _scripts("res://" + dir):
			var source := FileAccess.get_file_as_string(path)
			if source.contains("ValidatedSnapshot.new(") or source.contains("validated_snapshot.gd\").new("):
				creators.append(path)
			if source.contains("_with_objects("):
				with_objects.append(path)
	t.eq(creators, ["res://core/domain/career/career_snapshot.gd"], "quem cria ValidatedSnapshot")
	t.eq(with_objects, [], "var_to_bytes_with_objects proibido")


func _scripts(dir: String) -> Array[String]:
	var out: Array[String] = []
	for d in DirAccess.get_directories_at(dir):
		out.append_array(_scripts(dir + "/" + d))
	for f in DirAccess.get_files_at(dir):
		if f.ends_with(".gd"):
			out.append(dir + "/" + f)
	return out
