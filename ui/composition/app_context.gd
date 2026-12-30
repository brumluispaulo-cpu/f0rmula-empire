extends RefCounted
## Estado compartilhado do controlador raiz (DEV-027A §4.1): único dono da sessão
## de carreira em memória, do careerId dela, do vínculo com o slot, das
## preferências, da rota, da posição nas áreas e das travas. Sem autoload; o AppRoot cria um só.
##
## A sessão só muda por `swap_session`, `restore_session` e `end_session`, que
## cuidam junto do careerId, do vínculo com o slot, da posição nas áreas e do último avanço.

const Router := preload("res://ui/navigation/app_router.gd")
const AreaRouter := preload("res://ui/navigation/area_router.gd")
const AreaPanels := preload("res://ui/composition/area_panels.gd")
const CatalogNames := preload("res://ui/screens/catalog_names.gd")
const SafeArea := preload("res://ui/layout/safe_area.gd")
const SaveCoordinator := preload("res://ui/composition/save_coordinator.gd")
const PreferencesCoordinator := preload("res://ui/composition/preferences_coordinator.gd")

var router: Router = Router.new()
## Áreas do menu gerencial e a posição do jogador nelas. A posição sobrevive à
## passagem pelo menu principal e só recomeça quando a sessão troca.
var areas: Array = AreaPanels.AREAS
var area_router: AreaRouter = AreaRouter.new(AreaPanels.routes(areas))
var names: CatalogNames = CatalogNames.new()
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
## O tempo está avançando: nada mais responde. Só time_flow.gd liga e desliga.
var advancing := false
## Resultado do último avanço desta sessão (AdvanceRun.result()), ou vazio. Só na
## memória; segue a sessão, como a posição nas áreas.
var last_advance: Dictionary = {}
## Contador de telas montadas: invalida confirmações abertas em outra tela.
var mount_serial := 0
## Rascunho e foco da tela de Configurações, preservados ao reconstruí-la.
var settings_draft: Dictionary = {}
var settings_focus := ""


## Outro registro de áreas (testes). Antes de montar qualquer tela.
func use_areas(registry: Array) -> void:
	areas = registry
	area_router = AreaRouter.new(AreaPanels.routes(areas))


## Troca a sessão viva e devolve o que `restore_session` precisa para desfazer.
func swap_session(next: RefCounted, next_career_id: Variant) -> Dictionary:
	var held := {"session": session, "careerId": career_id, "binding": saves.binding(), "place": area_router.state(),
			"lastAdvance": last_advance}
	session = next
	career_id = next_career_id
	area_router.reset()
	last_advance = {}
	return held


func restore_session(held: Dictionary) -> void:
	session = held["session"]
	career_id = held["careerId"]
	saves.restore_binding(held["binding"])
	area_router.restore(held["place"])
	last_advance = held["lastAdvance"]


func end_session() -> void:
	session = null
	career_id = null
	saves.clear()
	area_router.reset()
	last_advance = {}
