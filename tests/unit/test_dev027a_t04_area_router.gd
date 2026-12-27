extends RefCounted
## DEV-027A T04 — roteador das áreas e abas: ordem, recusas, troca reservada,
## voltar, última aba, reinício e restauração da posição.

const AreaRouter := preload("res://ui/navigation/area_router.gd")

const AREAS := [
	{"id": "start", "enabled": true, "tabs": [{"id": "panel", "enabled": true}, {"id": "news", "enabled": true}]},
	{"id": "company", "enabled": true, "tabs": [{"id": "soon", "enabled": false}, {"id": "money", "enabled": true}, {"id": "deals", "enabled": true}]},
	{"id": "garage", "enabled": false, "tabs": []},
	{"id": "market", "enabled": true, "tabs": []},
	{"id": "empty", "enabled": true, "tabs": [{"id": "later", "enabled": false}]},
]


static func _go(r: RefCounted, area: String, tab: String = "") -> Dictionary:
	var asked = r.open(area, tab)
	if asked.is_ok:
		r.finish(true)
	return r.place()


func test_order_and_refusals(t) -> void:
	var r := AreaRouter.new(AREAS)
	t.eq(r.place(), {"area": "start", "tab": "panel"}, "começa na primeira área, na primeira aba")
	for case: Array in [["nada", "", "unknown_area"], ["garage", "", "area_blocked"], ["company", "nada", "unknown_tab"], ["company", "soon", "tab_blocked"],
			["empty", "", "tab_blocked"], ["market", "aba", "unknown_tab"], ["start", "panel", "same_place"], ["start", "", "same_place"]]:
		var before := r.serial
		var refused := r.open(case[0], case[1])
		t.eq([refused.code, refused.context.get("reason")], ["INVALID_STATE", case[2]], "%s/%s" % [case[0], case[1]])
		t.eq([r.place(), r.serial, r.is_busy()], [{"area": "start", "tab": "panel"}, before, false], "%s: nada muda" % case[2])
	t.eq(_go(r, "company"), {"area": "company", "tab": "money"}, "primeira aba habilitada, na ordem da lista")
	t.eq(_go(r, "market"), {"area": "market", "tab": ""}, "área sem abas")


func test_pending_change(t) -> void:
	var r := AreaRouter.new(AREAS)
	var serial := r.serial
	t.ok(r.open("company"), "reservada")
	t.eq([r.is_busy(), r.place()], [true, {"area": "start", "tab": "panel"}], "a posição só muda ao concluir")
	t.eq(r.open("market").context.get("reason"), "navigation_in_progress", "outra troca no meio")
	t.eq(r.back(), {}, "nem voltar")
	r.finish(false)
	t.eq([r.is_busy(), r.place(), r.serial], [false, {"area": "start", "tab": "panel"}, serial], "não montou: continua onde estava")
	t.ok(r.open("company"), "e aceita outra")
	r.finish(true)
	t.eq([r.place(), r.serial], [{"area": "company", "tab": "money"}, serial + 1], "concluída")
	r.finish(true)
	t.eq([r.place(), r.serial], [{"area": "company", "tab": "money"}, serial + 1], "concluir sem troca não faz nada")


func test_back(t) -> void:
	var r := AreaRouter.new(AREAS)
	t.eq(r.back(), {}, "na primeira aba do Início: quem trata é a rota")
	_go(r, "start", "news")
	t.eq(r.back(), {"area": "start", "tab": "panel"}, "de outra aba do Início, à primeira")
	r.finish(true)
	_go(r, "company", "deals")
	_go(r, "company", "money")
	t.eq(r.back(), {"area": "start", "tab": "panel"}, "trocar de aba não cria passo: direto ao Início")
	r.finish(true)
	t.eq([r.place(), r.back()], [{"area": "start", "tab": "panel"}, {}], "e dali, à rota")


func test_last_tab_reset_and_restore(t) -> void:
	var r := AreaRouter.new(AREAS)
	_go(r, "company", "deals")
	_go(r, "start")
	t.eq(_go(r, "company"), {"area": "company", "tab": "deals"}, "reabre na última aba")
	var held := r.state()
	var serial := r.serial
	r.reset()
	t.eq([r.place(), r.serial > serial], [{"area": "start", "tab": "panel"}, true], "Início; o que estava preso ao lugar vence")
	t.eq(_go(r, "company"), {"area": "company", "tab": "money"}, "sem aba guardada")
	serial = r.serial
	r.open("market")
	r.restore(held)
	t.eq([r.place(), r.is_busy(), r.serial > serial], [{"area": "company", "tab": "deals"}, false, true], "a posição volta inteira")
	_go(r, "market")
	t.eq(held["area"], "company", "a cópia guardada não muda")
	t.eq(_go(r, "company"), {"area": "company", "tab": "deals"}, "com a última aba")
