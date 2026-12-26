extends RefCounted

const C := preload("res://tests/experiments/personnel_contracts/contracts.gd")
const R := preload("res://core/contracts/result.gd")
const Int64 := preload("res://core/domain/values/int64.gd")
const RNG := preload("res://simulation/rng_pm48271.gd")


func test_t01_contratacao_expiracao_e_vagas(ctx) -> void:
	var lab := C.new()
	ctx.ok(lab.register_team("a", 0, {"engenharia": 1}), "Equipe sem caixa pode contratar livre")
	for id in ["p1", "p2", "p3", "p4"]:
		ctx.ok(lab.register_person(id, "piloto", 18), "Piloto adulto")
	ctx.ok(lab.register_person("jovem", "piloto", 17), "Perfil jovem pode existir")
	for id in ["f1", "f2"]:
		ctx.ok(lab.register_person(id, "funcionario", 22), "Funcionário")
	ctx.fails(lab.sign("j", "jovem", "a", "titular", 400, 12), R.INVALID_ARGUMENT, "Idade mínima")
	ctx.fails(lab.sign("jr", "jovem", "a", "reserva", 400, 12), R.INVALID_ARGUMENT, "Reserva em categoria principal")
	ctx.ok_value(lab.sign("c1", "p1", "a", "titular", 400, 12), 0, "Livre por uma temporada")
	ctx.ok_value(lab.sign("c2", "p2", "a", "titular", 400, 60), 0, "Livre por cinco temporadas")
	ctx.fails(lab.sign("c3", "p3", "a", "titular", 400, 12), R.CONFLICT, "Apenas dois titulares")
	ctx.ok_value(lab.sign("c3", "p3", "a", "reserva", 400, 60), 0, "Vaga de reserva")
	ctx.fails(lab.sign("c4", "p4", "a", "reserva", 400, 12), R.CONFLICT, "Apenas um reserva")
	ctx.fails(lab.sign("cf1", "f1", "a", "comercial", 400, 12), R.CONFLICT, "Departamento sem capacidade")
	ctx.ok_value(lab.sign("cf1", "f1", "a", "engenharia", 400, 12), 0, "Funcionário livre")
	ctx.fails(lab.sign("cf2", "f2", "a", "engenharia", 400, 12), R.CONFLICT, "Capacidade por departamento")
	ctx.ok_value(lab.advance_months(12), ["f1", "p1"], "Expiração no zero, em ordem estável")
	ctx.eq(lab.snapshot()["active"]["p2"]["remaining"], 48, "Saldo de meses após a passagem de tempo")
	ctx.ok_value(lab.advance_months(48), ["p2", "p3"], "Expiração em cinco temporadas")
	ctx.eq(lab.snapshot()["teams"]["a"]["cash"], 0, "Sem salário antecipado nem tarifa de expiração")
	for person in lab.snapshot()["people"].values():
		ctx.eq(person["cash"], 0, "Expiração não paga compensação")
	ctx.ok_value(lab.sign("c5", "p1", "a", "titular", 800, 12), 0, "Livre após expirar")


func test_t02_multas_conservacao_e_caixa(ctx) -> void:
	var lab := C.new()
	for team in ["a", "b"]:
		ctx.ok(lab.register_team(team, 3000, {}), "Equipe com caixa")
	ctx.ok(lab.register_team("c", 0, {}), "Equipe sem caixa")
	for id in ["p1", "p2"]:
		ctx.ok(lab.register_person(id, "piloto", 20), "Piloto")
	ctx.ok_value(lab.sign("a1", "p1", "a", "titular", 400, 12), 0, "Primeiro vínculo")
	ctx.ok_value(lab.sign("b1", "p2", "b", "reserva", 400, 12), 0, "Reserva já ocupada")
	ctx.ok_value(lab.advance_months(3), [], "Ajustar meses da fixture")
	var before := lab.snapshot()
	ctx.fails(lab.sign("b2", "p1", "b", "reserva", 1200, 12), R.CONFLICT, "Transferência sem vaga")
	ctx.fails(lab.sign("c1", "p1", "c", "titular", 1200, 12), R.CONFLICT, "Transferência sem caixa")
	ctx.eq(lab.snapshot(), before, "Recusas não debitam, reservam ID ou soltam vínculo")
	ctx.ok_value(lab.sign("b2", "p1", "b", "titular", 1200, 12), 900, "25% dos 9 salários antigos, exclusivos à equipe anterior")
	var transferred := lab.snapshot()
	ctx.eq(transferred["teams"]["a"]["cash"], 3900, "Crédito da equipe anterior")
	ctx.eq(transferred["teams"]["b"]["cash"], 2100, "Débito da nova equipe")
	ctx.eq(transferred["people"]["p1"]["cash"], 0, "Profissional não recebe a multa da transferência")
	ctx.eq(transferred["active"]["p1"]["id"], "b2", "Um único contrato ativo")
	ctx.eq(_total(lab), 6000, "Conservação após transferência")
	ctx.fails(lab.terminate("p1", "a1"), R.NOT_FOUND, "Referência obsoleta de contrato")
	ctx.fails(lab.terminate("p1", "b2"), R.CONFLICT, "Rescisão sem caixa")
	ctx.eq(lab.snapshot(), transferred, "Recusas de rescisão atômicas")
	ctx.ok_value(lab.advance_months(9), ["p2"], "Saldo a zero libera sem multa")
	ctx.ok_value(lab.terminate("p1", "b2"), 900, "25% de 3 salários do novo vínculo")
	var paid := lab.snapshot()
	ctx.eq(paid["people"]["p1"]["cash"], 900, "Beneficiário operacional da rescisão")
	ctx.eq(paid["teams"]["b"]["cash"], 1200, "Débito único")
	ctx.eq(_total(lab), 6000, "Conservação após rescisão")
	ctx.fails(lab.terminate("p1", "b2"), R.NOT_FOUND, "Sem dupla cobrança")
	ctx.eq(lab.snapshot(), paid, "Repetição preserva estado")


func test_t03_entradas_overflow_e_replay(ctx) -> void:
	var lab := C.new()
	var duplicate := C.new()
	_replay(ctx, lab)
	_replay(ctx, duplicate)
	ctx.eq(lab.snapshot(), duplicate.snapshot(), "IDs, saldos e resultados determinísticos")
	var before := lab.snapshot()
	ctx.fails(lab.register_team("a", 1, {}), R.CONFLICT, "Equipe duplicada")
	ctx.fails(lab.register_team("nova", 1, {"engenharia": 1.0}), R.INVALID_ARGUMENT, "Capacidade com tipo incorreto")
	ctx.fails(lab.register_team("nova", -1, {}), R.INVALID_ARGUMENT, "Caixa negativo")
	ctx.fails(lab.register_person("p", "piloto", 35), R.CONFLICT, "Pessoa duplicada")
	ctx.fails(lab.register_person("nova", "piloto", 18.0), R.INVALID_ARGUMENT, "Idade com tipo incorreto")
	ctx.fails(lab.register_person("nova", &"piloto", 18), R.INVALID_ARGUMENT, "Tipo coercível de profissão")
	ctx.fails(lab.sign("c", "q", "a", "titular", 4, 12), R.CONFLICT, "ID encerrado não reutilizável")
	ctx.fails(lab.sign("ativo", "p", "a", "titular", 4, 12), R.CONFLICT, "Vínculo duplicado na mesma equipe")
	for duration in [0, 13, 72, 12.0]:
		ctx.fails(lab.sign("nova", "q", "a", "titular", 4, duration), R.INVALID_ARGUMENT, "Duração inválida")
	for salary in [0, -4, 6, 4.0, "4"]:
		ctx.fails(lab.sign("nova", "q", "a", "titular", salary, 12), R.INVALID_ARGUMENT, "Salário inválido")
	ctx.fails(lab.sign(&"nova", "q", "a", "titular", 4, 12), R.INVALID_ARGUMENT, "ID de contrato coercível")
	ctx.fails(lab.sign("nova", "q", "a", "titular", Int64.MAX - 3, 60), R.OVERFLOW, "Multa máxima irrepresentável")
	for elapsed in [0, -1, 1.0]:
		ctx.fails(lab.advance_months(elapsed), R.INVALID_ARGUMENT, "Tempo inválido")
	ctx.eq(lab.snapshot(), before, "Rollback de todos os comandos inválidos")
	var copy := lab.snapshot()
	copy["active"]["p"]["remaining"] = 0
	copy["teams"]["a"]["cash"] = 0
	ctx.eq(lab.snapshot(), before, "Snapshot defensivo")

	var extreme := C.new()
	ctx.ok(extreme.register_team("a", Int64.MAX, {}), "Equipe no limite int64")
	ctx.ok(extreme.register_team("b", 1000, {}), "Equipe pagadora")
	ctx.ok(extreme.register_person("p", "piloto", 18, Int64.MAX), "Beneficiário no limite int64")
	ctx.ok_value(extreme.sign("a1", "p", "a", "titular", 4, 12), 0, "Vínculo válido no limite de caixa")
	before = extreme.snapshot()
	ctx.fails(extreme.terminate("p", "a1"), R.OVERFLOW, "Crédito da multa ao profissional excede int64")
	ctx.fails(extreme.sign("b1", "p", "b", "titular", 4, 12), R.OVERFLOW, "Crédito à equipe anterior excede int64")
	ctx.eq(extreme.snapshot(), before, "Nenhum débito ou troca de vínculo no overflow")


func test_t04_cenario_compacto(ctx) -> void:
	for seed_value in [617, 619]:
		var lab := C.new()
		var rng: RNG = RNG.create(seed_value).value
		var counts := {"livres": 0, "transferencias": 0, "rescisoes": 0, "expiracoes": 0,
			"recusas": 0, "multas_centavos": 0}
		for team in ["e0", "e1", "e2"]:
			ctx.ok(lab.register_team(team, 500000, {"engenharia": 1, "fabricacao": 1}), "Equipe sintética")
		for index in range(12):
			ctx.ok(lab.register_person("p%d" % index, "piloto" if index < 6 else "funcionario", 21), "Pessoa sintética")
		for season in range(1, 6):
			for index in range(12):
				var id := "p%d" % index
				var team := "e%d" % rng.next_int(3).value
				var slot := "titular" if index < 4 else ("reserva" if index < 6 else ("engenharia" if index % 2 == 0 else "fabricacao"))
				var result := lab.sign("%d-%d" % [season, index], id, team, slot,
					400 + index * 4, 12 * (1 + rng.next_int(3).value))
				if not result.is_ok:
					ctx.fails(result, R.CONFLICT, "Recusa esperada de vínculo ou vaga")
					counts["recusas"] += 1
					continue
				counts["transferencias" if result.value > 0 else "livres"] += 1
				counts["multas_centavos"] += result.value
			var active: Dictionary = lab.snapshot()["active"]
			var ids := active.keys()
			ids.sort()
			if not ids.is_empty():
				var person_id: String = ids[rng.next_int(ids.size()).value]
				var dismissed := lab.terminate(person_id, active[person_id]["id"])
				ctx.ok(dismissed, "Rescisão na fixture")
				if not dismissed.is_ok:
					return
				counts["rescisoes"] += 1
				counts["multas_centavos"] += dismissed.value
			var elapsed := lab.advance_months(12)
			ctx.ok(elapsed, "Avanço da temporada")
			counts["expiracoes"] += elapsed.value.size()
			ctx.eq(_total(lab), 1500000, "Conservação ao fim da temporada")
		var state := lab.snapshot()
		ctx.eq(counts["livres"] + counts["transferencias"] + counts["recusas"], 60, "Ofertas contabilizadas")
		ctx.eq(state["issued"].size(), counts["livres"] + counts["transferencias"], "Total de contratos")
		ctx.eq(state["active"].size(), counts["livres"] - counts["rescisoes"] - counts["expiracoes"], "Vínculos reconciliados")
		ctx.is_true(counts["transferencias"] > 0 and counts["expiracoes"] > 0 and counts["multas_centavos"] > 0, "Cobertura da simulação")
		print("T04 semente=%d ativos=%d %s" % [seed_value, state["active"].size(), str(counts)])


func _replay(ctx, lab: C) -> void:
	ctx.ok(lab.register_team("a", 1000, {}), "Equipe")
	for id in ["p", "q"]:
		ctx.ok(lab.register_person(id, "piloto", 18), "Pessoa")
	ctx.ok_value(lab.sign("c", "p", "a", "titular", 400, 12), 0, "Contratar")
	ctx.ok_value(lab.advance_months(6), [], "Avançar")
	ctx.ok_value(lab.terminate("p", "c"), 600, "Rescindir")
	ctx.ok_value(lab.sign("d", "p", "a", "titular", 400, 24), 0, "Recontratar")


func _total(lab: C) -> int:
	var state := lab.snapshot()
	var total := 0
	for account in state["teams"].values() + state["people"].values():
		total += account["cash"]
	return total
