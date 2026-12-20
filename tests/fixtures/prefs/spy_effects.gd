extends RefCounted
## Efeitos de plataforma espiões (DEV-009): registram o que seria aplicado
## sem tocar Engine.max_fps nem AudioServer.

var applied: Array = []


func apply(prefs: Dictionary) -> void:
	applied.append(prefs.duplicate())


func last() -> Dictionary:
	return applied[-1] if not applied.is_empty() else {}
