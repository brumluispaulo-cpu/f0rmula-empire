extends RefCounted

const C := preload("res://tests/experiments/calendar_engine/calendar_engine.gd")
const D := preload("res://tests/experiments/calendar_engine/calendar_date.gd")
const F := preload("res://tests/experiments/calendar_engine/fixtures.gd")
const R := preload("res://tests/experiments/calendar_engine/reference.gd")
const E := preload("res://tests/experiments/calendar_engine/evidence_set.gd")
const MAX := 9223372036854775807


func test_t01_datas(ctx) -> void:
	ctx.ok_value(D.encode(1, 1, 1), 0, "Início")
	ctx.ok_value(D.encode(2, 1, 1), 365 * 86400, "Virada")
	ctx.ok_value(D.encode(1, 1, 4), D.TURN, "72 horas")
	ctx.ok_value(D.encode(1, 1, 1, 1, 2, 3), 3723, "Unidade")
	for month in range(1, 13):
		var date := [17, month, D.DAYS[month - 1], 23, 59, 59]
		var encoded := D.encode(date[0], date[1], date[2], date[3], date[4], date[5])
		ctx.ok_value(D.decode(encoded.value), date, "Último segundo do mês")
		var next := [17, month + 1, 1, 0, 0, 0] if month < 12 else [18, 1, 1, 0, 0, 0]
		ctx.ok_value(D.decode(encoded.value + 1), next, "Fronteira")
	for args in [[0, 1, 1], [1, 0, 1], [1, 2, 29], [1, 1, 0], [1, 13, 1], [1.0, 1, 1], [MAX, 1, 1]]:
		ctx.is_false(D.encode(args[0], args[1], args[2]).is_ok, "Data inválida")
	ctx.is_false(D.encode(1, 1, 1, -1).is_ok, "Hora negativa")
	ctx.is_false(D.encode(1, 1, 1, 0, 60).is_ok, "Minuto inválido")
	ctx.is_false(D.decode(-1).is_ok, "Instante negativo")
	ctx.is_false(D.decode(0.0).is_ok, "Instante fracionário")
	var last: Array = D.decode(MAX).value
	ctx.ok_value(D.encode(last[0], last[1], last[2], last[3], last[4], last[5]), MAX, "Último int64")


func test_t02_gates(ctx) -> void:
	for target in [0, 25, D.TURN, D.TURN + 1]:
		var engine := _new()
		ctx.ok(engine.start_activity("a", "obra", "r", D.TURN * 4), "Obra")
		ctx.ok(engine.add_events([C.event("z", target, "gate"), C.event("a", target, "gate")]), "Inserção")
		ctx.ok(engine.advance_turn(), "Primeiro turno")
		ctx.eq(engine.now, mini(target, D.TURN), "Parada exata")
		ctx.eq(engine.progress("a"), engine.now, "Progresso pela duração efetiva")
		if target > D.TURN:
			ctx.eq(engine.phase, "gerenciamento", "Fora do turno")
			ctx.ok(engine.advance_turn(), "Turno seguinte")
		ctx.eq(engine.current_gate().get("id"), "a", "ID desempata")
		var prior := engine.snapshot()
		for attempt in range(2):
			ctx.is_false(engine.advance_turn().is_ok, "Gate bloqueia")
			ctx.is_false(engine.resolve_gate("errado").is_ok, "ID incorreto")
		ctx.eq(engine.snapshot(), prior, "Comandos inválidos são neutros")
		ctx.ok(engine.resolve_gate("a"), "Primeiro gate")
		ctx.ok(engine.advance_turn(), "Segundo gate no instante atual")
		ctx.eq(engine.now, target, "Tempo imóvel")
		ctx.ok(engine.resolve_gate("z"), "Segundo gate")
		ctx.ok(engine.advance_turn(), "Turno integral novo")
		ctx.eq(engine.now, target + D.TURN, "Sem sobra do turno anterior")


func test_t03_agenda(ctx) -> void:
	var engine := _new()
	var high := D.TURN
	ctx.ok(engine.start_activity("a", "obra", "r", high), "Conclusão coincidente")
	var rows := [C.event("gate", high, "gate"), C.event("folha", high, "folha"),
		C.event("antes", high - 1, "automatico"), C.event("depois", high + 1, "automatico")]
	ctx.ok(engine.add_events(rows), "Agenda fora de ordem")
	rows[0]["at"] = 0
	ctx.is_false(engine.add_events([C.event("folha", 0, "folha")]).is_ok, "ID duplicado")
	ctx.ok(engine.advance_turn(), "Vencidos antes do gate")
	ctx.eq(_ids(engine), ["antes", "fim/a", "folha", "gate"], "Prioridade e cópia")
	ctx.is_false(engine.add_events([C.event("passado", high - 1, "automatico")]).is_ok, "No passado")
	ctx.ok(engine.resolve_gate("gate"), "Resolver")
	ctx.ok(engine.advance_interval(1), "Após limite")
	ctx.eq(_ids(engine), ["antes", "fim/a", "folha", "gate", "depois"], "Cada evento uma vez")
	var cycle := _new()
	ctx.ok(cycle.add_events([C.event("ok", 1, "folha"), C.event("reagenda", 1, "ciclo_teste")]), "Callback cíclico")
	var before := cycle.snapshot()
	ctx.is_false(cycle.advance_turn().is_ok, "Reagendamento rejeitado")
	ctx.eq(cycle.snapshot(), before, "Rollback integral do ciclo")
	var crowded := _new()
	var overflow: Array[Dictionary] = []
	for index in range(C.LIMIT_SAME_SECOND + 1):
		overflow.append(C.event("auto/%04d" % index, 2, "automatico"))
	var empty := crowded.snapshot()
	ctx.is_false(crowded.add_events(overflow).is_ok, "Limite por instante na inserção")
	ctx.eq(crowded.snapshot(), empty, "Lote não entra parcialmente")
	ctx.ok(crowded.add_events(overflow.slice(0, C.LIMIT_SAME_SECOND)), "Capacidade exata")
	ctx.ok(crowded.advance_interval(2), "Consumir capacidade")
	var consumed := crowded.snapshot()
	ctx.is_false(crowded.add_events([overflow[-1]]).is_ok, "Limite já consumido no mesmo segundo")
	ctx.eq(crowded.snapshot(), consumed, "Limite cumulativo")
	_roundtrip(ctx, crowded)


func test_t04_atividades(ctx) -> void:
	var engine := C.new()
	for kind in ["pesquisa", "teste"]:
		ctx.is_false(engine.start_activity(kind, kind, "r", 1).is_ok, "Pré-calendário")
	ctx.ok(engine.start_activity("m", "montagem", "box", 5400), "Montagem sem avanço grátis")
	ctx.is_false(engine.advance_turn().is_ok, "Calendário ainda fechado")
	ctx.eq(engine.progress("m"), 0, "Relógio imóvel")
	ctx.ok(engine.start_calendar(1), "Iniciar calendário")
	ctx.ok(engine.start_activity("longa", "obra", "canteiro", D.YEAR + 40), "Cruza meses e ano")
	ctx.is_false(engine.start_activity("conflito", "obra", "canteiro", 1).is_ok, "Recurso reservado")
	ctx.ok(engine.advance_interval(1200), "Parte da montagem")
	ctx.ok(engine.start_activity("p", "pesquisa", "lab", 8000), "Começa no meio")
	ctx.eq(engine.progress("p"), 0, "Sem progresso retroativo")
	ctx.ok(engine.advance_interval(1300), "Atividades simultâneas")
	ctx.ok(engine.cancel_activity("p"), "Cancelar")
	_drive(ctx, engine, D.YEAR + 41, D.TURN)
	ctx.eq(engine.progress("p"), 1300, "Cancelamento congela")
	ctx.eq(engine.progress("m"), 5400, "Montagem termina")
	ctx.eq(engine.progress("longa"), D.YEAR + 40, "Duração longa exata")
	ctx.eq(_ids(engine), ["fim/m", "fim/longa"], "Conclusões únicas")


func test_t05_sessoes(ctx) -> void:
	var gp := {"gp": 1, "track": 6, "sunday": 62, "night": true}
	var active := F.weekend(1, 1, gp)
	var other := F.weekend(1, 2, gp)
	ctx.eq(active.map(func(row): return row["kind"]), ["preparacao", "treino_1", "treino_2", "quali", "corrida"], "Sem sprint")
	ctx.eq(active.map(func(row): return row["at"]), [59 * D.DAY + 9 * 3600, 60 * D.DAY + 11 * 3600,
		60 * D.DAY + 15 * 3600, 61 * D.DAY + 14 * 3600, 62 * D.DAY + 20 * 3600], "Quinta a domingo noturno")
	ctx.eq(F.QUALI_MINUTES, [18, 15, 12], "Fases")
	ctx.eq(active.map(func(row): return row["data"]["duration"]), [0, 2100, 2100, 3540, 5400], "Durações da fixture")
	var engine := _new()
	ctx.ok(engine.add_events(active + other), "Duas categorias simultâneas")
	_drive(ctx, engine, active[0]["at"], D.TURN)
	ctx.ok(engine.start_activity("o", "obra", "r", D.YEAR), "Ativa durante sessões")
	var practice: int = active[1]["at"]
	while engine.now < practice:
		ctx.ok(engine.advance_interval(mini(D.TURN, practice - engine.now)), "Até treino")
	ctx.eq(engine.current_gate()["id"], active[1]["id"], "Categoria ativa bloqueia")
	var view := engine.current_gate()
	view["data"]["duration"] = 1
	ctx.eq(engine.current_gate()["data"]["duration"], 2100, "Consulta defensiva")
	ctx.is_true(engine.manual_save_allowed(), "Save entre sessões")
	ctx.ok(engine.resolve_gate(engine.current_gate()["id"]), "Início da sessão")
	ctx.ok(engine.pause_session(), "Pausa")
	var before := engine.snapshot()
	ctx.is_false(engine.manual_save_allowed(), "Save vedado pausado")
	ctx.is_false(engine.finish_session(2100).is_ok, "Pausa impede conclusão")
	ctx.eq(engine.snapshot(), before, "Pausa preserva tempo e progresso")
	ctx.ok(engine.resume_session(), "Retomada")
	ctx.is_false(engine.manual_save_allowed(), "Save vedado ativo")
	var partial := engine.progress("o")
	ctx.is_false(engine.finish_session(2099).is_ok, "Duração incorreta")
	ctx.ok(engine.finish_session(2100), "Fim exato")
	ctx.eq(engine.progress("o"), partial + 2100, "Obra progride em sessão")
	ctx.eq(engine.snapshot()["signals"], [], "Sem autosave no treino")
	_drive(ctx, engine, active[-1]["at"] + 5400, D.TURN)
	ctx.eq(engine.snapshot()["signals"], [["autosave", active[-1]["at"] + 5400, active[-1]["id"]]], "Autosave ao fim da corrida ativa")


func test_t06_calendarios(ctx) -> void:
	var covered := {}
	for category in [1, 2, 3]:
		var gps := F.calendar(1, 91037, category)
		ctx.is_true(F.valid_calendar(gps), "24 GPs válidos")
		for gp in gps:
			covered[gp["track"]] = true
		ctx.eq(gps, F.calendar(5, 91037, category), "Mesma revisão até a quinta")
		ctx.is_true(gps != F.calendar(6, 91037, category), "Revisão na sexta")
		var invalid := gps.duplicate(true)
		invalid[1]["track"] = invalid[0]["track"]
		ctx.is_false(F.valid_calendar(invalid), "Pista duplicada")
		invalid[1] = gps[1].duplicate()
		invalid[1]["sunday"] = invalid[0]["sunday"]
		ctx.is_false(F.valid_calendar(invalid), "Final de semana duplicado")
		ctx.is_false(F.valid_calendar(gps.slice(1)), "Cobertura incompleta")
	ctx.eq(covered.size(), 48, "Catálogo sintético fixo")
	var five := F.season_events(5, 91037, true)
	var six := F.season_events(6, 91037, false)
	ctx.eq(five.filter(func(row): return row["kind"] == "anuncio").size(), 1, "Anúncio")
	ctx.eq(six.filter(func(row): return row["kind"] == "regulamento").size(), 1, "Aplicação")
	var engine := _new()
	var year_close: Array = five.filter(func(row): return row["kind"] in C.YEAR_STEPS)
	year_close.reverse()
	ctx.ok(engine.add_events(year_close), "Fechamento inserido invertido")
	_drive(ctx, engine, 5 * D.YEAR, D.TURN)
	ctx.eq(engine.journal_since(0).slice(1).map(func(row): return row[2]["kind"]),
		["classificacao_anual", "premiacoes", "multas", "bonus", "envelhecimento", "transicoes", "contratos", "abertura"], "Fechamento normativo")


func test_t07_obrigacoes(ctx) -> void:
	var engine := _new()
	var ninety := 90 * D.DAY
	var rows := [C.event("venc/a", 5, "vencimento", {"obligation": "a"}),
		C.event("pag/a", 5 + ninety + 1, "quitacao", {"obligation": "a"})]
	rows.append_array(F.obligation("b", 7, 7 + ninety - 1))
	rows.append_array(F.obligation("c", 8, 8 + ninety))
	rows.append_array(F.obligation("reincidente", 10))
	ctx.ok(engine.add_events(rows), "Obrigações com prazos relativos")
	_drive(ctx, engine, 5 + ninety - 1, D.TURN)
	ctx.eq(_supervision(engine), [], "Nem um segundo antes")
	_drive(ctx, engine, ninety + 11, D.TURN)
	ctx.eq(_supervision(engine), [["supervisao", 5 + ninety, "a"], ["supervisao", 10 + ninety, "reincidente"]],
		"Quitação antes/no prazo evita supervisão; dois descumprimentos distintos")
	ctx.eq(engine.snapshot()["obligations"].keys(), ["reincidente"], "Quitação tardia encerra dívida sem apagar histórico")
	_roundtrip(ctx, engine)


func test_t08_restore_rollback(ctx) -> void:
	var engine := _new()
	var sports := {"duration": 10, "category": 1, "gp": 1, "track": 1}
	ctx.ok(engine.add_events([C.event("race", 20, "corrida", sports), C.event("auto", 25, "folha")]), "Agenda inicial")
	_roundtrip(ctx, engine)
	ctx.ok(engine.advance_turn(), "Gate")
	_roundtrip(ctx, engine)
	ctx.ok(engine.resolve_gate("race"), "Em sessão")
	_roundtrip(ctx, engine)
	ctx.ok(engine.pause_session(), "Pausada")
	_roundtrip(ctx, engine)
	ctx.ok(engine.resume_session(), "Retomar")
	ctx.ok(engine.finish_session(10), "Após sessão")
	_roundtrip(ctx, engine)
	var snapshot := engine.snapshot()
	for change in [{"season": 9}, {"category": "1"}, {"phase": "gate"}, {"sequence": 999},
			{"signals": []}, {"queue": [C.event("autorizado", 1, "folha")]}, {"history": []}]:
		var corrupt := snapshot.duplicate(true)
		corrupt.merge(change, true)
		ctx.is_false(engine.restore(corrupt).is_ok, "Snapshot inválido")
		ctx.eq(engine.snapshot(), snapshot, "Recusa atômica")
	var second := _new()
	ctx.ok(second.restore(snapshot), "Clone")
	ctx.ok(second.advance_interval(2), "Somente clone avança")
	ctx.eq(engine.snapshot(), snapshot, "Carreiras isoladas")
	var faulty := _new()
	ctx.ok(faulty.start_activity("a", "obra", "r", 2), "Conclusão antes do erro")
	ctx.ok(faulty.add_events([C.event("erro", 3, "falha_teste")]), "Falha injetada")
	var prior := faulty.snapshot()
	ctx.is_false(faulty.advance_turn().is_ok, "Falha em callback")
	ctx.eq(faulty.snapshot(), prior, "Conclusão e sinais não escapam")
	var edge := _new()
	var near := edge.snapshot()
	near["now"] = MAX - 1
	near["season"] = D.decode(MAX - 1).value[0]
	ctx.ok(edge.restore(near), "Estado próximo ao limite")
	ctx.is_false(edge.advance_turn().is_ok, "Overflow de avanço")
	ctx.is_false(edge.start_activity("long", "obra", "r", 2).is_ok, "Overflow de atividade")
	ctx.eq(edge.snapshot(), near, "Overflow sem mutação")
	var conflict := _new()
	ctx.ok(conflict.add_events([C.event("r", 0, "corrida", sports), C.event("g", 5, "gate")]), "Conflito de sessão")
	ctx.ok(conflict.advance_turn(), "Parar antes do conflito")
	var conflict_state := conflict.snapshot()
	ctx.is_false(conflict.resolve_gate("r").is_ok, "Sessão incompatível rejeitada")
	ctx.eq(conflict.snapshot(), conflict_state, "Gate original intacto")


func test_t09_particoes_mutacoes(ctx) -> void:
	var rows := [C.event("g", 500, "gate"), C.event("b", 500, "rivais"),
		C.event("a", 500, "vencimento", {"obligation": "ob"}), C.event("f", 1000, "automatico")]
	var big := _new()
	var small := _new()
	ctx.ok(big.start_activity("o", "obra", "r", 500), "Obra")
	ctx.ok(small.start_activity("o", "obra", "r", 500), "Obra")
	ctx.ok(big.add_events(rows), "Agenda")
	rows.reverse()
	ctx.ok(small.add_events(rows), "Inversão")
	_drive(ctx, big, 1500, D.TURN)
	_drive(ctx, small, 1500, 61)
	ctx.eq(small.snapshot(), big.snapshot(), "Partições preservam estado integral")
	_roundtrip(ctx, big)
	var missing_deadline := big.snapshot()
	missing_deadline["queue"].clear()
	ctx.is_false(big.restore(missing_deadline).is_ok, "Snapshot sem prazo futuro rejeitado")
	rows.append(C.event("fim/o", 500, "conclusao", {"activity": "o"}))
	var oracle := R.new().run(rows, 1500, 67, 1)
	var history := big.journal_since(0)
	history.remove_at(1) # início de atividade, verificado pelo estado e duração abaixo
	ctx.eq(history, oracle["history"], "Oráculo independente de seleção")
	var expected := {"trace": oracle["history"], "now": 1500, "gate_at": 500, "progress": 500,
		"paused_elapsed": 0, "overflow_accepted": false}
	var measured := {"trace": history, "now": big.now, "gate_at": history[4][1],
		"progress": big.progress("o"), "paused_elapsed": _paused_elapsed(), "overflow_accepted": D.encode(MAX, 1, 1).is_ok}
	ctx.eq(measured, expected, "Resultado íntegro")
	for mutation in ["pular", "duplicar", "prioridade", "gate_at", "progress", "paused_elapsed", "overflow_accepted"]:
		var artificial := measured.duplicate(true)
		match mutation:
			"pular":
				artificial["trace"].remove_at(2)
			"duplicar":
				artificial["trace"].insert(3, artificial["trace"][2])
			"prioridade":
				var first: Array = artificial["trace"][2]
				artificial["trace"][2] = artificial["trace"][3]
				artificial["trace"][3] = first
			"overflow_accepted":
				artificial[mutation] = true
			_:
				artificial[mutation] += 1
		ctx.is_false(artificial == expected, "Oráculo rejeita saída mutada: " + mutation)


func test_c01_agenda_prospectiva(ctx) -> void:
	var engine := C.new()
	_roundtrip(ctx, engine)
	_accepted(ctx, engine, engine.start_calendar(2), "Início")
	var due := 10
	var deadline := due + 90 * D.DAY
	var debt := {"obligation": "contrato"}
	var payment := C.event("pago", deadline, "quitacao", debt)
	var invalid := [C.event("devido", due, "vencimento", debt), payment,
		C.event("pago-novamente", deadline + 1, "quitacao", debt)]
	var before := engine.snapshot()
	ctx.is_false(engine.add_events(invalid).is_ok, "Duas quitações no mesmo lote")
	ctx.eq(engine.snapshot(), before, "Rollback de lote inválido")
	invalid.pop_back()
	invalid.append(C.event("prazo-adulterado", deadline - 1, "recuperacao", debt))
	ctx.is_false(engine.add_events(invalid).is_ok, "Recuperação antes de 90 dias")
	ctx.eq(engine.snapshot(), before, "Prazo rejeitado atomicamente")
	var rows := [C.event("devido", due, "vencimento", debt), payment,
		C.event("fim-prazo", deadline, "recuperacao", debt),
		C.event("nova-fatura", deadline + 1, "vencimento", debt)]
	_accepted(ctx, engine, engine.add_events(rows), "Igualdade no prazo e reincidência com mesmo token")
	var reverse := C.new()
	_accepted(ctx, reverse, reverse.start_calendar(2), "Início invertido")
	rows.reverse()
	_accepted(ctx, reverse, reverse.add_events(rows), "Mesmo lote invertido")
	ctx.eq(reverse.snapshot(), engine.snapshot(), "Ordem de inserção não muda resultado")
	before = engine.snapshot()
	ctx.is_false(engine.add_events([C.event("duplo", deadline - 1, "quitacao", debt)]).is_ok, "Duplicata entre lotes")
	ctx.eq(engine.snapshot(), before, "Segunda quitação não altera agenda")
	_accepted(ctx, engine, engine.advance_interval(due), "Vencimento")
	while engine.now < deadline + 1:
		var advanced := engine.advance_interval(mini(D.TURN, deadline + 1 - engine.now))
		_accepted(ctx, engine, advanced, "Avançar até reincidência")
		if not advanced.is_ok:
			return
	ctx.eq(engine.snapshot()["obligations"]["contrato"]["due"], deadline + 1, "Reincidência só após extinção da anterior")
	_accepted(ctx, engine, engine.start_activity("obra", "obra", "r", 15), "Reservar ID da conclusão")
	_accepted(ctx, engine, engine.cancel_activity("obra"), "Cancelar")
	before = engine.snapshot()
	ctx.is_false(engine.add_events([C.event("fim/obra", engine.now + 1, "folha")]).is_ok, "ID cancelado segue reservado")
	ctx.eq(engine.snapshot(), before, "Recusa mantém ID reservado")
	var capacity := _new()
	var bills: Array[Dictionary] = []
	for index in range(C.MAX_OBLIGATIONS + 1):
		bills.append(C.event("f/%04d" % index, index, "vencimento", {"obligation": "f-%04d" % index}))
	before = capacity.snapshot()
	ctx.is_false(capacity.add_events(bills).is_ok, "Capacidade futura de obrigações")
	ctx.eq(capacity.snapshot(), before, "Capacidade não causa commit parcial")
	_accepted(ctx, capacity, capacity.add_events(bills.slice(0, C.MAX_OBLIGATIONS)), "Capacidade exata de obrigações futuras")


func test_c02_restore_estrito(ctx) -> void:
	var engine := _new()
	var sport := {"duration": 5, "category": 1, "gp": 1, "track": 1}
	_accepted(ctx, engine, engine.start_activity("obra", "obra", "r", 20), "Obra")
	_accepted(ctx, engine, engine.add_events([C.event("f", 1, "vencimento", {"obligation": "f"}),
		C.event("race", 7, "corrida", sport)]), "Agenda")
	_accepted(ctx, engine, engine.advance_turn(), "Gate")
	_accepted(ctx, engine, engine.resolve_gate("race"), "Sessão")
	_accepted(ctx, engine, engine.pause_session(), "Pausa")
	var baseline := engine.snapshot()
	ctx.is_true(baseline["obligations"].has("f"), "Obrigação de controle registrada")
	if not baseline["obligations"].has("f"):
		return
	var invalid := []
	var bad := baseline.duplicate(true)
	bad["gate"]["at"] = 7.0
	invalid.append(bad)
	bad = baseline.duplicate(true)
	bad["activities"]["obra"]["kind"] = &"obra"
	invalid.append(bad)
	bad = baseline.duplicate(true)
	bad["activities"]["obra"]["stopped"] = false
	invalid.append(bad)
	bad = baseline.duplicate(true)
	bad["obligations"]["f"]["paid"] = 0
	invalid.append(bad)
	bad = baseline.duplicate(true)
	bad.erase("phase")
	bad[&"phase"] = "pausada"
	invalid.append(bad)
	bad = baseline.duplicate(true)
	bad["activities"]["obra"]["extra"] = true
	invalid.append(bad)
	bad = baseline.duplicate(true)
	bad["gate"]["data"]["duration"] = Callable()
	invalid.append(bad)
	bad = baseline.duplicate(true)
	bad["signals"] = [PackedStringArray(["autosave"])]
	invalid.append(bad)
	bad = baseline.duplicate(true)
	bad["queue"].append(C.event("muito-tarde", MAX - 2, "corrida", sport))
	invalid.append(bad)
	bad = baseline.duplicate(true)
	bad["queue"].push_front(C.event("gate-incompativel", 10, "gate"))
	invalid.append(bad)
	bad = baseline.duplicate(true)
	var cycle := []
	cycle.append(cycle)
	bad["history"].append(cycle)
	bad["sequence"] += 1
	invalid.append(bad)
	for index in range(invalid.size()):
		ctx.is_false(engine.restore(invalid[index]).is_ok, "Restore inválido %d" % index)
		ctx.eq(engine.snapshot(), baseline, "Sessão pausada preservada")
	cycle.clear()
	ctx.is_false(engine.add_events([C.event("gate-incompativel", 10, "gate")]).is_ok, "Inserção em sessão pausada")
	ctx.eq(engine.snapshot(), baseline, "Inserção preserva sessão pausada")
	_accepted(ctx, engine, engine.resume_session(), "Retomar após recusas")
	_accepted(ctx, engine, engine.finish_session(5), "Concluir após recusas")
	var completed := engine.snapshot()
	bad = completed.duplicate(true)
	var late := C.event("late", 13, "folha")
	bad["history"].insert(bad["history"].size() - 1, ["evento", 13, late])
	bad["sequence"] += 1
	bad["now"] = 13
	var late_result := engine.restore(bad)
	ctx.is_false(late_result.is_ok, "Automático depois do fim lógico de sessão")
	ctx.eq(late_result.context.get("reason"), "snapshot_evento", "Rejeição no evento, antes de ler fim_sessao")
	ctx.eq(engine.snapshot(), completed, "Sessão concluída preservada")
	bad = completed.duplicate(true)
	bad["signals"][0][0] = &"autosave"
	ctx.is_false(engine.restore(bad).is_ok, "Tipo do sinal")
	ctx.eq(engine.snapshot(), completed, "Sinais preservados")
	var distant := _new().snapshot()
	var overflowing := C.event("race-muito-tarde", MAX - 2, "corrida", sport)
	distant["history"].append(["evento", MAX - 2, overflowing])
	distant["sequence"] += 1
	distant["now"] = MAX - 2
	distant["season"] = D.decode(MAX - 2).value[0]
	distant["phase"] = "gate"
	distant["gate"] = overflowing
	ctx.is_false(engine.restore(distant).is_ok, "Sessão no histórico excede int64")
	ctx.eq(engine.snapshot(), completed, "Overflow não altera sessão receptora")


func _accepted(ctx, engine: C, result, message: String) -> void:
	ctx.ok(result, message)
	_roundtrip(ctx, engine)


func test_c03_oraculo_com_obrigacoes_e_atividades(ctx) -> void:
	var sport := {"duration": 200, "category": 1, "gp": 1, "track": 1}
	var horizon := 91 * D.DAY
	var activity := [{"id": "curta", "kind": "obra", "resource": "r1", "duration": 1200},
		{"id": "longa", "kind": "pesquisa", "resource": "r2", "duration": 92 * D.DAY}]
	var rows := [C.event("race", 1100, "corrida", sport), C.event("gate", 1300, "gate"),
		C.event("leaf", 1150, "folha"), C.event("rival", 1150, "rivais")]
	rows.append_array(F.obligation("pontual", 1150, 1150 + 90 * D.DAY))
	rows.append_array(F.obligation("vencida", 1200))
	rows.append_array(F.obligation("tardia", 1250, 1251 + 90 * D.DAY))
	var reference := R.new().run(rows, horizon, 5 * 3600 + 11, 1, activity)
	for quantum in [D.TURN, 14399]:
		var engine := _new()
		ctx.ok(engine.add_events(rows), "Agenda com obrigações")
		for work in activity:
			ctx.ok(engine.start_activity(work["id"], work["kind"], work["resource"], work["duration"]), "Atividade")
		_drive(ctx, engine, horizon, quantum)
		var actual := engine.snapshot()
		for key in ["now", "history", "signals", "obligations"]:
			ctx.eq(actual[key], reference[key], "Oráculo independente: " + key)
		for work in activity:
			var id: String = work["id"]
			ctx.eq(engine.progress(id), reference["progress"][id], "Progresso individual para " + id)
		_roundtrip(ctx, engine)


func test_t11_publicacao_negativa(ctx) -> void:
	var path := "user://publicacao-invalida-" + str(OS.get_process_id())
	var evidence := E.new()
	ctx.is_false(evidence.begin(path + "/sem-pai"), "Falha real de criação")
	ctx.is_true(evidence.begin(path), "Staging")
	ctx.is_false(evidence.finish(false), "Falha de escrita simulada")
	ctx.is_false(DirAccess.dir_exists_absolute(ProjectSettings.globalize_path(path)), "Destino ausente")
	ctx.is_true(evidence.begin(path), "Novo staging para testar arquivo ausente")
	var target := ProjectSettings.globalize_path(path)
	var stage := target + ".staging-" + str(OS.get_process_id())
	ctx.eq(DirAccess.remove_absolute(stage.path_join("runs.csv")), OK, "Interromper escrita antes do manifesto")
	ctx.is_false(evidence.finish(true), "Conjunto incompleto não publicado")
	ctx.is_false(DirAccess.dir_exists_absolute(target), "Destino incompleto ausente")
	ctx.is_true(evidence.begin(path), "Novo staging")
	ctx.eq(DirAccess.make_dir_absolute(target), OK, "Destino concorrente")
	ctx.is_false(evidence.finish(true), "Destino preexistente preservado")
	ctx.is_false(evidence.begin(path), "Destino usado recusado")
	ctx.eq(DirAccess.remove_absolute(target), OK, "Limpeza")


func _paused_elapsed() -> int:
	var engine := _new()
	engine.add_events([C.event("s", 7, "corrida", {"duration": 5, "category": 1, "gp": 1, "track": 1})])
	engine.advance_turn()
	engine.resolve_gate("s")
	engine.pause_session()
	var before := engine.now
	engine.finish_session(5)
	engine.advance_interval(1)
	return engine.now - before


func _roundtrip(ctx, engine: C) -> void:
	var restored := C.new()
	var state := engine.snapshot()
	ctx.ok(restored.restore(state), "Restore de " + engine.phase)
	ctx.eq(restored.snapshot(), state, "Snapshot integral de " + engine.phase)


func _drive(ctx, engine: C, until: int, quantum: int) -> void:
	while engine.now < until or engine.phase == "gate":
		if engine.phase == "gate":
			var duration: int = engine.current_gate()["data"].get("duration", 0)
			var resolved := engine.resolve_gate(engine.current_gate()["id"])
			if not resolved.is_ok:
				ctx.ok(resolved, "Gate resolvido")
				return
			if duration != 0:
				var finished := engine.finish_session(duration)
				if not finished.is_ok:
					ctx.ok(finished, "Sessão concluída")
					return
		else:
			var advanced := engine.advance_interval(mini(quantum, until - engine.now))
			if not advanced.is_ok:
				ctx.ok(advanced, "Avanço")
				return
	ctx.eq(engine.now, until, "Instante final")


func _new() -> C:
	var engine := C.new()
	engine.start_calendar(1)
	return engine


func _ids(engine: C) -> Array:
	return engine.journal_since(0).filter(func(row): return row[0] == "evento").map(func(row): return row[2]["id"])


func _supervision(engine: C) -> Array:
	return engine.journal_since(0).filter(func(row): return row[0] == "supervisao")
