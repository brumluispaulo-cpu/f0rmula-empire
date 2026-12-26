extends RefCounted
## LAB-008. A experiência fica em memória, em milésimos inteiros de ponto.

const Self := preload("res://tests/experiments/track_experience/experience.gd")
const Result := preload("res://core/contracts/result.gd")
const StableId := preload("res://core/domain/values/stable_id.gd")
const BASES := {"treino_livre": 2, "classificacao": 1, "corrida": 4, "teste_pre_temporada": 3}
const CAP := 100000
const FIELDS := ["pilot", "track", "activity", "kind", "learning", "completed"]

var _tracks := {}
var _people := {}
var _experience := {}
var _accepted := {}


static func create(tracks: Variant, people: Variant) -> Result:
	if typeof(tracks) != TYPE_ARRAY or tracks.size() != 48 or typeof(people) != TYPE_DICTIONARY:
		return Result.failure(Result.INVALID_ARGUMENT)
	var known_tracks := {}
	for id in tracks:
		if not StableId.is_valid(id) or known_tracks.has(id):
			return Result.failure(Result.INVALID_ARGUMENT)
		known_tracks[id] = true
	for id in people:
		if not StableId.is_valid(id) or not StableId.is_valid(people[id]):
			return Result.failure(Result.INVALID_ARGUMENT)
	var lab := Self.new()
	lab._tracks = known_tracks
	lab._people = people.duplicate()
	return Result.success(lab)


## O valor retornado é o ganho efetivo. Uma sessão saturada ainda consome seu ID.
func record(event: Variant) -> Result:
	if typeof(event) != TYPE_DICTIONARY or event.size() != FIELDS.size():
		return Result.failure(Result.INVALID_ARGUMENT)
	for key in event:
		if typeof(key) != TYPE_STRING or key not in FIELDS:
			return Result.failure(Result.INVALID_ARGUMENT)
	var pilot: Variant = event["pilot"]
	var track: Variant = event["track"]
	var activity: Variant = event["activity"]
	var kind: Variant = event["kind"]
	var learning: Variant = event["learning"]
	if not StableId.is_valid(pilot) or not StableId.is_valid(track) or not StableId.is_valid(activity) \
			or typeof(kind) != TYPE_STRING or not BASES.has(kind) or typeof(learning) != TYPE_INT \
			or learning < 0 or learning > 100 or typeof(event["completed"]) != TYPE_BOOL or not event["completed"]:
		return Result.failure(Result.INVALID_ARGUMENT)
	if not _people.has(pilot) or not _tracks.has(track):
		return Result.failure(Result.NOT_FOUND)
	if _people[pilot] != "piloto":
		return Result.failure(Result.INVALID_ARGUMENT)
	var accepted: Dictionary = _accepted.get(pilot, {})
	if accepted.has(activity):
		return Result.failure(Result.CONFLICT)
	var by_track: Dictionary = _experience.get(pilot, {})
	var previous: int = by_track.get(track, 0)
	var applied := mini(CAP - previous, int(BASES[kind]) * (750 + 5 * int(learning)))
	by_track[track] = previous + applied
	accepted[activity] = true
	_experience[pilot] = by_track
	_accepted[pilot] = accepted
	return Result.success(applied)


func points(pilot: Variant, track: Variant) -> Result:
	if not StableId.is_valid(pilot) or not StableId.is_valid(track):
		return Result.failure(Result.INVALID_ARGUMENT)
	if not _people.has(pilot) or not _tracks.has(track):
		return Result.failure(Result.NOT_FOUND)
	if _people[pilot] != "piloto":
		return Result.failure(Result.INVALID_ARGUMENT)
	return Result.success(_experience.get(pilot, {}).get(track, 0))


func snapshot() -> Dictionary:
	return {"tracks": _tracks.duplicate(), "people": _people.duplicate(),
		"experience": _experience.duplicate(true), "accepted": _accepted.duplicate(true)}
