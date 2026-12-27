extends RefCounted
## Vagas de funcionários por grupo (DEV-019 §4.3). Puro. Um grupo são as funções
## que dividem as mesmas vagas: o ID é o da instalação que as oferece, ou
## RESEARCH, a soma dos centros de pesquisa. Quanto cada instalação oferece vem
## de facility_capacity.gd, a mesma regra de `facilities:capacity` (R3).

const FacilityCapacity := preload("res://core/domain/facilities/facility_capacity.gd")

const RESEARCH := "research_centers"
const FACTORY := FacilityCapacity.FACTORY
const GARAGE := FacilityCapacity.GARAGE
const HEADQUARTERS := FacilityCapacity.HEADQUARTERS
const TRAINING_CENTER := FacilityCapacity.TRAINING_CENTER


## [{groupId, functionIds, capacity, occupied, free}] na ordem do recorte.
## `employed` = {functionId: quantos contratados}. `free` nunca é negativo.
static func summary(slice: Dictionary, facilities: Array, employed: Dictionary) -> Array:
	var seats := _seats(slice, facilities)
	return slice["groups"].map(func(group: Dictionary) -> Dictionary:
		var capacity: int = seats.get(group["groupId"], 0)
		var occupied: int = group["functionIds"].reduce(func(sum: int, id: String) -> int: return sum + employed.get(id, 0), 0)
		return {"groupId": group["groupId"], "functionIds": group["functionIds"].duplicate(), "capacity": capacity,
				"occupied": occupied, "free": maxi(capacity - occupied, 0)})


## Grupo que ocupa as vagas de uma instalação.
static func group_of(facility_id: String) -> String:
	return RESEARCH if facility_id.begins_with(FacilityCapacity.RESEARCH_PREFIX) else facility_id


static func fits(vacancies: Array) -> bool:
	return vacancies.all(func(g: Dictionary) -> bool: return g["occupied"] <= g["capacity"])


## Vagas por grupo nos níveis em operação.
static func _seats(slice: Dictionary, facilities: Array) -> Dictionary:
	var seats := {}
	for f: Dictionary in facilities:
		var offered := FacilityCapacity.of(slice["capacity"], f["facilityId"], f["level"])
		seats[f["facilityId"]] = seats.get(f["facilityId"], 0) + offered["staff"]
		seats[RESEARCH] = seats.get(RESEARCH, 0) + offered["engineers"]
	return seats
