extends RefCounted
## Mede salvar e carregar pelo serviço de slots do jogo (DEV-026A §4.10 e §4.11),
## numa pasta própria. `begin` recusa a pasta das carreiras do jogador, e `finish`
## apaga só o que a medição gravou.

const AppContext := preload("res://ui/composition/app_context.gd")
const CareerComposition := preload("res://ui/composition/career_composition.gd")
const Command := preload("res://core/contracts/command.gd")
const Format := preload("res://persistence/saves/save_file_format.gd")
const LocalSaveFs := preload("res://persistence/saves/local_save_fs.gd")
const LocalizationSetup := preload("res://ui/composition/localization_setup.gd")
const ManagerHome := preload("res://ui/screens/manager_home/manager_home_screen.gd")
const ModuleRegistry := preload("res://core/application/module_registry.gd")
const PlainCodec := preload("res://persistence/saves/plain_codec.gd")
const Result := preload("res://core/contracts/result.gd")
const SaveCoordinator := preload("res://ui/composition/save_coordinator.gd")
const SaveWorld := preload("res://tools/diagnostics/save_world.gd")
const SlotStore := preload("res://persistence/saves/local_slot_store.gd")

const ROOT := "user://diagnostico_d04"
const SLOT := "slot:1"
## O que se mede, na ordem em que a tela mostra, e a meta em ms (0 = sem meta):
## salvar com as três cópias; o primeiro salvamento depois de carregar; carregar até
## a sessão pronta e até o Início aparecer; o primeiro depois de atualizar o jogo.
const ROWS := {"save": 2000, "first_save": 2000, "load": 3000, "load_screen": 3000, "transition": 0}

var _root: String
var _modules: ModuleRegistry
var _envelope: Dictionary
## Motivo da última operação recusada; "" se nenhuma.
var problem := ""


static func begin(kind: String, root: String = ROOT) -> Result:
	if root.simplify_path().begins_with(SlotStore.DEFAULT_ROOT) or not root.begins_with("user://") or root.simplify_path() == "user://":
		return Result.failure(Result.INVALID_ARGUMENT, {"reason": "player_folder"})
	LocalizationSetup.install()
	var probe := new()
	probe._root = root
	probe._modules = SaveWorld.registry()
	probe._envelope = SaveWorld.snapshot(kind, probe._modules)
	return Result.success(probe)


## Tamanho do snapshot em bytes, no codificador do formato 2.
func size() -> int:
	return var_to_bytes(_envelope).size()


## Uma medição de cada linha de ROWS, em ms. `host` recebe a tela Início enquanto
## se mede a carga; sem monitor, o quadro é só processado. Com `screen` falso, sem
## `load_screen` e com o primeiro salvamento sem a tela. {} se algo foi recusado.
func measure(host: Node, transition: bool = true, screen: bool = true) -> Dictionary:
	var out := {}
	finish()
	var co := _coordinator()
	co.bind_new(SLOT)
	var made := CareerComposition.restore(_envelope, _modules)
	if not made.is_ok:
		problem = str(made.context)
		return {}
	var s: RefCounted = made.value
	for i in 4:  # enche as três cópias; vale a última
		out["save"] = _timed_save(co, s)
	co = _coordinator()  # como ao abrir o jogo outra vez
	var began := Time.get_ticks_usec()
	var loaded: Result = co.store.load_slot(SLOT)
	if not loaded.is_ok:
		problem = str(loaded.context)
		return {}
	s = CareerComposition.open(loaded.value["validated"], _modules).value
	co.bind_loaded(SLOT, loaded.value["envelope"], loaded.value["generation"], loaded.value["validated"], s)
	out["load"] = (Time.get_ticks_usec() - began) / 1000.0
	var home: ManagerHome = null
	if screen:
		home = ManagerHome.new()
		var app := AppContext.new()
		home.setup(s, app.areas, app.area_router, app.names)
		home.set_save_status(co.status(s))
		host.add_child(home)
		await host.get_tree().process_frame
		out["load_screen"] = (Time.get_ticks_usec() - began) / 1000.0
	out["first_save"] = _timed_save(co, s)  # com a tela aberta, como o jogador salva
	if screen:
		home.queue_free()
	# Sem isto, a tela seguinte nasce com esta ainda viva e cada volta sai mais lenta.
	for i in 2:
		await host.get_tree().process_frame
	if transition:
		_plant_format_1()
		co = _coordinator()
		co.bind_new(SLOT)
		out["transition"] = _timed_save(co, s)
	finish()
	return out


## Apaga a pasta da medição.
func finish() -> void:
	var dir := "%s/%s" % [_root, SLOT.replace(":", "_")]
	if DirAccess.dir_exists_absolute(dir):
		for f in DirAccess.get_files_at(dir):
			DirAccess.remove_absolute(dir + "/" + f)
		DirAccess.remove_absolute(dir)
	if DirAccess.dir_exists_absolute(_root):
		DirAccess.remove_absolute(_root)


func _coordinator() -> SaveCoordinator:
	return SaveCoordinator.new(SlotStore.new(LocalSaveFs.new(), _root, CareerComposition.slot_validator(_modules), CareerComposition.slot_index(_modules)))


func _timed_save(co: SaveCoordinator, s: RefCounted) -> float:
	var began := Time.get_ticks_usec()
	var r := co.save(s)
	if not r.is_ok:
		problem = str(r.context)
	return (Time.get_ticks_usec() - began) / 1000.0


## As três cópias como o jogo anterior as gravava: formato 1.
func _plant_format_1() -> void:
	var plain: Result = PlainCodec.encode(_envelope)
	for i in 3:
		var file := FileAccess.open("%s/slot_1/%s" % [_root, SlotStore.COPY_FILES[i]], FileAccess.WRITE)
		file.store_buffer(Format.pack(1, 1, i + 1, i + 1, plain.value).value)
		file.close()


static func median(values: Array) -> float:
	var sorted := values.duplicate()
	sorted.sort()
	return sorted[sorted.size() / 2]
