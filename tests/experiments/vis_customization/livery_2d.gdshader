// VIS-LAB-001 (experimental) — pintura de três cores no ícone 2D do carro,
// com símbolo e número aplicados como decalques. A silhueta (alfa) vem só da
// máscara da pintura: os decalques nunca a ampliam.
// Oráculo de CPU: vis_recolor.gd, livery_texel() e over().
shader_type canvas_item;

uniform vec4 color_1 : source_color = vec4(0.9, 0.1, 0.1, 1.0);
uniform vec4 color_2 : source_color = vec4(1.0);
uniform vec4 color_3 : source_color = vec4(0.1, 0.1, 0.2, 1.0);
uniform vec4 carbon : source_color = vec4(0.10, 0.10, 0.11, 1.0);

uniform bool show_symbol = false;
uniform sampler2D symbol_mask : filter_linear, repeat_disable;
uniform vec4 symbol_primary : source_color = vec4(1.0);
uniform vec4 symbol_secondary : source_color = vec4(0.0, 0.0, 0.0, 1.0);
uniform bool symbol_two_color = true;
uniform vec4 symbol_rect = vec4(0.30, 0.52, 0.40, 0.27);

uniform bool show_number = false;
uniform sampler2D number_mask : filter_linear, repeat_disable;
uniform vec4 number_color : source_color = vec4(1.0);
uniform vec4 number_rect = vec4(0.40, 0.20, 0.20, 0.10);

vec3 decal(vec3 base, vec2 uv) {
	vec3 rgb = base;
	if (show_symbol) {
		vec2 s = (uv - symbol_rect.xy) / symbol_rect.zw;
		if (s.x >= 0.0 && s.x <= 1.0 && s.y >= 0.0 && s.y <= 1.0) {
			vec4 sm = texture(symbol_mask, s);
			float w = sm.r + sm.g;
			vec3 c = symbol_primary.rgb;
			if (symbol_two_color && w > 0.0) {
				c = (symbol_primary.rgb * sm.r + symbol_secondary.rgb * sm.g) / w;
			}
			rgb = mix(rgb, c, sm.a);
		}
	}
	if (show_number) {
		vec2 n = (uv - number_rect.xy) / number_rect.zw;
		if (n.x >= 0.0 && n.x <= 1.0 && n.y >= 0.0 && n.y <= 1.0) {
			rgb = mix(rgb, number_color.rgb, texture(number_mask, n).a);
		}
	}
	return rgb;
}

void fragment() {
	vec4 m = texture(TEXTURE, UV);
	float w = m.r + m.g + m.b;
	vec3 rgb = carbon.rgb;
	if (w > 0.0) {
		rgb = (color_1.rgb * m.r + color_2.rgb * m.g + color_3.rgb * m.b) / w;
		rgb = decal(rgb, UV);
	}
	COLOR = vec4(rgb, m.a);
}
