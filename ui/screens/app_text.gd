extends RefCounted
## Fachada dos textos do menu, créditos, slots, salvamentos, shell, Início e
## configurações (DEV-007/008/009). Os textos ficam em localization/
## (pt_br.gd, en.gd, seção APP); o idioma vem de ui_locale.gd. Chaves estáveis
## (`menu.*`, `credits.*`, `shell.*`, `home.*`, `settings.*`, `io.*`...).
## Nenhum texto do jogador passa por aqui.

const Locale := preload("res://ui/screens/ui_locale.gd")


static func t(key: String) -> String:
	return Locale.lookup("APP", key)


## Motivo técnico de IO/salvamento em texto do jogador; código desconhecido
## vira um texto genérico (nunca o código interno).
static func reason(code: Variant) -> String:
	var key := "io.%s" % str(code)
	return Locale.lookup("APP", key) if Locale.has_key("APP", key) else Locale.lookup("APP", "io.unknown")


static func currency(cents: int) -> String:
	return Locale.currency(cents)


static func reputation(tenths: int) -> String:
	return Locale.reputation(tenths)


static func catalog_name(item: Dictionary, base: String = "name") -> String:
	return Locale.catalog_name(item, base)
