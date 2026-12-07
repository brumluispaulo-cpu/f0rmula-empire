extends RefCounted
## DEV-003 T08 — texto e idioma: 3 perfis × pt-BR/en demonstrativos (inglês com
## expansão ~30–50%), acentos, strings longas; sem sobreposição/corte de ações;
## troca de perfil sem reconstruir estado (componente mantém identidade e dados).

const Tokens := preload("res://ui/theme/ui_tokens.gd")
const ThemeFactory := preload("res://ui/theme/theme_factory.gd")
const Harness := preload("res://tests/support/ui_harness.gd")
const Responsive := preload("res://tests/integration/test_dev003_t07_responsive.gd")
const Data := preload("res://tests/fixtures/ui_preview/ui_preview_data.gd")
const UiField := preload("res://ui/components/ui_field.gd")
const UiButton := preload("res://ui/components/ui_button.gd")
const PREVIEW := "res://tests/fixtures/ui_preview/ui_preview.tscn"


func _strings(v: Variant, out: PackedStringArray) -> void:
	match typeof(v):
		TYPE_STRING:
			out.append(v)
		TYPE_ARRAY:
			for x in v:
				_strings(x, out)
		TYPE_DICTIONARY:
			for k in v:
				_strings(v[k], out)


func test_demo_english_is_expanded(t) -> void:
	var pt := PackedStringArray()
	var en := PackedStringArray()
	_strings(Data.TEXT["pt"], pt)
	_strings(Data.TEXT["en"], en)
	var lp := "".join(pt).length()
	var le := "".join(en).length()
	t.is_true(float(le) / float(lp) >= 1.15, "inglês demonstrativo mais longo no total (%.0f%%)" % (100.0 * le / lp))
	# Mesma chave nos dois idiomas: várias com expansão >= 30%.
	var expanded: PackedStringArray = []
	for k: String in Data.TEXT["pt"]:
		var a: Variant = Data.TEXT["pt"][k]
		var b: Variant = Data.TEXT["en"][k]
		if typeof(a) == TYPE_STRING and a.length() > 0 and float(b.length()) / float(a.length()) >= 1.3:
			expanded.append(k)
	t.is_true(expanded.size() >= 5, "chaves com expansão >= 30%%: %s" % ", ".join(expanded))


func test_font_has_portuguese_glyphs(t) -> void:
	var font := ThemeDB.fallback_font
	var missing := ""
	for ch in "ÁÀÂÃÉÊÍÓÔÕÚÇáàâãéêíóôõúüç—·":
		if not font.has_char(ch.unicode_at(0)):
			missing += ch
	t.eq(missing, "", "fonte padrão tem os glifos de pt-BR usados")


func test_profiles_and_languages_matrix(t) -> void:
	var sizes := [Vector2i(1280, 720), Vector2i(1600, 720), Vector2i(960, 540)]
	for lang in ["pt", "en"]:
		for profile in [Tokens.Profile.SMALL, Tokens.Profile.NORMAL, Tokens.Profile.LARGE]:
			for size in sizes:
				var h = Harness.create(size)
				var p: Control = load(PREVIEW).instantiate()
				h.host.add_child(p)  # _ready lê argumentos; idioma/perfil definidos depois
				p.lang = lang
				p.profile = profile
				ThemeFactory.apply_profile(p, profile)
				p._build()
				await h.settle(8)
				var label := "%s/%s/%s" % [lang, Tokens.PROFILE_IDS[profile], size]
				var title: Label = p.shell.header.get_child(0)
				t.eq(title.text, Data.TEXT[lang]["title"], "%s: textos no idioma demonstrativo" % label)
				t.eq(ThemeFactory.profile_of(p.shell.content), profile, "%s: perfil aplicado" % label)
				Responsive.check_layout(t, p, size, label)
				var nav: Array = p.shell.navigation.get_child(0).items()
				var item = nav[0]
				t.eq(item.accessibility_name, item.full_label, "%s: nome acessível completo" % label)
				if p.shell.is_compact():
					t.eq(item.caption.text, item.short_label, "%s: rótulo curto visível no compacto" % label)
					t.is_true(Harness.contains(Harness.rect(item), Harness.rect(item.caption)), "%s: rótulo curto contido" % label)
				h.dispose()


func test_profile_change_keeps_component_state(t) -> void:
	var h = Harness.create(Vector2i(800, 400))
	var f := UiField.new()
	f.set_anchors_and_offsets_preset(Control.PRESET_TOP_WIDE)
	f.label_text = "Campo"
	h.host.add_child(f)
	var b := UiButton.new()
	b.text = "Ação"
	b.disabled = true
	b.disabled_reason = "motivo"
	h.host.add_child(b)
	await h.settle()
	f.set_text("valor digitado")
	f.set_error("erro")
	var field_id := f.get_instance_id()
	var input_id := f.input.get_instance_id()
	for p in [Tokens.Profile.LARGE, Tokens.Profile.SMALL, Tokens.Profile.NORMAL]:
		h.set_profile(p)
		await h.settle(3)
		t.eq(f.text(), "valor digitado", "texto preservado (%s)" % Tokens.PROFILE_IDS[p])
		t.eq(f.error(), "erro", "erro preservado (%s)" % Tokens.PROFILE_IDS[p])
		t.is_true(b.disabled and b.is_reason_visible(), "estado do botão preservado (%s)" % Tokens.PROFILE_IDS[p])
	t.eq(f.get_instance_id(), field_id, "mesmo componente (não reconstruído)")
	t.eq(f.input.get_instance_id(), input_id, "mesma entrada (não reconstruída)")
	h.dispose()
