extends RefCounted
## PEND-DEV012-03 — golden dos nove nomes em inglês aprovados pelo criador, com
## o ID e o nome em português que não mudaram, e a grafia americana no conjunto.

const S := preload("res://core/domain/catalogs/catalog_schema.gd")
const C := preload("res://tests/fixtures/modules/commercial_lab.gd")

## [catálogo, id, namePtBr, nameEn]
const APPROVED: Array = [
	[S.DRIVER_ATTRIBUTES, "driver_attribute:tyre_management", "Controle de pneus", "Tire management"],
	[S.COST_CAP_SCOPE, "cost_cap_class:race_operation", "Operação de corrida (logística, pneus)", "Race operations (logistics, tires)"],
	[S.REPUTATION, "reputation_band:world_reference", "Referência mundial", "World-renowned"],
	[S.STAFF_FUNCTIONS, "staff_function:administrative", "Administrativo", "Administrative staff"],
	[S.STAFF_FUNCTIONS, "staff_function:commercial", "Comercial", "Commercial staff"],
	[S.STAFF_FUNCTIONS, "staff_function:driver_development", "Desenvolvimento de pilotos", "Driver development staff"],
	[S.SPONSOR_SECTORS, "sponsor_sector:beverages", "Bebidas não alcoólicas", "Non-alcoholic beverages"],
	[S.SPONSOR_SECTORS, "sponsor_sector:logistics", "Logística e transporte", "Logistics and transportation"],
	[S.REPUTATION, "reputation_band:unknown", "Desconhecida", "Little-known"],
]


func test_approved_names(t) -> void:
	for row: Array in APPROVED:
		var found := C.items(row[0]).filter(func(i: Dictionary) -> bool: return i["id"] == row[1])
		t.eq(found.map(func(i: Dictionary) -> Array: return [i["namePtBr"], i["nameEn"]]), [[row[2], row[3]]], row[1])


func test_american_spelling_everywhere(t) -> void:
	var checked := 0
	for catalog_id: String in S.CATALOG_IDS:
		for item: Dictionary in C.items(catalog_id):
			if item.has("nameEn"):
				checked += 1
				t.is_false((item["nameEn"] as String).to_lower().contains("tyre"), item["id"])
	t.is_true(checked > 100, "conferidos: %d" % checked)


## A versão do catálogo não mudou porque nome não entra no save.
func test_names_are_not_saved(t) -> void:
	var s := C.career()
	C.accept(s, C.offer(s, C.SLOTS[0])["id"])
	var saved := var_to_str(s.capture_snapshot().value)
	t.is_true(saved.contains("sponsor_contract:"), "controle: o save tem o contrato")
	for row: Array in APPROVED:
		t.is_false(saved.contains(row[3]), row[3])
	t.is_false(saved.contains("nameEn"), "nenhum nome de catálogo no save")
