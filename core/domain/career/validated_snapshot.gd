extends RefCounted
## Snapshot de carreira já validado por inteiro: seções, estado, prova e a
## conferência entre seções (DEV-026A §4.1). Criado SÓ por
## CareerSnapshot.validated (teste estático); quem recebe um não valida de novo.
## A gravação, a montagem da sessão e o estado "salvo" da interface só aceitam
## este tipo. O conteúdo é travado: escrever nele é erro do motor, e por isso ele
## pode ser compartilhado sem cópia.


var _envelope: Dictionary
var _category: Dictionary  # {id, namePtBr, nameEn} da categoria atual, para o cartão do slot


## `envelope` já travado (PlainData.seal).
func _init(envelope: Dictionary, category: Dictionary) -> void:
	_envelope = envelope
	_category = category


## {schemaVersion, payload}, na versão atual e somente leitura.
func envelope() -> Dictionary:
	return _envelope


func career_id() -> String:
	return _envelope["payload"]["state"]["careerId"]


func confirmed_sequence() -> int:
	return _envelope["payload"]["confirmedSequence"]


## Dados primitivos do cartão do slot. `name` é null no rascunho sem nome.
func summary() -> Dictionary:
	var state: Dictionary = _envelope["payload"]["state"]
	var source: Variant = state["draft"] if state["team"] == null else state["team"]
	return {"phase": state["phase"], "modality": state["modality"], "season": state["season"], "month": state["month"],
			"day": state["day"], "name": source["name"], "categoryPtBr": _category["namePtBr"], "categoryEn": _category["nameEn"]}


## Validado para este conjunto de catálogos e módulos?
func fits(catalog_version: String, descriptors: Array) -> bool:
	var sections: Dictionary = _envelope["payload"]["modules"]
	return _envelope["payload"]["state"]["catalogVersion"] == catalog_version and sections.size() == descriptors.size() \
			and descriptors.all(func(d: Dictionary) -> bool:
				return sections.has(d["moduleId"]) and sections[d["moduleId"]]["sectionVersion"] == d["sectionVersion"])
