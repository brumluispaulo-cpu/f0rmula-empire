extends RefCounted
## TEC-002.1 — regras de privacidade do diagnóstico local (só na prévia).
##
## Princípio (C01 da auditoria): LISTA FECHADA. Só se grava o que pertence a
## um conjunto conhecido de antemão; todo o resto é omitido por padrão. Não há
## redação por substring (procurar o texto do jogador dentro de outro texto
## não garante a omissão: textos curtos, antigos ou transformados escapam).
##
## - Campos livres (nome, cores digitadas): só "omitido" e o número de caracteres.
## - Seleções por toque: o ID só é gravado se tiver formato de ID de catálogo E
##   o comando tiver sido aceito pelo domínio (que confere o pertencimento ao
##   catálogo); se recusado, o valor é omitido.
## - Códigos de resultado (code, reason, field, cause): só os da lista
##   KNOWN_CODES, mantida em sincronia com core/ e ui/ por teste.
## - Rótulos de botões, títulos de diálogos e placeholders: só textos da
##   interface conhecidos (tabela de textos e nomes dos catálogos); os demais
##   viram LABEL_OMITTED.
## - Mensagens do motor: nunca o texto; só categoria (lista fechada), caminho
##   res:// ou fonte do motor validado, linha e nome de função validado.
## Nunca gravado: texto digitado, identificadores do aparelho, contas,
## caminhos absolutos, variáveis de ambiente, linha de comando e credenciais.

const FREE_TEXT_KEYS: Array[String] = ["name", "primaryColor", "secondaryColor"]
const SELECTION_KEYS: Array[String] = ["countryId", "symbolId", "liveryId", "investorId", "researchCenterIds"]
const OMITTED := "[omitido]"
const LABEL_OMITTED := "[rótulo não catalogado]"
const CODE_OMITTED := "[código não catalogado]"
const REJECTED := "[valor recusado]"
const MAX_LABEL := 60

## Códigos de Result.
const RESULT_CODES: Array[String] = ["OK", "INVALID_ARGUMENT", "NOT_FOUND", "INVALID_STATE", "CONFLICT",
		"NOT_IMPLEMENTED", "INTERNAL_ERROR", "OVERFLOW"]
## Valores de reason/field/cause escritos no código de core/ e ui/ (sincronia
## conferida por test_known_codes_in_sync), mais os campos do rascunho.
const KNOWN_CODES: Array[String] = [
	"already_registered", "careerId", "career_already_created", "catalogVersion", "catalog_port_malformed_result",
	"catalog_read_failed", "catalog_version_missing", "colors_identical", "colors_low_contrast", "cost_overflow",
	"division_by_zero", "draw_scope_closed", "dto_not_plain", "empty", "empty_patch", "entity_sequence_overflow",
	"envelope_not_dictionary", "forbidden_type", "handler_malformed_result", "handler_returned_null",
	"handler_state_not_plain", "insufficient_funds", "invalid_bound", "invalid_career_id", "invalid_characters",
	"invalid_entity_sequence", "invalid_format", "invalid_generated_id", "invalid_handler", "invalid_key_type",
	"invalid_result_code", "invalid_rng_snapshot", "invalid_seed", "invalid_sequence", "invalid_type",
	"invalid_validator", "missing_dependency", "missing_field", "namespace", "namespace_not_allowed",
	"negative_not_allowed", "nextEntitySequence", "next_unit_float_not_implemented", "non_finite_float",
	"not_a_command", "not_a_query", "not_canonical", "not_int", "not_string", "params", "params_not_dictionary",
	"params_not_empty", "params_not_plain", "payload", "payload_not_dictionary", "payload_not_empty",
	"payload_not_plain", "random", "random_capture_invalid", "random_port_invalid", "random_port_malformed_result",
	"random_port_value_out_of_range", "random_restore_mismatch", "random_rollback_failed", "reader",
	"reentrant_call", "refresh_failed", "schema_version_not_int", "schema_version_not_positive", "seed",
	"sequence_overflow", "session_blocked", "session_internal_failure", "session_not_blocked", "snapshot_invalid",
	"state_not_dictionary", "state_not_plain", "tampered_command", "tampered_query", "team_state_unbuildable",
	"too_deep", "too_long", "unexpected_field", "unexpected_sequence", "unknown_command", "unknown_draft_field",
	"unknown_query", "unknown_reference", "unknown_rounding", "unknown_schema_version",
	"unsupported_catalog_version", "unsupported_rng_algorithm", "unsupported_rng_schema_version",
	"unsupported_schema_version", "v1_name_incompatible", "validator_malformed_result",
	# DEV-007 (navegação e painel inicial): preparados para a próxima prévia
	"career_not_created", "route", "route_unavailable", "state_unreadable", "navigation_in_progress",
	"unknown_route", "same_route", "transition_not_allowed",
	# campos do rascunho
	"name", "primaryColor", "secondaryColor", "countryId", "symbolId", "liveryId", "investorId", "researchCenterIds",
]
## Tipos de comando e consulta da sessão de carreira (DEV-006 e DEV-007).
## Sincronia com core/ conferida por teste; tipo fora da lista não é gravado.
const KNOWN_TYPES: Array[String] = ["career:set_draft", "career:clear_draft", "career:confirm_creation",
		"career:get_creation_options", "career:get_creation_quote", "career:get_state", "career:get_overview"]
## Rotas do roteador do DEV-007 (AppRouter.IDS).
const KNOWN_ROUTES: Array[String] = ["main_menu", "team_creation", "manager_home", "credits"]
const TYPE_OMITTED := "[tipo não catalogado]"
const ENGINE_SOURCE := "[motor]"
## Categorias das mensagens do motor (o texto em si nunca é gravado).
const ENGINE_CATEGORIES := [
	["acesso_invalido", ["Invalid access", "Invalid get index", "Invalid set index", "Invalid named index"]],
	["indice_fora_do_limite", ["Out of bounds", "out of bounds", "Index p_index"]],
	["instancia_nula", ["null instance", "Null instance", "previously freed", "is null"]],
	["chamada_invalida", ["Invalid call", "Invalid argument", "Invalid type in"]],
	["atribuicao_de_tipo", ["Trying to assign", "Cannot convert", "Invalid assignment"]],
	["recurso", ["Failed loading resource", "Resource file not found", "Failed to load", "Cannot load"]],
	["arquivo", ["Can't open", "Cannot open", "FileAccess", "File not found"]],
	["sinal", ["signal", "Signal"]],
	["analise_de_script", ["Parse Error", "Parse error", "Compile Error"]],
	["memoria", ["memory", "Memory", "leaked", "still in use"]],
	["shader", ["shader", "Shader"]],
	["renderizacao", ["Vulkan", "OpenGL", "GLES", "texture", "Texture"]],
]

var _known_labels: Dictionary = {}

static var _id_re: RegEx = null
static var _ident_re: RegEx = null
static var _res_re: RegEx = null
static var _src_re: RegEx = null


static func _re(cache: RegEx, pattern: String) -> RegEx:
	return cache if cache != null else RegEx.create_from_string(pattern)


static func _id_pattern() -> RegEx:
	_id_re = _re(_id_re, "^[a-z][a-z0-9_]*:[a-z0-9_.\\-]{1,60}$")
	return _id_re


## Registra textos da interface como conhecidos (tabela de textos, nomes dos
## catálogos, rótulos fixos da prévia). Só eles aparecem nos registros.
func add_known_labels(labels: Array) -> void:
	for l in labels:
		if typeof(l) == TYPE_STRING and not (l as String).is_empty() and (l as String).length() <= 200:
			_known_labels[l] = true


func known_label_count() -> int:
	return _known_labels.size()


## Rótulo gravável: o texto, se conhecido (aceita a marca "✓ " de seleção e
## o sufixo de acessibilidade); senão LABEL_OMITTED.
func label(text: String) -> String:
	var t := text.strip_edges()
	if t.begins_with("✓ "):
		t = t.substr(2)
	if t.is_empty():
		return ""
	if _known_labels.has(t):
		return t.substr(0, MAX_LABEL)
	return LABEL_OMITTED


## ID de catálogo no formato "namespace:valor"; fora disso, omitido.
static func safe_id(v: Variant) -> Variant:
	if v == null:
		return null
	if typeof(v) == TYPE_STRING and _id_pattern().search(v) != null:
		return v
	return OMITTED


## Tipo de comando ou consulta: só os da lista fechada.
static func safe_type(v: Variant) -> String:
	return v if typeof(v) == TYPE_STRING and KNOWN_TYPES.has(v) else TYPE_OMITTED


## Rota do roteador: só as da lista fechada.
static func safe_route(v: Variant) -> String:
	return v if typeof(v) == TYPE_STRING and KNOWN_ROUTES.has(v) else OMITTED


## Código da lista fechada; qualquer outro valor é omitido.
static func safe_code(v: Variant) -> String:
	if typeof(v) == TYPE_STRING and (RESULT_CODES.has(v) or KNOWN_CODES.has(v)):
		return v
	return CODE_OMITTED


## Caminho gravável (C04): só um script res:// que EXISTE no projeto, sem "..".
## Fontes do motor viram ENGINE_SOURCE; qualquer outro caminho é omitido.
## O padrão sozinho não prova a origem: a existência do recurso, sim.
static func safe_path(v: String) -> String:
	_res_re = _re(_res_re, "^res://[A-Za-z0-9_./\\-]{1,200}\\.(gd|tscn|tres|gdshader)$")
	_src_re = _re(_src_re, "^[a-z_]+(/[A-Za-z0-9_.\\-]+){1,8}\\.(cpp|h|inc|glsl)$")
	if v.contains(".."):
		return OMITTED
	if _res_re.search(v) != null and ResourceLoader.exists(v):
		return v
	if _src_re.search(v) != null:
		return ENGINE_SOURCE
	return OMITTED


## Nome de função: só quando o caminho é um script confiável do projeto
## (safe_path devolveu o próprio caminho) e o nome é um identificador GDScript.
static func safe_ident(v: String, trusted_path: String) -> String:
	if not trusted_path.begins_with("res://"):
		return OMITTED
	_ident_re = _re(_ident_re, "^[A-Za-z_][A-Za-z0-9_]{0,80}$")
	return v if _ident_re.search(v) != null else OMITTED


## Categoria de uma mensagem do motor; o texto nunca é devolvido.
static func engine_category(text: String) -> String:
	for entry: Array in ENGINE_CATEGORIES:
		for needle: String in entry[1]:
			if text.contains(needle):
				return entry[0]
	return "outro"


## Descrição gravável de um patch do rascunho. `accepted`: o domínio aceitou o
## comando (só então um ID de seleção é gravado; o domínio confere o catálogo).
func describe_patch(patch: Dictionary, accepted: bool) -> Dictionary:
	var out := {}
	var unknown := 0
	for k: Variant in patch:
		var key := str(k) if typeof(k) == TYPE_STRING else ""
		var v: Variant = patch[k]
		if FREE_TEXT_KEYS.has(key):
			if typeof(v) == TYPE_STRING:
				out[key] = {"omitido": true, "caracteres": (v as String).length()}
			else:
				out[key] = {"omitido": true, "vazio": v == null}
		elif SELECTION_KEYS.has(key):
			if not accepted:
				out[key] = REJECTED
			elif typeof(v) == TYPE_ARRAY:
				out[key] = (v as Array).slice(0, 16).map(safe_id)
			else:
				out[key] = safe_id(v)
		else:
			unknown += 1  # chave fora da lista: nem a chave nem o valor são gravados
	if unknown > 0:
		out["chaves_nao_catalogadas"] = unknown
	return out


## Resultado gravável: sucesso e códigos da lista fechada (code, reason, field, cause).
static func describe_result(r: Variant) -> Dictionary:
	if r == null or not (r is RefCounted) or not ("is_ok" in r):
		return {"ok": false, "codigo": "[resultado inválido]"}
	var out := {"ok": r.is_ok, "codigo": safe_code(r.code)}
	if not r.is_ok and typeof(r.context) == TYPE_DICTIONARY:
		for k in ["reason", "field", "cause"]:
			if (r.context as Dictionary).has(k):
				out[k] = safe_code((r.context as Dictionary)[k])
	return out
