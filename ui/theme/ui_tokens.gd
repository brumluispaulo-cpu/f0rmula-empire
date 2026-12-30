extends RefCounted
## Tokens visuais centralizados do Fórmula 1000 (DEV-003 / UI01).
## Paleta normativa 027.03: as seis cores abaixo são exatas e não podem ser
## substituídas. Os tokens auxiliares são decisões técnicas de apresentação
## (DEV-003 §3), não cores normativas novas. Nenhum componente define cor,
## tamanho de fonte ou espaçamento literal: tudo vem daqui ou do Theme gerado
## por theme_factory.gd. Ver docs/SISTEMA-VISUAL.md.

# --- Paleta normativa (027.03) ---
const BACKGROUND := Color("#111827")
const SURFACE := Color("#1F2937")
const ACCENT := Color("#2563EB")
const TEXT := Color("#E2E8F0")
const POSITIVE := Color("#16A34A")
const CRITICAL := Color("#DC2626")

# --- Auxiliares de apresentação (decisão técnica delegada, DEV-003 §3) ---
const SURFACE_ELEVATED := Color("#273449")
const BORDER := Color("#64748B")
const MUTED_TEXT := Color("#94A3B8")
const ON_ACCENT := Color("#FFFFFF")
const POSITIVE_TEXT := Color("#86EFAC")
const CRITICAL_TEXT := Color("#FCA5A5")
const WARNING := Color("#FBBF24")
const FOCUS := Color("#93C5FD")

# Variações de estado derivadas por mistura fixa (não são cores novas de marca).
const ACCENT_HOVER := Color("#1D4ED8")
const ACCENT_PRESSED := Color("#1E40AF")
const CRITICAL_HOVER := Color("#B91C1C")
const CRITICAL_PRESSED := Color("#991B1B")
const SURFACE_HOVER := Color("#334155")
## Selo da categoria (VISUAL-020 §3.3): só nele e sempre com o nome escrito.
const CATEGORY_COLORS := {
	"category:f3000": Color("#B68A5F"),  # Empire Bronze
	"category:f2000": Color("#B8C5D8"),  # Empire Silver
	"category:f1000": Color("#D6B75B"),  # Empire Gold
}
const DISABLED_BG := Color("#1F2937")
const DISABLED_TEXT := Color("#94A3B8")
const OVERLAY_DIM := Color(0.0, 0.0, 0.0, 0.6)
## Opacidade de elementos sem dado/inválidos (ex.: barra de progresso vazia).
const INACTIVE_ALPHA := 0.35

# --- Espaçamento (unidades lógicas no viewport base) ---
const SPACE_XS := 4
const SPACE_S := 8
const SPACE_M := 12
const SPACE_L := 16
const SPACE_XL := 24
const SPACE_XXL := 32

const RADIUS := 8
const BORDER_WIDTH := 1
const FOCUS_WIDTH := 2
const SCROLLBAR_THICKNESS := 12
## UX-UI-04: barra vertical da rolagem de conteúdo das telas (shell). A área de
## toque tem pelo menos 48 dp reais: o shell converte pela densidade lógica
## (Android: densityDpi; 1 dp = dpi/160 px) e pela escala efetiva da árvore
## (ui_responsive_shell.gd, `touch_bar_width_for`). SCROLLBAR_TOUCH_WIDTH é o
## piso em unidades locais (alvo secundário). O visual (16) é independente da
## área de toque, mais largo que a barra comum (12) e centrado nela.
const SCROLLBAR_TOUCH_WIDTH := TOUCH_TARGET_SECONDARY
const SCROLLBAR_TOUCH_VISUAL := 16
const TOUCH_TARGET_DP := 48
const ANDROID_BASELINE_DPI := 160
## Indicador de ordenação da tabela (espaço próprio reservado no cabeçalho).
const TABLE_SORT_ICON := 16

# --- Alvos de toque (unidades lógicas; meta física ~48 dp aferida no DEV-010) ---
const TOUCH_TARGET_PRIMARY := 64
const TOUCH_TARGET_SECONDARY := 48

# --- Layout responsivo (DEV-003 §4; limiar técnico ajustável) ---
const WIDE_MIN_WIDTH := 1440
const WIDE_MIN_HEIGHT := 640
const NAV_WIDTH_WIDE := 232
const NAV_WIDTH_COMPACT := 80
const CARD_MIN_WIDTH := 320

# --- Tipografia (unidades de fonte Godot no viewport base) ---
enum Role { TITLE, SECTION, BODY, AUX, VALUE }
const BASE_FONT_SIZES := {
	Role.TITLE: 30,
	Role.SECTION: 24,
	Role.BODY: 20,
	Role.AUX: 16,
	Role.VALUE: 28,
}
const MIN_FONT_SIZE := 14

# --- Perfis de texto (028.22: pequeno, normal, grande) ---
enum Profile { SMALL, NORMAL, LARGE }
const DEFAULT_PROFILE := Profile.NORMAL
const PROFILE_SCALE := {
	Profile.SMALL: 0.9,
	Profile.NORMAL: 1.0,
	Profile.LARGE: 1.2,
}
const PROFILE_IDS := {
	Profile.SMALL: "small",
	Profile.NORMAL: "normal",
	Profile.LARGE: "large",
}


static func is_valid_profile(profile: Variant) -> bool:
	return typeof(profile) == TYPE_INT and PROFILE_SCALE.has(profile)


## Tamanho de fonte inteiro para o papel e perfil; nunca abaixo de MIN_FONT_SIZE.
static func font_size(role: Role, profile: Profile) -> int:
	var scaled := roundi(float(BASE_FONT_SIZES[role]) * float(PROFILE_SCALE[profile]))
	return maxi(scaled, MIN_FONT_SIZE)


## Espaçamento escalado pelo perfil (altura/padding acompanham o texto).
static func spacing(base: int, profile: Profile) -> int:
	return maxi(roundi(float(base) * float(PROFILE_SCALE[profile])), 1)


## Luminância relativa sRGB (WCAG 2.x).
static func relative_luminance(c: Color) -> float:
	return 0.2126 * _linear(c.r) + 0.7152 * _linear(c.g) + 0.0722 * _linear(c.b)


## Razão de contraste WCAG entre duas cores opacas: (L1 + 0,05) / (L2 + 0,05).
static func contrast_ratio(a: Color, b: Color) -> float:
	var la := relative_luminance(a)
	var lb := relative_luminance(b)
	return (maxf(la, lb) + 0.05) / (minf(la, lb) + 0.05)


static func _linear(channel: float) -> float:
	if channel <= 0.03928:
		return channel / 12.92
	return pow((channel + 0.055) / 1.055, 2.4)
