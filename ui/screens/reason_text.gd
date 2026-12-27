extends RefCounted
## Texto do motivo de recusa de um comando, cotação ou resposta (DEV-027A §4.6), no
## idioma atual. Cada código tem um só dono, conferido na montagem das tabelas
## (ui/composition/localization_setup.gd). Código sem texto vira o genérico, nunca o
## código. Motivos de salvamento: `app_text.gd`; da criação: `team_creation_text.gd`.

const Locale := preload("res://ui/screens/ui_locale.gd")


static func text(code: Variant) -> String:
	var found := Locale.lookup("REASONS", str(code))
	return found if not found.is_empty() else Locale.lookup("APP", "io.unknown")
