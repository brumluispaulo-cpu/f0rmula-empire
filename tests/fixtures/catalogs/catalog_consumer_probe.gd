extends RefCounted
## FIXTURE DE TESTE — consumidor mínimo de catálogos (DEV-004 T12). Recebe a
## porta CatalogReaderPort por injeção e só a usa via read_catalog: não conhece
## o adaptador concreto, não guarda estado mutável e não aplica regra de
## negócio (só localiza registros). Nunca referenciado pelo runtime.

const Result := preload("res://core/contracts/result.gd")
const CatalogReaderPort := preload("res://core/contracts/ports/catalog_reader_port.gd")

var _port: CatalogReaderPort


func _init(port: CatalogReaderPort) -> void:
	_port = port


## Categoria de entrada apontada pelos padrões de carreira.
func entry_category() -> Result:
	var defaults := _port.read_catalog("catalog:career_defaults")
	if not defaults.is_ok:
		return defaults
	var entry_id: String = defaults.value["payload"]["items"][0]["entryCategoryId"]
	var categories := _port.read_catalog("catalog:categories")
	if not categories.is_ok:
		return categories
	for c: Dictionary in categories.value["payload"]["items"]:
		if c["id"] == entry_id:
			return Result.success(c)
	return Result.failure(Result.NOT_FOUND, {"reason": "entry_category_missing"})


## IDs dos investidores com oferta inicial, na ordem do catálogo.
func initial_offer_investor_ids() -> Result:
	var investors := _port.read_catalog("catalog:investors")
	if not investors.is_ok:
		return investors
	var out: Array = []
	for i: Dictionary in investors.value["payload"]["items"]:
		if i["initialOfferProfileId"] != null:
			out.append(i["id"])
	return Result.success(out)


## IDs das instalações obrigatórias, na ordem do catálogo.
func mandatory_facility_ids() -> Result:
	var facilities := _port.read_catalog("catalog:facilities")
	if not facilities.is_ok:
		return facilities
	var out: Array = []
	for f: Dictionary in facilities.value["payload"]["items"]:
		if f["mandatoryCore"]:
			out.append(f["id"])
	return Result.success(out)
