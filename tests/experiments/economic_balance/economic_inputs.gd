extends RefCounted

const Reader := preload("res://persistence/catalogs/catalog_file_reader.gd")
const Money := preload("res://core/domain/values/money.gd")
const Result := preload("res://core/contracts/result.gd")

# Referências aprovadas no GDD §2 e §3 ainda sem catálogo DEV-004.
# Valores expressos em dólares inteiros, convertidos para centavos na leitura.
const GDD_CATEGORY := [
	[3_000_000, 600_000, 2_000_000, 4_000_000, 500_000, 75_000, 1],
	[9_000_000, 1_800_000, 6_000_000, 12_000_000, 1_500_000, 225_000, 3],
	[25_000_000, 5_000_000, 16_000_000, 32_000_000, 4_000_000, 600_000, 8],
]
const GDD_RACE := [150_000, 120_000, 100_000, 80_000, 65_000, 50_000, 40_000, 30_000, 20_000, 10_000]
# Fabricação, mecânico, engenheiro de corrida, administração, comercial e engenharia.
const GDD_WAGES := [
	[2500, 6000, 12000], [2500, 6000, 12000], [5000, 12000, 30000],
	[2000, 4000, 8000], [3000, 7000, 15000], [4000, 10000, 25000],
]


static func catalog_data() -> Result:
	var opened := Reader.open_default()
	if not opened.is_ok:
		return opened
	var reader: Reader = opened.value
	var data := {}
	for name in ["categories", "investor_profiles", "investors", "facilities", "facility_levels", "career_defaults"]:
		var read := reader.read_catalog("catalog:" + name)
		if not read.is_ok:
			return read
		var items: Array = read.value["payload"]["items"]
		for row in items:
			var records: Array = row.get("categoryReferences", [row])
			for record in records:
				for field in record:
					if field.ends_with("Cents") and (record[field] < 0 or record[field] > 25_000_000_000):
						return Result.failure(Result.OVERFLOW, {"reason": "catalog_money_outside_lab_domain", "field": field})
		data[name] = items
	return Result.success(data)


static func category_economy(tier: int) -> Dictionary:
	var row: Array = GDD_CATEGORY[tier - 1]
	var race: Array[int] = []
	for amount in GDD_RACE:
		race.append(amount * row[6] * 100)
	return {"sponsor_main": row[0] * 100, "sponsor_other": row[1] * 100, "tv": row[2] * 100,
		"champion": row[3] * 100, "last": row[4] * 100, "gp": row[5] * 100, "race": race}


static func wage(role: int, band: int) -> int:
	var amounts: Array = GDD_WAGES[role]
	if band % 2 == 0:
		return amounts[band >> 1] * 100
	return (amounts[band >> 1] + amounts[(band >> 1) + 1]) * 50
