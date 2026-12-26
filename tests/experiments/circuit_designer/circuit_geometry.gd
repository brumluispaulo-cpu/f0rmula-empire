extends RefCounted
## Geometria experimental. O primeiro controle marca a linha e a ordem dos
## controles define o sentido. A densidade de consulta não altera a volta em mm.

const Result := preload("res://core/contracts/result.gd")
const Int64 := preload("res://core/domain/values/int64.gd")

const JsonSyntax := preload("res://tests/experiments/circuit_designer/circuit_json_syntax.gd")

const SCHEMA_VERSION := 1
const SECTOR_COUNT := 5
const REFERENCE_STEPS := 128
const DENSITIES := [8, 16, 32, 64, REFERENCE_STEPS]
const MAX_CONTROLS := 64
const MAX_COORD_M := 100_000.0
const EPSILON_M := 0.0001
const MAX_JSON_BYTES := 64 * 1024

var _document: Dictionary
var _controls: PackedVector2Array
var _handles: PackedVector2Array
var _pit: PackedVector2Array
var _sector_ends: PackedInt64Array
var _lookup: PackedFloat64Array
var _steps: int
var _length_mm: int


static func parse(text: String) -> Result:
	if text.to_utf8_buffer().size() > MAX_JSON_BYTES:
		return _invalid("arquivo excede 64 KiB")
	var syntax_error := JsonSyntax.validate(text)
	if not syntax_error.is_empty():
		return _invalid(syntax_error)
	var json := JSON.new()
	if json.parse(text) != OK or typeof(json.data) != TYPE_DICTIONARY:
		return _invalid("JSON inválido na linha %d" % json.get_error_line())
	return Result.success(json.data)


static func load_json(path: String) -> Result:
	var file := FileAccess.open(path, FileAccess.READ)
	if file == null:
		return Result.failure(Result.NOT_FOUND, {"reason": "arquivo inacessível"})
	if file.get_length() > MAX_JSON_BYTES:
		return _invalid("arquivo excede 64 KiB")
	var bytes := file.get_buffer(file.get_length())
	if not JsonSyntax.valid_utf8(bytes):
		return _invalid("arquivo deve usar UTF-8 válido")
	var source := bytes.get_string_from_utf8()
	if source.to_utf8_buffer() != bytes:
		return _invalid("arquivo alterado durante a decodificação UTF-8")
	return parse(source)


## O modo de autoria recalcula explicitamente cinco setores de igual extensão.
## A importação normal exige os limites no documento e preserva-os.
static func build(document: Dictionary, density: int = 32, equal_sectors: bool = false) -> Result:
	if not DENSITIES.has(density):
		return _invalid("densidade incompatível")
	var version: Variant = document.get("schemaVersion")
	if not _is_integer(version, 0, 1000):
		return _invalid("schemaVersion inválida")
	if int(version) != SCHEMA_VERSION:
		return Result.failure(Result.NOT_IMPLEMENTED, {"reason": "versão de geometria incompatível"})
	if document.size() != 6 or document.get("kind") != "lab002-circuit" \
			or typeof(document.get("name")) != TYPE_STRING or document["name"].strip_edges().is_empty() \
			or document["name"].length() > 64 or typeof(document.get("sector_ends_mm")) != TYPE_ARRAY:
		return _invalid("campos do circuito inválidos")
	var decoded := _decode_points(document.get("loop_m"), 5, MAX_CONTROLS + 1)
	if not decoded.is_ok:
		return decoded
	var loop: PackedVector2Array = decoded.value
	if document["loop_m"][0] != document["loop_m"][-1]:
		return _invalid("traçado aberto: repita o primeiro ponto no final")

	var track := new()
	track._document = document.duplicate(true)
	track._document["schemaVersion"] = SCHEMA_VERSION
	track._document["loop_m"] = _canonical_points(document["loop_m"])
	track._steps = density
	track._controls = loop.slice(0, -1)
	track._handles = track._make_handles()
	if track._handles.has(Vector2.ZERO):
		return _invalid("mudança de direção degenerada nos controles")
	var reference := track._bake_reference()
	if not reference.is_ok:
		return reference
	var line: PackedVector2Array = reference.value
	if _self_intersects(line, true):
		return _invalid("autointerseção da pista")
	var sectors := track._set_sectors(equal_sectors)
	if not sectors.is_ok:
		return sectors
	var pits := track._set_pits(line)
	if not pits.is_ok:
		return pits
	return Result.success(track)


static func _decode_points(raw: Variant, minimum: int, maximum: int) -> Result:
	if typeof(raw) != TYPE_ARRAY or raw.size() < minimum or raw.size() > maximum:
		return _invalid("quantidade de pontos inválida")
	var points := PackedVector2Array()
	for pair in raw:
		if typeof(pair) != TYPE_ARRAY or pair.size() != 2:
			return _invalid("ponto deve conter X e Y")
		for axis in pair:
			if typeof(axis) not in [TYPE_INT, TYPE_FLOAT] or not is_finite(axis) or absf(axis) > MAX_COORD_M:
				return _invalid("coordenada inválida")
		var point := Vector2(pair[0], pair[1])
		if not points.is_empty() and points[-1].distance_to(point) <= EPSILON_M:
			return _invalid("pontos consecutivos duplicados")
		points.append(point)
	return Result.success(points)


static func _canonical_points(points: Array) -> Array:
	var normalized: Array = []
	for pair in points:
		var row: Array = []
		for coordinate in pair:
			row.append(int(coordinate) if coordinate == floorf(coordinate) else coordinate)
		normalized.append(row)
	return normalized


func _make_handles() -> PackedVector2Array:
	var handles := PackedVector2Array()
	for i in range(_controls.size()):
		var previous := _controls[i] - _controls[i - 1]
		var following := _controls[(i + 1) % _controls.size()] - _controls[i]
		var tangent := (previous.normalized() + following.normalized()).normalized()
		handles.append(tangent * minf(previous.length(), following.length()) * 0.31)
	return handles


func _bake_reference() -> Result:
	var line := PackedVector2Array([_controls[0]])
	_lookup = PackedFloat64Array([0.0])
	var length_m := 0.0
	@warning_ignore("integer_division")
	var stride := REFERENCE_STEPS / _steps
	for span in range(_controls.size()):
		for step in range(1, REFERENCE_STEPS + 1):
			var point := _curve_point(span, float(step) / REFERENCE_STEPS)
			var chord := point.distance_to(line[-1])
			if chord <= EPSILON_M:
				return _invalid("trecho degenerado na amostragem")
			length_m += chord
			line.append(point)
			if step % stride == 0:
				_lookup.append(length_m)
	_length_mm = roundi(length_m * 1000.0)
	if _length_mm < SECTOR_COUNT:
		return _invalid("comprimento insuficiente para cinco setores")
	return Result.success(line)


func _set_sectors(equal_sectors: bool) -> Result:
	var raw: Array = _document["sector_ends_mm"]
	if equal_sectors:
		raw.clear()
		for i in range(1, SECTOR_COUNT + 1):
			@warning_ignore("integer_division")
			var end := _length_mm * i / SECTOR_COUNT
			raw.append(str(end))
	if raw.size() != SECTOR_COUNT:
		return _invalid("exatamente cinco limites de setor são exigidos")
	var previous := 0
	for text in raw:
		var parsed := Int64.parse_canonical_string(text)
		if not parsed.is_ok or parsed.value <= previous or parsed.value > _length_mm:
			return _invalid("limites de setor fora de ordem ou da extensão")
		previous = parsed.value
		_sector_ends.append(previous)
	if previous != _length_mm:
		return _invalid("último limite deve coincidir com a linha de chegada (%d mm)" % _length_mm)
	return Result.success()


func _set_pits(line: PackedVector2Array) -> Result:
	var spec: Variant = _document.get("pit")
	if typeof(spec) != TYPE_DICTIONARY or spec.size() != 3 \
			or not _is_integer(spec.get("entry_control"), 0, _controls.size() - 1) \
			or not _is_integer(spec.get("exit_control"), 0, _controls.size() - 1):
		return _invalid("âncoras dos boxes inválidas")
	var entry := int(spec["entry_control"])
	var exit := int(spec["exit_control"])
	if entry == exit:
		return _invalid("entrada e saída dos boxes coincidem")
	var waypoints := _decode_points(spec.get("waypoints_m"), 1, MAX_CONTROLS)
	if not waypoints.is_ok:
		return waypoints
	spec["entry_control"] = entry
	spec["exit_control"] = exit
	spec["waypoints_m"] = _canonical_points(spec["waypoints_m"])
	_pit = PackedVector2Array([_controls[entry]])
	_pit.append_array(waypoints.value)
	_pit.append(_controls[exit])
	if _self_intersects(_pit, false):
		return _invalid("boxes degenerados ou com autointerseção")
	var line_segments := line.size() - 1
	var entry_sample := entry * REFERENCE_STEPS
	var before_entry := posmod(entry_sample - 1, line_segments)
	var exit_sample := exit * REFERENCE_STEPS
	var before_exit := posmod(exit_sample - 1, line_segments)
	for i in range(_pit.size() - 1):
		for j in range(line_segments):
			if _bad_intersection(_pit[i], _pit[i + 1], line[j], line[j + 1]):
				return _invalid("boxes cruzam ou sobrepõem a pista")
			var anchor_contact := (i == 0 and (j == entry_sample or j == before_entry)) \
				or (i == _pit.size() - 2 and (j == exit_sample or j == before_exit))
			if not anchor_contact and (_pit[i] == line[j] or _pit[i] == line[j + 1] \
					or _pit[i + 1] == line[j] or _pit[i + 1] == line[j + 1]):
				return _invalid("contato dos boxes fora das âncoras")
	return Result.success()


## Varredura dos intervalos em X. Em extremos compartilhados, somente vizinhos
## podem tocar. A função de interseção também detecta sobreposição colinear.
static func _self_intersects(line: PackedVector2Array, closed: bool) -> bool:
	var segments: Array[Rect2] = []
	var order: Array[int] = []
	for i in range(line.size() - 1):
		if line[i].distance_to(line[i + 1]) <= EPSILON_M:
			return true
		segments.append(Rect2(line[i], Vector2.ZERO).expand(line[i + 1]))
		order.append(i)
	order.sort_custom(func(a: int, b: int) -> bool: return segments[a].position.x < segments[b].position.x)
	for i in range(order.size()):
		var a := order[i]
		var bounds := segments[a]
		for j in range(i + 1, order.size()):
			var b := order[j]
			if segments[b].position.x > bounds.end.x:
				break
			if not bounds.intersects(segments[b], true):
				continue
			var adjacent := absi(a - b) == 1 or (closed and absi(a - b) == order.size() - 1)
			if _bad_intersection(line[a], line[a + 1], line[b], line[b + 1]):
				return true
			if not adjacent and (line[a] == line[b] or line[a] == line[b + 1] \
					or line[a + 1] == line[b] or line[a + 1] == line[b + 1]):
				return true
	return false


static func _bad_intersection(a: Vector2, b: Vector2, c: Vector2, d: Vector2) -> bool:
	if not Rect2(a, Vector2.ZERO).expand(b).intersects(Rect2(c, Vector2.ZERO).expand(d), true):
		return false
	# Extremos compartilhados são tratados pelos chamadores. Se as duas arestas
	# saem do ponto na mesma direção colinear, o contato é sobreposição.
	if a == c or a == d:
		return _same_ray(b - a, (d if a == c else c) - a)
	if b == c or b == d:
		return _same_ray(a - b, (d if b == c else c) - b)

	var ab := b - a
	var cd := d - c
	var c_side := ab.cross(c - a)
	var d_side := ab.cross(d - a)
	var a_side := cd.cross(a - c)
	var b_side := cd.cross(b - c)
	return (c_side <= 0.0 and d_side >= 0.0 or c_side >= 0.0 and d_side <= 0.0) \
		and (a_side <= 0.0 and b_side >= 0.0 or a_side >= 0.0 and b_side <= 0.0)


static func _same_ray(a: Vector2, b: Vector2) -> bool:
	return a.dot(b) > 0.0 and absf(a.normalized().cross(b.normalized())) <= 0.000001


static func _is_integer(value: Variant, minimum: int, maximum: int) -> bool:
	return typeof(value) in [TYPE_INT, TYPE_FLOAT] and is_finite(value) \
		and value >= minimum and value <= maximum and value == floorf(value)


static func _invalid(reason: String) -> Result:
	return Result.failure(Result.INVALID_ARGUMENT, {"reason": reason})


func _curve_point(span: int, t: float) -> Vector2:
	var following := (span + 1) % _controls.size()
	var a := _controls[span]
	var b := _controls[following]
	return a.bezier_interpolate(a + _handles[span], b - _handles[following], b, t)


func length_mm() -> int:
	return _length_mm


func sector_ends_mm() -> PackedInt64Array:
	return _sector_ends.duplicate()


func pit_line() -> PackedVector2Array:
	return _pit.duplicate()


func controls() -> PackedVector2Array:
	return _controls.duplicate()


func document() -> Dictionary:
	return _document.duplicate(true)


func json_text() -> String:
	return JSON.stringify(_document, "\t", true, true) + "\n"


func sector_at(distance_mm: int) -> int:
	var local_mm := posmod(distance_mm, _length_mm)
	for i in range(SECTOR_COUNT):
		if local_mm < _sector_ends[i]:
			return i + 1
	return 1


## X e Y em metros no plano e Z como ângulo em radianos. A pose depende
## exclusivamente da distância recebida, inclusive nas múltiplas voltas.
func pose_at(distance_mm: int) -> Vector3:
	return _pose_local(posmod(distance_mm, _length_mm))


func _pose_local(local_mm: int) -> Vector3:
	var target := (float(local_mm) / _length_mm) * _lookup[-1]
	var low := 0
	var high := _lookup.size() - 1
	while high - low > 1:
		var middle := (low + high) >> 1
		if _lookup[middle] <= target:
			low = middle
		else:
			high = middle
	@warning_ignore("integer_division")
	var span := low / _steps
	var fraction := inverse_lerp(_lookup[low], _lookup[high], target)
	var t := (float(low % _steps) + fraction) / _steps
	var following := (span + 1) % _controls.size()
	var a := _controls[span]
	var b := _controls[following]
	var c := a + _handles[span]
	var d := b - _handles[following]
	var point := a.bezier_interpolate(c, d, b, t)
	var derivative := a.bezier_derivative(c, d, b, t)
	return Vector3(point.x, point.y, derivative.angle())


## Comprimento de uma tesselação independente, para comparar convergência.
func sampled_length_m(steps: int) -> float:
	var total := 0.0
	var previous := _controls[0]
	for span in range(_controls.size()):
		for step in range(1, steps + 1):
			var point := _curve_point(span, float(step) / steps)
			total += previous.distance_to(point)
			previous = point
	return total


func lookup_payload_bytes() -> int:
	return _lookup.size() * 8
