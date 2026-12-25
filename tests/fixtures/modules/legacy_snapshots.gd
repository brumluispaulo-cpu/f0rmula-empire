extends RefCounted
## FIXTURE DE TESTE (DEV-011) — converte uma captura atual no envelope que a
## 0.1.x gravava. Só vale para sessões sem módulos e sem evolução, como as da
## 0.1.x. Saves de fato gravados pela 0.1.x: legacy_saves.gd.


static func as_v2(snapshot: Dictionary) -> Dictionary:
	var p: Dictionary = snapshot["payload"].duplicate(true)
	p["state"]["reputation"] /= 10  # a 0.1.x guardava pontos inteiros (DEV-015 §4.2)
	return {"schemaVersion": 2, "payload": {"state": p["state"], "confirmedSequence": p["confirmedSequence"], "rng": p["rng"]}}


## v1 (DEV-005): rascunho sem `researchCenterIds`.
static func as_v1(snapshot: Dictionary) -> Dictionary:
	var out := as_v2(snapshot)
	out["schemaVersion"] = 1
	if out["payload"]["state"]["draft"] != null:
		out["payload"]["state"]["draft"].erase("researchCenterIds")
	return out
