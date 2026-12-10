// VIS-LAB-003 — pintura EXPERIMENTAL dos carros em pista (renderizador Compatibility).
// Derivado do car_paint.gdshader do VIS-LAB-002 (o original não foi alterado).
// Um único material por categoria e superfície serve todos os carros: o que muda
// por carro vem de um vec4 (pintura, número, símbolo, linha da paleta), lido de
// uma de três fontes conforme a estratégia de desenho:
//   data_source 0 = uniform do material (um material por carro, estratégia ingênua)
//   data_source 1 = instance uniform (MeshInstance3D com material compartilhado)
//   data_source 2 = INSTANCE_CUSTOM (MultiMesh: todos os carros numa chamada)
// Máscaras PROD-004 num Texture2DArray (camada = pintura), símbolos PROD-003 num
// Texture2DArray (camada = equipe) e algarismos 0–9 numa faixa única.
shader_type spatial;
render_mode blend_mix, depth_draw_opaque, cull_back;

uniform int data_source = 0;
uniform vec4 car_data_mat = vec4(0.0, 1.0, 0.0, 0.0);
instance uniform vec4 car_data = vec4(0.0, 1.0, 0.0, 0.0);

uniform bool use_mask = true;  // false = peça de cor única (car_accent: cor 2)
uniform sampler2DArray livery_masks : hint_default_white, filter_linear_mipmap, repeat_disable;
// paleta: linha = equipe; colunas 0–2 = cores sRGB 1–3; coluna 3 = metallic, roughness, specular
uniform sampler2D palette : filter_nearest, repeat_disable;
uniform sampler2D digits : source_color, filter_linear_mipmap, repeat_disable;
uniform sampler2DArray symbols : filter_linear_mipmap, repeat_disable;

// retângulos (u0, y0, u1, y1) no espaço da imagem do atlas; u1 <= u0 = desligado
uniform vec4 number_left;
uniform vec4 number_top;
uniform vec4 number_right;
uniform vec4 symbol_left;
uniform vec4 symbol_top;
uniform vec4 symbol_right;

// 0 = normal; 1 = cor 1 da paleta sem luz (confere o roteamento por carro);
// 2 = normal tingido por lod_tint (visualização de LOD)
uniform int debug_mode = 0;
uniform vec4 lod_tint : source_color = vec4(1.0);

varying flat vec4 v_data;

vec3 srgb_to_linear(vec3 c) {
	return mix(c / 12.92, pow((c + 0.055) / 1.055, vec3(2.4)), step(vec3(0.04045), c));
}

void vertex() {
	if (data_source == 2) {
		v_data = INSTANCE_CUSTOM;
	} else if (data_source == 1) {
		v_data = car_data;
	} else {
		v_data = car_data_mat;
	}
}

// Mesmas convenções do VIS-LAB-002: lateral esquerda = q; topo girado para ler
// de frente para o carro; lateral direita espelhada em u.
vec2 decal_coord(vec2 q, int mode) {
	if (mode == 1) {
		return vec2(1.0 - q.y, 1.0 - q.x);
	}
	if (mode == 2) {
		return vec2(1.0 - q.x, q.y);
	}
	return q;
}

vec2 decal_grad(vec2 g, int mode) {
	if (mode == 1) {
		return vec2(-g.y, -g.x);
	}
	if (mode == 2) {
		return vec2(-g.x, g.y);
	}
	return g;
}

// Número de 1 ou 2 algarismos composto a partir da faixa 0–9 (células 128 x 192).
vec4 number_decal(vec2 uv, vec2 dx, vec2 dy, vec4 r, int mode, int number) {
	vec2 ext = r.zw - r.xy;
	if (ext.x <= 0.0 || ext.y <= 0.0) {
		return vec4(0.0);
	}
	vec2 q = (uv - r.xy) / ext;
	if (q.x < 0.0 || q.y < 0.0 || q.x > 1.0 || q.y > 1.0) {
		return vec4(0.0);
	}
	vec2 c = decal_coord(q, mode);
	vec2 gx = decal_grad(dx / ext, mode);
	vec2 gy = decal_grad(dy / ext, mode);
	int digit;
	float lx;
	if (number >= 10) {
		digit = c.x < 0.5 ? (number / 10) % 10 : number % 10;
		lx = fract(c.x * 2.0);
	} else {
		if (c.x < 0.25 || c.x > 0.75) {
			return vec4(0.0);
		}
		digit = number;
		lx = (c.x - 0.25) * 2.0;
	}
	vec2 g_uv = vec2((float(digit) + lx) / 10.0, c.y);
	vec2 k = vec2(2.0 / 10.0, 1.0);
	return textureGrad(digits, g_uv, gx * k, gy * k);
}

// Símbolo PROD-003: R = peso da cor primária, G = secundária, A = cobertura.
vec4 symbol_decal(vec2 uv, vec2 dx, vec2 dy, vec4 r, int mode, float layer, vec3 prim, vec3 sec) {
	vec2 ext = r.zw - r.xy;
	if (ext.x <= 0.0 || ext.y <= 0.0) {
		return vec4(0.0);
	}
	vec2 q = (uv - r.xy) / ext;
	if (q.x < 0.0 || q.y < 0.0 || q.x > 1.0 || q.y > 1.0) {
		return vec4(0.0);
	}
	vec2 c = decal_coord(q, mode);
	vec4 m = textureGrad(symbols, vec3(c, layer), decal_grad(dx / ext, mode), decal_grad(dy / ext, mode));
	float w = max(m.r + m.g, 1e-4);
	return vec4((m.r * prim + m.g * sec) / w, m.a);
}

vec3 over(vec3 base, vec4 d) {
	return mix(base, d.rgb, d.a);
}

void fragment() {
	int row = int(v_data.w + 0.5);
	vec3 c1 = srgb_to_linear(texelFetch(palette, ivec2(0, row), 0).rgb);
	vec3 c2 = srgb_to_linear(texelFetch(palette, ivec2(1, row), 0).rgb);
	vec3 c3 = srgb_to_linear(texelFetch(palette, ivec2(2, row), 0).rgb);
	vec3 fin = texelFetch(palette, ivec2(3, row), 0).rgb;
	vec3 col;
	if (use_mask) {
		vec3 m = texture(livery_masks, vec3(UV, v_data.x)).rgb;
		float s = max(m.r + m.g + m.b, 1e-4);
		col = (m.r * c1 + m.g * c2 + m.b * c3) / s;
		vec2 dx = dFdx(UV);
		vec2 dy = dFdy(UV);
		int number = int(v_data.y + 0.5);
		float band = floor(clamp(UV.y, 0.0, 0.9999) * 3.0);
		if (band < 0.5) {
			col = over(col, symbol_decal(UV, dx, dy, symbol_left, 0, v_data.z, c3, c2));
			col = over(col, number_decal(UV, dx, dy, number_left, 0, number));
		} else if (band < 1.5) {
			col = over(col, symbol_decal(UV, dx, dy, symbol_top, 1, v_data.z, c3, c2));
			col = over(col, number_decal(UV, dx, dy, number_top, 1, number));
		} else {
			col = over(col, symbol_decal(UV, dx, dy, symbol_right, 2, v_data.z, c3, c2));
			col = over(col, number_decal(UV, dx, dy, number_right, 2, number));
		}
	} else {
		col = c2;
	}
	if (debug_mode == 1) {
		ALBEDO = vec3(0.0);
		EMISSION = c1;
		METALLIC = 0.0;
		ROUGHNESS = 1.0;
		SPECULAR = 0.0;
	} else {
		ALBEDO = debug_mode == 2 ? col * lod_tint.rgb : col;
		METALLIC = fin.r;
		ROUGHNESS = fin.g;
		SPECULAR = fin.b;
	}
}
