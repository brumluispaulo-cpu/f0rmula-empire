extends RefCounted
## Instala as tabelas de localização (localization/) na interface (DEV-009).
## Único ponto que conhece os arquivos de tradução; a UI só fala com
## ui/screens/ui_locale.gd.

const Locale := preload("res://ui/screens/ui_locale.gd")
const PtBr := preload("res://localization/pt_br.gd")
const En := preload("res://localization/en.gd")


static func tables() -> Dictionary:
	return {
		"pt_BR": {"APP": PtBr.APP, "CREATION": PtBr.CREATION},
		"en": {"APP": En.APP, "CREATION": En.CREATION},
	}


static func install(language: String = Locale.FALLBACK) -> void:
	Locale.install(tables(), language)
