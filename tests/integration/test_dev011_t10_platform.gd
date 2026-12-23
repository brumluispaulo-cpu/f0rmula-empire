extends RefCounted
## DEV-011 T10 — regra de plataforma (ORG-D01, D-CORE, A09): caso negativo de
## cada API em cada camada, positivo na composição e na persistência, projeto
## sem violações. Alvo da mutação M5.

const Checker := preload("res://tools/dependency_checker.gd")

const R := "res:/" + "/"  # evita referências literais fictícias neste arquivo
const PURE_FILES := ["core/domain/x.gd", "core/contracts/x.gd", "core/application/x.gd", "simulation/x.gd", "modules/alpha/x.gd"]
const BRIDGES := ["JavaClassWrapper", "JavaClass", "JNISingleton", "JavaScriptBridge"]
const PURE_APIS := ["OS", "DisplayServer", "Engine", "Time", "FileAccess", "DirAccess", "HTTPRequest", "RenderingServer", "Input",
		"Node", "SceneTree", "Timer", "Thread", "WorkerThreadPool", "JSON", "ResourceSaver", "randi", "randf", "randomize",
		"RandomNumberGenerator", "get_tree"]


func _violations(path: String, api: String) -> Array[String]:
	return Checker.check({R + path: "extends RefCounted\nfunc f():\n\tvar x = %s\n\treturn x\n" % api})


func test_platform_bridges_forbidden(t) -> void:
	for path in PURE_FILES + ["core/other.gd"]:
		for api in BRIDGES:
			var hits := _violations(path, api).filter(func(v: String) -> bool: return v.contains("plataforma proibida '%s'" % api))
			t.eq(hits.size(), 1, "%s em %s" % [api, path])


func test_pure_apis_forbidden_in_modules_too(t) -> void:
	for path in PURE_FILES:
		for api in PURE_APIS:
			var hits := _violations(path, api).filter(func(v: String) -> bool: return v.contains("API proibida '%s'" % api))
			t.eq(hits.size(), 1, "%s em %s" % [api, path])
	t.is_true(",".join(_violations("modules/alpha/x.gd", "Engine.get_singleton(\"Billing\")")).contains("get_singleton"),
			"Engine.get_singleton em módulo")


func test_allowed_where_platform_lives(t) -> void:
	for path in ["ui/composition/x.gd", "persistence/x.gd"]:
		for api in BRIDGES + ["OS", "DisplayServer"]:
			t.eq(_violations(path, api), [] as Array[String], "%s permitido em %s" % [api, path])
	t.eq(Checker.check({R + "modules/alpha/x.gd": "extends RefCounted\n# OS e JavaClass em comentário\nconst T := \"JavaScriptBridge\"\n"}),
			[] as Array[String], "comentário e texto não contam")


func test_module_layer_rules_kept(t) -> void:
	for target in ["core/application/y.gd", "simulation/y.gd", "persistence/y.gd", "ui/y.gd", "modules/beta/y.gd"]:
		var v := Checker.check({R + "modules/alpha/x.gd": "const Y := preload(\"%s%s\")\n" % [R, target], R + target: "extends RefCounted\n"})
		t.is_true(v.size() == 1 and v[0].contains("dependência proibida"), "módulo não importa %s" % target)
	for target in ["core/contracts/y.gd", "core/domain/y.gd", "modules/alpha/y.gd"]:
		t.eq(Checker.check({R + "modules/alpha/x.gd": "const Y := preload(\"%s%s\")\n" % [R, target], R + target: "extends RefCounted\n"}),
				[] as Array[String], "módulo pode importar %s" % target)


func test_project_clean(t) -> void:
	t.eq(Checker.check(Checker.collect_project_sources()), [] as Array[String], "projeto sem violações")
