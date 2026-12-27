extends RefCounted
## Fachada dos textos das telas (DEV-007/008/009; DEV-027A §4.3). Os do aplicativo
## ficam em localization/pt_br.gd e en.gd (seção APP: `menu.*`, `slots.*`, `shell.*`,
## `dest.*`...); os de cada módulo ou área, em localization/modules/<id>/
## (`economy.*`, `people.*`...). O idioma vem de ui_locale.gd. Chaves estáveis.
## Nenhum texto do jogador passa por aqui.

const Locale := preload("res://ui/screens/ui_locale.gd")
const SECTIONS: Array[String] = ["APP", "MODULES"]


static func t(key: String) -> String:
	return Locale.lookup_any(SECTIONS, key)


## Motivo técnico de IO/salvamento em texto do jogador; código desconhecido
## vira um texto genérico (nunca o código interno).
static func reason(code: Variant) -> String:
	var key := "io.%s" % str(code)
	return Locale.lookup("APP", key) if Locale.has_key("APP", key) else Locale.lookup("APP", "io.unknown")


static func tenths(value: int) -> String:
	return Locale.tenths(value)


static func currency(cents: int) -> String:
	return Locale.currency(cents)


## Dia e mês do jogo: "10 jan" (pt-BR), "10 Jan" (en).
static func date_short(date: Dictionary) -> String:
	return t("fmt.day_month") % [str(date["day"]), t("fmt.months").split(",")[date["month"] - 1]]


## Com a temporada: "10 jan · temporada 1".
static func date_long(date: Dictionary) -> String:
	return t("fmt.date_season") % [date_short(date), date["season"]]


static func catalog_name(item: Dictionary, base: String = "name") -> String:
	return Locale.catalog_name(item, base)
