extends RefCounted

const Reader := preload("res://persistence/catalogs/catalog_file_reader.gd")
const Result := preload("res://core/contracts/result.gd")
const Money := preload("res://core/domain/values/money.gd")

# GDD, valores ainda fora dos catálogos DEV-004. Dólares inteiros.
# Transmissão, principal, secundário, campeão, último, operação por GP.
const ECONOMY := [[2_000_000, 3_000_000, 600_000, 4_000_000, 500_000, 75_000],
	[6_000_000, 9_000_000, 1_800_000, 12_000_000, 1_500_000, 225_000],
	[16_000_000, 25_000_000, 5_000_000, 32_000_000, 4_000_000, 600_000]]
const GP_PRIZES := [150_000, 120_000, 100_000, 80_000, 65_000, 50_000, 40_000, 30_000, 20_000, 10_000]
const MULTIPLIERS := [1, 3, 8]
const COMPONENTS := [
	["asa_dianteira", 100_000, 20_000, 9, 2, [2, 3, 4]],
	["asa_traseira", 120_000, 25_000, 12, 2, [2, 3, 4]],
	["assoalho", 200_000, 40_000, 15, 3, [4, 5, 6]],
]
const MATERIAL_UNIT := 8_000 * 100 # Classe baixa.
const YOUTH_MONTHLY := 15_000 * 100
const TITULAR_MONTHLY := 10_000 * 100
const RESERVE_MONTHLY := 4_000 * 100
const ENGINEER_MONTHLY := 4_000 * 100
const TECHNICIAN_MONTHLY := 2_500 * 100
const RACE_ENGINEER_MONTHLY := 5_000 * 100
const ADMIN_MONTHLY := 2_000 * 100
const INSTRUCTOR_MONTHLY := 3_000 * 100
const MAX_MONEY := 100_000_000_000_000

# Hipóteses configuráveis do LAB. Ordem de prioridade, reserva (meses),
# oferta salarial como percentual da referência e duração em temporadas.
const PROFILES := [
	["inovadora", ["pesquisa", "projeto", "fabrica", "academia", "jovem"], 2, 115, 2],
	["conservadora", ["fabrica", "pesquisa", "projeto", "academia", "jovem"], 5, 100, 1],
	["agressiva", ["projeto", "pesquisa", "fabrica", "academia", "jovem"], 1, 130, 2],
	["formadora", ["jovem", "academia", "pesquisa", "projeto", "fabrica"], 3, 105, 3],
	["comercial", ["pesquisa", "academia", "fabrica", "projeto", "jovem"], 4, 120, 2],
	["equilibrada", ["projeto", "jovem", "pesquisa", "academia", "fabrica"], 3, 110, 2],
]
const SCENARIOS := ["semelhantes", "desiguais", "perda_patrocinio", "crise", "resultado_fraco", "conservadora_fixa"]
const WORK := {"pesquisa": "facility:research_aero", "academia": "facility:training_center",
	"fabrica": "facility:factory"}
const MANDATORY := ["facility:headquarters", "facility:factory", "facility:garage", "facility:warehouse"]
const DAYS := [31, 28, 31, 30, 31, 30, 31, 31, 30, 31, 30, 31]
const SPORT_NOISE := 55
const MONTHLY_OPEN_SLOTS := 3
const FACILITY_EXPERIMENTAL_LIMIT := 4
const STARTING_REPUTATION := 10
const SCENARIO_SAMPLES := 5
const HORIZONS := [1, 5, 10, 30]

static func load_data() -> Result:
	var result := Reader.open_default()
	if not result.is_ok:
		return result
	var data := {}
	for name in ["categories", "investor_profiles", "facilities", "facility_levels", "career_defaults"]:
		var read: Result = result.value.read_catalog("catalog:" + name)
		if not read.is_ok:
			return read
		var items: Array = read.value["payload"]["items"]
		if name == "facilities":
			var by_id := {}
			for item in items:
				by_id[item["id"]] = item
			data[name] = by_id
		else:
			data[name] = items
	return Result.success(data)


static func ratio(value: int, numerator: int, denominator: int = 100) -> int:
	var result := Money.apply_ratio(value, numerator, denominator, Money.ROUND_HALF_AWAY_FROM_ZERO)
	if not result.is_ok:
		push_error("Valor monetário fora do domínio do LAB-004")
		return 0
	return result.value
