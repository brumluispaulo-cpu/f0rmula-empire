extends RefCounted

const I := preload("res://tests/experiments/team_ai/inputs.gd")
const World := preload("res://tests/experiments/team_ai/world.gd")
const Team := preload("res://tests/experiments/team_ai/team.gd")
const Policy := preload("res://tests/experiments/team_ai/policy.gd")
const Context := preload("res://tests/support/test_context.gd")
const Result := preload("res://core/contracts/result.gd")
const EvidenceSet := preload("res://tests/experiments/team_ai/evidence_set.gd")
const PUBLIC := {"seed": 9803, "scenario": "semelhantes", "active_tier": 0}


func test_grid_determinism_and_restricted_information(t: Context) -> void:
	var data: Dictionary = I.load_data().value
	var a := World.new()
	var b := World.new()
	var log_a: Array = []
	var log_b: Array = []
	var first := func(team: Team, day: int, action: String, status: String, reason: String, value: int) -> void:
		log_a.append([team.id, day, action, status, reason, value])
	var second := func(team: Team, day: int, action: String, status: String, reason: String, value: int) -> void:
		log_b.append([team.id, day, action, status, reason, value])
	var private := PUBLIC.duplicate()
	private["player_cash"] = 999_999_999
	t.fails(World.new().setup(data, private, first), Result.INVALID_ARGUMENT, "fronteira rejeita campo privado")
	private["player_cash"] = 1
	t.fails(World.new().setup(data, private, first), Result.INVALID_ARGUMENT, "rejeita valor privado distinto")
	var long_run := PUBLIC.duplicate()
	long_run["scenario"] = "crise"
	t.ok(a.setup(data, long_run, first), "mundo A apenas público")
	t.ok(b.setup(data, long_run, second), "mundo B apenas público")
	var sizes := [0, 0, 0]
	for team in a.teams:
		sizes[team.tier] += 1
	t.eq(sizes, [15, 14, 12], "vaga reservada na categoria ativa")
	t.is_false(a.cycle(2), "não pula a decisão do primeiro mês")
	for month in range(1, 361):
		t.is_true(a.cycle(month) and b.cycle(month), "ciclos válidos e sequenciais")
		t.is_false(a.cycle(month), "uma rodada administrativa por mês")
		for i in range(a.teams.size()):
			var left := a.teams[i]
			var right := b.teams[i]
			t.eq([left.cash, left.used, left.history, left.tech], [right.cash, right.used, right.history, right.tech],
				"repetição determinística")
	t.eq(log_a, log_b, "histórico integral determinístico com entradas públicas")


func test_shared_market_exclusivity_and_team_isolation(t: Context) -> void:
	var rejected := [0]
	var log_market := func(_team: Team, _day: int, action: String, status: String, reason: String, _value: int) -> void:
		if action == "contratacao" and status == "recusada" and reason.begins_with("concorrencia_"):
			rejected[0] += 1
	var world := World.new()
	t.ok(world.setup(I.load_data().value, PUBLIC, log_market), "mercado configurado")
	for month in range(1, 19):
		t.is_true(world.cycle(month), "simulação do leilão mensal")
		var owners := {}
		for team in world.teams:
			for person in team.careers:
				t.is_false(owners.has(person["id"]), "profissional só pertence a uma equipe")
				owners[person["id"]] = team.id
	t.is_true(rejected[0] > 0, "houve disputa por candidatos")
	var a := world.teams[0]
	var b := world.teams[1]
	var old_cash := b.cash
	var old_factory := b.level("facility:factory")
	a.cash = 0
	a.assets["facility:factory"]["level"] = 9
	t.eq(b.cash, old_cash, "estado contábil isolado")
	t.eq(b.level("facility:factory"), old_factory, "instalações independentes")
	var stronger := {"team": a, "salary": 1_000_000, "years": 3}
	var weaker := {"team": b, "salary": 1_000_000, "years": 1}
	a.reputation = b.reputation
	t.is_true(World._prefers(stronger, weaker), "duração também influencia escolha")


func test_commitments_budget_and_individual_production(t: Context) -> void:
	var team := _team()
	team.begin_month(1, 1)
	t.eq(team.action("projeto", 1, 1), "pre_temporada", "proíbe desenvolvimento na pré-temporada")
	t.eq(team.action("pesquisa", 1, 1), "", "construção aprovada")
	var cost := team.investment
	t.is_true(cost > 0, "obra paga no início")
	t.eq(team.level("facility:research_aero"), 0, "obra não tem capacidade antes de concluir")
	t.eq(team.action("pesquisa", 1, 1), "obra_em_andamento", "não duplica obra")
	team.complete(16)
	t.eq(team.level("facility:research_aero"), 1, "habilita no vencimento")
	team.begin_month(2, 32)
	team.begin_month(3, 60)
	t.eq(team.action("projeto", 3, 60), "infraestrutura_ou_engenheiro", "exige profissional disponível")
	team.careers.append({"id": "teste-e", "role": "engineer", "salary": I.ENGINEER_MONTHLY,
		"until": 12, "skill": 50, "potential": 60})
	var old_cap := team.cap
	team.cap = team.used + team.cap_reserved(3)
	t.eq(team.action("projeto", 3, 60), "teto_reservado", "preserva compromissos obrigatórios")
	team.cap = old_cap
	var previous := team.cash
	team.cash = 1
	t.eq(team.action("projeto", 3, 60), "caixa_reservado", "sem compra a descoberto")
	team.cash = previous
	team.material_units = 145
	t.eq(team.action("projeto", 3, 60), "capacidade_almoxarifado", "preserva capacidade agregada")
	team.material_units = 0
	t.eq(team.action("projeto", 3, 60), "", "inicia projeto identificado por componente")
	t.eq(team.action("projeto", 3, 60), "capacidade_produtiva", "não reaproveita recurso ocupado")
	t.is_true(team.committed_projects() > 0, "reserva fabricação futura")
	t.eq(team.tech, 0, "tecnologia só aumenta após entrega")
	team.complete(69)
	t.eq(team.material_purchased, 2, "material comprado na quantidade aprovada")
	t.eq(team.material_units, 0, "material consumido")
	team.complete(71)
	t.eq(team.versions, [1, 0, 0], "só o componente fabricado evolui")
	t.is_true(team.invariant(3), "conservação de caixa, capacidade e teto")


func test_recovery_and_credit_without_free_cash(t: Context) -> void:
	var team := _team()
	team.begin_month(1, 1)
	t.eq(team.action("credito", 1, 1), "", "financiamento elegível")
	var owed := team.debt()
	t.is_true(owed > 0 and owed * 100 <= team.guaranteed(1) * 30, "principal agregado dentro do teto")
	team.cash = 0
	team.bill(300, false, 5)
	team.recovery(94)
	t.is_false(team.supervised, "89 dias não ativam supervisão")
	team.recovery(95)
	t.is_true(team.supervised, "prazo encerra com obrigação pendente")
	t.eq(team.cash, 0, "supervisão sem injeção")
	t.eq(team.action("reestruturar", 4, 96), "", "renegociação de prazo")
	t.eq(team.debt(), owed, "reestruturação preserva principal")
	t.eq(team.action("credito", 4, 96), "elegibilidade", "inadimplente não toma crédito novo")
	var identity := team.id
	team.credit(300)
	team.recovery(96)
	t.eq(team.overdue(), 0, "receita real liquida a inadimplência")
	t.eq(team.cleared, 1, "registra retorno")
	t.eq(team.id, identity, "identidade sobrevive à crise")
	t.eq(team.action("vender", 4, 96), "sem_ativo_ocioso_vendavel", "preserva instalações obrigatórias")


func test_admin_profiles_preserve_distinct_priorities(t: Context) -> void:
	var signatures := {}
	var team := _team()
	team.begin_month(1, 1)
	for profile in range(6):
		team.profile = profile
		var view := team.view(1)
		view["id"] = team.id
		var plan := Policy.plan(view, [])
		signatures[str(plan)] = true
	t.eq(signatures.size(), 6, "seis combinações administrativas distintas")
	team.supervised = true
	var plan := Policy.plan(team.view(1), [])
	t.eq(plan["actions"], ["reestruturar", "vender", "suspender_opcionais"], "prioridade de recuperação")


func _noop(_team: Team, _day: int, _action: String, _status: String, _reason: String, _cents: int) -> void:
	pass


func _team() -> Team:
	var data: Dictionary = I.load_data().value
	var team := Team.new()
	team.setup(data, data["categories"][0], "teste", 0, 2, _noop)
	return team


func test_rejected_credit_sale_and_obligation_are_atomic(t: Context) -> void:
	var team := _team()
	team.begin_month(1, 1)
	t.eq(team.action("pesquisa", 1, 1), "", "cria ativo opcional")
	team.complete(16)
	var assets := team.assets.duplicate(true)
	team.cash = I.MAX_MONEY
	var before := team.credits
	t.is_false(team.credit(1), "saldo no limite rejeita crédito")
	t.is_false(team.credit(-1), "crédito negativo rejeitado")
	t.eq(team.action("credito", 1, 17), "credito_fora_da_faixa", "não cria passivo sem depósito")
	t.eq(team.debt(), 0, "dívida intacta")
	t.eq(team.action("vender", 1, 17), "credito_fora_da_faixa", "venda sem crédito recusada")
	t.eq(team.assets, assets, "ativo preservado")
	t.eq(team.credits, before, "fluxo de receitas preservado")
	var capped := team.used
	t.is_false(team.bill(-1, true, 17), "obrigação negativa recusada")
	t.eq(team.used, capped, "teto preservado")
	t.eq(team.overdue(), 0, "fila preservada")
	team.cash = 0
	team.credits = I.MAX_MONEY
	t.is_false(team.credit(1), "acumulado do período também é limitado")
	t.eq(team.cash, 0, "crédito não altera caixa após falha de fluxo")


func test_recurrence_and_earliest_unpaid_clock(t: Context) -> void:
	var team := _team()
	team.cash = 0
	t.is_true(team.bill(100, false, 10), "primeira obrigação")
	t.is_true(team.bill(300, false, 30), "segunda obrigação")
	t.is_true(team.credit(100), "receita contratual de fixture")
	team.recovery(100)
	t.is_false(team.supervised, "quitação da obrigação mais antiga reinicia a referência")
	team.recovery(120)
	t.is_true(team.supervised, "segunda obrigação chega a 90 dias")
	t.is_true(team.credit(300), "recuperação financiada por receita de fixture")
	team.recovery(121)
	t.is_false(team.supervised, "regime termina com fila vazia")
	t.is_true(team.bill(200, false, 122), "novo vencimento")
	team.recovery(212)
	t.is_true(team.supervised, "reentrada possível sem substituir equipe")
	t.eq(team.overdue(), 200, "obrigações remanescentes conservadas")
	t.eq(team.cleared, 1, "uma regularização anterior")
	t.eq(team.cash, 0, "sem entrada de caixa na reentrada")


func test_evidence_abort_and_collision(t: Context) -> void:
	var parent := ProjectSettings.globalize_path("user://stage-test-%d" % OS.get_process_id())
	t.eq(DirAccess.make_dir_absolute(parent), OK, "prepara diretório de teste")
	var publisher := EvidenceSet.new()
	t.is_false(publisher.begin(parent.path_join("ausente/destino")), "abertura sem pai falha")
	var destination := parent.path_join("saidas")
	t.is_true(publisher.begin(destination), "abre staging sem publicar")
	t.is_true(publisher.files["monthly"].store_line("linha parcial"), "escreve uma parte")
	t.is_false(DirAccess.dir_exists_absolute(destination), "parcial invisível ao consumidor")
	t.is_false(publisher.finish(false), "falha intermediária não publica")
	t.is_false(DirAccess.dir_exists_absolute(destination), "diretório final ausente")
	t.is_true(publisher.begin(destination), "reinício após limpeza")
	t.is_true(publisher.finish(true), "publicação única com manifesto")
	t.is_true(FileAccess.file_exists(destination.path_join("complete.json")), "manifesto presente")
	t.is_false(publisher.begin(destination), "coleção anterior preservada")
	for name in EvidenceSet.NAMES:
		DirAccess.remove_absolute(destination.path_join(name + ".csv"))
	DirAccess.remove_absolute(destination.path_join("complete.json"))
	DirAccess.remove_absolute(destination)
	DirAccess.remove_absolute(parent)
