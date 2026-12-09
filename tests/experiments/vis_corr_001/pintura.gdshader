// VIS-CORR-001, derivado de car_paint.gdshader do VIS-LAB-002 (d7f0d55).
// Máscara PROD-004 (R/G/B = primária/secundária/terciária) no atlas de 3 faixas,
// decalques nas zonas PROD-004 e acabamento por METALLIC/ROUGHNESS/SPECULAR.
// Com use_mask = false o material vira cor única (peças car_accent).
shader_type spatial;
render_mode blend_mix, depth_draw_opaque, cull_back;

uniform bool use_mask = true;
uniform bool continuity_on = true;
// LOD comum nos dois lados de uma dobra: as derivadas do UV2 variam por face.
uniform float continuity_mip : hint_range(0.0, 10.0) = 1.0;
uniform sampler2D mask_rgb : hint_default_white, filter_linear_mipmap, repeat_disable;
uniform vec4 color_1 : source_color = vec4(0.1, 0.1, 0.1, 1.0);
uniform vec4 color_2 : source_color = vec4(0.8, 0.5, 0.2, 1.0);
uniform vec4 color_3 : source_color = vec4(0.95, 0.95, 0.95, 1.0);
uniform float metallic_value : hint_range(0.0, 1.0) = 0.0;
uniform float roughness_value : hint_range(0.0, 1.0) = 0.4;
uniform float specular_value : hint_range(0.0, 1.0) = 0.5;

// 0 = pintura; 1 = grade de verificação UV (cor por faixa); 2 = só a cor da faixa;
// 3 = branco dentro de debug_rect (espaço do atlas), preto fora (cobertura visível);
// 4 = pintura sem iluminação (cor final em EMISSION), para medir cores na tela
uniform int debug_mode = 0;
uniform vec4 debug_rect;

uniform bool decals_on = false;
// orientação da lateral direita: 2 = espelhada (correta), 3 = sem correção (controle)
uniform int right_mode = 2;
uniform sampler2D decal_number : source_color, filter_linear_mipmap, repeat_disable;
uniform sampler2D decal_symbol : source_color, filter_linear_mipmap, repeat_disable;
uniform sampler2D decal_sponsor : source_color, filter_linear_mipmap, repeat_disable;
// retângulos (u0, y0, u1, y1) no espaço da imagem do atlas; u1 <= u0 = desligado
uniform vec4 number_left;
uniform vec4 number_top;
uniform vec4 number_right;
uniform vec4 symbol_left;
uniform vec4 symbol_top;
uniform vec4 symbol_right;
uniform vec4 sponsor_left;
uniform vec4 sponsor_top;
uniform vec4 sponsor_right;
uniform vec4 sponsor_nose_left;
uniform vec4 sponsor_nose_right;

// Coordenada do decalque a partir de q (posição na zona: x ao longo de u, do
// bico para a traseira; y ao longo de v da faixa).
// Lateral esquerda: q. Lateral direita: espelha u (senão lê ao contrário).
// Topo: gira 90 graus para ler de frente para o carro, como nos conceitos
// ART-004A (topo do decalque voltado para o cockpit, esquerda do decalque no
// lado direito do carro).
vec2 decal_coord(vec2 q, int mode) {
	if (mode == 1) {
		return vec2(1.0 - q.y, 1.0 - q.x);
	}
	if (mode == 2) {
		return vec2(1.0 - q.x, q.y);
	}
	return q;
}

// Parte linear de decal_coord, para os gradientes de textura.
vec2 decal_grad(vec2 g, int mode) {
	if (mode == 1) {
		return vec2(-g.y, -g.x);
	}
	if (mode == 2) {
		return vec2(-g.x, g.y);
	}
	return g;
}

vec4 decal(sampler2D tex, vec2 uv, vec2 duv_dx, vec2 duv_dy, vec4 r, int mode) {
	vec2 ext = r.zw - r.xy;
	if (ext.x <= 0.0 || ext.y <= 0.0) {
		return vec4(0.0);
	}
	vec2 q = (uv - r.xy) / ext;
	if (q.x < 0.0 || q.y < 0.0 || q.x > 1.0 || q.y > 1.0) {
		return vec4(0.0);
	}
	return textureGrad(tex, decal_coord(q, mode), decal_grad(duv_dx / ext, mode), decal_grad(duv_dy / ext, mode));
}

vec3 weights(vec3 mask) {
	float sum = dot(mask, vec3(1.0));
	return sum > 1e-4 ? mask / sum : vec3(1.0, 0.0, 0.0);
}

vec3 over(vec3 base, vec4 d) {
	return mix(base, d.rgb, d.a);
}

void fragment() {
	vec2 uv = UV;
	vec2 dx = dFdx(uv);
	vec2 dy = dFdy(uv);
	vec3 col;
	if (use_mask) {
		vec3 m = weights(textureGrad(mask_rgb, uv, dx, dy).rgb);
		if (continuity_on && COLOR.r > 0.0) {
			vec3 shared = weights(textureLod(mask_rgb, UV2, continuity_mip).rgb);
			m = mix(m, shared, smoothstep(0.0, 1.0, COLOR.r));
		}
		col = m.r * color_1.rgb + m.g * color_2.rgb + m.b * color_3.rgb;
	} else {
		col = color_1.rgb;
	}
	if (use_mask && decals_on && (!continuity_on || COLOR.g > 0.5)) {
		float band = floor(clamp(uv.y, 0.0, 0.9999) * 3.0);
		if (band < 0.5) {
			col = over(col, decal(decal_sponsor, uv, dx, dy, sponsor_left, 0));
			col = over(col, decal(decal_sponsor, uv, dx, dy, sponsor_nose_left, 0));
			col = over(col, decal(decal_symbol, uv, dx, dy, symbol_left, 0));
			col = over(col, decal(decal_number, uv, dx, dy, number_left, 0));
		} else if (band < 1.5) {
			col = over(col, decal(decal_sponsor, uv, dx, dy, sponsor_top, 1));
			col = over(col, decal(decal_symbol, uv, dx, dy, symbol_top, 1));
			col = over(col, decal(decal_number, uv, dx, dy, number_top, 1));
		} else {
			int rm = right_mode == 3 ? 0 : 2;
			col = over(col, decal(decal_sponsor, uv, dx, dy, sponsor_right, rm));
			col = over(col, decal(decal_sponsor, uv, dx, dy, sponsor_nose_right, rm));
			col = over(col, decal(decal_symbol, uv, dx, dy, symbol_right, rm));
			col = over(col, decal(decal_number, uv, dx, dy, number_right, rm));
		}
	}
	if ((debug_mode == 1 || debug_mode == 2) && use_mask) {
		float band = floor(clamp(uv.y, 0.0, 0.9999) * 3.0);
		vec3 tint = band < 0.5 ? vec3(0.9, 0.25, 0.2) : (band < 1.5 ? vec3(0.25, 0.8, 0.3) : vec3(0.25, 0.4, 0.95));
		if (debug_mode == 1) {
			vec2 g = fract(vec2(uv.x * 20.0, uv.y * 60.0));
			float checker = (g.x < 0.5) != (g.y < 0.5) ? 1.0 : 0.55;
			float line = (min(g.x, 1.0 - g.x) < 0.04 || min(g.y, 1.0 - g.y) < 0.04) ? 0.15 : 1.0;
			col = tint * checker * line;
		} else {
			col = tint;
		}
	}
	if (debug_mode == 3) {
		bool inside = use_mask && uv.x >= debug_rect.x && uv.x <= debug_rect.z && uv.y >= debug_rect.y && uv.y <= debug_rect.w;
		ALBEDO = vec3(0.0);
		EMISSION = inside ? vec3(4.0) : vec3(0.0);
		METALLIC = 0.0;
		ROUGHNESS = 1.0;
		SPECULAR = 0.0;
	} else if (debug_mode == 4) {
		ALBEDO = vec3(0.0);
		EMISSION = col;
		METALLIC = 0.0;
		ROUGHNESS = 1.0;
		SPECULAR = 0.0;
	} else {
		ALBEDO = col;
		METALLIC = metallic_value;
		ROUGHNESS = roughness_value;
		SPECULAR = specular_value;
	}
}
