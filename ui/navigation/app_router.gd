extends RefCounted
## Contrato de navegação do aplicativo (DEV-007 §3; resolve R-DEV003-04).
##
## Rotas com IDs estáveis e transições explícitas. Não cria telas nem conhece
## a sessão: só decide se uma transição é válida e guarda a rota atual. O
## controlador raiz (AppRoot) consulta `go()` e só troca a tela se a resposta
## for sucesso.
##
##   main_menu      -> team_creation | manager_home | credits | slots | settings
##   team_creation  -> main_menu | manager_home
##   manager_home   -> main_menu
##   credits        -> main_menu
##   slots          -> main_menu | team_creation | manager_home   (DEV-008)
##   settings       -> main_menu                                  (DEV-009)
##
## Falhas (INVALID_STATE, sem mudar a rota): `unknown_route`,
## `same_route` (navegação repetida), `transition_not_allowed`,
## `navigation_in_progress` (reentrância durante uma troca de tela).

const Result := preload("res://core/contracts/result.gd")

enum Route { MAIN_MENU, TEAM_CREATION, MANAGER_HOME, CREDITS, SLOTS, SETTINGS }

const IDS := {
	Route.MAIN_MENU: "main_menu",
	Route.TEAM_CREATION: "team_creation",
	Route.MANAGER_HOME: "manager_home",
	Route.CREDITS: "credits",
	Route.SLOTS: "slots",
	Route.SETTINGS: "settings",
}
const TRANSITIONS := {
	Route.MAIN_MENU: [Route.TEAM_CREATION, Route.MANAGER_HOME, Route.CREDITS, Route.SLOTS, Route.SETTINGS],
	Route.TEAM_CREATION: [Route.MAIN_MENU, Route.MANAGER_HOME],
	Route.MANAGER_HOME: [Route.MAIN_MENU],
	Route.CREDITS: [Route.MAIN_MENU],
	Route.SLOTS: [Route.MAIN_MENU, Route.TEAM_CREATION, Route.MANAGER_HOME],
	Route.SETTINGS: [Route.MAIN_MENU],
}

var current: int = Route.MAIN_MENU
var _busy := false


static func id_of(route: int) -> String:
	return IDS.get(route, "")


static func can_go(from: int, to: int) -> bool:
	return TRANSITIONS.has(from) and (TRANSITIONS[from] as Array).has(to)


## Valida e reserva a transição. O chamador troca a tela e depois chama
## `finish()`; enquanto isso, qualquer outra `go()` é recusada.
func go(to: int) -> Result:
	if _busy:
		return _fail("navigation_in_progress", to)
	if not IDS.has(to):
		return _fail("unknown_route", to)
	if to == current:
		return _fail("same_route", to)
	if not can_go(current, to):
		return _fail("transition_not_allowed", to)
	_busy = true
	return Result.success({"from": id_of(current), "to": id_of(to)})


## Conclui a transição reservada por `go()`: `committed` = a tela nova foi
## montada (a rota muda); senão a rota anterior permanece.
func finish(to: int, committed: bool) -> void:
	if committed:
		current = to
	_busy = false


func is_busy() -> bool:
	return _busy


func _fail(reason: String, to: Variant) -> Result:
	return Result.failure(Result.INVALID_STATE, {"reason": reason, "field": "route",
			"from": id_of(current), "to": id_of(to) if typeof(to) == TYPE_INT else ""})
