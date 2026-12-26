extends RefCounted
## Fluxo de sorteio próprio do mercado (DEV-019+020 O-01): estado inicial e
## forma. Puro: o gerador vem de fora, pela fábrica injetada no módulo. Separa o
## consumo do fluxo comum da carreira; não promete independência estatística.

const Result := preload("res://core/contracts/result.gd")
const CareerSnapshot := preload("res://core/domain/career/career_snapshot.gd")

const PURPOSE := "market"
const _FACTOR := 257
const _MODULUS := CareerSnapshot.RNG_STATE_MAX  # estados possíveis: 1 a este valor


## {schemaVersion, algorithm, state} de quem ainda não sorteou nada. Conta
## inteira sobre os bytes de `<careerId>|<propósito>`, igual em toda plataforma.
static func initial(career_id: String, purpose: String = PURPOSE) -> Dictionary:
	var state := 0
	for byte in ("%s|%s" % [career_id, purpose]).to_utf8_buffer():
		state = (state * _FACTOR + byte) % _MODULUS
	return {"schemaVersion": CareerSnapshot.RNG_SCHEMA_VERSION, "algorithm": CareerSnapshot.RNG_ALGORITHM,
			"state": CareerSnapshot.RNG_STATE_MIN + state}


## As mesmas exigências do RNG da carreira.
static func check(rng: Variant) -> Result:
	return CareerSnapshot.check_rng(rng)
