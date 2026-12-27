extends VBoxContainer
## Painel do Início (DEV-007 §4–5; DEV-030A §4.6): abas Painel e Notificações.
## Contrato dos painéis: ui/composition/area_panels.gd.
##
## - Uma leitura só, por consultas, serve às duas abas; trocar de aba não relê. Não
##   envia comandos nem tem detalhe.
## - Falha de leitura: o painel fica vazio; nada antigo aparece como atual.
## - `last_advance` e `version_of` são entregues pela moldura antes de `reload()`.

signal state_changed
signal confirm_requested(texts: Dictionary, on_confirm: Callable)
signal open_area_requested(area: String, tab: String, item_id: String)

const Tokens := preload("res://ui/theme/ui_tokens.gd")
const ThemeFactory := preload("res://ui/theme/theme_factory.gd")
const CardGrid := preload("res://ui/layout/ui_card_grid.gd")
const UiCard := preload("res://ui/components/ui_card.gd")
const UiBadge := preload("res://ui/components/ui_badge.gd")
const UiButton := preload("res://ui/components/ui_button.gd")
const Query := preload("res://core/contracts/query.gd")
const Result := preload("res://core/contracts/result.gd")
const H := preload("res://core/application/career/career_handlers.gd")
const PendingItems := preload("res://core/application/notices/pending_items.gd")
const SeasonNotice := preload("res://core/application/time/season_notice.gd")
const Text := preload("res://ui/screens/app_text.gd")
const CatalogNames := preload("res://ui/screens/catalog_names.gd")
const Preview := preload("res://ui/screens/team_creation/identity_preview.gd")
const View := preload("res://ui/screens/manager_home/notifications_view.gd")

const TAB_PANEL := "panel"
const TAB_NOTIFICATIONS := "notifications"
const MAX_PENDING := 3
const MAX_MOVEMENTS := 5
const MAX_DUE_DATES := 3
const QUERIES := {"overview": H.QRY_GET_OVERVIEW, "balance": "economy:balance", "obligations": "economy:obligations"}

var session: RefCounted = null  # CareerSession (fachada); só consultas
var last_advance: Dictionary = {}
var version_of: Callable = func(_area: String, _tab: String) -> String: return ""
## Leitura atual, ou vazio: QUERIES, `notices` (PendingItems.read) e `pending`.
var data: Dictionary = {}
var _names: CatalogNames
var _tab := TAB_PANEL


func setup(career_session: RefCounted, names: CatalogNames) -> void:
	session = career_session
	_names = names
	add_theme_constant_override(&"separation", Tokens.SPACE_L)


## Relê tudo. Falha em qualquer consulta: limpa o painel (nada antigo como atual).
func reload() -> bool:
	data = {}
	var read := {}
	for key: String in QUERIES:
		var q := Query.create(QUERIES[key])
		var r: Result = session.query(q.value) if q.is_ok else q
		if not r.is_ok or typeof(r.value) == TYPE_NIL:
			_render()
			return false
		read[key] = r.value
	var notices := PendingItems.read(session)
	if notices.is_ok:
		read["notices"] = notices.value
		read["pending"] = PendingItems.list(notices.value)
		data = read
	_render()
	return notices.is_ok


func open_tab(id: String) -> void:
	_tab = id
	_render()


## O Início não tem itens: o atalho leva ao começo da aba.
func open_item(item_id: String) -> bool:
	if not item_id.is_empty():
		push_error("Destino desconhecido no Início: %s" % item_id)
	return true


func tab_counts() -> Dictionary:
	return {} if data.is_empty() else {TAB_NOTIFICATIONS: data["pending"].size()}


## O primeiro botão ou linha à vista; sem nenhum, o foco fica onde está.
func focus_first() -> void:
	var queue: Array[Node] = [self]
	while not queue.is_empty():
		var node: Node = queue.pop_front()
		if node is Button and (node as Button).focus_mode == Control.FOCUS_ALL:
			(node as Button).grab_focus()
			return
		var next := node.get_children()
		next.append_array(queue)
		queue = next


func handle_back() -> bool:
	return false


func _render() -> void:
	for c in get_children():
		remove_child(c)
		c.queue_free()
	if data.is_empty():
		return
	if _tab == TAB_NOTIFICATIONS:
		var view := View.new(last_advance, data["pending"], _names, version_of)
		view.shortcut.connect(open_area_requested.emit)
		add_child(view)
		return
	# Linha curta e junta, para caixa e teto caberem na primeira dobra.
	add_theme_constant_override(&"separation", Tokens.SPACE_S if data["pending"].is_empty() else Tokens.SPACE_L)
	_add_notice()
	var grid := CardGrid.new()
	if not last_advance.is_empty():
		grid.add_child(_advance_card())
	if data["pending"].is_empty():
		add_child(View.label_of(Text.t("home.no_pending"), ThemeFactory.LABEL_AUX))
	else:
		grid.add_child(_pending_card())
	for card: UiCard in [_balance_card(), _cap_card(), _due_card(), _movements_card(), _team_card()]:
		grid.add_child(card)
	add_child(grid)
	add_child(View.label_of(Text.t("home.future"), ThemeFactory.LABEL_AUX))


# --- Blocos --------------------------------------------------------------------

## Aviso fixo (§4.9): carreira encerrada, crise ou alerta, e 31/12.
func _add_notice() -> void:
	var now: Dictionary = data["notices"]["now"]
	var late: Dictionary = data["notices"]["delinquency"]
	var ended: bool = late["endedAt"] != null
	if ended:
		var first: Dictionary = late["overdue"][0]
		_notice(UiBadge.Status.CRITICAL, Text.t("home.notice_ended") % [Text.date_short(late["endedAt"]), Text.t("economy.ledger." + first["kind"]),
				Text.currency(first["amountCents"]), Text.date_short(first["dueAt"])])
	elif late["stage"] != null:
		var pending: Dictionary = data["pending"].filter(func(p: Dictionary) -> bool: return p["id"] == "debt")[0]["args"]
		match late["stage"]:
			"alert":
				_notice(UiBadge.Status.WARNING, Text.t("home.notice_alert") % [View.days_text(late["days"]), View.days_text(pending["daysLeft"])])
			"crisis":
				_notice(UiBadge.Status.CRITICAL, Text.t("home.notice_crisis") % [Text.t("economy.stage.crisis"), View.days_text(pending["daysLeft"])])
			_:
				_notice(UiBadge.Status.CRITICAL, Text.t("economy.stage." + late["stage"]))
	if not ended and SeasonNotice.is_over(now):
		_notice(UiBadge.Status.NEUTRAL, Text.t("calendar.season_over"))


func _notice(status: UiBadge.Status, text: String) -> void:
	var badge := UiBadge.new()
	badge.name = "Notice"
	badge.status = status
	badge.text = text
	badge.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	badge.label.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	add_child(badge)


func _advance_card() -> UiCard:
	var c := View.card_of("AdvanceCard", Text.t("home.last_advance"), View.advance_lines(last_advance))
	c.header_actions.add_child(_to_notifications(Text.t("home.see_all")))
	return c


func _pending_card() -> UiCard:
	var all: Array = data["pending"]
	var c := View.card_of("PendingCard", Text.t("home.pending"), [])
	c.content.add_child(View.pending_list(all.slice(0, MAX_PENDING), _names, version_of, open_area_requested.emit, true))
	c.content.add_child(_to_notifications(Text.t("home.see_pending") % all.size()))
	return c


func _to_notifications(text: String) -> UiButton:
	var b := UiButton.new()
	b.text = text
	b.primary_target = false
	b.activated.connect(open_area_requested.emit.bind("start", TAB_NOTIFICATIONS, ""))
	return b


func _balance_card() -> UiCard:
	var b: Dictionary = data["balance"]
	var lines: Array = [Text.t("home.free_cash") % Text.currency(b["freeCashCents"])]
	if b["overdueCents"] > 0:
		lines.append(Text.t("home.overdue_cash") % Text.currency(b["overdueCents"]))
	var c := View.card_of("BalanceCard", Text.t("home.balance"), lines)
	c.value_text = Text.currency(b["cashCents"])
	return c


func _cap_card() -> UiCard:
	var cap: Dictionary = data["notices"]["cap"]
	return View.card_of("CapCard", Text.t("home.cap"), [Text.t("home.cap_spent") % [Text.currency(cap["spentCents"]), Text.currency(cap["capCents"])],
			Text.t("home.cap_reserved") % Text.currency(cap["reservedCents"]), Text.t("home.cap_margin") % Text.currency(cap["marginCents"])])


## As três próximas datas, com o total por tipo. As vencidas estão no caixa e nas
## pendências.
func _due_card() -> UiCard:
	var dates: Array = []  # {date, totals: tipo -> centavos}
	for o: Dictionary in data["obligations"]:
		if o["status"] != "pending":
			continue
		var date := Text.date_short(o["dueAt"])
		if dates.is_empty() or dates[-1]["date"] != date:
			if dates.size() == MAX_DUE_DATES:
				break
			dates.append({"date": date, "totals": {}})
		var totals: Dictionary = dates[-1]["totals"]
		totals[o["kind"]] = totals.get(o["kind"], 0) + o["amountCents"]
	var c := View.card_of("DueCard", Text.t("home.next_due"), [Text.t("home.no_due")] if dates.is_empty() else [])
	for due: Dictionary in dates:
		c.content.add_child(View.label_of(due["date"], ThemeFactory.LABEL_BODY))
		for kind: String in due["totals"]:
			c.content.add_child(View.label_of(View.amount_line({"kind": kind, "amountCents": due["totals"][kind]}), ThemeFactory.LABEL_AUX))
	return c


## Do mais novo ao mais antigo. O investidor e as instalações têm nome no catálogo; nos
## outros lançamentos vale o tipo.
func _movements_card() -> UiCard:
	var ledger: Array = data["overview"]["finance"]["ledger"]
	var lines: Array = []
	for i in range(ledger.size() - 1, maxi(ledger.size() - MAX_MOVEMENTS, 0) - 1, -1):
		var e: Dictionary = ledger[i]
		var what := Text.catalog_name(e, "referenceName")
		if what.is_empty():
			what = Text.t("economy.ledger." + e["kind"])
		lines.append(Text.t("home.dated_line") % [what, Text.currency(e["amountCents"]), Text.date_short(e)])
	return View.card_of("LedgerCard", Text.t("home.movements"), lines)


func _team_card() -> UiCard:
	var o: Dictionary = data["overview"]
	var team: Dictionary = o["team"]
	var c := View.card_of("TeamCard", Text.t("home.team"), [Text.t("home.headquarters") % Text.catalog_name(team["country"]),
			Text.t("home.symbol") % Text.catalog_name(team["symbol"]), Text.t("home.livery") % Text.catalog_name(team["livery"]),
			Text.t("home.colors") % [team["primaryColor"], team["secondaryColor"]],
			Text.t("home.reputation") % [Text.tenths(o["reputation"]), Text.catalog_name(o["reputationBand"])],
			Text.t("home.investor_name") % Text.catalog_name(o["investor"]), Text.t("home.target") % o["investor"]["targetConstructorsPosition"],
			Text.t("home.facilities") % o["facilities"].size()])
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
