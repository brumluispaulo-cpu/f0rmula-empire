extends RefCounted
## TEC-002.1 — regras de privacidade do diagnóstico local (só na prévia).
##
## Nunca gravado: conteúdo digitado em campos livres (nome da equipe, cores
## digitadas), identificadores do aparelho, contas, caminhos pessoais,
## variáveis de ambiente, argumentos de linha de comando e credenciais.
## Dos campos livres registra-se só "omitido" e o número de caracteres.
## Seleções feitas por toque (IDs de catálogo, como "country:br") são gravadas,
## porque vêm dos catálogos do jogo e não do jogador.
##
## Defesa adicional: os últimos textos livres ficam SÓ em memória e são
## retirados de qualquer texto livre do motor (mensagens de erro, rótulos)
## antes da gravação.

const FREE_TEXT_KEYS: Array[String] = ["name", "primaryColor", "secondaryColor"]
const SELECTION_KEYS: Array[String] = ["countryId", "symbolId", "liveryId", "investorId", "researchCenterIds"]
const REDACTED := "[texto do jogador omitido]"
const MAX_TEXT := 300
## Textos livres com menos caracteres que isto não são procurados nas
## mensagens (removê-los apagaria letras soltas de qualquer texto).
const MIN_SECRET_LENGTH := 3
const MAX_SECRETS := 16

var _secrets: Array[String] = []
var _mutex := Mutex.new()

static var _id_re: RegEx = null
static var _key_re: RegEx = null


static func _id_pattern() -> RegEx:
	if _id_re == null:
		_id_re = RegEx.create_from_string("^[A-Za-z0-9_.:\\-]{1,80}$")
	return _id_re


static func _key_pattern() -> RegEx:
	if _key_re == null:
		_key_re = RegEx.create_from_string("^[A-Za-z]{1,40}$")
	return _key_re


## Guarda em memória um texto livre digitado (nunca é gravado).
func remember_free_text(value: String) -> void:
	var v := value.strip_edges()
	if v.length() < MIN_SECRET_LENGTH:
		return
	_mutex.lock()
	_secrets.erase(v)
	_secrets.append(v)
	while _secrets.size() > MAX_SECRETS:
		_secrets.pop_front()
	_mutex.unlock()


## Texto do motor ou da interface pronto para gravação: sem textos livres do
## jogador, sem caracteres de controle e com tamanho limitado.
func redact(text: String) -> String:
	var out := text
	_mutex.lock()
	var secrets := _secrets.duplicate()
	_mutex.unlock()
	secrets.sort_custom(func(a: String, b: String) -> bool: return a.length() > b.length())
	for s: String in secrets:
		out = out.replace(s, REDACTED)
	var clean := ""
	for i in out.length():
		var c := out.unicode_at(i)
		clean += " " if c < 32 or c == 127 else out[i]
	if clean.length() > MAX_TEXT:
		clean = clean.substr(0, MAX_TEXT) + "…"
	return clean


static func safe_id(v: Variant) -> Variant:
	if v == null:
		return null
	if typeof(v) == TYPE_STRING and _id_pattern().search(v) != null:
		return v
	return "[valor fora do padrão]"


## Descrição gravável de um patch do rascunho: chaves conhecidas, IDs de
## catálogo e, para campos livres, só "omitido" e o tamanho.
func describe_patch(patch: Dictionary) -> Dictionary:
	var out := {}
	for k: Variant in patch:
		var key := str(k) if typeof(k) == TYPE_STRING and _key_pattern().search(k) != null else "[chave]"
		var v: Variant = patch[k]
		if FREE_TEXT_KEYS.has(key):
			if typeof(v) == TYPE_STRING:
				remember_free_text(v)
				out[key] = {"omitido": true, "caracteres": (v as String).length()}
			else:
				out[key] = {"omitido": true, "vazio": v == null}
		elif SELECTION_KEYS.has(key):
			if typeof(v) == TYPE_ARRAY:
				out[key] = (v as Array).slice(0, 16).map(safe_id)
			else:
				out[key] = safe_id(v)
		else:
			out[key] = "[não registrado]"
	return out


## Resultado gravável: sucesso, código e, do contexto, só reason/field/cause.
static func describe_result(r: Variant) -> Dictionary:
	if r == null or not (r is RefCounted) or not ("is_ok" in r):
		return {"ok": false, "codigo": "[resultado inválido]"}
	var out := {"ok": r.is_ok, "codigo": safe_id(r.code)}
	if not r.is_ok and typeof(r.context) == TYPE_DICTIONARY:
		for k in ["reason", "field", "cause"]:
			if (r.context as Dictionary).has(k):
				out[k] = safe_id((r.context as Dictionary)[k])
	return out
