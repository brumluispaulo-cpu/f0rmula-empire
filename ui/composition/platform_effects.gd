extends RefCounted
## Adaptador autorizado para os efeitos de plataforma das preferências
## (DEV-009 §1): limite de quadros (Engine.max_fps) e volumes dos três barramentos
## de áudio nomeados. Único ponto do aplicativo que toca Engine.max_fps e
## AudioServer para preferências; a UI nunca chama essas APIs.
##
## - Não altera physics_ticks_per_second, o tempo de simulação nem
##   aleatoriedade: a carreira não depende de quadros.
## - Barramentos "Engines", "Interface" e "Alerts", criados se faltarem e
##   ligados ao Master. Cada volume afeta só o seu barramento. Nenhum som,
##   música ou motor de som é criado: os sons ainda não existem.
## - Volume v (0..100): 0 = mudo (mute + MUTED_DB, sem log de zero); senão
##   amplitude linear v/100 convertida com linear_to_db (50 ≈ −6,02 dB).
## Testes restauram Engine.max_fps e removem os barramentos que criaram.

const BUSES := {"volumeEngines": &"Engines", "volumeInterface": &"Interface", "volumeAlerts": &"Alerts"}
const MUTED_DB := -80.0


static func volume_db(value: int) -> float:
	if value <= 0:
		return MUTED_DB
	return linear_to_db(float(value) / 100.0)


func apply_fps(fps: int) -> void:
	Engine.max_fps = fps


## Garante os três barramentos e devolve os índices {chave: índice}.
func ensure_buses() -> Dictionary:
	var out := {}
	for key: String in BUSES:
		var idx := AudioServer.get_bus_index(BUSES[key])
		if idx < 0:
			AudioServer.add_bus()
			idx = AudioServer.bus_count - 1
			AudioServer.set_bus_name(idx, BUSES[key])
			AudioServer.set_bus_send(idx, &"Master")
		out[key] = idx
	return out


func apply_volume(key: String, value: int) -> void:
	var idx: int = ensure_buses()[key]
	AudioServer.set_bus_mute(idx, value <= 0)
	AudioServer.set_bus_volume_db(idx, volume_db(value))


func apply(prefs: Dictionary) -> void:
	apply_fps(prefs["maxFps"])
	for key: String in BUSES:
		apply_volume(key, prefs[key])
