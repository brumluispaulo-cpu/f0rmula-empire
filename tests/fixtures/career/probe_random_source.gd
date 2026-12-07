extends "res://core/contracts/ports/random_source_port.gd"
## FAKE DE TESTE (DEV-005-C01/C02) — fonte aleatória pm48271-v1 "de sonda":
## delega ao RNG real, mas permite forçar captura inválida (na criação ou
## depois), restauração mentirosa (sucesso sem restaurar), sorteio fora de
## [0, bound) e callbacks durante capture/restore (para provar a guarda de
## reentrância). Só existe em tests/fixtures.

const Rng := preload("res://simulation/rng_pm48271.gd")

var inner: Rng = null
var forced_capture: Variant = null
var lying_restore: bool = false
var forced_draw: Variant = null
var on_capture: Callable = Callable()
var on_restore: Callable = Callable()
## R-DEV005-03: devolve SEMPRE o mesmo dicionário interno e o atualiza a cada
## sorteio (porta defeituosa que vaza referência mutável).
var shared_capture: bool = false
var _shared: Dictionary = {}
## R-DEV005-03: depois de restaurar, a captura troca o tipo do estado para float.
var float_after_restore: bool = false
var _restored_once: bool = false


static func create(seed_value: int) -> RefCounted:
	var p := new()
	p.inner = Rng.create(seed_value).value
	return p


func capture_state() -> Dictionary:
	if on_capture.is_valid():
		on_capture.call()
	if forced_capture != null:
		return (forced_capture as Dictionary).duplicate(true)
	if float_after_restore and _restored_once:
		var c := inner.capture_state()
		c["state"] = float(c["state"])
		return c
	if shared_capture:
		_sync_shared()
		return _shared
	return inner.capture_state()


func _sync_shared() -> void:
	var c := inner.capture_state()
	for k in c:
		_shared[k] = c[k]


func restore_state(snapshot: Dictionary) -> Result:
	if on_restore.is_valid():
		on_restore.call()
	if lying_restore:
		return Result.success(snapshot.duplicate(true))
	_restored_once = true
	var r := inner.restore_state(snapshot)
	if shared_capture:
		_sync_shared()
	return r


func next_int(bound: Variant) -> Result:
	var r := inner.next_int(bound)
	if shared_capture:
		_sync_shared()
	if r.is_ok and forced_draw != null:
		return Result.success(forced_draw)
	return r


func next_unit_float() -> Result:
	return inner.next_unit_float()
