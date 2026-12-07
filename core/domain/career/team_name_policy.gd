extends RefCounted
## Política técnica do nome da equipe (DEV-006 §1; resolve R-DEV005-01;
## revisada na auditoria C01). Pura: tabelas próprias, sem TextServer.
##
## Aceita texto Unicode internacional legítimo, de 1 a 160 code points:
## acentos (pré-compostos ou com marcas combinantes após uma base), outros
## alfabetos (inclusive RTL, sem controles bidi), emoji com seletor de
## variação, modificador de tom, ZWJ, keycap e bandeiras (indicadores
## regionais e sequências de tags), e ZWJ/ZWNJ entre caracteres visíveis
## (persa, línguas índicas, sequências de emoji).
##
## Rejeita, SEM normalizar (o texto é guardado exatamente como digitado):
## - tipo errado, vazio, mais de 160 code points;
## - espaço Unicode no início ou no fim (`name_untrimmed`);
## - controles C0/C1 e U+2028/U+2029 (`name_control_character`);
## - surrogates isolados, não-caracteres e U+FFFD, que o Godot usa no lugar
##   de sequências inválidas (`name_invalid_code_point`);
## - formatos invisíveis/ignoráveis e controles bidi (`name_format_character`):
##   U+00AD, U+034F, U+061C, U+115F, U+1160, U+17B4, U+17B5, U+180E,
##   U+200B, U+200E, U+200F, U+202A–U+202E, U+2060–U+206F, U+2800, U+3164,
##   U+FEFF, U+FFA0, U+FFF9–U+FFFC, U+1BCA0–U+1BCA3, U+1D173–U+1D17A,
##   U+E0001;
## - ZWJ/ZWNJ (U+200C/U+200D) nas pontas, repetidos, após espaço ou antes
##   de algo que não seja um caractere visível (`name_format_character`);
## - nenhum caractere visível — só marcas, seletores, tags, ZWJ/ZWNJ ou
##   espaços internos (`name_no_visible_content`);
## - modificador fora de contexto (`name_misplaced_modifier`): marca
##   combinante genérica ou seletor de variação sem base visível antes; tag
##   fora de uma sequência de bandeira (U+1F3F4 + tags + U+E007F).
##
## LIMITES (documentados, não ocultos): as tabelas cobrem os blocos genéricos
## de marcas combinantes (U+0300–036F, 1AB0–1AFF, 1DC0–1DFF, 20D0–20FF,
## FE20–FE2F, 3099–309A); sinais vocálicos de escritas específicas (p. ex.
## devanágari) contam como caracteres visíveis, porque o renderizador os
## desenha mesmo isolados. Não há detecção de homóglifos/confundíveis entre
## escritas (ex.: "а" cirílico × "a" latino), nem de code points não
## atribuídos, área de uso privado ou empilhamento excessivo de marcas: a
## política reduz spoofing invisível, não garante detecção universal de
## spoofing. Não há lista comercial de nomes nem unicidade entre carreiras.
## O limite de 160 é técnico (DEV-005), não regra de negócio.

const Result := preload("res://core/contracts/result.gd")

const MAX_LENGTH := 160
const ZWNJ := 0x200C
const ZWJ := 0x200D
const BLACK_FLAG := 0x1F3F4
const CANCEL_TAG := 0xE007F
## U+FFFD: o Godot troca surrogates isolados e bytes inválidos por ele ao
## decodificar; no nome indica texto corrompido, não escolha do jogador.
const REPLACEMENT_CHARACTER := 0xFFFD

const UNICODE_SPACES: Array[int] = [0x09, 0x0A, 0x0B, 0x0C, 0x0D, 0x20, 0x85, 0xA0, 0x1680, 0x2000, 0x2001,
		0x2002, 0x2003, 0x2004, 0x2005, 0x2006, 0x2007, 0x2008, 0x2009, 0x200A, 0x2028, 0x2029, 0x202F, 0x205F,
		0x3000]
## Code points isolados proibidos (invisíveis, ignoráveis, bidi, brancos).
const FORMAT_CHARACTERS: Array[int] = [0x00AD, 0x034F, 0x061C, 0x115F, 0x1160, 0x17B4, 0x17B5, 0x180E,
		0x200B, 0x200E, 0x200F, 0x202A, 0x202B, 0x202C, 0x202D, 0x202E, 0x2800, 0x3164, 0xFEFF, 0xFFA0,
		0xFFF9, 0xFFFA, 0xFFFB, 0xFFFC, 0xE0001]
## Faixas proibidas [início, fim] inclusivas.
const FORMAT_RANGES: Array = [[0x2060, 0x206F], [0x1BCA0, 0x1BCA3], [0x1D173, 0x1D17A]]
## Marcas combinantes genéricas: exigem base visível antes.
const COMBINING_RANGES: Array = [[0x0300, 0x036F], [0x1AB0, 0x1AFF], [0x1DC0, 0x1DFF], [0x20D0, 0x20FF],
		[0xFE20, 0xFE2F], [0x3099, 0x309A]]
## Seletores de variação (inclusive mongóis): exigem base visível antes.
const SELECTOR_RANGES: Array = [[0xFE00, 0xFE0F], [0xE0100, 0xE01EF], [0x180B, 0x180D], [0x180F, 0x180F]]
## Tags de subdivisão de bandeira (U+E0020–U+E007E; U+E007F encerra).
const TAG_RANGE: Array = [0xE0020, 0xE007E]

enum Kind { VISIBLE, SPACE, JOINER, MODIFIER, TAG, CANCEL }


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
	var forbidden := _forbidden(s)
	if not forbidden.is_empty():
		return _arg(forbidden)
	var kinds: Array[int] = []
	var visible := 0
	for i in s.length():
		var k := _kind(s.unicode_at(i))
		kinds.append(k)
		if k == Kind.VISIBLE:
			visible += 1
	if visible == 0:
		return _arg("name_no_visible_content")
	var context := _context(s, kinds)
	if not context.is_empty():
		return _arg(context)
	return Result.success(v)


## Primeiro motivo de code point proibido em qualquer posição ("" se nenhum).
static func _forbidden(s: String) -> String:
	for i in s.length():
		var c := s.unicode_at(i)
		if c < 0x20 or (c >= 0x7F and c <= 0x9F) or c == 0x2028 or c == 0x2029:
			return "name_control_character"
		if (c >= 0xD800 and c <= 0xDFFF) or (c >= 0xFDD0 and c <= 0xFDEF) or (c & 0xFFFE) == 0xFFFE \
				or c > 0x10FFFF or c == REPLACEMENT_CHARACTER:
			return "name_invalid_code_point"
		if FORMAT_CHARACTERS.has(c) or _in(c, FORMAT_RANGES):
			return "name_format_character"
	return ""


static func _kind(c: int) -> int:
	if UNICODE_SPACES.has(c):
		return Kind.SPACE
	if c == ZWJ or c == ZWNJ:
		return Kind.JOINER
	if _in(c, COMBINING_RANGES) or _in(c, SELECTOR_RANGES):
		return Kind.MODIFIER
	if c >= TAG_RANGE[0] and c <= TAG_RANGE[1]:
		return Kind.TAG
	if c == CANCEL_TAG:
		return Kind.CANCEL
	return Kind.VISIBLE


## Regras de contexto de joiners, modificadores e tags ("" se tudo válido).
static func _context(s: String, kinds: Array[int]) -> String:
	var n := kinds.size()
	for i in n:
		var prev: int = kinds[i - 1] if i > 0 else Kind.SPACE
		var next: int = kinds[i + 1] if i < n - 1 else Kind.SPACE
		match kinds[i]:
			Kind.JOINER:
				# Depois de algo desenhado (base, marca, seletor, fim de bandeira),
				# antes de um caractere visível.
				if not (prev in [Kind.VISIBLE, Kind.MODIFIER, Kind.CANCEL]) or next != Kind.VISIBLE:
					return "name_format_character"
			Kind.MODIFIER:
				if not (prev in [Kind.VISIBLE, Kind.MODIFIER]):
					return "name_misplaced_modifier"
			Kind.TAG:
				var after_flag: bool = prev == Kind.TAG or (prev == Kind.VISIBLE and s.unicode_at(i - 1) == BLACK_FLAG)
				if not after_flag or not (next in [Kind.TAG, Kind.CANCEL]):
					return "name_misplaced_modifier"
			Kind.CANCEL:
				if prev != Kind.TAG:
					return "name_misplaced_modifier"
	return ""


static func _in(c: int, ranges: Array) -> bool:
	for r: Array in ranges:
		if c >= r[0] and c <= r[1]:
			return true
	return false


static func _arg(reason: String) -> Result:
	return Result.failure(Result.INVALID_ARGUMENT, {"reason": reason})
