extends RefCounted
## Efeito em construção das regras econômicas de uma equipe (DEV-014 e DEV-017).
## Quem aplica o efeito lê {section, postings, newIds, events, endsCareer}; ver
## team_economy.gd. Aqui ficam as partes comuns ao caixa e ao crédito: lançar,
## pagar uma obrigação, quitar as vencidas e reagendar o marco do atraso.

const Obligations := preload("res://core/domain/economy/obligations.gd")
const Loans := preload("res://core/domain/economy/loans.gd")
const Delinquency := preload("res://core/domain/economy/delinquency.gd")

const OVERDUE_SETTLED := "overdue_settled"
const RECOVERED := "recovered"


## `obligations` troca a lista da seção; null mantém a atual.
static func start(team: Dictionary, obligations: Variant = null) -> Dictionary:
	var next: Dictionary = team["section"].duplicate()
	if obligations != null:
		next["obligations"] = obligations
	return {"section": next, "postings": [], "newIds": [], "events": [], "endsCareer": false,
			"ledgerSize": team["ledger"].size()}


## Número que o lançamento terá no razão.
static func post(effect: Dictionary, kind: String, amount: int, reference: String) -> int:
	(effect["postings"] as Array).append({"kind": kind, "amountCents": amount, "referenceId": reference})
	return effect["ledgerSize"] + effect["postings"].size()


static func emit(effect: Dictionary, name: String, payload: Dictionary) -> void:
	(effect["events"] as Array).append({"name": name, "payload": payload})


## Lança o pagamento e, se for parcela de empréstimo, dá a baixa nele: vale no
## vencimento e na quitação de vencidas (B5). Quem chama retira a
## obrigação da lista.
static func pay(effect: Dictionary, o: Dictionary) -> void:
	var entry := post(effect, o["kind"], -o["amountCents"], o["id"])
	if o["kind"] == Loans.INSTALLMENT:
		effect["section"]["loans"] = Loans.mark_paid(effect["section"]["loans"], o["key"], o["installment"], entry)


## Quita as vencidas da mais antiga, cada uma integral, pulando a que não cabe.
## O que ainda vence neste instante fica garantido antes (R1, Rodada 88).
static func settle_overdue(effect: Dictionary, cash: int, now: Dictionary, rules: Dictionary) -> void:
	var section: Dictionary = effect["section"]
	var instant: Dictionary = now["instant"]
	var overdue := Obligations.sorted(Obligations.with_status(section["obligations"], Obligations.OVERDUE))
	if overdue.is_empty():
		return
	var available := cash
	for o: Dictionary in Obligations.pending_at(section["obligations"], instant):
		available -= o["amountCents"]
	var paid: Array = []
	for o: Dictionary in overdue:
		if available >= o["amountCents"]:
			available -= o["amountCents"]
			paid.append(o)
			pay(effect, o)
	if paid.is_empty():
		return
	section["obligations"] = Obligations.without(section["obligations"], paid)
	reschedule(effect, now, rules)
	emit(effect, OVERDUE_SETTLED, {"paid": Obligations.ids(paid)})
	if paid.size() == overdue.size():
		section["overdueSince"] = null
		emit(effect, RECOVERED, {"at": instant.duplicate()})


## Marco seguinte do atraso, a partir da vencida que ficou mais antiga (DEV-017 §4.6).
static func reschedule(effect: Dictionary, now: Dictionary, rules: Dictionary) -> void:
	effect["section"]["nextMilestoneAt"] = Delinquency.next_milestone(effect["section"]["obligations"], now, rules)
