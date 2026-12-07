extends GridContainer
## Grade responsiva de cards (DEV-003 §4): 1 a 3 colunas conforme a largura
## disponível, sem recortar conteúdo. Coluna = floor(largura / CARD_MIN_WIDTH),
## limitada a [1, MAX_COLUMNS]. Recalcula só quando o tamanho muda.

const Tokens := preload("res://ui/theme/ui_tokens.gd")

const MAX_COLUMNS := 3


func _init() -> void:
	columns = 1
	size_flags_horizontal = Control.SIZE_EXPAND_FILL
	add_theme_constant_override(&"h_separation", Tokens.SPACE_L)
	add_theme_constant_override(&"v_separation", Tokens.SPACE_L)
	resized.connect(_update_columns)


static func columns_for(width: float) -> int:
	if width <= 0.0:
		return 1
	var gap := float(Tokens.SPACE_L)
	var n := int(floor((width + gap) / (float(Tokens.CARD_MIN_WIDTH) + gap)))
	return clampi(n, 1, MAX_COLUMNS)


func _update_columns() -> void:
	var n := columns_for(size.x)
	if n != columns:
		columns = n
