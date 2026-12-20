extends RefCounted
## Preferências do aplicativo (DEV-009 §1). Contrato puro: conjunto fechado de
## chaves, valores permitidos e padrões. Globais do aplicativo, nunca de uma
## carreira; não decidem regra de jogo, criação de carreira nem salvamento.
##
##   language        "pt_BR" | "en"                 (padrão "pt_BR")
##   textSize        "small" | "normal" | "large"   (padrão "normal")
##   maxFps          30 | 60                        (padrão 30)
##   volumeEngines   inteiro 0..100                 (padrão 100)
##   volumeInterface inteiro 0..100                 (padrão 100)
##   volumeAlerts    inteiro 0..100                 (padrão 100)
##
## `validate` exige exatamente essas chaves, com o tipo exato (inteiro, não
## float; String, não StringName) e dentro do domínio. Nada é corrigido em
## silêncio: um valor fora do domínio recusa o conjunto inteiro.

const Result := preload("res://core/contracts/result.gd")

const SCHEMA_VERSION := 1
const LANGUAGES: Array[String] = ["pt_BR", "en"]
const TEXT_SIZES: Array[String] = ["small", "normal", "large"]
const FPS_LIMITS: Array[int] = [30, 60]
const VOLUME_KEYS: Array[String] = ["volumeEngines", "volumeInterface", "volumeAlerts"]
const VOLUME_MAX := 100

const DEFAULTS := {
	"language": "pt_BR",
	"textSize": "normal",
	"maxFps": 30,
	"volumeEngines": 100,
	"volumeInterface": 100,
	"volumeAlerts": 100,
}


static func defaults() -> Dictionary:
	return DEFAULTS.duplicate()


static func keys() -> Array:
	return DEFAULTS.keys()


## Valida um conjunto completo. Sucesso devolve uma cópia; falha traz
## {reason, field}.
static func validate(prefs: Variant) -> Result:
	if typeof(prefs) != TYPE_DICTIONARY:
		return _fail("not_an_object", "")
	var d: Dictionary = prefs
	for k in d:
		if typeof(k) != TYPE_STRING or not DEFAULTS.has(k):
			return _fail("unknown_key", str(k))
	for k: String in DEFAULTS:
		if not d.has(k):
			return _fail("missing_key", k)
	if typeof(d["language"]) != TYPE_STRING or not LANGUAGES.has(d["language"]):
		return _fail("invalid_value", "language")
	if typeof(d["textSize"]) != TYPE_STRING or not TEXT_SIZES.has(d["textSize"]):
		return _fail("invalid_value", "textSize")
	if typeof(d["maxFps"]) != TYPE_INT or not FPS_LIMITS.has(d["maxFps"]):
		return _fail("invalid_value", "maxFps")
	for k in VOLUME_KEYS:
		if typeof(d[k]) != TYPE_INT or d[k] < 0 or d[k] > VOLUME_MAX:
			return _fail("invalid_value", k)
	return Result.success(d.duplicate())


static func equals(a: Dictionary, b: Dictionary) -> bool:
	if a.size() != b.size():
		return false
	for k in a:
		if not b.has(k) or typeof(a[k]) != typeof(b[k]) or a[k] != b[k]:
			return false
	return true


static func _fail(reason: String, field: String) -> Result:
	return Result.failure(Result.INVALID_ARGUMENT, {"reason": reason, "field": field})
