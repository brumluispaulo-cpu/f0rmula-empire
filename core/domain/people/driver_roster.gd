extends RefCounted
## Elenco de pilotos de uma equipe (DEV-022 §4.3): 2 titulares e 2 reservas, com
## os limites da categoria. Puro. O papel é fixado no contrato e não troca (K1).

const TITULAR := "titular"
const RESERVE := "reserve"
const ROLES: Array[String] = [TITULAR, RESERVE]
const FULL := "roster_full"
const _GROUP := "driver_role:"


## O papel como grupo de vagas, ao lado dos de staff_vacancies.gd.
static func group_id(role: String) -> String:
	return _GROUP + role


## [{role, capacity, occupied, free}], titulares primeiro. `slice` é o do
## `people`; `free` nunca é negativo.
static func summary(slice: Dictionary, category_id: String, contracts: Array) -> Array:
	return ROLES.map(func(role: String) -> Dictionary:
		var capacity: int = slice["drivers"]["slots"][category_id][role]
		var occupied := contracts.filter(func(c: Dictionary) -> bool: return c["role"] == role).size()
		return {"role": role, "capacity": capacity, "occupied": occupied, "free": maxi(capacity - occupied, 0)})


## `role` é um papel de piloto? Aceita qualquer valor vindo de fora.
static func is_role(role: Variant) -> bool:
	return typeof(role) == TYPE_STRING and ROLES.has(role)


static func fits(slice: Dictionary, category_id: String, contracts: Array) -> bool:
	return summary(slice, category_id, contracts).all(func(r: Dictionary) -> bool: return r["occupied"] <= r["capacity"])
