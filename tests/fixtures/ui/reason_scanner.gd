extends RefCounted
## Inventário dos motivos de recusa por leitura do código (DEV-027A §4.7). Recebe
## {caminho: texto} e devolve {código: [arquivo:função]}. Apanha o motivo:
##   1. escrito direto em `"reason"`;
##   2. passado a uma função de recusa (parâmetro `reason`, ou qualquer parâmetro
##      que a função põe em `"reason"`);
##   3. guardado em constante, do próprio arquivo ou de outro, e usado como motivo;
##   4. devolvido como texto por função (`-> String`) ou por `Result.success(CÓDIGO)`,
##      e o que é atribuído a uma variável de motivo ou de resposta.
## Não vê motivo montado em execução: `built_reasons()` proíbe isso.

const Checker := preload("res://tools/dependency_checker.gd")

const CODE := "[a-z][a-z0-9]*(?:_[a-z0-9]+)*"
## Variáveis que guardam motivo antes de ele ir para a resposta.
const HOLDER := "(?:reason|answer|problem|barrier)"


## `skipped`: {caminho: [função]}, as que só conferem save ou não devolvem motivo.
static func scan(sources: Dictionary, skipped: Dictionary) -> Dictionary:
	var constants := {}
	var functions_by_path := {}
	var refusals_by_path := {}
	for path: String in sources:
		constants[path] = _constants(sources[path])
		functions_by_path[path] = functions_of(sources[path])
		refusals_by_path[path] = _refusal_functions(functions_by_path[path])
	var out := {}
	for path: String in sources:
		var functions: Dictionary = functions_by_path[path]
		var aliases := _aliases(sources[path])
		var refusals: Dictionary = refusals_by_path[path].duplicate()
		for alias: String in aliases:
			for name: String in refusals_by_path.get(aliases[alias], {}):
				refusals["%s.%s" % [alias, name]] = refusals_by_path[aliases[alias]][name]
		for name: String in functions:
			if (skipped.get(path, []) as Array).has(name):
				continue
			for expression: String in _reason_expressions(functions[name], refusals):
				for code: String in _codes(expression, path, aliases, constants):
					if not out.has(code):
						out[code] = []
					var place := "%s:%s" % [path.get_file(), name]
					if not out[code].has(place):
						out[code].append(place)
	return out


## Funções de `skipped` que não existem mais: "arquivo:função".
static func missing_functions(sources: Dictionary, skipped: Dictionary) -> Array[String]:
	var out: Array[String] = []
	for path: String in skipped:
		var functions := functions_of(sources.get(path, ""))
		for name: String in skipped[path]:
			if not functions.has(name):
				out.append("%s:%s" % [path, name])
	return out


## Motivo somado ou formatado: o inventário não o veria.
static func built_reasons(sources: Dictionary) -> Array[String]:
	var out: Array[String] = []
	for path: String in sources:
		var functions := functions_of(sources[path])
		for name: String in functions:
			for expression: String in _after_key(functions[name]["body"]):
				var bare := RegEx.create_from_string("\\[[^\\]]*\\]").sub(expression, "", true)
				if RegEx.create_from_string("\"\\s*[+%]|[+%]\\s*\"|\\+\\s*\\w|\\.format\\(").search(bare) != null:
					out.append("%s:%s" % [path.get_file(), name])
	return out


## {função: {"params": [nome], "returnsText": bool, "body": texto}}, sem comentários.
static func functions_of(source: String) -> Dictionary:
	var out := {}
	var code := Checker.strip_comments(source)
	var head := RegEx.create_from_string("(?m)^(?:static )?func (\\w+)\\(")
	var found := head.search_all(code)
	for i in found.size():
		var open := found[i].get_end() - 1
		var close := _closing(code, open)
		var end := found[i + 1].get_start() if i + 1 < found.size() else code.length()
		var body := code.substr(close + 1, end - close - 1)
		out[found[i].get_string(1)] = {
			"params": split_arguments(code.substr(open + 1, close - open - 1)).map(
					func(p: String) -> String: return p.get_slice(":", 0).get_slice("=", 0).strip_edges()),
			"returnsText": body.strip_edges().begins_with("-> String:"),
			"body": body,
		}
	return out


## {função: índice do parâmetro que é o motivo}.
static func _refusal_functions(functions: Dictionary) -> Dictionary:
	var out := {}
	for name: String in functions:
		var params: Array = functions[name]["params"]
		var direct := _after_key(functions[name]["body"])
		for i in params.size():
			if params[i] == "reason" or direct.has(params[i]):
				out[name] = i
	return out


static func _reason_expressions(function: Dictionary, refusals: Dictionary) -> Array[String]:
	var body: String = function["body"]
	var out := _after_key(body)
	for name: String in refusals:
		for m in RegEx.create_from_string("(?<![\\w.])%s\\(" % name.replace(".", "\\.")).search_all(body):
			var args := split_arguments(body.substr(m.get_end(), _closing(body, m.get_end() - 1) - m.get_end()))
			if refusals[name] < args.size():
				out.append(args[refusals[name]])
	if function["returnsText"]:
		for m in RegEx.create_from_string("(?m)\\breturn\\s+(.+)$").search_all(body):
			out.append(m.get_string(1))
	for m in RegEx.create_from_string("Result\\.success\\((\"?[\\w.]+\"?)\\)").search_all(body):
		out.append(m.get_string(1))
	for m in RegEx.create_from_string("(?m)^\\s*(?:var\\s+)?\\w*%s\\w*(?:\\[.*?\\])*\\s*(?::\\s*\\w*\\s*)?=\\s*(?!=)(.+)$" % HOLDER).search_all(body):
		out.append(m.get_string(1))
	return out


## Expressões que aparecem depois de `"reason":`.
static func _after_key(body: String) -> Array[String]:
	var out: Array[String] = []
	for m in RegEx.create_from_string("\"reason\"\\s*:").search_all(body):
		out.append(split_arguments(body.substr(m.get_end()))[0])
	return out


## Códigos de uma expressão: textos soltos (não chaves nem comparações) e constantes.
static func _codes(expression: String, path: String, aliases: Dictionary, constants: Dictionary) -> Array[String]:
	var out: Array[String] = []
	var bare := RegEx.create_from_string("\\[[^\\]]*\\]|\\{.*|[=!]=\\s*(\"[^\"]*\"|[\\w.]+)").sub(expression, "", true)
	for m in RegEx.create_from_string("(?<![(\\w])\"(%s)\"(?!\\s*:)" % CODE).search_all(bare):
		out.append(m.get_string(1))
	for m in RegEx.create_from_string("(?<![\\w.])(?:([A-Z]\\w*)\\.)?([A-Z][A-Z0-9_]+)\\b(?!\\()").search_all(bare):
		var owner: String = path if m.get_string(1).is_empty() else aliases.get(m.get_string(1), "")
		var value: String = (constants.get(owner, {}) as Dictionary).get(m.get_string(2), "")
		if RegEx.create_from_string("\\A%s\\z" % CODE).search(value) != null:
			out.append(value)
	return out


static func _constants(source: String) -> Dictionary:
	var out := {}
	for m in RegEx.create_from_string("(?m)^const (\\w+)[^=\\n]*= \"([^\"]*)\"").search_all(Checker.strip_comments(source)):
		out[m.get_string(1)] = m.get_string(2)
	return out


static func _aliases(source: String) -> Dictionary:
	var out := {}
	for m in RegEx.create_from_string("(?m)^const (\\w+) := preload\\(\"([^\"]+)\"\\)").search_all(source):
		out[m.get_string(1)] = m.get_string(2)
	return out


## Divide nas vírgulas de fora e para no fecho que sobra.
static func split_arguments(text: String) -> Array[String]:
	var out: Array[String] = [""]
	var depth := 0
	var quoted := false
	for i in text.length():
		var c := text[i]
		if c == "\"" and (i == 0 or text[i - 1] != "\\"):
			quoted = not quoted
		elif not quoted:
			if c in ["(", "[", "{"]:
				depth += 1
			elif c in [")", "]", "}"]:
				depth -= 1
				if depth < 0:
					break
			elif c == "," and depth == 0:
				out.append("")
				continue
		out[-1] += c
	for i in out.size():
		out[i] = out[i].strip_edges()
	return out


static func _closing(text: String, open: int) -> int:
	var depth := 0
	var quoted := false
	for i in range(open, text.length()):
		var c := text[i]
		if c == "\"" and text[i - 1] != "\\":
			quoted = not quoted
		elif not quoted and c in ["(", "[", "{"]:
			depth += 1
		elif not quoted and c in [")", "]", "}"]:
			depth -= 1
			if depth == 0:
				return i
	return text.length()
