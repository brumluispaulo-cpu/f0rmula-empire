extends RefCounted
## Fachada dos textos da criação da equipe (DEV-006/009). Os textos ficam em
## localization/ (pt_br.gd, en.gd, seção CREATION); o idioma vem de
## ui_locale.gd. Os motivos técnicos (`reason`) do domínio são traduzidos
## aqui; nada de texto bruto do jogador vai para diagnóstico.

const Locale := preload("res://ui/screens/ui_locale.gd")


static func t(key: String) -> String:
	return Locale.lookup("CREATION", key)


## Texto de um motivo técnico do domínio (nunca o texto digitado nem o código).
static func reason(code: String) -> String:
	var key := "reason." + code
	return Locale.lookup("CREATION", key) if Locale.has_key("CREATION", key) else Locale.lookup("CREATION", "reason.unknown")


## Valor em centavos como "US$ 1.400.000" (pt-BR) ou "US$ 1,400,000" (en).
static func tenths(value: int) -> String:
	return Locale.tenths(value)


static func points(value: int) -> String:
	return Locale.points(value)


static func currency(cents: int) -> String:
	return Locale.currency(cents)


static func catalog_name(item: Dictionary, base: String = "name") -> String:
	return Locale.catalog_name(item, base)
