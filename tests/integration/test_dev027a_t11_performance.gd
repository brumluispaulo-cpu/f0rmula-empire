extends RefCounted
## DEV-027A T11 (parte 1) — lista tocável com os 105 livres do mercado, pronta em até
## 500 ms, e o tempo da consulta de nomes, só registrado. Uma medição pode pegar a
## máquina lenta por alguns segundos; como isso só soma tempo, vale a menor de até
## SAMPLES medições (PEND-DEV013-02).

const Harness := preload("res://tests/support/ui_harness.gd")
const Preview := preload("res://tests/fixtures/ui_preview/base_preview.gd")
const UiTouchList := preload("res://ui/components/ui_touch_list.gd")
const H := preload("res://core/application/career/career_handlers.gd")
const F := preload("res://tests/fixtures/career/career_fixtures.gd")

const SAMPLES := 5
const TARGET_MS := 500.0
const PEOPLE := 105


## Da montagem até a última altura assentar: entram os quadros de layout.
func _build_ms(items: Array, t) -> float:
	var h = Harness.create(Vector2i(960, 540))
	var scroll := ScrollContainer.new()
	scroll.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	h.host.add_child(scroll)
	await h.settle(2)
	var begin := Time.get_ticks_usec()
	var list := UiTouchList.new()
	list.set_items(items)
	scroll.add_child(list)
	await h.settle(UiTouchList.SETTLE_FRAMES)
	var ms := (Time.get_ticks_usec() - begin) / 1000.0
	var last := list.rows()[-1]
	t.eq([list.rows().size(), last.position.y + last.size.y], [PEOPLE, list.size.y], "lista inteira montada e assentada")
	h.dispose()
	await Harness.tree().process_frame
	return ms


func test_list_of_the_whole_market(t) -> void:
	var source := Preview.new()
	var items := source.list_items(PEOPLE)
	source.free()
	var best := INF
	for i in SAMPLES:
		var ms := await _build_ms(items, t)
		print("[dev027a] lista de %d itens: %.0f ms" % [PEOPLE, ms])
		best = minf(best, ms)
		if best <= TARGET_MS:
			break
	t.is_true(best <= TARGET_MS, "menor de até %d medições: %.0f ms (meta %.0f)" % [SAMPLES, best, TARGET_MS])


func test_names_query_is_recorded(t) -> void:
	var session := F.session()
	var begin := Time.get_ticks_usec()
	var r = session.query(F.qry(H.QRY_GET_CATALOG_NAMES))
	print("[dev027a] consulta de nomes: %.2f ms" % ((Time.get_ticks_usec() - begin) / 1000.0))
	t.ok(r, "consulta")
