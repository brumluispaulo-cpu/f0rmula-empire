extends RefCounted
## FIXTURE DE TESTE (DEV-025B T16) — a carreira de referência: a mesma sequência roda no
## código da DEV-025A (commit 665036c), de onde saíram os resumos congelados no teste.

const Codec := preload("res://persistence/saves/plain_codec.gd")
const C := preload("res://tests/fixtures/modules/commercial_lab.gd")
const D := preload("res://tests/fixtures/modules/due_modules.gd")
const P := preload("res://tests/fixtures/modules/people_lab.gd")
const M := preload("res://tests/fixtures/modules/sample_modules.gd")


## 1/1: patrocínio, um mecânico e um titular, pelos comandos do jogador.
static func open(s: RefCounted) -> void:
	C.go_to(s, D.at(1, 1, 5))
	C.accept(s, C.offer(s, "sponsor_slot:main")["id"])
	P.hire(s, P.MECHANIC, 2)
	P.hire_driver(s, P.TITULAR)


## {seção: resumo} do save sem a versão do catálogo, que muda a cada entrega.
static func digest(snapshot: Dictionary) -> Dictionary:
	var out := {}
	var state: Dictionary = snapshot["payload"]["state"].duplicate(true)
	state.erase("catalogVersion")
	for part: Array in [["state", state]] + snapshot["payload"]["modules"].keys().map(func(id: String) -> Array: return [id, snapshot["payload"]["modules"][id]["data"]]):
		out[part[0]] = (Codec.encode({"v": part[1]}).value as PackedByteArray).hex_encode().sha256_text().left(16)
	return out
