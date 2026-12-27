extends RefCounted
## Áreas do menu gerencial e abas dentro delas (DEV-027A §4.2). Puro: não conhece
## tela, sessão nem texto. Fica no contexto do aplicativo, e não na tela, que é
## descartada a cada troca de rota.
##
##   areas: [{"id", "enabled", "tabs": [{"id", "enabled"}]}], na ordem de exibição.
##   A primeira área é o Início.
##
## `open()` e `back()` reservam a troca; a moldura mostra o painel e chama
## `finish()`. Enquanto isso, outra troca é recusada. Trocar de aba não cria passo
## para voltar. A última aba de cada área fica guardada só na memória.
##
## Recusas (INVALID_STATE, sem mudar a posição): `unknown_area`, `area_blocked`,
## `unknown_tab`, `tab_blocked`, `same_place`, `navigation_in_progress`.

const Result := preload("res://core/contracts/result.gd")

## Muda a cada troca concluída. Quem se prende a um lugar (confirmação) compara este
## número, e não a posição: ir e voltar monta outro painel no mesmo lugar.
var serial := 0
var _areas: Array = []
var _area := ""
var _tab := ""
var _last_tabs: Dictionary = {}  # área -> última aba aberta
var _pending: Dictionary = {}  # troca reservada, ou vazio


func _init(areas: Array) -> void:
	_areas = areas.duplicate(true)
	reset()


## Início, na primeira aba, sem nenhuma aba guardada.
func reset() -> void:
	serial += 1
	_pending = {}
	_last_tabs = {}
	_area = _areas[0]["id"]
	_tab = _first_tab(_areas[0])


func place() -> Dictionary:
	return {"area": _area, "tab": _tab}


func is_busy() -> bool:
	return not _pending.is_empty()


## Sem `tab`: a última aba aberta na área; na primeira vez, a primeira habilitada.
func open(area: String, tab: String = "") -> Result:
	if is_busy():
		return _refuse("navigation_in_progress", area, tab)
	var row := _find(_areas, area)
	if row.is_empty():
		return _refuse("unknown_area", area, tab)
	if not row["enabled"]:
		return _refuse("area_blocked", area, tab)
	var target := tab
	if target.is_empty():
		target = _last_tabs.get(area, _first_tab(row))
	if not target.is_empty() or not (row["tabs"] as Array).is_empty():
		var tab_row := _find(row["tabs"], target)
		if tab_row.is_empty():
			return _refuse("unknown_tab" if not target.is_empty() else "tab_blocked", area, tab)
		if not tab_row["enabled"]:
			return _refuse("tab_blocked", area, tab)
	if area == _area and target == _tab:
		return _refuse("same_place", area, tab)
	_pending = {"area": area, "tab": target}
	return Result.success(_pending.duplicate())


## Conclui a troca reservada: `ok` = o painel foi mostrado. Senão, fica onde estava.
func finish(ok: bool) -> void:
	if ok and is_busy():
		serial += 1
		_area = _pending["area"]
		_tab = _pending["tab"]
		_last_tabs[_area] = _tab
	_pending = {}


## Voltar: de outra área, ao Início; de outra aba do Início, à primeira. Devolve a
## posição reservada, ou vazio quando não há para onde voltar aqui dentro.
func back() -> Dictionary:
	var home: Dictionary = _areas[0]
	var r := open(home["id"]) if _area != home["id"] else open(home["id"], _first_tab(home))
	return r.value if r.is_ok else {}


## Posição inteira, para desfazer uma troca de sessão que falhou.
func state() -> Dictionary:
	return {"area": _area, "tab": _tab, "lastTabs": _last_tabs.duplicate()}


func restore(saved: Dictionary) -> void:
	serial += 1
	_pending = {}
	_area = saved["area"]
	_tab = saved["tab"]
	_last_tabs = (saved["lastTabs"] as Dictionary).duplicate()


static func _find(rows: Array, id: String) -> Dictionary:
	for row: Dictionary in rows:
		if row["id"] == id:
			return row
	return {}


static func _first_tab(area: Dictionary) -> String:
	for tab: Dictionary in area["tabs"]:
		if tab["enabled"]:
			return tab["id"]
	return ""


static func _refuse(reason: String, area: String, tab: String) -> Result:
	return Result.failure(Result.INVALID_STATE, {"reason": reason, "field": "area", "area": area, "tab": tab})
