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
##   settings.prev.tmp       temporário da cópia anterior
##   settings.rejected.json, settings.rejected.2.json, settings.rejected.3.json
##                           arquivos inválidos ou de versão desconhecida
##                           substituídos com autorização explícita (C01:
##                           nunca sobrescritos; cheios = recusa)
##
## Leitura (`load_prefs`, nunca altera arquivos):
##   ok             atual válido
##   missing        sem arquivo: padrões
##   recovered      atual ausente/inválido, anterior válido: valores dele
##   corrupt        atual inválido sem anterior válido: padrões, aviso
##   unknown_version  schemaVersion inteiro diferente de 1: padrões, aviso
##   io_error       leitura falhou: padrões, aviso
##   preserved      atual ausente, anterior inválido/desconhecido mantido:
##                  padrões, aviso (nunca "missing" com arquivo guardado)
## O arquivo inválido ou de versão desconhecida nunca é apagado nem
## sobrescrito em silêncio: gravar com ele presente exige
## `replace_invalid = true` (confirmação explícita do jogador), e seus bytes
## são COPIADOS e conferidos num nome livre de settings.rejected*.json antes
## do commit. Nenhum destino de cópia é sobrescrito (C01).
##
## Gravação (`save_prefs`, C01):
##   1. temporário -> flush/close -> releitura e validação;
##   2. cópia de segurança, sem tirar o atual do lugar:
##      - atual válido: copiado para settings.prev.tmp, conferido e renomeado
##        para settings.prev.json — só se o anterior estiver ausente ou for
##        válido; anterior inválido/desconhecido é preservado (sem cópia nova);
##      - atual inválido (autorizado): bytes copiados e conferidos num nome
##        livre de settings.rejected*.json (os três ocupados com outros bytes:
##        recusa `rejected_full`; bytes idênticos já guardados: reaproveita);
##   3. rename(temporário, atual) [COMMIT] — substituição atômica, sem
##      janela com o atual ausente;
##   4. releitura.
## Falha antes do commit: o atual continua onde estava, intacto. Falha na
## releitura final: `commit_unverified` com `indeterminate: true` — resolver
## relendo (`load_prefs`). Sem fsync: não há garantia contra perda de energia
## (pendência física do DEV-010).

const Result := preload("res://core/contracts/result.gd")
const Prefs := preload("res://core/contracts/preferences.gd")
const LocalSaveFs := preload("res://persistence/saves/local_save_fs.gd")
const StrictJson := preload("res://persistence/catalogs/strict_json_parser.gd")

const PARSE_LIMITS := {"max_bytes": 4096, "max_depth": 4, "max_array_items": 0, "max_object_members": 16,
		"max_string_bytes": 64}

const DEFAULT_ROOT := "user://preferences"
const MAX_BYTES := 4096
## Teto para guardar (copiar) um arquivo inválido; maior que isso: recusa.
const PRESERVE_MAX := 1048576
const CURRENT := "settings.json"
const PREVIOUS := "settings.prev.json"
const TEMP := "settings.tmp"
const PREVIOUS_TEMP := "settings.prev.tmp"
const REJECTED := "settings.rejected.json"
const REJECTED_SLOTS: Array[String] = ["settings.rejected.json", "settings.rejected.2.json", "settings.rejected.3.json"]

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
		if prev["kind"] in ["corrupt", "unknown_version", "io"]:
			return {"state": "preserved", "reason": prev["reason"], "prefs": Prefs.defaults(), "currentKind": "missing"}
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
	var backup := _backup(cur["kind"], invalid)
	if not backup.is_ok:
		_fs.remove(path(TEMP))
		return backup
	if _fs.rename(path(TEMP), path(CURRENT)) != OK:
		_fs.remove(path(TEMP))
		return _pre("commit_failed")
	var check := _read(CURRENT)
	if check["kind"] != "ok" or not Prefs.equals(check["prefs"], prefs):
		return Result.failure(Result.INTERNAL_ERROR, {"reason": "commit_unverified", "indeterminate": true})
	return Result.success(prefs.duplicate())


## Passo 2 da gravação: cópia de segurança do atual, sem movê-lo nem
## sobrescrever nenhuma cópia que não seja um anterior válido.
func _backup(current_kind: String, invalid: bool) -> Result:
	if current_kind != "ok" and not invalid:
		return Result.success(null)  # atual ausente: nada a guardar
	var raw: Result = _fs.read(path(CURRENT), PRESERVE_MAX)
	if not raw.is_ok:
		return _pre("current_unreadable")
	if current_kind == "ok":
		var prev := _read(PREVIOUS)
		if prev["kind"] == "io":
			return _pre("previous_unreadable")
		if prev["kind"] in ["corrupt", "unknown_version"]:
			return Result.success(null)  # anterior desconhecido: preservado
		if not _copy_verified(raw.value, PREVIOUS_TEMP):
			_fs.remove(path(PREVIOUS_TEMP))
			return _pre("backup_failed")
		if _fs.rename(path(PREVIOUS_TEMP), path(PREVIOUS)) != OK:
			_fs.remove(path(PREVIOUS_TEMP))
			return _pre("backup_failed")
		return Result.success(null)
	for slot: String in REJECTED_SLOTS:
		if not _fs.file_exists(path(slot)):
			if _copy_verified(raw.value, slot):
				return Result.success(null)
			_fs.remove(path(slot))  # cópia parcial criada agora: não ocupa o nome
			return _pre("preserve_failed")
		var kept: Result = _fs.read(path(slot), PRESERVE_MAX)
		if not kept.is_ok:
			return _pre("preserve_failed")
		if kept.value == raw.value:
			return Result.success(null)  # os mesmos bytes já estão guardados
	return Result.failure(Result.INVALID_STATE, {"reason": "rejected_full", "indeterminate": false})


## Grava `bytes` em `file` (nome livre ou temporário) e confere byte a byte.
func _copy_verified(bytes: PackedByteArray, file: String) -> bool:
	if _fs.write(path(file), bytes) != OK:
		return false
	var back: Result = _fs.read(path(file), PRESERVE_MAX)
	return back.is_ok and back.value == bytes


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
