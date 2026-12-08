extends RefCounted
## Arquivo de preferências do aplicativo (DEV-009 §2). Separado dos saves de
## carreira (`user://preferences/`, nunca `user://careers/`), com protocolo
## próprio e mínimo — não reutiliza o protocolo dos cinco slots.
##
## Formato físico v1: JSON canônico, só ASCII:
##   {"preferences": {...6 chaves...}, "schemaVersion": 1}
## com chaves em ordem alfabética, tabulação como indentação e "\n" final
## (JSON.stringify(dados, "\t", true) + "\n"). A leitura é estrita: bytes fora
## de ASCII imprimível/tab/LF são recusados; o documento passa pelo decodificador
## JSON estrito dos catálogos (persistence/catalogs/strict_json_parser.gd:
## RFC 8259 sem extensões, chave duplicada recusada, só inteiros canônicos,
## resultado TYPE_INT exato), e o conteúdo ainda precisa ser IDÊNTICO à forma
## canônica dos valores validados (qualquer variação de formato é recusada).
##
## Arquivos (mesmo diretório):
##   settings.json           atual
##   settings.prev.json      cópia anterior válida (recuperação)
##   settings.tmp            temporário da gravação
##   settings.rejected.json  arquivo inválido ou de versão desconhecida
##                           substituído com autorização explícita
##
## Leitura (`load_prefs`, nunca altera arquivos):
##   ok             atual válido
##   missing        sem arquivo: padrões
##   recovered      atual ausente/inválido, anterior válido: valores dele
##   corrupt        atual inválido sem anterior válido: padrões, aviso
##   unknown_version  schemaVersion inteiro diferente de 1: padrões, aviso
##   io_error       leitura falhou: padrões, aviso
## O arquivo inválido ou de versão desconhecida nunca é apagado nem
## sobrescrito em silêncio: gravar com ele presente exige
## `replace_invalid = true` (confirmação explícita do jogador), e ele é
## movido para settings.rejected.json, não apagado.
##
## Gravação (`save_prefs`): temporário -> flush/close -> releitura e validação
## -> atual válido vira anterior -> rename(temporário, atual) [COMMIT] ->
## releitura. Falha antes do commit: os arquivos confirmados continuam
## valendo. Falha na releitura final: `commit_unverified` com
## `indeterminate: true` — resolver relendo (`load_prefs`). Sem fsync: não há
## garantia contra perda de energia (pendência física do DEV-010).

const Result := preload("res://core/contracts/result.gd")
const Prefs := preload("res://core/contracts/preferences.gd")
const LocalSaveFs := preload("res://persistence/saves/local_save_fs.gd")
const StrictJson := preload("res://persistence/catalogs/strict_json_parser.gd")

const PARSE_LIMITS := {"max_bytes": 4096, "max_depth": 4, "max_array_items": 0, "max_object_members": 16,
		"max_string_bytes": 64}

const DEFAULT_ROOT := "user://preferences"
const MAX_BYTES := 4096
const CURRENT := "settings.json"
const PREVIOUS := "settings.prev.json"
const TEMP := "settings.tmp"
const REJECTED := "settings.rejected.json"

var _fs
var _root: String


func _init(fs = null, root: String = DEFAULT_ROOT) -> void:
	_fs = fs if fs != null else LocalSaveFs.new()
	_root = root


func path(file: String) -> String:
	return _root.path_join(file)


## Bytes canônicos de um conjunto válido.
static func encode(prefs: Dictionary) -> Result:
	var v := Prefs.validate(prefs)
	if not v.is_ok:
		return v
	var text := JSON.stringify({"schemaVersion": Prefs.SCHEMA_VERSION, "preferences": v.value}, "\t", true) + "\n"
	return Result.success(text.to_ascii_buffer())


## {kind: "ok"|"corrupt"|"unknown_version", reason, prefs?, version?}
static func decode(bytes: PackedByteArray) -> Dictionary:
	if bytes.is_empty() or bytes.size() > MAX_BYTES:
		return {"kind": "corrupt", "reason": "size"}
	for b in bytes:
		if not (b == 0x09 or b == 0x0A or (b >= 0x20 and b <= 0x7E)):
			return {"kind": "corrupt", "reason": "not_ascii"}
	var parsed := StrictJson.parse(bytes, PARSE_LIMITS)
	if not parsed.is_ok or typeof(parsed.value) != TYPE_DICTIONARY:
		return {"kind": "corrupt", "reason": "not_json"}
	var root: Dictionary = parsed.value
	var version: Variant = root.get("schemaVersion")
	if typeof(version) != TYPE_INT:
		return {"kind": "corrupt", "reason": "no_version"}
	if version != Prefs.SCHEMA_VERSION:
		return {"kind": "unknown_version", "reason": "unknown_version", "version": version}
	if root.size() != 2 or typeof(root.get("preferences")) != TYPE_DICTIONARY:
		return {"kind": "corrupt", "reason": "shape"}
	var prefs: Dictionary = root["preferences"]
	var v := Prefs.validate(prefs)
	if not v.is_ok:
		return {"kind": "corrupt", "reason": v.context["reason"], "field": v.context["field"]}
	var canonical: PackedByteArray = encode(v.value).value
	if canonical != bytes:
		return {"kind": "corrupt", "reason": "not_canonical"}
	return {"kind": "ok", "reason": "", "prefs": v.value}


## Lê sem alterar nada. {state, reason, prefs (efetivas), currentKind}.
func load_prefs() -> Dictionary:
	var cur := _read(CURRENT)
	if cur["kind"] == "ok":
		return {"state": "ok", "reason": "", "prefs": cur["prefs"], "currentKind": "ok"}
	if cur["kind"] == "io":
		return {"state": "io_error", "reason": cur["reason"], "prefs": Prefs.defaults(), "currentKind": "io"}
	var prev := _read(PREVIOUS)
	if prev["kind"] == "ok" and cur["kind"] != "unknown_version":
		return {"state": "recovered", "reason": cur["reason"], "prefs": prev["prefs"], "currentKind": cur["kind"]}
	if cur["kind"] == "missing":
		return {"state": "missing", "reason": "", "prefs": Prefs.defaults(), "currentKind": "missing"}
	return {"state": cur["kind"], "reason": cur["reason"], "prefs": Prefs.defaults(), "currentKind": cur["kind"]}


## Grava `prefs`. Recusas antes de tocar no disco: valores inválidos,
## arquivo atual inválido/desconhecido sem `replace_invalid`, leitura falha.
func save_prefs(prefs: Dictionary, replace_invalid: bool = false) -> Result:
	var enc := encode(prefs)
	if not enc.is_ok:
		return enc
	var bytes: PackedByteArray = enc.value
	if _fs.make_dir(_root) != OK:
		return _pre("dir_unavailable")
	var cur := _read(CURRENT)
	if cur["kind"] == "io":
		return _pre("current_unreadable")
	var invalid: bool = cur["kind"] in ["corrupt", "unknown_version"]
	if invalid and not replace_invalid:
		return Result.failure(Result.INVALID_STATE, {"reason": "invalid_file_present", "kind": cur["kind"], "indeterminate": false})
	if _fs.write(path(TEMP), bytes) != OK:
		_fs.remove(path(TEMP))
		return _pre("write_failed")
	var back := _read(TEMP)
	if back["kind"] != "ok" or not Prefs.equals(back["prefs"], prefs):
		_fs.remove(path(TEMP))
		return _pre("verify_failed")
	if cur["kind"] == "ok":
		if _fs.rename(path(CURRENT), path(PREVIOUS)) != OK:
			_fs.remove(path(TEMP))
			return _pre("backup_failed")
	elif invalid:
		if _fs.rename(path(CURRENT), path(REJECTED)) != OK:
			_fs.remove(path(TEMP))
			return _pre("preserve_failed")
	if _fs.rename(path(TEMP), path(CURRENT)) != OK:
		_fs.remove(path(TEMP))
		return _pre("commit_failed")
	var check := _read(CURRENT)
	if check["kind"] != "ok" or not Prefs.equals(check["prefs"], prefs):
		return Result.failure(Result.INTERNAL_ERROR, {"reason": "commit_unverified", "indeterminate": true})
	return Result.success(prefs.duplicate())


## {kind: ok|missing|corrupt|unknown_version|io, reason, prefs?}
func _read(file: String) -> Dictionary:
	var p := path(file)
	if not _fs.file_exists(p):
		return {"kind": "missing", "reason": "missing"}
	var r: Result = _fs.read(p, MAX_BYTES)
	if not r.is_ok:
		if r.context.get("reason") == "file_too_large":
			return {"kind": "corrupt", "reason": "size"}
		return {"kind": "io", "reason": "read_failed"}
	return decode(r.value)


static func _pre(reason: String) -> Result:
	return Result.failure(Result.INTERNAL_ERROR, {"reason": reason, "indeterminate": false})
