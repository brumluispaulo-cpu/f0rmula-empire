extends RefCounted
## Instala as tabelas de localização (localization/) na interface (DEV-009;
## fragmentos por módulo na DEV-027A §4.3). Único ponto que conhece os arquivos de
## tradução; a UI só fala com ui/screens/ui_locale.gd.
##
## Fragmento: textos de um módulo ou área, em localization/modules/<id>/. Entra com
## uma linha por idioma aqui embaixo. A junção confere prefixo, repetição, paridade
## entre os idiomas e dono único de cada motivo de recusa. Fragmento com erro fica
## de fora inteiro e registra um erro; os outros funcionam, e o jogo abre.

const Locale := preload("res://ui/screens/ui_locale.gd")
const PtBr := preload("res://localization/pt_br.gd")
const En := preload("res://localization/en.gd")

const BASE := {
	"pt_BR": {"APP": PtBr.APP, "CREATION": PtBr.CREATION},
	"en": {"APP": En.APP, "CREATION": En.CREATION},
}
const FRAGMENTS := {
	"pt_BR": {
		"academy": preload("res://localization/modules/academy/pt_br.gd").TEXTS,
		"calendar": preload("res://localization/modules/calendar/pt_br.gd").TEXTS,
		"commercial": preload("res://localization/modules/commercial/pt_br.gd").TEXTS,
		"company": preload("res://localization/modules/company/pt_br.gd").TEXTS,
		"economy": preload("res://localization/modules/economy/pt_br.gd").TEXTS,
		"facilities": preload("res://localization/modules/facilities/pt_br.gd").TEXTS,
		"home": preload("res://localization/modules/home/pt_br.gd").TEXTS,
		"market": preload("res://localization/modules/market/pt_br.gd").TEXTS,
		"people": preload("res://localization/modules/people/pt_br.gd").TEXTS,
	},
	"en": {
		"academy": preload("res://localization/modules/academy/en.gd").TEXTS,
		"calendar": preload("res://localization/modules/calendar/en.gd").TEXTS,
		"commercial": preload("res://localization/modules/commercial/en.gd").TEXTS,
		"company": preload("res://localization/modules/company/en.gd").TEXTS,
		"economy": preload("res://localization/modules/economy/en.gd").TEXTS,
		"facilities": preload("res://localization/modules/facilities/en.gd").TEXTS,
		"home": preload("res://localization/modules/home/en.gd").TEXTS,
		"market": preload("res://localization/modules/market/en.gd").TEXTS,
		"people": preload("res://localization/modules/people/en.gd").TEXTS,
	},
}
## `reason.<código>` em APP e `<id>.reason.<código>` nos fragmentos.
const REASON := "reason."


static func tables() -> Dictionary:
	return assemble(BASE, FRAGMENTS)["tables"]


## Erros de montagem dos arquivos de produção; vazio quando está tudo certo.
static func problems() -> Array[String]:
	return assemble(BASE, FRAGMENTS)["problems"]


static func install(language: String = Locale.FALLBACK) -> void:
	var built := assemble(BASE, FRAGMENTS)
	for problem: String in built["problems"]:
		push_error("Textos: %s" % problem)
	Locale.install(built["tables"], language)


## {"tables": idioma -> {APP, CREATION, MODULES, REASONS}, "problems": [texto]}.
## REASONS reúne os motivos por código, sem o prefixo do dono.
static func assemble(base: Dictionary, fragments: Dictionary) -> Dictionary:
	var out := {}
	for language: String in base:
		out[language] = (base[language] as Dictionary).duplicate()
		out[language]["MODULES"] = {}
		out[language]["REASONS"] = {}
		for key: String in base[language]["APP"]:
			if key.begins_with(REASON):
				out[language]["REASONS"][key.trim_prefix(REASON)] = base[language]["APP"][key]
	var ids := {}
	for language: String in fragments:
		for id: String in fragments[language]:
			ids[id] = true
	var found: Array[String] = []
	for id: String in ids:
		var bad := _fragment_problems(id, fragments, out)
		found.append_array(bad)
		if not bad.is_empty():
			continue
		for language: String in out:
			var texts: Dictionary = fragments[language][id]
			out[language]["MODULES"].merge(texts)
			for key: String in texts:
				var code := _reason_code(id, key)
				if not code.is_empty():
					out[language]["REASONS"][code] = texts[key]
	return {"tables": out, "problems": found}


static func _fragment_problems(id: String, fragments: Dictionary, tables: Dictionary) -> Array[String]:
	var bad: Array[String] = []
	for language: String in tables:
		if not (fragments.get(language, {}) as Dictionary).has(id):
			bad.append("%s: falta o idioma %s" % [id, language])
	if not bad.is_empty():
		return bad
	var reference: Dictionary = fragments[Locale.FALLBACK][id]
	for language: String in tables:
		var texts: Dictionary = fragments[language][id]
		for key: String in texts:
			if not key.begins_with(id + "."):
				bad.append("%s (%s): prefixo errado em %s" % [id, language, key])
			for section in ["APP", "CREATION", "MODULES"]:
				if (tables[language][section] as Dictionary).has(key):
					bad.append("%s (%s): %s já existe em %s" % [id, language, key, section])
			var code := _reason_code(id, key)
			if not code.is_empty() and (tables[language]["REASONS"] as Dictionary).has(code):
				bad.append("%s (%s): o motivo %s já tem dono" % [id, language, code])
			if not reference.has(key):
				bad.append("%s (%s): %s não existe em %s" % [id, language, key, Locale.FALLBACK])
			elif _markers(texts[key]) != _markers(reference[key]):
				bad.append("%s (%s): marcadores diferentes em %s" % [id, language, key])
		for key: String in reference:
			if not texts.has(key):
				bad.append("%s (%s): falta %s" % [id, language, key])
	return bad


static func _reason_code(id: String, key: String) -> String:
	var prefix := id + "." + REASON
	return key.trim_prefix(prefix) if key.begins_with(prefix) else ""


static func _markers(text: String) -> Array:
	var re := RegEx.create_from_string("%[-0-9]*[sd%]")
	return re.search_all(text).map(func(m: RegExMatch) -> String: return m.get_string())
