extends RefCounted
## DEV-005 T03 — validação do estado: campos ausentes/extras, tipos e chaves,
## referências, data, reputação, contador, fase, tentativa de inserir saldo,
## instalações ou equipe; validação pós-comando e atomicidade.

const Result := preload("res://core/contracts/result.gd")
const F := preload("res://tests/fixtures/career/career_fixtures.gd")
const CareerState := preload("res://core/domain/career/career_state.gd")
const Loader := preload("res://core/application/career/career_catalog_loader.gd")
const CommandDispatcher := preload("res://core/application/command_dispatcher.gd")
const ApplicationSession := preload("res://core/application/application_session.gd")
const CareerHandlers := preload("res://core/application/career/career_handlers.gd")


func _index() -> Dictionary:
	return Loader.load_index(F.reader()).value


func _valid(index: Dictionary) -> Dictionary:
	return CareerState.initial_state("career:t03", index)


func _expect(t, index: Dictionary, mutate: Callable, reason: String, label: String) -> void:
	var s := _valid(index)
	mutate.call(s)
	var r := CareerState.validate(s, index)
	t.fails(r, Result.INVALID_STATE, label)
	t.eq(r.context.get("reason"), reason, "motivo: " + label)


func test_initial_state_is_valid(t) -> void:
	var index := _index()
	t.ok(CareerState.validate(_valid(index), index), "estado inicial válido")
	var with_draft := _valid(index)
	with_draft["draft"] = F.full_patch(index["creationOptions"])
	t.ok(CareerState.validate(with_draft, index), "rascunho completo válido")


func test_missing_extra_and_key_types(t) -> void:
	var index := _index()
	for k in CareerState.STATE_KEYS:
		_expect(t, index, func(s: Dictionary) -> void: s.erase(k), "missing_field", "campo ausente %s" % k)
	_expect(t, index, func(s: Dictionary) -> void: s["cashCents"] = 0, "unexpected_field", "campo extra")
	_expect(t, index, func(s: Dictionary) -> void: s[1] = "x", "key_not_string", "chave int")
	_expect(t, index, func(s: Dictionary) -> void: s["draft"].erase("name"), "missing_field", "rascunho sem campo")
	_expect(t, index, func(s: Dictionary) -> void: s["draft"]["budget"] = null, "unexpected_field", "rascunho com campo extra")
	var sn := _valid(index)
	var renamed: Dictionary = {}
	for k in sn:
		renamed[StringName(k) if k == "phase" else k] = sn[k]
	var r := CareerState.validate(renamed, index)
	t.fails(r, Result.INVALID_STATE, "chave StringName")
	t.eq(r.context.get("reason"), "key_not_string", "StringName rejeitado sem coerção")


func test_exact_types(t) -> void:
	var index := _index()
	var cases := [["season", 1.0], ["month", "1"], ["day", true], ["reputation", 10.0], ["nextEntitySequence", 1.0],
			["categoryId", &"category:f3000"], ["catalogVersion", 1], ["phase", &"setup_pending"]]
	for c in cases:
		_expect(t, index, func(s: Dictionary) -> void: s[c[0]] = c[1], "wrong_type", "tipo errado em %s (%s)" % [c[0], type_string(typeof(c[1]))])
	_expect(t, index, func(s: Dictionary) -> void: s["draft"] = [], "wrong_type", "rascunho não Dictionary")
	var nan_state := _valid(index)
	nan_state["draft"]["name"] = NAN
	t.fails(CareerState.validate(nan_state, index), Result.INVALID_STATE, "NaN rejeitado")
	var deep := _valid(index)
	var nested: Array = []
	var cur := nested
	for i in 80:
		var next: Array = []
		cur.append(next)
		cur = next
	deep["facilities"] = nested
	t.fails(CareerState.validate(deep, index), Result.INVALID_STATE, "profundidade excessiva rejeitada")
	var cyc := _valid(index)
	var loop: Array = []
	loop.append(loop)
	cyc["facilities"] = loop
	t.fails(CareerState.validate(cyc, index), Result.INVALID_STATE, "dado cíclico rejeitado")
	loop.clear()
	var obj := _valid(index)
	obj["draft"]["name"] = RefCounted.new()
	t.fails(CareerState.validate(obj, index), Result.INVALID_STATE, "Object rejeitado")


func test_dates_defaults_counter_and_phase(t) -> void:
	var index := _index()
	_expect(t, index, func(s: Dictionary) -> void: s["month"] = 2; s["day"] = 29, "invalid_date", "29 de fevereiro (sem ano civil)")
	_expect(t, index, func(s: Dictionary) -> void: s["month"] = 13, "invalid_date", "mês 13")
	_expect(t, index, func(s: Dictionary) -> void: s["day"] = 0, "invalid_date", "dia 0")
	_expect(t, index, func(s: Dictionary) -> void: s["month"] = 4; s["day"] = 30, "setup_defaults_mismatch", "data válida mas diferente do default")
	_expect(t, index, func(s: Dictionary) -> void: s["season"] = 2, "setup_defaults_mismatch", "temporada editada")
	_expect(t, index, func(s: Dictionary) -> void: s["reputation"] = 99, "setup_defaults_mismatch", "reputação editada")
	_expect(t, index, func(s: Dictionary) -> void: s["categoryId"] = "category:f1", "setup_defaults_mismatch", "categoria editada")
	_expect(t, index, func(s: Dictionary) -> void: s["nextEntitySequence"] = 0, "invalid_entity_sequence", "contador 0")
	_expect(t, index, func(s: Dictionary) -> void: s["nextEntitySequence"] = 2, "setup_has_allocations", "setup com alocação confirmada")
	_expect(t, index, func(s: Dictionary) -> void: s["phase"] = "season_running", "unsupported_phase", "fase desconhecida")
	# DEV-006: team_created passou a ser fase válida, mas só com o estado criado completo.
	_expect(t, index, func(s: Dictionary) -> void: s["phase"] = "team_created", "created_has_draft", "team_created com rascunho")
	_expect(t, index, func(s: Dictionary) -> void: s["catalogVersion"] = "1.0.1", "catalog_version_mismatch", "versão de catálogo divergente")
	_expect(t, index, func(s: Dictionary) -> void: s["careerId"] = "team:1", "invalid_career_id", "careerId sem namespace")


func test_cannot_insert_balance_facilities_or_team(t) -> void:
	var index := _index()
	_expect(t, index, func(s: Dictionary) -> void: s["finance"] = {"cashCents": 100}, "setup_has_finance", "saldo inserido")
	_expect(t, index, func(s: Dictionary) -> void: s["finance"] = 0, "setup_has_finance", "saldo zero inserido")
	_expect(t, index, func(s: Dictionary) -> void: s["team"] = {"id": "team:1"}, "setup_has_team", "equipe inserida")
	_expect(t, index, func(s: Dictionary) -> void: s["facilities"] = ["facility:headquarters"], "setup_has_facilities", "instalação inserida")
	_expect(t, index, func(s: Dictionary) -> void: s["facilities"] = {}, "setup_has_facilities", "instalações não Array")


func test_draft_references(t) -> void:
	var index := _index()
	var opts: Dictionary = index["creationOptions"]
	var cases := [
		["countryId", "country:atlantis", "unknown_reference"], ["countryId", opts["symbols"][0]["id"], "unknown_reference"],
		["symbolId", opts["countries"][0]["id"], "unknown_reference"], ["liveryId", "livery:nope", "unknown_reference"],
		["investorId", "investor:nope", "unknown_reference"], ["primaryColor", "#abcdef", "invalid_color"],
		["name", " Equipe", "name_untrimmed"], ["countryId", 5, "invalid_reference"],
	]
	for c in cases:
		_expect(t, index, func(s: Dictionary) -> void: s["draft"][c[0]] = c[1], c[2], "rascunho %s = %s" % [c[0], c[1]])


func test_post_command_validation_and_atomicity(t) -> void:
	# Manipulador estruturalmente simples, mas semanticamente inválido: o
	# validador da carreira barra antes de confirmar; nada muda.
	var index := _index()
	var d := CommandDispatcher.new()
	d.register_command("career:bad_cash", func(ctx: Dictionary, _c) -> Result:
		ctx["random"].next_int(10)
		ctx["state"]["finance"] = {"cashCents": 1000000}
		return Result.success(ctx["state"]))
	d.register_command("career:bad_counter", func(ctx: Dictionary, _c) -> Result:
		ctx["state"]["nextEntitySequence"] = 5
		return Result.success(ctx["state"]))
	var rng = F.rng()
	var validator := func(s: Dictionary) -> Result: return CareerState.validate(s, index)
	var app: ApplicationSession = ApplicationSession.create(_valid(index), d, rng, 0, validator).value
	var before := app.snapshot()
	var rng_before: Dictionary = rng.capture_state()
	for type in ["career:bad_cash", "career:bad_counter"]:
		var r := app.execute(F.cmd(type))
		t.fails(r, Result.INVALID_STATE, "%s barrado pelo validador pós-comando" % type)
		t.eq(app.snapshot(), before, "%s: estado preservado" % type)
		t.eq(app.last_sequence(), 0, "%s: sequência preservada" % type)
		t.eq(rng.capture_state(), rng_before, "%s: RNG restaurado" % type)
	var invalid_start := _valid(index)
	invalid_start["team"] = {}
	t.fails(ApplicationSession.create(invalid_start, d, rng, 0, validator), Result.INVALID_STATE, "validador também na criação")
	var bad_validator := func(_s: Dictionary) -> Variant: return 42
	t.fails(ApplicationSession.create(_valid(index), d, rng, 0, bad_validator), Result.INTERNAL_ERROR, "validador com retorno malformado")
	t.fails(ApplicationSession.create(_valid(index), CareerHandlers.build_dispatcher(index), rng, 0, Callable(RefCounted.new(), "nao_existe")),
			Result.INVALID_ARGUMENT, "validador inválido")
