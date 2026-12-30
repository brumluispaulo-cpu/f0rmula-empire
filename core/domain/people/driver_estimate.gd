extends RefCounted
## O que se mostra dos atributos de um piloto (DEV-022 §4.1; J3, O-01). Puro. É o
## único caminho do valor interno para uma consulta: a estimativa erra até 5
## pontos, com um desvio fixo para o valor e outro para o potencial.

const LOWEST := 0
const HIGHEST := 100


## [{attributeId, value, potential}], na ordem do catálogo. O potencial nunca
## aparece abaixo do valor, e continua a até 5 pontos do real.
static func of(driver: Dictionary, attribute_ids: Array) -> Array:
	return range(attribute_ids.size()).map(func(i: int) -> Dictionary:
		var value := clampi(driver["values"][i] + driver["valueOffsets"][i], LOWEST, HIGHEST)
		return {"attributeId": attribute_ids[i], "value": value,
				"potential": maxi(value, clampi(driver["potentials"][i] + driver["potentialOffsets"][i], LOWEST, HIGHEST))})


## Pontos que a estimativa do valor subiu na temporada, um por atributo, na ordem do
## catálogo (DEV-028B §4.8). É a variação do número que o jogador já vê: perto de 0 e
## de 100, o ganho interno revelaria parte do desvio, e por isso ele nunca sai.
static func gains(driver: Dictionary) -> Array:
	return range(driver["values"].size()).map(func(i: int) -> int:
		var shown: int = driver["values"][i] + driver["valueOffsets"][i]
		return clampi(shown, LOWEST, HIGHEST) - clampi(shown - driver["gainsThisSeason"][i], LOWEST, HIGHEST))
