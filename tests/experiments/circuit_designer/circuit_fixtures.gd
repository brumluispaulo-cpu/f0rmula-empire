extends RefCounted
## Matrizes originais de laboratório. A semente aplica uma pequena variação
## inteira às coordenadas antes da construção, inclusive à forma dos boxes.

const Geometry := preload("res://tests/experiments/circuit_designer/circuit_geometry.gd")
const Result := preload("res://core/contracts/result.gd")
const Rng := preload("res://simulation/rng_pm48271.gd")

const IDS := ["velocidade", "tecnico", "misto"]
const NAMES := ["Reta da Aurora", "Serra do Basalto", "Vale das Brisas"]
const PROFILES := ["Alta velocidade", "Técnico", "Misto"]
const DEFAULT_SEED := 2026

# Todos têm a linha no controle zero e boxes passando pelo interior da reta.
const SHAPES := [
	[[0, -300], [525, -300], [665, -193], [657, 52], [493, 269],
		[140, 303], [-351, 345], [-599, 224], [-680, 34], [-618, -207], [-490, -300]],
	[[0, -350], [411, -350], [565, -290], [594, -133], [406, -56],
		[181, -60], [147, 70], [356, 154], [366, 272], [181, 350], [-51, 293],
		[-197, 144], [-379, 195], [-434, 337], [-602, 299], [-659, 120],
		[-567, 7], [-360, -42], [-318, -169], [-545, -185], [-598, -272], [-411, -350]],
	[[0, -310], [480, -310], [633, -227], [647, -62], [571, 59],
		[365, 78], [258, 170], [288, 289], [151, 358], [-104, 271], [-321, 326],
		[-561, 260], [-673, 67], [-594, -104], [-447, -159], [-457, -250], [-345, -310]],
]

const PIT_Y := [-218, -285, -247]


static func make(index: int, seed_value: int, density: int = 32) -> Result:
	if index < 0 or index >= IDS.size():
		return Result.failure(Result.INVALID_ARGUMENT, {"reason": "perfil desconhecido"})
	var source := Rng.create(seed_value)
	if not source.is_ok:
		return source
	var rng: Rng = source.value
	var points: Array = []
	for pair in SHAPES[index]:
		points.append([pair[0] + int(rng.next_int(9).value) - 4,
			pair[1] + int(rng.next_int(9).value) - 4])
	var entry := points.size() - 1
	var pit_y: int = PIT_Y[index]
	points.append(points[0].duplicate())
	return Geometry.build({
		"schemaVersion": 1,
		"kind": "lab002-circuit",
		"name": NAMES[index],
		"loop_m": points,
		"sector_ends_mm": [],
		"pit": {"entry_control": entry, "exit_control": 1,
			"waypoints_m": [[-265, pit_y], [269, pit_y]]},
	}, density, true)
