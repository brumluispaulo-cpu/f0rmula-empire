extends RefCounted
## Adaptador de margens seguras (DEV-003 §4). Converte a área segura do display,
## em PIXELS da janela, para margens em UNIDADES LÓGICAS do viewport do Godot.
##
## Com stretch `canvas_items` + aspect `expand`, o conteúdo lógico é escalado
## uniformemente: escala = min(janela_px.x / base.x, janela_px.y / base.y), em
## que base = viewport de referência (1280x720). O tamanho lógico visível é
## janela_px / escala, e uma margem de N px equivale a N / escala unidades lógicas.
##
## Fontes de insets:
##  - testes/desktop: insets lógicos explícitos (`from_logical`);
##  - Android: `DisplayServer.get_display_safe_area()` (px, relativo à tela) com
##    a janela em tela cheia na origem. Se a área estiver ausente, vazia ou fora
##    da janela, usa o fallback conservador FALLBACK_MARGIN em cada lado.
## A prova de recorte físico (notch, cantos) fica para o teste Android (DEV-010).

const Tokens := preload("res://ui/theme/ui_tokens.gd")

const FALLBACK_MARGIN := 24  # unidades lógicas por lado, quando a área segura é inválida
const BASE_SIZE := Vector2(1280, 720)


## Margens lógicas explícitas (testes e desktop). Valores negativos viram zero.
static func from_logical(left: float, top: float, right: float, bottom: float) -> Dictionary:
	return {"left": maxf(left, 0.0), "top": maxf(top, 0.0), "right": maxf(right, 0.0), "bottom": maxf(bottom, 0.0), "fallback": false}


static func zero() -> Dictionary:
	return from_logical(0, 0, 0, 0)


static func fallback() -> Dictionary:
	var m := from_logical(FALLBACK_MARGIN, FALLBACK_MARGIN, FALLBACK_MARGIN, FALLBACK_MARGIN)
	m["fallback"] = true
	return m


## Escala uniforme px por unidade lógica para stretch canvas_items/expand.
static func stretch_scale(window_px: Vector2, base: Vector2 = BASE_SIZE) -> float:
	if window_px.x <= 0.0 or window_px.y <= 0.0 or base.x <= 0.0 or base.y <= 0.0:
		return 1.0
	return minf(window_px.x / base.x, window_px.y / base.y)


## Converte a área segura (px, relativa à janela) em margens lógicas.
## Área inválida (vazia, fora da janela ou janela sem tamanho) => fallback.
static func from_pixels(window_px: Vector2, safe_px: Rect2, base: Vector2 = BASE_SIZE) -> Dictionary:
	if window_px.x <= 0.0 or window_px.y <= 0.0:
		return fallback()
	if safe_px.size.x <= 0.0 or safe_px.size.y <= 0.0:
		return fallback()
	var window_rect := Rect2(Vector2.ZERO, window_px)
	if not window_rect.encloses(safe_px):
		return fallback()
	var s := stretch_scale(window_px, base)
	return from_logical(
		safe_px.position.x / s,
		safe_px.position.y / s,
		(window_px.x - safe_px.end.x) / s,
		(window_px.y - safe_px.end.y) / s)


## Margens do dispositivo atual. Fora de Android devolve zero (desktop/headless).
static func from_display() -> Dictionary:
	if not OS.has_feature("android"):
		return zero()
	var window_px := Vector2(DisplayServer.window_get_size())
	var safe := Rect2(DisplayServer.get_display_safe_area())
	return from_pixels(window_px, safe)
