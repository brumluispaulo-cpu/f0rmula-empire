extends RefCounted
## Avanço do tempo pedido na moldura gerencial (DEV-030A §4.2). Parte do controlador
## raiz. Um passo por quadro, com o painel de carregamento já desenhado; sem relógio,
## sem `_process` e sem thread. Não salva.
##
## - Trava única: `advancing`, no contexto. Só este arquivo a liga e desliga, também na
##   falha. As outras partes a leem e recusam o que chegar no meio.
## - Parar, voltar (no modo mês) e fechar o aplicativo só impedem o próximo turno: o que
##   está em curso termina. A saída é pedida de novo depois do fim.
## - Segundo plano: pausa entre dois passos e continua na volta.
## - Falha: o que foi confirmado vale. A tela relê e mostra até onde foi.

const Router := preload("res://ui/navigation/app_router.gd")
const UiLoading := preload("res://ui/components/ui_loading.gd")
const AdvanceRun := preload("res://core/application/time/advance_run.gd")
const Text := preload("res://ui/screens/app_text.gd")
const ManagerHome := preload("res://ui/screens/manager_home/manager_home_screen.gd")
const Context := preload("res://ui/composition/app_context.gd")
const Confirmations := preload("res://ui/composition/confirmations.gd")

signal _resumed

var _ctx: Context
var _confirmations: Confirmations
var _host: Control  # quem recebe o painel de carregamento
var _push_save_status: Callable
var _request_quit: Callable
var _loading: UiLoading = null
var _paused := false
var _stop := false
var _quit_after := false


func _init(context: Context, confirmations: Confirmations, host: Control, push_save_status: Callable, request_quit: Callable) -> void:
	_ctx = context
	_confirmations = confirmations
	_host = host
	_push_save_status = push_save_status
	_request_quit = request_quit


## mode: AdvanceRun.MODE_TURN ou MODE_MONTH. Salvar e carregar são síncronos e por isso
## nunca estão em curso aqui; criar uma carreira tem a própria trava.
func advance(mode: String) -> void:
	if _ctx.advancing or _ctx.creating or _ctx.session == null or _ctx.router.is_busy() or _confirmations.is_open() or not _ctx.screen is ManagerHome:
		return
	_ctx.advancing = true
	_stop = false
	_quit_after = false
	var home := _ctx.screen as ManagerHome
	# O foco vai para o resultado no fim, e não de volta a um botão que pode estar bloqueado.
	_host.get_viewport().gui_release_focus()
	_loading = UiLoading.new()
	_host.add_child(_loading)
	_loading.set_insets(_ctx.insets)
	_loading.stop_requested.connect(func() -> void: _stop = true)
	_loading.open(Text.t("home.advancing") % "", Text.t("home.advance_stop") if mode == AdvanceRun.MODE_MONTH else "")
	await _loading.shown
	var result: Dictionary = await _run(mode)
	_ctx.last_advance = result
	home.finish_advance(result)
	_push_save_status.call()
	_ctx.advancing = false
	_loading.close()
	_loading.queue_free()
	_loading = null
	home.focus_result()
	if _quit_after:
		_request_quit.call()


## O avanço inteiro. Recusado antes do primeiro passo: um resultado sem datas.
func _run(mode: String) -> Dictionary:
	var opened := AdvanceRun.open(_ctx.session, mode)
	if not opened.is_ok:
		var error: String = AdvanceRun.TurnService.BY_ERROR
		return {"from": null, "to": null, "stoppedBy": error, "reasons": [error], "steps": [], "summary": null}
	var run: AdvanceRun = opened.value
	var done := false
	while not done:
		while _paused:
			await _resumed
		if _stop:
			run.request_stop()
		_loading.set_message(Text.t("home.advancing") % Text.date_short(run.position()))
		done = run.step()
		await _host.get_tree().process_frame
	return run.result()


## Voltar do aparelho durante o avanço: o painel de carregamento decide.
func handle_back() -> void:
	if _loading != null:
		_loading.handle_back()


## Fechar o aplicativo no meio: termina o turno e só então pede a saída.
func quit_when_done() -> void:
	_stop = true
	_quit_after = true


func set_insets(insets: Dictionary) -> void:
	if _loading != null:
		_loading.set_insets(insets)


func set_paused(paused: bool) -> void:
	_paused = paused
	if not paused:
		_resumed.emit()
