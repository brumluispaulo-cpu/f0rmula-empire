extends VBoxContainer
## Painel do Início (DEV-007 §4–5; separado da moldura na DEV-027A §4.2). Contrato
## dos painéis: ui/composition/area_panels.gd.
##
## - Todo dado exibido vem da consulta somente leitura `career:get_overview`
##   (nomes do catálogo, valores reais). Campeonato, próximo evento e
##   notificações aparecem como "Ainda indisponível" — nunca zero, data ou
##   alerta inventado. Não envia comandos, não tem abas nem detalhe.
## - Falha de leitura: o painel fica vazio; nada antigo aparece como atual.

signal state_changed
signal confirm_requested(texts: Dictionary, on_confirm: Callable)
signal open_area_requested(area: String, tab: String)

const Tokens := preload("res://ui/theme/ui_tokens.gd")
const ThemeFactory := preload("res://ui/theme/theme_factory.gd")
const UiCard := preload("res://ui/components/ui_card.gd")
const UiBadge := preload("res://ui/components/ui_badge.gd")
const Query := preload("res://core/contracts/query.gd")
const Result := preload("res://core/contracts/result.gd")
const H := preload("res://core/application/career/career_handlers.gd")
const Text := preload("res://ui/screens/app_text.gd")
const CatalogNames := preload("res://ui/screens/catalog_names.gd")
const Preview := preload("res://ui/screens/team_creation/identity_preview.gd")

const FUTURE_SECTIONS := ["home.championship", "home.next_event", "home.notifications"]
const FUTURE_AREAS := ["company", "people", "engineering", "garage", "market", "competition", "analysis"]

var session: RefCounted = null  # CareerSession (fachada); só consultas
var overview: Dictionary = {}


func setup(career_session: RefCounted, _names: CatalogNames) -> void:
	session = career_session
	add_theme_constant_override(&"separation", Tokens.SPACE_L)


## Relê a visão geral. Falha: limpa o painel (nada antigo como atual).
func reload() -> bool:
	_clear_body()
	overview = {}
	var q := Query.create(H.QRY_GET_OVERVIEW)
	var r: Result = session.query(q.value) if q.is_ok else q
	if not r.is_ok or typeof(r.value) != TYPE_DICTIONARY:
		return false
	overview = r.value
	_render()
	return true


func open_tab(_id: String) -> void:
	pass


## Nada aqui recebe foco: ele fica no menu lateral.
func focus_first() -> void:
	pass


func handle_back() -> bool:
	return false


func _clear_body() -> void:
	for c in get_children():
		remove_child(c)
		c.queue_free()


func _render() -> void:
	var o := overview
	var notice := UiBadge.new()
	notice.status = UiBadge.Status.NEUTRAL
	notice.text = Text.t("home.foundation")
	add_child(notice)
	add_child(_identity_card(o["team"]))
	add_child(_card("home.category", "CategoryCard", [Text.catalog_name(o["category"]),
			Text.t("home.date") % [o["date"]["season"], o["date"]["day"], o["date"]["month"]],
			Text.t("home.reputation") % [Text.tenths(o["reputation"]), Text.catalog_name(o["reputationBand"])]]))
	var inv: Dictionary = o["investor"]
	add_child(_card("home.investor", "InvestorCard", [Text.catalog_name(inv), Text.t("home.profile") % Text.catalog_name(inv, "profileName"),
			Text.t("home.capital") % Text.currency(inv["capitalCents"]),
			Text.t("home.target") % inv["targetConstructorsPosition"]]))
	var fin: Dictionary = o["finance"]
	var cash := _card("home.finance", "FinanceCard", [Text.t("home.capital_received") % Text.currency(fin["capitalReceivedCents"]),
			Text.t("home.infrastructure") % Text.currency(fin["infrastructureCostCents"])])
	cash.value_text = Text.t("home.cash") % Text.currency(fin["cashCents"])
	add_child(cash)
	var fac_lines: Array = []
	for f: Dictionary in o["facilities"]:
		fac_lines.append("%s — %s" % [Text.catalog_name(f), Text.t("home.level") % [f["level"], f["maxLevel"]]])
	add_child(_card("", "FacilitiesCard", fac_lines, Text.t("home.facilities") % fac_lines.size()))
	var ledger: Array = []
	for e: Dictionary in fin["ledger"]:
		var label := Text.catalog_name(e, "referenceName")
		if label.is_empty():  # equipe, contrato ou obrigação: vale o tipo do lançamento
			label = Text.t("economy.ledger." + e["kind"])
		ledger.append("%d. %s — %s" % [e["entry"], label, Text.currency(e["amountCents"])])
	add_child(_card("home.ledger", "LedgerCard", ledger))
	for key: String in FUTURE_SECTIONS:
		var c := _card(key, "Future_" + key.get_slice(".", 1), [Text.t("home.unavailable")])
		add_child(c)
	var future: Array = []
	for id: String in FUTURE_AREAS:
		future.append(Text.t("shell.future_line") % [Text.t("dest." + id), Text.t("dest.%s_areas" % id)])
	add_child(_card("shell.future_title", "FutureAreasCard", future))


func _identity_card(team: Dictionary) -> UiCard:
	var c := _card("home.identity", "IdentityCard", [Text.t("home.headquarters") % Text.catalog_name(team["country"]),
			Text.t("home.symbol") % Text.catalog_name(team["symbol"]), Text.t("home.livery") % Text.catalog_name(team["livery"]),
			Text.t("home.colors") % [team["primaryColor"], team["secondaryColor"]]])
	var row := HBoxContainer.new()
	row.add_theme_constant_override(&"separation", Tokens.SPACE_L)
	for spec in [[Preview.Mode.SYMBOL, team["symbol"]["geometryKey"], Vector2(72, 72)],
			[Preview.Mode.LIVERY, team["livery"]["patternKey"], Vector2(144, 72)]]:
		var p := Preview.new(spec[0], spec[2])
		p.key = spec[1]
		p.primary = Preview.color_or(team["primaryColor"], Tokens.MUTED_TEXT)
		p.secondary = Preview.color_or(team["secondaryColor"], Tokens.SURFACE_ELEVATED)
		row.add_child(p)
	c.content.add_child(row)
	return c


func _card(title_key: String, node_name: String, lines: Array, title_text: String = "") -> UiCard:
	var c := UiCard.new()
	c.name = node_name
	c.title = title_text if not title_text.is_empty() else Text.t(title_key)
	for line: String in lines:
		c.content.add_child(_label(line, ThemeFactory.LABEL_BODY))
	return c


func _label(text: String, variation: StringName) -> Label:
	var l := Label.new()
	l.theme_type_variation = variation
	l.text = text
	l.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	return l
