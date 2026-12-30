extends RefCounted
## DEV-003 T10 — arquitetura e escopo: UI sem regras de domínio nem dependências
## proibidas, vitrine fora do runtime e dos APKs, cena principal e presets
## preservados, sem trabalho por frame, sem ativos de terceiros, evidências reais.

const Checker := preload("res://tools/dependency_checker.gd")

const UI_DIRS := ["res://ui/theme", "res://ui/components", "res://ui/layout"]
const EVIDENCE := [
	["DEV-003-01-largo-normal-1600x720.png", Vector2i(1600, 720)],
	["DEV-003-02-compacto-normal-1280x720.png", Vector2i(1280, 720)],
	["DEV-003-03-compacto-texto-grande-1280x720.png", Vector2i(1280, 720)],
	["DEV-003-04-modal-foco-estados-1280x720.png", Vector2i(1280, 720)],
	["DEV-003-05-tabela-grafico-estresse-960x540.png", Vector2i(960, 540)],
	["DEV-003-06-ingles-longo-safe-area-1600x720.png", Vector2i(1600, 720)],
	["DEV-003-08-modal-estresse-safe-area-960x540.png", Vector2i(960, 540)],
]


func _files(dir_path: String, out: Array) -> void:
	var d := DirAccess.open(dir_path)
	if d == null:
		return
	for f in d.get_files():
		out.append(dir_path.path_join(f))
	for sub in d.get_directories():
		_files(dir_path.path_join(sub), out)


func test_ui_dependencies_and_purity(t) -> void:
	var sources := Checker.collect_project_sources()
	t.eq(Checker.check(sources), [] as Array[String], "verificador DEV-002 sem violações")
	var ui_files := 0
	for path: String in sources:
		# Exceção (DEV-005 §2 e parecer DEV-005 rodada 1): SOMENTE o script de
		# composição autorizado, por caminho exato — não o diretório. Qualquer
		# outro arquivo em ui/composition/ segue as regras de componente.
		if not path.begins_with("res://ui/") or is_composition_exempt(path):
			continue
		ui_files += 1
		for ref in Checker.references(sources[path]):
			t.is_true(_ref_allowed(ref), "%s só depende de ui/contratos/aplicação (%s)" % [path, ref])
		var code := Checker.strip_comments(sources[path])
		t.is_false(_has_frame_work(code), "%s sem trabalho por frame" % path)
		t.is_false(_has_domain_terms(code), "%s sem regras/serviços de domínio" % path)
	t.is_true(ui_files >= 16, "arquivos de UI analisados: %d" % ui_files)


const AUTHORIZED_COMPOSITION := "res://ui/composition/career_composition.gd"
## DEV-007 §3/§6: pontos de composição autorizados, por arquivo exato (nunca
## a pasta): controlador raiz e sua cena (dono da sessão e da navegação),
## gerador de careerId/seed e fonte de entropia local, além da composição de
## carreira do DEV-005. Qualquer outro arquivo em ui/composition/ segue as
## regras de componente de UI.
const AUTHORIZED_COMPOSITION_FILES: Array[String] = [
	"res://ui/composition/app_context.gd",  # DEV-027A: estado compartilhado do controlador raiz
	"res://ui/composition/app_root.gd",
	"res://ui/composition/app_root.tscn",
	"res://ui/composition/area_panels.gd",  # DEV-027A: registro das áreas do menu gerencial
	AUTHORIZED_COMPOSITION,
	"res://ui/composition/career_flow.gd",  # DEV-027A: partes do controlador raiz
	"res://ui/composition/career_identity_generator.gd",
	"res://ui/composition/confirmations.gd",
	"res://ui/composition/localization_setup.gd",  # DEV-009: instala as tabelas de localization/
	"res://ui/composition/os_entropy_source.gd",
	"res://ui/composition/platform_effects.gd",  # DEV-009: Engine.max_fps e barramentos de áudio
	"res://ui/composition/preferences_coordinator.gd",  # DEV-009: preferências efetivas e arquivo
	"res://ui/composition/production_modules.gd",  # DEV-011: lista de módulos de produção
	"res://ui/composition/save_coordinator.gd",  # DEV-008: slot e estado de salvamento da sessão
	"res://ui/composition/screen_factory.gd",
	"res://ui/composition/settings_flow.gd",
	"res://ui/composition/slots_flow.gd",
	"res://ui/composition/time_flow.gd",  # DEV-030A: avanço do tempo
]


static func is_composition_exempt(path: String) -> bool:
	return AUTHORIZED_COMPOSITION_FILES.has(path)


static func _ref_allowed(ref: String) -> bool:
	return ref.begins_with("res://ui/") or ref.begins_with("res://core/contracts") or ref.begins_with("res://core/application")


static func _has_frame_work(code: String) -> bool:
	return code.contains("_process(") or code.contains("_physics_process(")


static func _has_domain_terms(code: String) -> bool:
	return code.contains("persistence") or code.contains("simulation/") or code.contains("Money") or code.contains("ApplicationSession")


## Mesmas regras do laço acima, para um arquivo isolado (teste negativo).
static func ui_component_problems(path: String, src: String) -> Array[String]:
	var out: Array[String] = []
	if is_composition_exempt(path):
		return out
	for ref in Checker.references(src):
		if not _ref_allowed(ref):
			out.append("%s depende de %s" % [path, ref])
	var code := Checker.strip_comments(src)
	if _has_frame_work(code):
		out.append("%s com trabalho por frame" % path)
	if _has_domain_terms(code):
		out.append("%s com regras/serviços de domínio" % path)
	return out


func test_ui_contains_only_scripts_no_third_party_assets(t) -> void:
	var files: Array = []
	for d in UI_DIRS:
		_files(d, files)
	var others: Array = []
	for f: String in files:
		if not (f.ends_with(".gd") or f.ends_with(".gd.uid")):
			others.append(f)
	t.eq(others, [], "ui/ só com scripts próprios (sem fontes, imagens ou marcas externas)")


func test_preview_isolated_from_runtime(t) -> void:
	var sources := Checker.collect_project_sources()
	for path: String in sources:
		if path.begins_with("res://tests/") or path.begins_with("res://tools/"):
			continue
		t.is_false((sources[path] as String).contains("ui_preview"), "%s não referencia a vitrine" % path)
	# DEV-007 §6: a cena principal passa a ser o controlador raiz real; a cena
	# de diagnóstico do DEV-001 continua no projeto, intacta (T11 e smoke).
	t.eq(ProjectSettings.get_setting("application/run/main_scene"), "res://ui/composition/app_root.tscn", "cena principal = raiz do DEV-007")
	t.is_true(FileAccess.file_exists("res://ui/boot/boot.tscn"), "cena de diagnóstico DEV-001 preservada")
	var cfg := ConfigFile.new()
	cfg.load("res://export_presets.cfg")
	for section in ["preset.0", "preset.1"]:
		t.is_true(str(cfg.get_value(section, "exclude_filter")).contains("tests/*"), "%s exclui tests/* (vitrine fora do APK)" % section)
	t.eq(cfg.get_value("preset.0.options", "gradle_build/min_sdk"), "33", "preset API 33 (D04-R, decisão de 20/12/2026)")
	var boot := FileAccess.get_file_as_string("res://ui/boot/boot.gd")
	t.is_false(boot.contains("theme") or boot.contains("preview"), "cena de abertura DEV-001 não alterada para o DEV-003")


func test_visual_evidence_present(t) -> void:
	var dir := ProjectSettings.globalize_path("res://docs/entregas/evidencias")
	for e in EVIDENCE:
		var path := dir.path_join(e[0])
		var img := Image.load_from_file(path)
		t.is_true(img != null and not img.is_empty(), "evidência real presente: %s" % e[0])
		if img != null and not img.is_empty():
			t.eq(img.get_size(), e[1], "resolução registrada de %s" % e[0])
