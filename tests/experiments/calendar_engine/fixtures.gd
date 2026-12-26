extends RefCounted

const Calendar := preload("res://tests/experiments/calendar_engine/calendar_engine.gd")
const Date := preload("res://tests/experiments/calendar_engine/calendar_date.gd")
const Rng := preload("res://simulation/rng_pm48271.gd")
const QUALI_MINUTES := [18, 15, 12]
const QUALI_INTERMISSIONS := [7, 7]
const RACE_DURATION := 90 * 60
const SESSION_TYPES := ["preparacao", "treino_1", "treino_2", "quali", "corrida"]
const SEEDS := [91037, 91039, 91043, 91049, 91057]
const HORIZONS := [1, 5, 10, 30, 100]


## Jan 1 lógico sempre segunda. Domingo de abertura no dia zero-based 62.
## UTC real não entra por convenção: o horário local é o número gerencial.
@warning_ignore("integer_division")
static func calendar(season: int, seed_value: int, category: int) -> Array[Dictionary]:
	var cycle := (season - 1) / 5
	var rng: Rng = Rng.create(seed_value + cycle).value
	var shift: int = rng.next_int(48).value
	var gps: Array[Dictionary] = []
	for slot in range(24):
		var sunday := 62 + (slot * 39 / 23) * 7
		var track := ((slot + 16 * (category - 1)) * 5 + shift) % 48 + 1
		gps.append({"gp": slot + 1, "track": track, "sunday": sunday,
			"night": (track + category) % 7 == 0})
	return gps


static func valid_calendar(gps: Array) -> bool:
	if gps.size() != 24:
		return false
	var tracks := {}
	var previous := 58
	for index in range(gps.size()):
		var gp: Variant = gps[index]
		if typeof(gp) != TYPE_DICTIONARY or gp.size() != 4 or typeof(gp.get("gp")) != TYPE_INT \
				or gp["gp"] != index + 1 or typeof(gp.get("track")) != TYPE_INT or gp["track"] not in range(1, 49) \
				or typeof(gp.get("night")) != TYPE_BOOL or typeof(gp.get("sunday")) != TYPE_INT \
				or gp["sunday"] - 3 < 59 or gp["sunday"] >= 365 or gp["sunday"] % 7 != 6 \
				or gp["sunday"] <= previous or tracks.has(gp["track"]):
			return false
		tracks[gp["track"]] = true
		previous = gp["sunday"]
	return true


static func weekend(season: int, category: int, gp: Dictionary) -> Array[Dictionary]:
	var prefix := "%03d/%d/%02d/" % [season, category, gp["gp"]]
	var sunday: int = (season - 1) * Date.YEAR + gp["sunday"] * Date.DAY
	var hours := [9, 11, 15, 14, 20 if gp["night"] else 14]
	var days := [3, 2, 2, 1, 0]
	var durations := [0, 35 * 60, 35 * 60, (18 + 15 + 12 + 7 + 7) * 60, RACE_DURATION]
	var result: Array[Dictionary] = []
	for index in range(SESSION_TYPES.size()):
		var kind: String = SESSION_TYPES[index]
		result.append(Calendar.event(prefix + kind, sunday - days[index] * Date.DAY + hours[index] * 3600,
			kind, {"category": category, "gp": gp["gp"], "track": gp["track"], "duration": durations[index]}))
	return result


static func season_events(season: int, seed_value: int, stress: bool) -> Array[Dictionary]:
	var rows: Array[Dictionary] = []
	var prefix := "%03d/" % season
	for category in range(1, 4):
		var schedule := calendar(season, seed_value, category)
		if not valid_calendar(schedule):
			push_error("Fixture de calendário inválida")
			return []
		for gp in schedule:
			rows.append_array(weekend(season, category, gp))
	for month in range(1, 13):
		var at: int = Date.encode(season, month, 1).value
		rows.append(Calendar.event(prefix + "folha/%02d" % month, at, "folha"))
		rows.append(Calendar.event(prefix + "rivais/%02d" % month, at, "rivais"))
		for i in range(8 if stress else 1):
			rows.append(Calendar.event(prefix + "auto/%02d/%02d" % [month, i], at + (i + 1) * 3701, "automatico"))
	var close := season * Date.YEAR
	for kind in Calendar.YEAR_STEPS:
		rows.append(Calendar.event(prefix + kind, close, kind))
	if season % 5 == 0:
		rows.append(Calendar.event(prefix + "anuncio", close - Date.DAY, "anuncio"))
	if season > 1 and season % 5 == 1:
		rows.append(Calendar.event(prefix + "regulamento", close - Date.YEAR, "regulamento"))
	if stress:
		rows.append(Calendar.event(prefix + "gate_anual", close - 7200, "gate_anual"))
	var due: int = Date.encode(season, 2, 1).value
	var debt := prefix + "fatura"
	rows.append_array(obligation(debt, due, due + 90 * Date.DAY if season % 2 == 0 else -1))
	return rows


static func obligation(id: String, due: int, payment: int = -1) -> Array[Dictionary]:
	var rows: Array[Dictionary] = [
		Calendar.event(id + "/vencimento", due, "vencimento", {"obligation": id}),
		Calendar.event(id + "/recuperacao", due + 90 * Date.DAY, "recuperacao", {"obligation": id}),
	]
	if payment >= 0:
		rows.append(Calendar.event(id + "/quitacao", payment, "quitacao", {"obligation": id}))
	return rows
