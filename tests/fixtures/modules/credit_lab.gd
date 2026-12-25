extends RefCounted
## FIXTURE DE TESTE (DEV-016 e DEV-017) — crédito e atraso: os módulos reais
## `commercial`, `economy` e `calendar` com o cliente fictício `staff` do
## economy_lab.gd, e a equipe sintética das regras puras. Valores sintéticos;
## juros, prazos, limite e marcos vêm do catálogo de produção.

const Result := preload("res://core/contracts/result.gd")
const Obligations := preload("res://core/domain/economy/obligations.gd")
const TeamCredit := preload("res://core/domain/economy/team_credit.gd")
const CommercialModule := preload("res://modules/commercial/commercial_module.gd")
const C := preload("res://tests/fixtures/modules/commercial_lab.gd")
const D := preload("res://tests/fixtures/modules/due_modules.gd")
const E := preload("res://tests/fixtures/modules/economy_lab.gd")
const F := preload("res://tests/fixtures/career/career_fixtures.gd")
const M := preload("res://tests/fixtures/modules/sample_modules.gd")

const MIN := 1000000  # US$ 10.000, em centavos
const BRONZE := "category:f3000"
const SILVER := "category:f2000"
const BROADCAST := 200000000  # transmissão da temporada na Bronze


static func registry() -> RefCounted:
	return C.registry(40, [E.client("staff")], CommercialModule.REPUTATION_SOURCES)


## Equipe criada; o que passar de `cash` sai em marketing. A transmissão da
## temporada (1/1, 0h) ainda não entrou: `opened` a processa.
static func career() -> RefCounted:
	return M.created(registry())


## Transmissão recebida em 1/1 e `cash` em caixa.
static func opened(cash: int) -> RefCounted:
	var s := career()
	C.go_to(s, D.at(1, 1, 1))
	return with_cash(s, cash)


## Ajusta o caixa: sobra em marketing, falta como patrocínio.
static func with_cash(s: RefCounted, cash: int) -> RefCounted:
	var change: int = cash - E.balance(s)["cashCents"]
	if change != 0:
		E.emit(s, [["income_requested", E.charge("sponsor_income", change, "ajuste")] if change > 0
				else ["charge_requested", E.charge("marketing", -change, "ajuste")]])
	return s


static func take(s: RefCounted, amount: int, term: int = 12) -> Result:
	return s.execute(F.cmd("economy:take_loan", {"amountCents": amount, "termMonths": term}))


static func repay(s: RefCounted, id: String) -> Result:
	return s.execute(F.cmd("economy:repay_loan", {"loanId": id}))


static func ask(s: RefCounted, name: String, params: Dictionary = {}) -> Result:
	return s.query(F.qry("economy:" + name, params))


static func loans(s: RefCounted) -> Array:
	return E.section(s)["loans"]


## [código, motivo] de um resultado.
static func why(r: Result) -> Array:
	return [r.code, r.context.get("reason")]


## Folha obrigatória de `amount` centavos em `when`.
static func owe(s: RefCounted, key: String, amount: int, when: Dictionary) -> Result:
	return E.emit(s, [["obligation_requested", E.commitment(key, [E.due(amount, when)])]])


## Equipe sintética das regras puras.
static func team(extra: Dictionary = {}, section: Dictionary = {}) -> Dictionary:
	return {"cashCents": 0, "ledger": [], "categoryId": BRONZE, "nextEntityId": 100,
			"section": Obligations.empty_section().merged(section, true)}.merged(extra, true)


static func at_noon(when: Dictionary) -> Dictionary:
	return {"instant": when, "phase": ""}


## Aplica o efeito das regras puras à equipe sintética.
static func apply(team: Dictionary, done: Result) -> Dictionary:
	var ledger: Array = team["ledger"].duplicate()
	var cash: int = team["cashCents"]
	for p: Dictionary in done.value["postings"]:
		cash += p["amountCents"]
		ledger.append(p.merged({"entry": ledger.size() + 1, "season": 1}))
	return team.merged({"cashCents": cash, "ledger": ledger, "section": done.value["section"],
			"nextEntityId": team["nextEntityId"] + done.value["newIds"].size()}, true)
