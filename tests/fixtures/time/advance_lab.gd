extends RefCounted
## FIXTURE DE TESTE (DEV-030A) — avanços sobre os sete módulos reais do people_lab.gd.
## Valores e datas são sintéticos.

const Result := preload("res://core/contracts/result.gd")
const AdvanceRun := preload("res://core/application/time/advance_run.gd")
const C := preload("res://tests/fixtures/modules/commercial_lab.gd")
const D := preload("res://tests/fixtures/modules/due_modules.gd")
const E := preload("res://tests/fixtures/modules/economy_lab.gd")
const F := preload("res://tests/fixtures/career/career_fixtures.gd")
const P := preload("res://tests/fixtures/modules/people_lab.gd")

const UNPAYABLE := 100000000000


## Avanço inteiro; `stop_after`, passos antes de pedir para parar (-1 = não pede).
static func run(s: RefCounted, mode: String = "month", stop_after: int = -1) -> Dictionary:
	var opened := AdvanceRun.open(s, mode)
	if not opened.is_ok:
		return {"refused": opened.context.get("reason")}
	var steps := 0
	var going := true
	while going:
		if steps == stop_after:
			opened.value.request_stop()
		going = not opened.value.step()
		steps += 1
	return opened.value.result()


## Equipe com uma conta impagável em 1/3: vencida nesse dia, crise em 30/5 e fim de
## carreira em 29/6 (§4.3).
static func broke(others: Array = []) -> RefCounted:
	var s := P.career([], others)
	owe(s, "impagavel", UNPAYABLE, D.at(3, 1))
	return s


static func owe(s: RefCounted, key: String, cents: int, when: Dictionary, stops: bool = false) -> Result:
	return E.emit(s, [["obligation_requested", E.commitment(key, [E.due(cents, when, "payroll", stops)])]])


## Leva a carreira a `when`, sem parar nos obrigatórios.
static func go(s: RefCounted, when: Dictionary) -> RefCounted:
	C.go_to(s, when)
	return s


## Ocupa todos os espaços de patrocínio que têm oferta: sem ofertas novas depois.
static func sign_all(s: RefCounted) -> RefCounted:
	for slot: Dictionary in C.ask(s, "offers").value["slots"]:
		var live: Array = C.ask(s, "offers").value["slots"].filter(func(x: Dictionary) -> bool: return x["slotId"] == slot["slotId"])[0]["offers"]
		if not live.is_empty():
			C.accept(s, live[0]["id"])
	return s


## Avança até o fim da temporada só com `mode`, com um limite de toques.
static func year(s: RefCounted, mode: String = "month") -> Array:
	var out: Array = []
	while out.size() < 400 and (out.is_empty() or not out[-1]["stoppedBy"] in ["season_end", "career_ended", "error"]):
		out.append(run(s, mode))
		if out[-1].has("refused"):
			break
	return out
