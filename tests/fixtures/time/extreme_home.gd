extends RefCounted
## FIXTURE DE TESTE (DEV-030A T11) — dados extremos do Início: nome longo, valores de
## nove dígitos ou mais e uma pendência de cada assunto. Sintéticos.

const Text := preload("res://ui/screens/app_text.gd")
const BIG := 99999999900  # US$ 999.999.999
const LONG_NAME := "Equipe Internacional de Competição Automobilística do Atlântico Sul"


## Troca os dados já lidos pelo painel do Início e mostra de novo.
static func fill(home: Control) -> void:
	var at := {"season": 1, "month": 12, "day": 31, "hour": 0}
	var name := {"given": "Maximiliano Alexandre", "family": "Albuquerque Vasconcelos"}
	var company := {"area": "company", "tab": "finances", "itemId": ""}
	var rows: Array = [
		["overdue", "critical", {"count": 12, "amountCents": BIG, "days": 89, "daysLeft": 1}], ["crisis", "critical", {"count": 12, "amountCents": BIG, "days": 100, "daysLeft": 20}],
		["cap_over", "critical", {"marginCents": -BIG, "spentCents": BIG, "reservedCents": BIG, "capCents": BIG}], ["cash_negative", "important", {"amountCents": -BIG}],
		["sponsor_offers", "important", {"count": 14}], ["staff_contracts", "important", {"count": 1, "days": 30, "name": name}], ["driver_contracts", "info", {"count": 30, "days": 90}],
		["sponsor_contracts", "info", {"count": 1, "days": 90, "sponsorId": "sponsor:unknown"}], ["offers_sent", "info", {"count": 1, "name": name}],
		["offers_answered", "info", {"count": 1, "name": name, "accepted": false}], ["works", "info", {"count": 1, "lateDate": at, "facilityId": "facility:research_transmission", "level": 5}]]
	var panel: Control = home.panel
	panel.data["pending"] = rows.map(func(r: Array) -> Dictionary: return {"id": r[0], "kind": r[0], "level": r[1], "args": {"date": at}.merged(r[2]), "target": company})
	panel.data["balance"] = {"cashCents": BIG, "freeCashCents": -BIG, "overdueCents": BIG}
	panel.data["notices"]["cap"] = {"marginCents": -BIG, "spentCents": BIG, "reservedCents": BIG, "capCents": BIG}
	panel.last_advance = {"from": {"season": 1, "month": 12, "day": 1, "hour": 0}, "to": at, "stoppedBy": "mandatory", "reasons": ["mandatory", "answer", "offers", "stopped"], "steps": [],
			"summary": {"cash": {"beforeCents": BIG, "afterCents": 0, "changeCents": -BIG, "incomeCents": BIG, "expenseCents": -BIG, "income": [{"kind": "sponsor_income", "amountCents": BIG}],
			"expense": [{"kind": "facility_maintenance", "amountCents": -BIG}]}, "overdue": [{"id": "o", "kind": "salary_other", "amountCents": BIG, "dueAt": at}],
			"answers": [{"personId": "p", "name": name, "functionId": "", "role": "", "accepted": false, "reason": "below_asking"}, {"personId": "q", "name": null, "functionId": "", "role": "", "accepted": true, "reason": ""}],
			"offers": 14, "works": [{"facilityId": "facility:research_transmission", "level": 5}, {"facilityId": "facility:garage", "level": 2}], "mandatory": ["overdue", "work", "payment"]}}
	panel._render()
	home._refresh_tabs()
	home.title_label.text = LONG_NAME
	home.header.cash_label.text = Text.t("home.cash") % Text.currency(BIG)
