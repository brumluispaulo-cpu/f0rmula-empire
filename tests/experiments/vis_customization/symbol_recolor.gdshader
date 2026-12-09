// VIS-LAB-001 (experimental) — símbolo de equipe com uma ou duas cores.
// Máscara PROD-003: R = primary, G = secondary, A = cobertura (alfa reto).
// Oráculo de CPU: vis_recolor.gd, symbol_texel().
shader_type canvas_item;

uniform vec4 primary_color : source_color = vec4(1.0);
uniform vec4 secondary_color : source_color = vec4(1.0, 0.0, 0.0, 1.0);
uniform bool two_color = true;

void fragment() {
	vec4 m = texture(TEXTURE, UV);
	float w = m.r + m.g;
	vec3 rgb = primary_color.rgb;
	if (two_color && w > 0.0) {
		rgb = (primary_color.rgb * m.r + secondary_color.rgb * m.g) / w;
	}
	COLOR = vec4(rgb, m.a);
}
