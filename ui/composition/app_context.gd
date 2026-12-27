extends RefCounted
## Estado compartilhado do controlador raiz (DEV-027A §4.1): único dono da sessão
## de carreira em memória, do careerId dela, do vínculo com o slot, das
## preferências, da rota e das travas. Sem autoload; o AppRoot cria um só.
##
## A sessão só muda por `swap_session`, `restore_session` e `end_session`, que
## cuidam junto do careerId e do vínculo com o slot.

const Router := preload("res://ui/navigation/app_router.gd")
const SafeArea := preload("res://ui/layout/safe_area.gd")
const SaveCoordinator := preload("res://ui/composition/save_coordinator.gd")
const PreferencesCoordinator := preload("res://ui/composition/preferences_coordinator.gd")

var router: Router = Router.new()
## CareerSession viva, ou null. RefCounted porque os testes injetam dublês.
var session: RefCounted = null
## careerId da sessão viva, registrado na composição (C02): colisões são
## verificadas contra ele, nunca contra uma leitura que pode falhar.
var career_id: Variant = null
var saves: SaveCoordinator = SaveCoordinator.new()
var prefs: PreferencesCoordinator = PreferencesCoordinator.new()
var screen: Control = null
var insets: Dictionary = SafeArea.zero()
var slots_mode := "load"
## Uma carreira está sendo criada: menu, slots e voltar não respondem.
var creating := false
## Contador de telas montadas: invalida confirmações abertas em outra tela.
var mount_serial := 0
## Rascunho e foco da tela de Configurações, preservados ao reconstruí-la.
var settings_draft: Dictionary = {}
var settings_focus := ""


## Troca a sessão viva e devolve o que `restore_session` precisa para desfazer.
func swap_session(next: RefCounted, next_career_id: Variant) -> Dictionary:
	var held := {"session": session, "careerId": career_id, "binding": saves.binding()}
	session = next
	career_id = next_career_id
	return held


func restore_session(held: Dictionary) -> void:
	session = held["session"]
	career_id = held["careerId"]
	saves.restore_binding(held["binding"])


func end_session() -> void:
	session = null
	career_id = null
	saves.clear()
