extends RefCounted
## VIS-LAB-003 (2D) — regras puras dos marcadores: contraste (WCAG 2.x), cores
## de equipe de teste e tratamento de sobreposição. Sem nós, sem desenho: tudo
## aqui é testável em CPU.

const BG := Color("#111827")  # fundo do tema escuro do GDD
const PANEL := Color("#1f2937")
const TEXT := Color("#e2e8f0")
const ACCENT := Color("#2563eb")
const DARK_TEXT := Color("#000000")  # preto puro: garante >= 4,58:1 para qualquer preenchimento
const LIGHT_TEXT := Color("#ffffff")
const CARS_PER_TEAM := 2
const GRID := {"bronze": 32, "silver": 28, "gold": 24}

const MODE_NONE := 0  # sem tratamento (referência)
const MODE_SPREAD := 1  # afasta os marcadores, com linha até a posição real
const MODE_GROUP := 2  # agrupa: o mais bem colocado e o selo "+N"


## Luminância relativa (WCAG 2.x, sRGB).
static func luminance(c: Color) -> float:
	var ch := func(x: float) -> float: return x / 12.92 if x <= 0.04045 else pow((x + 0.055) / 1.055, 2.4)
	return 0.2126 * ch.call(c.r) + 0.7152 * ch.call(c.g) + 0.0722 * ch.call(c.b)


static func contrast(a: Color, b: Color) -> float:
	var la := luminance(a)
	var lb := luminance(b)
	return (maxf(la, lb) + 0.05) / (minf(la, lb) + 0.05)


## Cor do número: branco ou quase preto, a de maior contraste com o preenchimento.
static func number_color(fill: Color) -> Color:
	return LIGHT_TEXT if contrast(LIGHT_TEXT, fill) >= contrast(DARK_TEXT, fill) else DARK_TEXT


## Anel do marcador: escuro se o preenchimento já se destaca do fundo; claro se
## não (WCAG 1.4.11 pede 3:1 para componentes gráficos).
static func ring_color(fill: Color) -> Color:
	return TEXT if contrast(fill, BG) < 3.0 else BG


## Cores de equipe de TESTE (fictícias). As cores reais serão escolhidas pelo
## jogador (três cores editáveis), por isso as regras de contraste valem para
## qualquer cor; o teste cobre também casos extremos.
const TEAM_COLORS: Array[Color] = [
	Color("#dc2626"), Color("#2563eb"), Color("#16a34a"), Color("#facc15"), Color("#f97316"), Color("#9333ea"),
	Color("#0891b2"), Color("#ffffff"), Color("#111111"), Color("#be185d"), Color("#65a30d"), Color("#1e3a8a"),
	Color("#a16207"), Color("#94a3b8"), Color("#7f1d1d"), Color("#14b8a6"),
]
const EXTREME_COLORS: Array[Color] = [
	Color("#000000"), Color("#111827"), Color("#1f2937"), Color("#ffffff"), Color("#ffff00"), Color("#00ff00"),
	Color("#808080"), Color("#0000ff"), Color("#ff0000"), Color("#777777"), Color("#2563eb"), Color("#0f172a"),
]


static func team_color(team: int) -> Color:
	return TEAM_COLORS[team % TEAM_COLORS.size()]


## Números de 1 a 99 sem repetição, embaralhados com semente fixa.
static func car_numbers(count: int, seed_value := 2026) -> PackedInt32Array:
	var rng := RandomNumberGenerator.new()
	rng.seed = seed_value
	var pool: Array[int] = []
	for n in range(1, 100):
		pool.append(n)
	for i in range(pool.size() - 1, 0, -1):
		var j := rng.randi_range(0, i)
		var tmp := pool[i]
		pool[i] = pool[j]
		pool[j] = tmp
	return PackedInt32Array(pool.slice(0, count))


static func team_of(car: int) -> int:
	return car / CARS_PER_TEAM


## Pares de marcadores que se sobrepõem mais que `frac` do diâmetro.
static func overlap_pairs(pos: PackedVector2Array, radius: PackedFloat32Array, frac := 0.3) -> int:
	var n := pos.size()
	var c := 0
	for i in n:
		for j in range(i + 1, n):
			var need := (radius[i] + radius[j]) * (1.0 - frac)
			if pos[i].distance_squared_to(pos[j]) < need * need:
				c += 1
	return c


## Afasta marcadores sobrepostos (relaxação de passos fixos, determinística).
## `rank[i]` = posição na corrida (0 = líder); o mais bem colocado e os
## destacados se movem menos. O deslocamento fica limitado a `max_shift` px da
## posição real, para que o marcador nunca "fuja" do trecho onde o carro está.
static func spread(pos: PackedVector2Array, radius: PackedFloat32Array, rank: PackedInt32Array,
		pinned: PackedByteArray, max_shift: float, iterations := 6) -> PackedVector2Array:
	var n := pos.size()
	var out := pos.duplicate()
	# pares candidatos: só os que PODEM se tocar após o deslocamento máximo
	# (varredura ordenada por x, O(n log n + k)); a relaxação só visita esses pares.
	var r_max := 0.0
	for i in n:
		r_max = maxf(r_max, radius[i])
	var reach := 2.0 * r_max + 2.0 * max_shift + 1.0
	var cand := candidate_pairs(pos, reach)
	for it in iterations:
		for c in range(0, cand.size(), 2):
			var i := cand[c]
			var j := cand[c + 1]
			var d := out[j] - out[i]
			var need := radius[i] + radius[j] + 1.0
			var dist2 := d.length_squared()
			if dist2 >= need * need:
				continue
			var dist := sqrt(dist2)
			var dir := d / dist if dist > 0.001 else Vector2.RIGHT.rotated(float(i * 7 + j * 3))
			var push := need - dist
			# peso: quem está atrás cede mais; marcador fixado quase não cede
			var wi := 0.25 if pinned[i] else (0.35 if rank[i] < rank[j] else 0.65)
			var wj := 0.25 if pinned[j] else (0.35 if rank[j] < rank[i] else 0.65)
			var sum := wi + wj
			out[i] -= dir * push * (wi / sum)
			out[j] += dir * push * (wj / sum)
		for i in n:
			var off := out[i] - pos[i]
			if off.length_squared() > max_shift * max_shift:
				out[i] = pos[i] + off.normalized() * max_shift
	return out


## Pares (i, j), i < j, com distância < reach, achatados em [i0, j0, i1, j1, ...].
static func candidate_pairs(pos: PackedVector2Array, reach: float) -> PackedInt32Array:
	var n := pos.size()
	var idx: Array[int] = []
	for i in n:
		idx.append(i)
	idx.sort_custom(func(a: int, b: int) -> bool: return pos[a].x < pos[b].x or (pos[a].x == pos[b].x and a < b))
	var out := PackedInt32Array()
	var r2 := reach * reach
	for a in n:
		var i := idx[a]
		for b in range(a + 1, n):
			var j := idx[b]
			if pos[j].x - pos[i].x >= reach:
				break
			if pos[i].distance_squared_to(pos[j]) < r2:
				out.append(mini(i, j))
				out.append(maxi(i, j))
	return out


## Agrupamento por proximidade: cada grupo mostra o carro mais bem colocado (e os
## fixados, que nunca são escondidos) e um selo com quantos ficaram ocultos.
## Devolve {visible: PackedByteArray, badges: Array[{pos, count, head}]}.
static func group(pos: PackedVector2Array, radius: PackedFloat32Array, rank: PackedInt32Array,
		pinned: PackedByteArray) -> Dictionary:
	var n := pos.size()
	var parent := PackedInt32Array()
	parent.resize(n)
	for i in n:
		parent[i] = i
	var r_max := 0.0
	for i in n:
		r_max = maxf(r_max, radius[i])
	var cand := candidate_pairs(pos, 2.0 * r_max * 0.8)
	for c in range(0, cand.size(), 2):
		var i := cand[c]
		var j := cand[c + 1]
		var need := (radius[i] + radius[j]) * 0.8
		if pos[i].distance_squared_to(pos[j]) < need * need:
			var a: int = _root(parent, i)
			var b: int = _root(parent, j)
			if a != b:
				parent[maxi(a, b)] = mini(a, b)
	var members := {}
	for i in n:
		var r: int = _root(parent, i)
		if not members.has(r):
			members[r] = []
		(members[r] as Array).append(i)
	var visible := PackedByteArray()
	visible.resize(n)
	var badges: Array[Dictionary] = []
	for r: int in members:
		var m: Array = members[r]
		var head: int = m[0]
		for i: int in m:
			if rank[i] < rank[head]:
				head = i
		var hidden := 0
		for i: int in m:
			if i == head or pinned[i]:
				visible[i] = 1
			else:
				hidden += 1
		if hidden > 0:
			badges.append({"pos": pos[head], "count": hidden, "head": head})
	return {"visible": visible, "badges": badges}


static func _root(parent: PackedInt32Array, x: int) -> int:
	while parent[x] != x:
		x = parent[x]
	return x
