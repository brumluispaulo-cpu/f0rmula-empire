extends RefCounted

const E := preload("res://tests/experiments/track_experience/experience.gd")
const R := preload("res://core/contracts/result.gd")
const TYPES := ["treino_livre", "classificacao", "corrida", "teste_pre_temporada"]


func test_t01_bases_e_fracoes(ctx) -> void:
	var learning := [0, 1, 50, 99, 100]
	var factors := [750, 755, 1000, 1245, 1250]
	var bases := [2, 1, 4, 3]
	for i in range(learning.size()):
		var lab := _lab()
		for j in range(TYPES.size()):
			ctx.ok_value(lab.record(_event("p:alfa", "pista:01", "atividade:%d" % j, TYPES[j], learning[i])),
				bases[j] * factors[i], "Ganho exato em milésimos")
		ctx.ok_value(lab.points("p:alfa", "pista:01"), 10 * factors[i], "Soma sem arredondamento")
	for pair in [[0, 6750], [50, 9000], [100, 11250]]:
		var lab := _lab()
		for j in range(4):
			var kind: String = ["treino_livre", "treino_livre", "classificacao", "corrida"][j]
			ctx.ok(lab.record(_event("p:alfa", "pista:01", "gp:%d" % j, kind, pair[0])), "Sessão completa")
		ctx.ok_value(lab.points("p:alfa", "pista:01"), pair[1], "Fim de semana com uma classificação")


func test_t02_isolamento_saturacao_e_continuidade(ctx) -> void:
	var lab := _lab()
	for track in _tracks():
		ctx.ok_value(lab.points("p:alfa", track), 0, "Pista sintética começa em zero")
	var fixture := [
		{"year": 1, "team": "equipe:a", "category": 3,
			"event": _event("p:alfa", "pista:01", "ano1:treino", "treino_livre", 50)},
		{"year": 2, "team": "equipe:b", "category": 2,
			"event": _event("p:alfa", "pista:01", "ano2:treino", "treino_livre", 100)},
	]
	for row in fixture:
		# A fixture muda a carreira. O núcleo recebe somente o evento esportivo.
		ctx.ok(lab.record(row["event"]), "Preservar experiência após ano/equipe/categoria")
	ctx.ok_value(lab.points("p:alfa", "pista:01"), 4500, "Continuidade do mesmo piloto na mesma pista")
	ctx.ok_value(lab.points("p:bravo", "pista:01"), 0, "Outro piloto isolado")
	for track in _tracks().slice(1):
		ctx.ok_value(lab.points("p:alfa", track), 0, "Outras pistas isoladas")
	for i in range(19):
		ctx.ok_value(lab.record(_event("p:alfa", "pista:01", "corrida:%d" % i, "corrida", 100)),
			5000, "Avançar rumo ao teto")
	var clipped := _event("p:alfa", "pista:01", "corrida:limite", "corrida", 100)
	ctx.ok_value(lab.record(clipped), 500, "Saturação parcial")
	ctx.ok_value(lab.points("p:alfa", "pista:01"), 100000, "Teto exato")
	var saturated := _event("p:alfa", "pista:01", "qualificacao:completa", "classificacao", 100)
	ctx.ok_value(lab.record(saturated), 0, "Primeira aceitação no teto")
	var before := lab.snapshot()
	ctx.fails(lab.record(saturated), R.CONFLICT, "Repetição continua bloqueada no teto")
	ctx.eq(lab.snapshot(), before, "Sem efeitos parciais após saturação")


func test_t03_recusas_copia_e_replay(ctx) -> void:
	var tracks := _tracks()
	var people := _people()
	ctx.fails(E.create(tracks.slice(1), people), R.INVALID_ARGUMENT, "Catálogo sintético deve ter 48 pistas")
	var duplicate_track := tracks.duplicate()
	duplicate_track[1] = duplicate_track[0]
	ctx.fails(E.create(duplicate_track, people), R.INVALID_ARGUMENT, "Pista duplicada")
	var lab: E = E.create(tracks, people).value
	var replay := _lab()
	tracks[0] = "pista:outra"
	people["p:alfa"] = "engenheiro"
	var event := _event("p:alfa", "pista:01", "gp:classificacao", "classificacao", 1)
	for individual in [lab, replay]:
		ctx.ok_value(individual.record(event), 755, "Primeira participação")
		var other := event.duplicate()
		other["pilot"] = "p:bravo"
		ctx.ok_value(individual.record(other), 755, "Mesmo ID permitido para outro piloto")
	ctx.eq(lab.snapshot(), replay.snapshot(), "Replay idêntico e cadastro defensivo")
	var before := lab.snapshot()
	for change in [{"pilot": "p:engenheiro"}, {"pilot": "p:funcionario"}, {"completed": false},
			{"completed": 1}, {"learning": -1}, {"learning": 101}, {"learning": 50.0}, {"learning": true},
			{"kind": "fase_classificacao"}, {"kind": &"classificacao"}, {"activity": &"sessao:nova"},
			{"track": "pista invalida"}, {"base": 9000}]:
		var bad := event.duplicate()
		bad["activity"] = "sessao:nova"
		bad.merge(change, true)
		ctx.fails(lab.record(bad), R.INVALID_ARGUMENT, "Atividade inválida ou inelegível")
	for change in [{"track": "pista:49"}, {"pilot": "p:ausente"}]:
		var unknown := event.duplicate()
		unknown.merge(change, true)
		ctx.fails(lab.record(unknown), R.NOT_FOUND, "Identidade desconhecida")
	var wrong_key := event.duplicate()
	wrong_key.erase("kind")
	wrong_key[&"kind"] = "classificacao"
	ctx.fails(lab.record(wrong_key), R.INVALID_ARGUMENT, "Chave coercível")
	var repeated := event.duplicate()
	repeated["track"] = "pista:02"
	ctx.fails(lab.record(repeated), R.CONFLICT, "ID por piloto, mesmo em outra pista")
	ctx.eq(lab.snapshot(), before, "Recusas deixam experiência e IDs intactos")
	var copy := lab.snapshot()
	copy["experience"]["p:alfa"]["pista:01"] = 0
	copy["accepted"]["p:alfa"].clear()
	ctx.eq(lab.snapshot(), before, "Snapshot defensivo")
	ctx.ok_value(lab.record(_event("p:alfa", "pista:01", "sessao:nova", "classificacao", 1)),
		755, "Sessão válida pode usar ID não consumido por uma recusa")


@warning_ignore("integer_division")
func test_t04_quatro_pilotos_cinco_temporadas(ctx) -> void:
	var lab := _lab()
	var pilots := ["p:alfa", "p:bravo", "p:charlie", "p:delta"]
	var visited := ["pista:01", "pista:02", "pista:03"]
	var final: Dictionary = {}
	for i in range(pilots.size()):
		var pilot: String = pilots[i]
		var totals := []
		for j in range(visited.size()):
			var track: String = visited[j]
			var learning := mini(100, [0, 1, 50, 100][i] + 2 * j)
			var base_total := 0
			for season in range(1, 6):
				for weekend in range(2):
					for slot in range(4):
						var activity := "lab:%d:%d:%d:%d" % [season, weekend, j, slot]
						var kind: String = ["treino_livre", "treino_livre", "classificacao", "corrida"][slot]
						var result := lab.record(_event(pilot, track, activity, kind, learning))
						var previous := mini(100000, base_total * (150 + learning) * 1000 / 200)
						base_total += [2, 2, 1, 4][slot]
						var expected := mini(100000, base_total * (150 + learning) * 1000 / 200)
						ctx.ok_value(result, expected - previous, "Ganho bate com referência racional cumulativa")
				ctx.ok_value(lab.points(pilot, track), mini(100000, season * 18 * (150 + learning) * 5),
					"Saldo acumulado ao fim da temporada")
			totals.append(lab.points(pilot, track).value)
		for track in _tracks().slice(3):
			ctx.ok_value(lab.points(pilot, track), 0, "Pista não visitada permanece zerada")
		final[pilot] = totals
	ctx.eq(final, {"p:alfa": [67500, 68400, 69300], "p:bravo": [67950, 68850, 69750],
		"p:charlie": [90000, 90900, 91800], "p:delta": [100000, 100000, 100000]}, "Resultados da fixture")
	print("T04 milésimos após cinco temporadas: ", final)


func _tracks() -> Array:
	var tracks := []
	for index in range(1, 49):
		tracks.append("pista:%02d" % index)
	return tracks


func _people() -> Dictionary:
	return {"p:alfa": "piloto", "p:bravo": "piloto", "p:charlie": "piloto", "p:delta": "piloto",
		"p:engenheiro": "engenheiro", "p:funcionario": "funcionario"}


func _lab() -> E:
	return E.create(_tracks(), _people()).value


func _event(pilot: String, track: String, activity: String, kind: String, learning: int) -> Dictionary:
	return {"pilot": pilot, "track": track, "activity": activity, "kind": kind, "learning": learning, "completed": true}
