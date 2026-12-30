extends RefCounted
## FIXTURE DE TESTE (DEV-011, DEV-015, DEV-017) — converte a captura atual (v6) nos
## envelopes anteriores: v5 (DEV-017), v4 (DEV-015), v3 (0.2.0) e os que a 0.1.x gravava. Só vale para sessões sem módulos e sem evolução, como as da
## 0.1.x. Saves de fato gravados pela 0.1.x: legacy_saves.gd.


## v5 (DEV-017): sem `modality`.
static func as_v5(snapshot: Dictionary) -> Dictionary:
	var out := snapshot.duplicate(true)
	out["schemaVersion"] = 5
	for part: String in ["state", "creation"]:
		if out["payload"][part] != null:
			out["payload"][part].erase("modality")
	return out


## v4 (DEV-015): sem `endedAt`.
static func as_v4(snapshot: Dictionary) -> Dictionary:
	var out := as_v5(snapshot)
	out["schemaVersion"] = 4
	for part: String in ["state", "creation"]:
		if out["payload"][part] != null:
			out["payload"][part].erase("endedAt")
	return out


## v3 (DEV-011 a DEV-014): reputação em pontos inteiros, no estado e na prova.
static func as_v3(snapshot: Dictionary) -> Dictionary:
	var out := as_v4(snapshot)
	out["schemaVersion"] = 3
	for part: String in ["state", "creation"]:
		if out["payload"][part] != null:
			out["payload"][part]["reputation"] /= 10
	return out


static func as_v2(snapshot: Dictionary) -> Dictionary:
	var p: Dictionary = as_v3(snapshot)["payload"]
	return {"schemaVersion": 2, "payload": {"state": p["state"], "confirmedSequence": p["confirmedSequence"], "rng": p["rng"]}}


## v1 (DEV-005): rascunho sem `researchCenterIds`.
static func as_v1(snapshot: Dictionary) -> Dictionary:
	var out := as_v2(snapshot)
	out["schemaVersion"] = 1
	if out["payload"]["state"]["draft"] != null:
		out["payload"]["state"]["draft"].erase("researchCenterIds")
	return out
