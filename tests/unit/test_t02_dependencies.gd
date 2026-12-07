extends RefCounted
## T02 — dependências entre camadas, APIs proibidas e ciclos.

const Checker := preload("res://tools/dependency_checker.gd")

const R := "res:/" + "/"  # evita que este arquivo contenha referências literais fictícias


func test_project_has_no_violations(t) -> void:
	var sources := Checker.collect_project_sources()
	t.is_true(sources.size() >= 20, "fontes analisadas: %d" % sources.size())
	var violations := Checker.check(sources)
	t.eq(violations, [] as Array[String], "projeto sem violações")


func test_core_and_simulation_are_scanned(t) -> void:
	var sources := Checker.collect_project_sources()
	var pure := 0
	for p: String in sources:
		if Checker.PURE_LAYERS.has(Checker.layer_of(p)):
			pure += 1
	t.is_true(pure >= 12, "arquivos de núcleo/simulação analisados: %d" % pure)


func test_detects_forbidden_layer_dependency(t) -> void:
	var src := {
		R + "core/domain/values/a.gd": "extends RefCounted\nconst U := preload(\"%sui/boot/boot.gd\")\n" % R,
		R + "ui/boot/boot.gd": "extends Control\n",
	}
	var v := Checker.check(src)
	t.eq(v.size(), 1, "uma violação: %s" % [v])
	t.is_true(v.size() == 1 and v[0].contains("dependência proibida"), "core -> ui proibido")


func test_detects_application_to_simulation(t) -> void:
	var src := {
		R + "core/application/s.gd": "extends RefCounted\nconst X := preload(\"%ssimulation/x.gd\")\n" % R,
		R + "simulation/x.gd": "extends RefCounted\n",
	}
	t.eq(Checker.check(src).size(), 1, "aplicação não depende de simulação concreta")


func test_detects_forbidden_api(t) -> void:
	var src := {
		R + "core/domain/b.gd": "extends RefCounted\nfunc f():\n\tvar x = FileAccess.open(\"a\", 1)\n\treturn randi()\n",
		R + "simulation/c.gd": "extends Node\n# Node em comentário é ignorado\nvar s = \"Time em string é ignorado\"\n",
	}
	var v := Checker.check(src)
	t.eq(v.size(), 3, "FileAccess, randi e Node detectados: %s" % [v])


func test_detects_cycle(t) -> void:
	var src := {
		R + "core/domain/a.gd": "const B := preload(\"%score/domain/b.gd\")\n" % R,
		R + "core/domain/b.gd": "const A := preload(\"%score/domain/a.gd\")\n" % R,
	}
	var v := Checker.check(src)
	t.is_true(v.size() == 1 and v[0].begins_with("ciclo:"), "ciclo detectado: %s" % [v])


func test_detects_module_to_module_and_runtime_to_tests(t) -> void:
	var src := {
		R + "modules/alpha/a.gd": "const B := preload(\"%smodules/beta/b.gd\")\n" % R,
		R + "modules/beta/b.gd": "extends RefCounted\n",
		R + "ui/x.gd": "const F := preload(\"%stests/fixtures/f.gd\")\n" % R,
		R + "tests/fixtures/f.gd": "extends RefCounted\n",
	}
	t.eq(Checker.check(src).size(), 2, "módulo->módulo e runtime->tests proibidos")


func test_detects_missing_reference(t) -> void:
	var src := {R + "core/domain/a.gd": "const B := preload(\"%score/domain/missing.gd\")\n" % R}
	t.eq(Checker.check(src).size(), 1, "referência inexistente detectada")
