extends RefCounted
## DEV-009 T07 — arquitetura e privacidade: UI sem arquivo, Engine,
## AudioServer nem locale do sistema; tabelas de texto só com dados;
## Engine.max_fps e AudioServer só no adaptador autorizado; preferências
## separadas da carreira e fora do núcleo/simulação; nada de rede,
## telemetria ou conta; verificador de camadas sem exceção nova.

const Checker := preload("res://tools/dependency_checker.gd")
const T10 := preload("res://tests/integration/test_dev003_t10_scope.gd")

const NEW_UI_FILES := [
	"res://ui/screens/settings/settings_screen.gd",
	"res://ui/screens/ui_locale.gd",
	"res://ui/screens/app_text.gd",
	"res://ui/screens/team_creation/team_creation_text.gd",
]
const EFFECTS_FILE := "res://ui/composition/platform_effects.gd"
const TABLES := ["res://localization/pt_br.gd", "res://localization/en.gd"]
const FRAGMENTS_DIR := "res://localization/modules"


func _runtime(sources: Dictionary) -> Array:
	return sources.keys().filter(func(p: String) -> bool:
		return not (p.begins_with("res://tests/") or p.begins_with("res://tools/")))


func test_ui_layers_and_forbidden_apis(t) -> void:
	var sources := Checker.collect_project_sources()
	t.eq(Checker.check(sources), [] as Array[String], "verificador sem violações e sem regra relaxada")
	for f: String in NEW_UI_FILES:
		t.eq(Checker.layer_of(f), "ui", "%s na camada ui" % f)
		t.is_false(T10.is_composition_exempt(f), "%s sem exceção de composição" % f)
		t.eq(T10.ui_component_problems(f, sources[f]), [] as Array[String], "%s segue as regras de UI" % f)
		var code := Checker.strip_comments(sources[f])
		for forbidden in ["FileAccess", "DirAccess", "user://", "Engine.", "AudioServer", "OS.", "TranslationServer",
				"JSON", "persistence", "localization/", "ui/composition", "_process("]:
			t.is_false(code.contains(forbidden), "%s não usa %s" % [f, forbidden])


func test_tables_are_data_only(t) -> void:
	var sources := Checker.collect_project_sources()
	var tables := TABLES.duplicate()
	for id in DirAccess.get_directories_at(FRAGMENTS_DIR):
		tables.append_array(["pt_br.gd", "en.gd"].map(func(f: String) -> String: return "%s/%s/%s" % [FRAGMENTS_DIR, id, f]))
	var found := sources.keys().filter(func(p: String) -> bool: return p.begins_with("res://localization/"))
	found.sort()
	tables.sort()
	t.eq(found, tables, "só tabelas em localization/, duas por fragmento")
	for f: String in tables:
		t.eq(Checker.layer_of(f), "resources", "%s na camada de recursos" % f)
		var code := Checker.strip_strings(Checker.strip_comments(sources[f]))
		t.is_false(code.contains("func ") or code.contains("var ") or code.contains("res://"), "%s só com constantes" % f)
	for p: String in _runtime(sources):
		if p.begins_with("res://ui/") and not T10.is_composition_exempt(p):
			t.is_false(Checker.references(sources[p]).any(func(r: String) -> bool: return r.begins_with("res://localization/")),
					"%s não carrega tabelas (só a composição)" % p)


func test_effects_and_locale_only_in_adapter(t) -> void:
	var sources := Checker.collect_project_sources()
	for p: String in _runtime(sources):
		var code := Checker.strip_comments(sources[p])
		if p != EFFECTS_FILE:
			t.is_false(code.contains("max_fps") or code.contains("AudioServer"), "%s sem Engine.max_fps/AudioServer" % p)
		t.is_false(code.contains("physics_ticks_per_second") or code.contains("time_scale"), "%s não mexe na física/tempo" % p)
		t.is_false(code.contains("get_locale") or code.contains("TranslationServer"), "%s sem locale do sistema" % p)
		for net in ["HTTPRequest", "HTTPClient", "WebSocketPeer", "StreamPeerTCP", "PacketPeerUDP", "OS.shell_open"]:
			t.is_false(code.contains(net), "%s sem rede (%s)" % [p, net])


func test_preferences_separated_from_career(t) -> void:
	var sources := Checker.collect_project_sources()
	var store := Checker.strip_comments(sources["res://persistence/preferences/preferences_store.gd"])
	t.is_false(store.contains("careers") or store.contains("local_slot_store") or store.contains("save_file_format"),
			"arquivo de preferências não toca saves de carreira")
	for p: String in sources:
		if p.begins_with("res://persistence/saves/"):
			t.is_false(sources[p].contains("preferences"), "%s não conhece preferências" % p)
		if p.begins_with("res://core/domain/") or p.begins_with("res://core/application/") or p.begins_with("res://simulation/"):
			t.is_false(Checker.references(sources[p]).has("res://core/contracts/preferences.gd"),
					"%s não decide nada por preferências" % p)
