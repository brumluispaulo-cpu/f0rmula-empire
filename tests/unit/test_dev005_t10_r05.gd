extends RefCounted
## DEV-005 T10 — R05: construção/carregamento dinâmico proibido no runtime,
## inclusive chamadas indiretas óbvias por nome; exemplos válidos continuam
## aceitos; regras antigas (direção, ciclos, APIs) preservadas.

const Checker := preload("res://tools/dependency_checker.gd")

const R := "res:/" + "/"  # evita referências literais fictícias neste arquivo


func _v(path: String, src: String) -> Array[String]:
	return Checker.check({R + path: src})


func test_dynamic_construction_detected(t) -> void:
	var cases := [
		["core/domain/a.gd", "extends RefCounted\nfunc f():\n\treturn ClassDB.instantiate(\"Node\")\n", "ClassDB"],
		["core/application/b.gd", "extends RefCounted\nfunc f():\n\tvar e = Expression.new()\n", "Expression"],
		["simulation/c.gd", "extends RefCounted\nfunc f():\n\tvar g = GDScript.new()\n", "GDScript"],
		["persistence/d.gd", "extends RefCounted\nfunc f():\n\treturn load(\"x\")\n", "load"],
		["ui/e.gd", "extends Control\nfunc f():\n\treturn ResourceLoader.load(\"x\")\n", "ResourceLoader"],
		["ui/f.gd", "extends Control\nfunc f(o):\n\to.set_script(null)\n", "set_script"],
		["core/application/g.gd", "extends RefCounted\nfunc f():\n\treturn get_script().new()\n", "get_script().new"],
		["persistence/h.gd", "extends RefCounted\nfunc f(s):\n\treturn str_to_var(s)\n", "str_to_var"],
		["ui/composition/i.gd", "extends RefCounted\nfunc f():\n\treturn Engine.get_singleton(\"X\")\n", "Engine.get_singleton"],
		["modules/m/j.gd", "extends RefCounted\nfunc f(d):\n\treturn dict_to_inst(d)\n", "dict_to_inst"],
	]
	for c in cases:
		var v := _v(c[0], c[1])
		t.is_true(v.size() >= 1 and ",".join(v).contains("dinâmico"), "%s detectado em %s: %s" % [c[2], c[0], v])


func test_indirect_calls_detected(t) -> void:
	var cases := [
		["persistence/a.gd", "extends RefCounted\nfunc f():\n\treturn Callable(self, \"load\")\n"],
		["ui/composition/b.gd", "extends RefCounted\nfunc f(o):\n\treturn o.call(\"instantiate\")\n"],
		["core/application/c.gd", "extends RefCounted\nfunc f(o):\n\treturn o.callv(&\"load\", [\"x\"])\n"],
		["ui/d.gd", "extends Control\nfunc f(o):\n\to.call_deferred('set_script', null)\n"],
		["simulation/e.gd", "extends RefCounted\nfunc f(o):\n\treturn o.call(\"new\")\n"],
	]
	for c in cases:
		var v := _v(c[0], c[1])
		t.is_true(v.size() >= 1 and ",".join(v).contains("indireta"), "chamada indireta em %s: %s" % [c[0], v])


func test_legitimate_code_not_flagged(t) -> void:
	var ok_sources := {
		R + "core/domain/ok.gd": "extends RefCounted\n## load(\"x\") e ClassDB em comentário de doc\n# Expression.new() em comentário\nconst T := \"ClassDB load( GDScript\"\nfunc load_index():\n\treturn 1\nfunc g(h: Callable, ctx, cmd):\n\treturn h.call(ctx, cmd)\nfunc same(c) -> bool:\n\treturn c.get_script() == null\n",
		R + "core/domain/multi.gd": "extends RefCounted\nconst DOC := \"\"\"\nTexto com # cerquilha e load(\"x\")\ne ClassDB.instantiate(\"N\")\n\"\"\"\nfunc f():\n\treturn 2\n",
		R + "core/domain/pre.gd": "extends RefCounted\nconst X := preload(\"%score/domain/ok.gd\")\n" % R,
		R + "tests/t.gd": "extends RefCounted\nfunc f():\n\treturn load(\"x\")\n",
		R + "tools/u.gd": "extends SceneTree\nfunc f():\n\treturn ClassDB.instantiate(\"Node\")\n",
	}
	t.eq(Checker.check(ok_sources), [] as Array[String], "comentários, strings, multilinha, preload, call legítimo, tests/tools")


func test_old_rules_preserved_and_project_clean(t) -> void:
	var v := Checker.check({
		R + "core/domain/a.gd": "const B := preload(\"%sui/x.gd\")\n" % R,
		R + "ui/x.gd": "extends Control\n",
	})
	t.is_true(v.size() == 1 and v[0].contains("dependência proibida"), "direção de dependências preservada")
	t.eq(Checker.check(Checker.collect_project_sources()), [] as Array[String], "projeto real sem violações")
	var comp := FileAccess.get_file_as_string("res://ui/composition/career_composition.gd")
	t.is_false(comp.contains("load(") and not comp.contains("preload("), "composição usa só preload estático")
