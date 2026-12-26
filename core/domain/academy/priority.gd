extends RefCounted
## Prioridade da financiadora quando um rival quer o jovem (DEV-023+024 §4.7,
## 017.25). Pura. Sem equipes rivais, só é ligada na DEV-025.

const SimInstant := preload("res://core/domain/time/sim_instant.gd")

const DAYS := 7
const OFFER := "offer"
const REFUSAL := "refusal"
const WAITING := "waiting"
const FUNDER := "funder"
const RIVAL := "rival"


## Quem pode contratar em `instant`: {status: WAITING | FUNDER | RIVAL, teamId: ""
## enquanto espera, deadline}. `offer` = {sentAt: instante da proposta do rival,
## answer: a primeira resposta da financiadora, {kind: OFFER | REFUSAL, at} ou {}}.
## O prazo é um só: resposta depois dele não vale, e a proposta da financiadora é
## fechada, sem contraproposta que o reinicie.
static func resolve(funder_id: String, rival_id: String, offer: Dictionary, instant: Dictionary) -> Dictionary:
	var deadline := SimInstant.add_hours(offer["sentAt"], DAYS * SimInstant.HOURS_PER_DAY)
	var answer: Dictionary = offer.get("answer", {})
	var is_in_time := not answer.is_empty() and not SimInstant.is_before(deadline, answer["at"])
	if is_in_time and answer["kind"] == OFFER:
		return {"status": FUNDER, "teamId": funder_id, "deadline": deadline}
	if is_in_time or SimInstant.is_before(deadline, instant):
		return {"status": RIVAL, "teamId": rival_id, "deadline": deadline}
	return {"status": WAITING, "teamId": "", "deadline": deadline}
