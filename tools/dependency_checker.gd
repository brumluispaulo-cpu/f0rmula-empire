extends RefCounted
## Verificador estático de dependências entre camadas (DEV-002 §3, T02).
## Analisa .gd e .tscn: referências "res://..." (preload/load/extends/ext_resource),
## APIs proibidas no núcleo e na simulação, referências inexistentes e ciclos.
## Ferramenta de desenvolvimento: nunca é carregada pelo aplicativo.

const SCAN_ROOTS: Array[String] = [
	"res://core", "res://simulation", "res://modules", "res://persistence",
	"res://ui", "res://data", "res://localization", "res://assets",
	"res://tests", "res://tools",
]

## Camada -> camadas das quais pode depender (além de si mesma).
const ALLOWED: Dictionary = {
	"core.result": [],
	"core.domain": ["core.result"],
	"core.contracts": ["core.result", "core.domain"],
	"core.application": ["core.result", "core.domain", "core.contracts"],
	"simulation": ["core.result", "core.domain", "core.contracts"],
	"modules": ["core.result", "core.domain", "core.contracts"],
	"persistence": ["core.result", "core.domain", "core.contracts"],
	"ui": ["core.result", "core.contracts", "core.application"],
	"ui.composition": ["core.result", "core.domain", "core.contracts", "core.application",
			"simulation", "modules", "persistence", "ui", "resources"],
	"resources": [],
	"tests": ["*"],
	"tools": ["*"],
}

## Camadas que não podem usar APIs de cena, IO, tempo, rede, renderização ou
## aleatoriedade global.
## DEV-011 §5.10: os módulos de jogo seguem a mesma proibição.
const PURE_LAYERS: Array[String] = ["core.result", "core.domain", "core.contracts", "core.application", "simulation",
		"modules"]
## Camadas independentes da plataforma (ORG-D01, D-CORE): as puras e qualquer
## outro arquivo de core/. Dependência de plataforma só em ui/composition/ e
## persistence/.
const PLATFORM_FREE_LAYERS: Array[String] = ["core.result", "core.domain", "core.contracts", "core.application",
		"simulation", "modules", "core.other"]
## Camadas de runtime (exportadas no app). Nelas vale a proibição de
## construção/carregamento dinâmico (DEV-005 / R05), além das regras acima.
const RUNTIME_LAYERS: Array[String] = ["core.result", "core.domain", "core.contracts", "core.application",
		"simulation", "modules", "persistence", "ui", "ui.composition"]

## R05 — APIs de construção/carregamento dinâmico de código ou recursos.
## Procurado no código sem comentários e sem strings.
const DYNAMIC_API_PATTERN := "\\b(ClassDB|Expression|GDScript|ResourceLoader|load|load_threaded_request|set_script|str_to_var|bytes_to_var_with_objects|dict_to_inst|inst_to_dict|instance_from_id)\\b|\\bEngine\\s*\\.\\s*get_singleton\\b|\\bget_script\\s*\\(\\s*\\)\\s*\\.\\s*new\\b"
## R05 — chamada indireta óbvia por nome em string: Callable(x, "load"),
## obj.call("instantiate"), callv/call_deferred/callp com nome proibido
## (inclusive &"nome"). Procurado no código sem comentários, COM strings.
const DYNAMIC_INDIRECT_PATTERN := "(?:\\.\\s*(?:call|callv|call_deferred|callp)|\\bCallable)\\s*\\([^\\n]*?&?[\"'](load|load_threaded_request|instantiate|set_script|new|execute|parse|get_singleton|str_to_var|dict_to_inst)[\"']"

const FORBIDDEN_API_PATTERN := "\\b(Node|Node2D|Node3D|Control|CanvasItem|SceneTree|Input|Timer|FileAccess|DirAccess|HTTPRequest|HTTPClient|StreamPeerTCP|PacketPeerUDP|WebSocketPeer|RenderingServer|DisplayServer|OS|Time|Engine|JSON|ResourceLoader|ResourceSaver|load|get_tree|randf|randi|randf_range|randi_range|randfn|randomize|seed|RandomNumberGenerator|Thread|Mutex|Semaphore|WorkerThreadPool)\\b"


## D-CORE — pontes para a plataforma hospedeira (Android/JNI, navegador).
## `OS`, `DisplayServer` e `Engine` já estão em FORBIDDEN_API_PATTERN.
const PLATFORM_API_PATTERN := "\\b(JavaClassWrapper|JavaClass|JNISingleton|JavaScriptBridge)\\b"


static func layer_of(path: String) -> String:
	if path == "res://core/contracts/result.gd":
		return "core.result"
	for prefix in ["core/domain", "core/contracts", "core/application"]:
		if path.begins_with("res://%s/" % prefix):
			return prefix.replace("/", ".")
	if path.begins_with("res://core/"):
		return "core.other"
	if path.begins_with("res://ui/composition/"):
		return "ui.composition"
	for top in ["simulation", "modules", "persistence", "ui", "tests", "tools"]:
		if path.begins_with("res://%s/" % top):
			return top
	for top in ["data", "localization", "assets"]:
		if path.begins_with("res://%s/" % top):
			return "resources"
	return "unknown"


## Lê os fontes do projeto: {path: texto}.
static func collect_project_sources() -> Dictionary:
	var out: Dictionary = {}
	for root in SCAN_ROOTS:
		_collect(root, out)
	return out


static func _collect(dir_path: String, out: Dictionary) -> void:
	var dir := DirAccess.open(dir_path)
	if dir == null:
		return
	for f in dir.get_files():
		if f.ends_with(".gd") or f.ends_with(".tscn"):
			var p := dir_path.path_join(f)
			out[p] = FileAccess.get_file_as_string(p)
	for d in dir.get_directories():
		_collect(dir_path.path_join(d), out)


## Esvazia strings multilinha """...""" preservando as quebras de linha (para
## que '#' ou código dentro delas não confundam as demais etapas).
static func strip_multiline_strings(src: String) -> String:
	var re := RegEx.create_from_string("\"\"\"[\\s\\S]*?\"\"\"")
	var out := src
	for m in re.search_all(src):
		var body := m.get_string()
		out = out.replace(body, "\"\"\"" + "\n".repeat(body.count("\n")) + "\"\"\"")
	return out


## Remove comentários (# até o fim da linha, fora de strings).
static func strip_comments(src: String) -> String:
	var lines := strip_multiline_strings(src).split("\n")
	var out: PackedStringArray = []
	for line in lines:
		var in_str := ""
		var cut := line.length()
		var i := 0
		while i < line.length():
			var c := line[i]
			if in_str != "":
				if c == "\\":
					i += 1
				elif c == in_str:
					in_str = ""
			elif c == "\"" or c == "'":
				in_str = c
			elif c == "#":
				cut = i
				break
			i += 1
		out.append(line.substr(0, cut))
	return "\n".join(out)


## Substitui o conteúdo de strings por vazio (para busca de APIs).
static func strip_strings(src: String) -> String:
	var re := RegEx.create_from_string("\"(?:\\\\.|[^\"\\\\])*\"|'(?:\\\\.|[^'\\\\])*'")
	return re.sub(src, "\"\"", true)


static func references(src: String) -> Array[String]:
	var re := RegEx.create_from_string("res://[A-Za-z0-9_./-]+")
	var refs: Array[String] = []
	for m in re.search_all(strip_comments(src)):
		var r: String = m.get_string()
		if not refs.has(r):
			refs.append(r)
	return refs


## Verifica um conjunto {path: texto}. Retorna lista de violações (vazia = ok).
static func check(sources: Dictionary) -> Array[String]:
	var violations: Array[String] = []
	var graph: Dictionary = {}
	var api_re := RegEx.create_from_string(FORBIDDEN_API_PATTERN)
	var platform_re := RegEx.create_from_string(PLATFORM_API_PATTERN)
	var dyn_re := RegEx.create_from_string(DYNAMIC_API_PATTERN)
	var indirect_re := RegEx.create_from_string(DYNAMIC_INDIRECT_PATTERN)
	var paths: Array = sources.keys()
	paths.sort()
	for path: String in paths:
		var src: String = sources[path]
		var layer := layer_of(path)
		if layer == "unknown" or layer == "core.other":
			violations.append("%s: arquivo fora das camadas conhecidas (%s)" % [path, layer])
		var deps: Array[String] = []
		for ref in references(src):
			if not sources.has(ref):
				# Referências a recursos não analisados (ex.: imagens) não entram no grafo,
				# mas código precisa existir.
				if ref.ends_with(".gd") or ref.ends_with(".tscn"):
					violations.append("%s: referência inexistente %s" % [path, ref])
				continue
			deps.append(ref)
			var target := layer_of(ref)
			if not _allowed(layer, target, path, ref):
				violations.append("%s [%s] -> %s [%s]: dependência proibida" % [path, layer, ref, target])
		graph[path] = deps
		if PURE_LAYERS.has(layer) and path.ends_with(".gd"):
			var code := strip_strings(strip_comments(src))
			for m in api_re.search_all(code):
				violations.append("%s [%s]: API proibida '%s'" % [path, layer, m.get_string()])
		if PLATFORM_FREE_LAYERS.has(layer) and path.ends_with(".gd"):
			for m in platform_re.search_all(strip_strings(strip_comments(src))):
				violations.append("%s [%s]: API de plataforma proibida '%s'" % [path, layer, m.get_string()])
		if RUNTIME_LAYERS.has(layer) and path.ends_with(".gd"):
			violations.append_array(dynamic_violations(path, layer, src, dyn_re, indirect_re))
	for cycle in find_cycles(graph):
		violations.append("ciclo: %s" % " -> ".join(cycle))
	return violations


static func _allowed(layer: String, target: String, path: String, ref: String) -> bool:
	if layer == target:
		if layer == "modules":
			# Um módulo não acessa outro módulo concreto diretamente.
			return path.split("/")[3] == ref.split("/")[3]
		return true
	var allowed: Array = ALLOWED.get(layer, [])
	if allowed.has("*"):
		return true
	return allowed.has(target)


static func find_cycles(graph: Dictionary) -> Array:
	var cycles: Array = []
	var color: Dictionary = {}  # 0 branco, 1 cinza, 2 preto
	var stack: Array[String] = []
	var nodes: Array = graph.keys()
	nodes.sort()
	for n: String in nodes:
		if color.get(n, 0) == 0:
			_dfs(n, graph, color, stack, cycles)
	return cycles


static func _dfs(n: String, graph: Dictionary, color: Dictionary, stack: Array[String], cycles: Array) -> void:
	color[n] = 1
	stack.append(n)
	for d: String in graph.get(n, []):
		if d == n:
			continue  # auto-referência (ex.: script que se referencia) não é ciclo entre arquivos
		var c: int = color.get(d, 0)
		if c == 0:
			_dfs(d, graph, color, stack, cycles)
		elif c == 1:
			var i := stack.find(d)
			var cyc: Array = stack.slice(i)
			cyc.append(d)
			cycles.append(cyc)
	stack.pop_back()
	color[n] = 2


## R05: construção/carregamento dinâmico em camada de runtime. `load` já era
## proibido nas camadas puras pela regra de APIs; aqui a proibição vale para
## todo o runtime e cobre também chamadas indiretas por nome em string.
## Não é sandbox: código pode montar nomes em tempo de execução (ex.: "lo" +
## "ad") e isso não é detectável estaticamente. Ver CONTRATOS-TECNICOS.md.
static func dynamic_violations(path: String, layer: String, src: String, dyn_re: RegEx, indirect_re: RegEx) -> Array[String]:
	var out: Array[String] = []
	var no_comments := strip_comments(src)
	var code := strip_strings(no_comments)
	var pure := PURE_LAYERS.has(layer)
	for m in dyn_re.search_all(code):
		var name := m.get_string()
		if pure and (name == "load" or name == "ResourceLoader"):
			continue  # já reportado pela regra de APIs das camadas puras
		out.append("%s [%s]: construção/carregamento dinâmico proibido '%s'" % [path, layer, name])
	for m in indirect_re.search_all(no_comments):
		out.append("%s [%s]: chamada dinâmica indireta proibida '%s'" % [path, layer, m.get_string(1)])
	return out

