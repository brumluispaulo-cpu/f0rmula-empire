extends RefCounted
## Vagas que cada instalação oferece no nível em operação (DEV-018 §4.6). Puro.
## Quem ocupa as vagas são as entregas de pessoas (DEV-019, DEV-023). Os
## mecânicos do pit ficam fora da garagem (F6): não aparecem aqui.

const HEADQUARTERS := "facility:headquarters"
const FACTORY := "facility:factory"
const GARAGE := "facility:garage"
const TRAINING_CENTER := "facility:training_center"
const RESEARCH_PREFIX := "facility:research_"


## {staff, engineers, fundedYouths}; 0 no que a instalação não oferece. `level`
## 0 = instalação que a equipe não tem.
static func of(slice: Dictionary, facility_id: String, level: int) -> Dictionary:
	var out := {"staff": 0, "engineers": 0, "fundedYouths": 0}
	if level < 1:
		return out
	var staffing: Dictionary = slice["staffing"]
	match facility_id:
		HEADQUARTERS:
			out["staff"] = staffing["headquarters"] * level
		FACTORY:
			out["staff"] = staffing["factory"] * level
		GARAGE:
			out["staff"] = staffing["garage"] * level
		TRAINING_CENTER:
			out["staff"] = mini(staffing["trainingCenter"] * level, staffing["trainingCenterMax"])
			out["fundedYouths"] = slice["byLevel"][level - 1]["youths"]
		_:
			if facility_id.begins_with(RESEARCH_PREFIX):
				out["engineers"] = slice["byLevel"][level - 1]["engineers"]
	return out
