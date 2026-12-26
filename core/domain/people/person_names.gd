extends RefCounted
## País e nome de uma pessoa gerada (CONT-002; DEV-021+022 §4.2). Puro, e comum a
## toda pessoa: funcionários e pilotos.

const Result := preload("res://core/contracts/result.gd")

const ACTIVE := "active"


## Payload de `catalog:person_names` -> [{countryId, given, family, feminine,
## forbidden: {prenome: [sobrenomes]}}], em ordem do texto do país. `feminine` são
## os sobrenomes dos prenomes da segunda metade de `given`: iguais a `family` onde
## o país não os flexiona (CONT-002 rev. 2.1 §1).
static func libraries(names: Dictionary) -> Array:
	var out: Array = []
	for n: Dictionary in names["items"]:
		if n["status"] != ACTIVE:
			continue
		var forbidden := {}
		for pair: Dictionary in n["forbiddenCombinations"]:
			if not forbidden.has(pair["given"]):
				forbidden[pair["given"]] = []
			forbidden[pair["given"]].append(pair["family"])
		out.append({"countryId": n["countryId"], "given": n["givenNames"].duplicate(), "family": n["familyNames"].duplicate(),
				"feminine": n.get("familyNamesFeminine", n["familyNames"]).duplicate(), "forbidden": forbidden})
	out.sort_custom(func(a: Dictionary, b: Dictionary) -> bool: return a["countryId"] < b["countryId"])
	return out


## Sucesso: {countryId, name: {given, family}}. Sempre três sorteios, nesta ordem:
## país, prenome e sobrenome, este só entre os permitidos para o prenome.
static func draw(countries: Array, draws: RefCounted) -> Result:
	var country: Result = draws.next_int(countries.size())
	if not country.is_ok:
		return country
	var library: Dictionary = countries[country.value]
	var first: Result = draws.next_int(library["given"].size())
	if not first.is_ok:
		return first
	var given: String = library["given"][first.value]
	var allowed := allowed_families(library, given)
	var last: Result = draws.next_int(allowed.size())
	if not last.is_ok:
		return last
	return Result.success({"countryId": library["countryId"], "name": {"given": given, "family": allowed[last.value]}})


## Na ordem da lista do país, já na forma que vale para o prenome.
static func allowed_families(library: Dictionary, given: String) -> Array:
	var forbidden: Array = library["forbidden"].get(given, [])
	var feminine: bool = library["given"].find(given) >= library["given"].size() / 2
	return library["feminine" if feminine else "family"].filter(func(f: String) -> bool: return not forbidden.has(f))
