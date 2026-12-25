extends RefCounted
## CONT-001 — golden dos catálogos de patrocinadores (transcrito das tabelas do
## documento, rev. 1.3, §2 e §3) e das regras de conteúdo que os protegem.

const Result := preload("res://core/contracts/result.gd")
const Cases := preload("res://tests/fixtures/catalogs/catalog_cases.gd")
const F := preload("res://tests/fixtures/career/career_fixtures.gd")

const SECTORS := [
	["technology", "Tecnologia", "Technology"],
	["energy", "Energia", "Energy"],
	["telecom", "Telecomunicações", "Telecommunications"],
	["finance", "Finanças e pagamentos", "Finance and payments"],
	["beverages", "Bebidas não alcoólicas", "Soft drinks"],
	["lubricants", "Lubrificantes e combustíveis", "Lubricants and fuels"],
	["logistics", "Logística e transporte", "Logistics and transport"],
	["watches", "Relógios e acessórios", "Watches and accessories"],
	["sportswear", "Moda esportiva", "Sportswear"],
	["aviation", "Aviação e viagens", "Aviation and travel"],
	["food", "Alimentos", "Food"],
	["insurance", "Seguros", "Insurance"],
]

## id, nome, setor, país; a ordem é a da lista.
const SPONSORS := [
	["thessiq", "Thessiq Systems", "technology", "br"],
	["vexalon", "Vexalon Digital", "technology", "ar"],
	["quirvel", "Quirvel Labs", "technology", "cl"],
	["orbitrex", "Orbitrex Software", "technology", "co"],
	["lumivane", "Lumivane Tech", "technology", "mx"],
	["solvarra", "Solvarra Energia", "energy", "br"],
	["helionex", "Helionex Power", "energy", "us"],
	["ventaris", "Ventaris Renováveis", "energy", "pt"],
	["kordelia", "Kordelia Energy", "energy", "ca"],
	["ampervale", "Ampervale", "energy", "gb"],
	["telvora", "Telvora", "telecom", "ie"],
	["ondrevo", "Ondrevo Mobile", "telecom", "fr"],
	["zentrova", "Varnelo Telecom", "telecom", "es"],
	["cirrona", "Cirrona Net", "telecom", "pt"],
	["fibrallis", "Fibrallis", "telecom", "it"],
	["bancorvia", "Bancorvia", "finance", "de"],
	["pagalis", "Pagalis", "finance", "nl"],
	["crestfold", "Crestfold Bank", "finance", "be"],
	["numerar", "Numerar Pay", "finance", "ch"],
	["valtessa", "Valtessa Finance", "finance", "at"],
	["aquavelle", "Aquavelle", "beverages", "se"],
	["zestorra", "Zestorra", "beverages", "fi"],
	["brisalto", "Brisalto", "beverages", "no"],
	["limbrisa", "Limbrisa Fresh", "beverages", "dk"],
	["voltaj", "Voltaj Energy", "beverages", "pl"],
	["torkane", "Torkane Oil", "lubricants", "cz"],
	["viscorra", "Viscorra Lubrificantes", "lubricants", "br"],
	["petravel", "Petravel Fuels", "lubricants", "jp"],
	["kinetol", "Kinetol", "lubricants", "kr"],
	["graxion", "Graxion", "lubricants", "cn"],
	["cargavia", "Cargavia", "logistics", "in"],
	["transvelo", "Transvelo", "logistics", "au"],
	["travessul", "Travessul Logística", "logistics", "pt"],
	["carvessa", "Carvessa Freight", "logistics", "nz"],
	["velantra", "Velantra Freight", "logistics", "za"],
	["valtinoir", "Valtinoir", "watches", "ch"],
	["chronesse", "Chronesse", "watches", "ch"],
	["tempivaro", "Tempivaro", "watches", "it"],
	["minuteria", "Minuteria Lux", "watches", "fr"],
	["orlevant", "Orlevant", "watches", "de"],
	["strivane", "Strivane", "sportswear", "ae"],
	["pacelyn", "Pacelyn", "sportswear", "br"],
	["drovanta", "Drovanta Wear", "sportswear", "ar"],
	["sprintelo", "Sprintelo", "sportswear", "cl"],
	["vortiva", "Vortiva Sport", "sportswear", "co"],
	["aerolis", "Aerolis Airways", "aviation", "mx"],
	["skyvara", "Skyvara", "aviation", "us"],
	["nubrelle", "Nubrelle Air", "aviation", "ca"],
	["jetmora", "Jetmora Travel", "aviation", "gb"],
	["ventorama", "Ventorama Viagens", "aviation", "br"],
	["doravita", "Doravita Foods", "food", "us"],
	["crocantti", "Crocantti", "food", "it"],
	["farelli", "Farelli", "food", "ie"],
	["pastavera", "Pastavera", "food", "it"],
	["granovia", "Granovia", "food", "fr"],
	["segurana", "Segurana", "insurance", "es"],
	["amparel", "Amparel Seguros", "insurance", "br"],
	["guardivo", "Guardivo", "insurance", "pt"],
	["custodra", "Custodra", "insurance", "it"],
	["fianzia", "Fianzia", "insurance", "de"],
]


func test_golden(t) -> void:
	var sectors: Array = _items("catalog:sponsor_sectors")
	t.eq(sectors.size(), SECTORS.size(), "12 setores")
	for i in SECTORS.size():
		t.eq(sectors[i], {"id": "sponsor_sector:" + SECTORS[i][0], "order": i + 1, "namePtBr": SECTORS[i][1], "nameEn": SECTORS[i][2], "status": "active"}, SECTORS[i][0])
	var sponsors: Array = _items("catalog:sponsors")
	t.eq(sponsors.size(), SPONSORS.size(), "60 patrocinadores")
	for i in SPONSORS.size():
		var row: Array = SPONSORS[i]
		t.eq(sponsors[i], {"id": "sponsor:" + row[0], "order": i + 1, "name": row[1], "sectorId": "sponsor_sector:" + row[2],
				"countryId": "country:" + row[3], "status": "active"}, row[0])


func _items(id: String) -> Array:
	return F.reader().read_catalog(id).value["payload"]["items"]


func test_content_rules(t) -> void:
	var investor: String = _items("catalog:investors")[0]["namePtBr"]
	for c: Array in [
			["\"name\": \"Fianzia\"", "\"name\": \"%s\"" % investor, "sponsor_name_is_investor"],
			["\"name\": \"Fianzia\"", "\"name\": \"%s\"" % investor.to_upper(), "sponsor_name_is_investor"],
			["\"name\": \"Fianzia\"", "\"name\": \"Custodra\"", "duplicate_value"],
			["\"id\": \"sponsor:fianzia\"", "\"id\": \"sponsor:custodra\"", "duplicate_id"]]:
		Cases.expect_reject(t, Cases.mutated(t, "sponsors.json", c[0], c[1]), Result.INVALID_STATE, c[2], c[1], "sponsors.json")
	var last := "\"order\": 60,\n        \"name\": \"Fianzia\",\n        \"sectorId\": \"sponsor_sector:insurance\",\n        \"countryId\": \"country:de\""
	Cases.expect_reject(t, Cases.mutated(t, "sponsors.json", last, last.replace("insurance", "food")), Result.INVALID_STATE,
			"sponsors_per_sector_mismatch", "6 num setor", "sponsors.json")
	Cases.expect_reject(t, Cases.mutated(t, "sponsors.json", last, last.replace("insurance", "tobacco")), Result.INVALID_STATE,
			"reference_not_found", "setor inexistente", "sponsors.json")
	Cases.expect_reject(t, Cases.mutated(t, "sponsors.json", last, last.replace("country:de", "country:xx")), Result.INVALID_STATE,
			"reference_not_found", "país inexistente", "sponsors.json")
