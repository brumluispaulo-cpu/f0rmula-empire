// VIS-LAB-001 (experimental) — pintura de três cores em malha 3D com
// acabamento fosco, brilhante ou metálico (PBR do renderizador
// Compatibility). Máscara de dados (sem conversão sRGB); cores com
// source_color (convertidas para linear pelo motor).
shader_type spatial;

uniform sampler2D livery_mask : filter_linear_mipmap, repeat_enable;
uniform vec4 color_1 : source_color = vec4(0.9, 0.1, 0.1, 1.0);
uniform vec4 color_2 : source_color = vec4(1.0);
uniform vec4 color_3 : source_color = vec4(0.1, 0.1, 0.2, 1.0);
uniform vec4 carbon : source_color = vec4(0.10, 0.10, 0.11, 1.0);

uniform bool show_symbol = false;
uniform sampler2D symbol_mask : filter_linear_mipmap, repeat_disable;
uniform vec4 symbol_primary : source_color = vec4(1.0);
uniform vec4 symbol_secondary : source_color = vec4(0.0, 0.0, 0.0, 1.0);
uniform bool symbol_two_color = true;
uniform vec4 symbol_rect = vec4(0.38, 0.30, 0.24, 0.40);

uniform bool show_number = false;
uniform sampler2D number_mask : filter_linear_mipmap, repeat_disable;
uniform vec4 number_color : source_color = vec4(1.0);
uniform vec4 number_rect = vec4(0.62, 0.35, 0.16, 0.30);

uniform float metallic_value : hint_range(0.0, 1.0) = 0.0;
uniform float roughness_value : hint_range(0.0, 1.0) = 0.9;
uniform float specular_value : hint_range(0.0, 1.0) = 0.2;

void fragment() {
	vec4 m = texture(livery_mask, UV);
	float w = m.r + m.g + m.b;
	vec3 rgb = carbon.rgb;
	if (w > 0.0) {
		rgb = (color_1.rgb * m.r + color_2.rgb * m.g + color_3.rgb * m.b) / w;
	}
	if (show_symbol) {
		vec2 s = (UV - symbol_rect.xy) / symbol_rect.zw;
		if (s.x >= 0.0 && s.x <= 1.0 && s.y >= 0.0 && s.y <= 1.0) {
			vec4 sm = texture(symbol_mask, s);
			float sw = sm.r + sm.g;
			vec3 c = symbol_primary.rgb;
			if (symbol_two_color && sw > 0.0) {
				c = (symbol_primary.rgb * sm.r + symbol_secondary.rgb * sm.g) / sw;
			}
			rgb = mix(rgb, c, sm.a);
		}
	}
	if (show_number) {
		vec2 n = (UV - number_rect.xy) / number_rect.zw;
		if (n.x >= 0.0 && n.x <= 1.0 && n.y >= 0.0 && n.y <= 1.0) {
			rgb = mix(rgb, number_color.rgb, texture(number_mask, n).a);
		}
	}
	ALBEDO = rgb;
	METALLIC = metallic_value;
	ROUGHNESS = roughness_value;
	SPECULAR = specular_value;
}
