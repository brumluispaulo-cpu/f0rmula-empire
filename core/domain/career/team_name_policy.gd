extends RefCounted
## Política técnica do nome da equipe (DEV-006 §1; resolve R-DEV005-01). Pura.
##
## Aceita: texto Unicode internacional legítimo (acentos, outros alfabetos,
## emoji, ZWJ/ZWNJ entre caracteres — necessários em persa, línguas índicas e
## sequências de emoji), de 1 a 160 code points.
## Rejeita, SEM normalizar (o texto é guardado exatamente como digitado):
## - vazio ou só espaços; espaço Unicode no início ou no fim (`name_untrimmed`);
## - caracteres de controle C0/C1, U+2028/U+2029 (`name_control_character`);
## - controles bidirecionais e formatos invisíveis que permitem falsificação
##   visual (`name_format_character`): U+061C, U+200B, U+200E, U+200F,
##   U+202A–U+202E, U+2060–U+2064, U+2066–U+2069, U+FEFF, U+180E, U+115F,
##   U+1160, U+3164, U+FFA0, U+FFF9–U+FFFB;
## - ZWJ/ZWNJ (U+200C/U+200D) nas pontas ou repetidos em sequência.
## Não há lista comercial de nomes proibidos nem unicidade entre carreiras.
## O limite de 160 é técnico (DEV-005), não regra de negócio.

const Result := preload("res://core/contracts/result.gd")

const MAX_LENGTH := 160
const ZWNJ := 0x200C
const ZWJ := 0x200D

const UNICODE_SPACES: Array[int] = [0x09, 0x0A, 0x0B, 0x0C, 0x0D, 0x20, 0x85, 0xA0, 0x1680, 0x2000, 0x2001,
		0x2002, 0x2003, 0x2004, 0x2005, 0x2006, 0x2007, 0x2008, 0x2009, 0x200A, 0x2028, 0x2029, 0x202F, 0x205F,
		0x3000]
const FORMAT_CHARACTERS: Array[int] = [0x061C, 0x200B, 0x200E, 0x200F, 0x202A, 0x202B, 0x202C, 0x202D, 0x202E,
		0x2060, 0x2061, 0x2062, 0x2063, 0x2064, 0x2066, 0x2067, 0x2068, 0x2069, 0xFEFF, 0x180E, 0x115F, 0x1160,
		0x3164, 0xFFA0, 0xFFF9, 0xFFFA, 0xFFFB]


static func check(v: Variant) -> Result:
	if typeof(v) != TYPE_STRING:
		return _arg("wrong_type")
	var s: String = v
	if s.is_empty():
		return _arg("empty_name")
	if s.length() > MAX_LENGTH:
		return _arg("name_too_long")
	if UNICODE_SPACES.has(s.unicode_at(0)) or UNICODE_SPACES.has(s.unicode_at(s.length() - 1)):
		return _arg("name_untrimmed")
	var previous := -1
	for i in s.length():
		var c := s.unicode_at(i)
		if c < 0x20 or (c >= 0x7F and c <= 0x9F) or c == 0x2028 or c == 0x2029:
			return _arg("name_control_character")
		if FORMAT_CHARACTERS.has(c):
			return _arg("name_format_character")
		if c == ZWNJ or c == ZWJ:
			if i == 0 or i == s.length() - 1 or previous == ZWNJ or previous == ZWJ:
				return _arg("name_format_character")
		previous = c
	return Result.success(v)


static func _arg(reason: String) -> Result:
	return Result.failure(Result.INVALID_ARGUMENT, {"reason": reason})
