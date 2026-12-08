extends "res://core/contracts/ports/snapshot_store_port.gd"
## Serviço local de slots de carreira (DEV-008 §§1–4). Implementa
## SnapshotStorePort e acrescenta listagem, carga com recuperação explícita
## e exclusão transacional.
##
## Layout: <root>/slot_N/ (N = 1..5, IDs "slot:N" enumerados; nada vem do
## jogador), com até três cópias confirmadas em arquivos fixos rotativos
## (copy_a/b/c.f1s), o temporário `write.tmp` e o marcador de exclusão
## `deleting.marker`. Ordem das cópias: geração gravada no cabeçalho, nunca
## mtime ou nome. Ordem entre slots: contador global `commit` (máximo de
## todos os cabeçalhos confiáveis + 1), sem relógio.
##
## Gravação (tudo ou nada): valida o candidato (validador injetado =
## restauração completa) -> recusa slot incompatível, corrompido, em
## exclusão, de outra carreira ou carreira já presente em outro slot ->
## escreve `write.tmp` -> relê, confere hash, decodifica, compara exato e
## revalida -> PONTO DE COMMIT: rename do temporário sobre o alvo -> relê o
## alvo. O alvo é um arquivo ausente, depois uma cópia corrompida, depois a
## cópia válida mais antiga; a mais recente válida nunca é o alvo. Em falha
## antes do rename, nada confirmado muda; depois, as cópias anteriores
## continuam íntegras.
##
## Exclusão: grava o marcador (temporário + rename = commit lógico); depois
## remove cópias e temporário e, por último, o marcador. Com o marcador
## presente o slot está excluído (nunca ressuscita) e não aceita gravação
## até a limpeza terminar (nova exclusão conclui).
##
## Leitura e listagem não alteram arquivos. Diagnósticos não levam caminho,
## nome de equipe nem conteúdo de save.

const ExactCompare := preload("res://core/domain/values/exact_compare.gd")
const Format := preload("res://persistence/saves/save_file_format.gd")

## Raiz de produção, privada do aplicativo (pacote provisório: trocar o
## applicationId no futuro NÃO migra estes dados).
const DEFAULT_ROOT := "user://careers"
const SLOT_COUNT := 5
const COPY_FILES := ["copy_a.f1s", "copy_b.f1s", "copy_c.f1s"]
const TMP_FILE := "write.tmp"
const MARKER_FILE := "deleting.marker"
const MARKER_TMP := "deleting.tmp"
const MARKER_BYTES := "F1KS-DELETE-1"
const INT64_MAX := 9223372036854775807
## Motivos lógicos tratados como incompatibilidade (não corrupção).
const INCOMPATIBLE_REASONS := ["v1_name_incompatible", "catalog_version_mismatch", "unsupported_phase"]

var _fs
var _root: String
var _validator: Callable
var _busy := false


func _init(fs, root: String, validator: Callable) -> void:
	_fs = fs
	_root = root
	_validator = validator


static func slot_ids() -> Array[String]:
	var out: Array[String] = []
	for i in range(1, SLOT_COUNT + 1):
		out.append("slot:%d" % i)
	return out


static func slot_index(slot_id: Variant) -> int:
	if typeof(slot_id) != TYPE_STRING:
		return 0
	var i := slot_ids().find(slot_id)
	return i + 1


## Situação de um slot, só leitura. state: empty | ok | recoverable |
## incompatible | corrupt | deleting | io_error. Sem envelope (ver load_slot).
func inspect(slot_id: String) -> Result:
	var n := slot_index(slot_id)
	if n == 0:
		return _arg("unknown_slot")
	return Result.success(_public(_scan(n)))


func list_slots() -> Array:
	var out: Array = []
	for id in slot_ids():
		out.append(inspect(id).value)
	return out


## Slot do commit mais recente entre todos os cabeçalhos confiáveis (para
## "Continuar"), ou {} se não houver nenhum.
func last_committed() -> Dictionary:
	return last_committed_of(list_slots())


## O mesmo, sobre uma listagem já feita (evita varrer de novo).
static func last_committed_of(slots: Array) -> Dictionary:
	var best := {}
	for info: Dictionary in slots:
		if info["maxCommit"] > 0 and (best.is_empty() or info["maxCommit"] > best["maxCommit"]):
			best = info
	return best


## Porta: carrega só um slot "ok" (sem escolha de recuperação).
func read_snapshot(slot_id: String) -> Result:
	var r := load_slot(slot_id)
	if not r.is_ok:
		return r
	return Result.success((r.value["envelope"] as Dictionary).duplicate(true))


## Carrega o slot. `generation` > 0 confirma explicitamente uma cópia
## anterior (recuperação de corrupção ou escolha diante de incompatível).
## value: {envelope, validated (valor do validador), generation, commit,
## recovered}.
func load_slot(slot_id: String, generation: int = 0) -> Result:
	var n := slot_index(slot_id)
	if n == 0:
		return _arg("unknown_slot")
	var s := _scan(n)
	match s["state"]:
		"empty":
			return Result.failure(Result.NOT_FOUND, {"reason": "slot_empty"})
		"deleting":
			return Result.failure(Result.INVALID_STATE, {"reason": "deletion_pending"})
	var pick: Dictionary = s["load"]
	if s["state"] == "ok" and generation in [0, pick["generation"]]:
		return _loaded(pick, false)
	if pick.is_empty():
		return Result.failure(Result.NOT_IMPLEMENTED if s["state"] == "incompatible" else Result.INVALID_STATE,
				{"reason": "slot_" + s["state"], "cause": s["reason"]})
	if generation != pick["generation"]:
		if s["state"] == "incompatible":  # incompatível nunca vira recuperação implícita
			return Result.failure(Result.NOT_IMPLEMENTED, {"reason": "slot_incompatible", "cause": s["reason"],
					"olderGeneration": pick["generation"]})
		return Result.failure(Result.INVALID_STATE, {"reason": "requires_confirmation", "generation": pick["generation"],
				"state": s["state"]})
	return _loaded(pick, true)


## Porta: gravação tudo ou nada.
func write_snapshot(slot_id: String, envelope: Dictionary) -> Result:
	if _busy:
		return Result.failure(Result.INVALID_STATE, {"reason": "store_busy"})
	_busy = true
	var r := _write(slot_id, envelope)
	_busy = false
	return r


func delete_slot(slot_id: String) -> Result:
	if _busy:
		return Result.failure(Result.INVALID_STATE, {"reason": "store_busy"})
	_busy = true
	var r := _delete(slot_id)
	_busy = false
	return r


func _dir(n: int) -> String:
	return "%s/slot_%d" % [_root, n]


func _write(slot_id: String, envelope: Dictionary) -> Result:
	var n := slot_index(slot_id)
	if n == 0:
		return _arg("unknown_slot")
	var check: Result = _validator.call(envelope)
	if not check.is_ok:
		return Result.failure(Result.INVALID_ARGUMENT, {"reason": "invalid_snapshot", "cause": check.context.get("reason")})
	var career_id: Variant = _career_id(envelope)
	var all := {}
	for i in range(1, SLOT_COUNT + 1):
		all[i] = _scan(i)  # uma varredura por slot nesta operação
	var s: Dictionary = all[n]
	var refusal := _write_refusal(n, all, career_id)
	if not refusal.is_empty():
		return Result.failure(Result.INVALID_STATE, {"reason": refusal})
	var order := _next_order(all, n)
	if order.is_empty():
		return Result.failure(Result.INVALID_STATE, {"reason": "counter_overflow"})
	var encoded := Format.encode(n, order["generation"], order["commit"], envelope)
	if not encoded.is_ok:
		return encoded
	var dir := _dir(n)
	if _fs.make_dir(dir) != OK:
		return _io("make_dir_failed")
	var tmp := dir + "/" + TMP_FILE
	if _fs.remove(tmp) != OK:
		return _io("stale_temp_not_removed")
	if _fs.write(tmp, encoded.value) != OK:
		_fs.remove(tmp)
		return _io("write_failed")
	var verified := _verify(tmp, n, envelope, order)
	if not verified.is_ok:
		_fs.remove(tmp)
		return verified
	var target: String = dir + "/" + _target_file(s)
	if _fs.rename(tmp, target) != OK:
		_fs.remove(tmp)
		return _io("publish_failed")
	# Ponto de commit cumprido. A releitura só confirma; se falhar, as cópias
	# anteriores seguem íntegras e a listagem fará a recuperação.
	var after := _verify(target, n, envelope, order)
	if not after.is_ok:
		return Result.failure(Result.INTERNAL_ERROR, {"reason": "commit_unverified"})
	return Result.success({"generation": order["generation"], "commit": order["commit"]})


func _write_refusal(n: int, all: Dictionary, career_id: Variant) -> String:
	var s: Dictionary = all[n]
	match s["state"]:
		"deleting":
			return "deletion_pending"
		"incompatible":
			return "slot_incompatible"
		"corrupt":
			return "slot_corrupt"
		"io_error":
			return "slot_unreadable"
	if s["copies"].any(func(c: Dictionary) -> bool: return c["kind"] == "io"):
		return "slot_unreadable"  # geração desconhecida: poderia duplicar
	if s["state"] != "empty" and _career_of_slot(s) != career_id:
		return "slot_belongs_to_other_career"
	for other in range(1, SLOT_COUNT + 1):
		if other != n and _careers_in(all[other]).has(career_id):
			return "career_in_other_slot"
	return ""


## Releitura completa: hash, decodificação, slot/geração/ordem, igualdade
## exata com o que se pretendia gravar e validação lógica.
func _verify(path: String, n: int, envelope: Dictionary, order: Dictionary) -> Result:
	var raw: Result = _fs.read(path, Format.MAX_FILE)
	if not raw.is_ok:
		return _io("verify_read_failed")
	var d := Format.decode(raw.value, n)
	if d["kind"] != "ok" or d["generation"] != order["generation"] or d["commit"] != order["commit"]:
		return Result.failure(Result.INTERNAL_ERROR, {"reason": "verify_mismatch"})
	if not ExactCompare.equals(d["envelope"], envelope):
		return Result.failure(Result.INTERNAL_ERROR, {"reason": "verify_mismatch"})
	var again: Result = _validator.call(d["envelope"])
	if not again.is_ok:
		return Result.failure(Result.INTERNAL_ERROR, {"reason": "verify_invalid"})
	return Result.success(null)


func _next_order(all: Dictionary, n: int) -> Dictionary:
	var gen := 0
	for c: Dictionary in all[n]["copies"]:
		if c["headerTrusted"]:
			gen = maxi(gen, c["generation"])
	var commit := 0
	for other in range(1, SLOT_COUNT + 1):
		commit = maxi(commit, all[other]["maxCommit"])
	if gen >= INT64_MAX or commit >= INT64_MAX:
		return {}
	return {"generation": gen + 1, "commit": commit + 1}


## Alvo: arquivo ausente, depois corrompido/ilegível, depois o válido mais
## antigo. Nunca a cópia de carga (a mais recente válida).
func _target_file(s: Dictionary) -> String:
	var by_file := {}
	for c: Dictionary in s["copies"]:
		by_file[c["file"]] = c
	for f: String in COPY_FILES:
		if not by_file.has(f):
			return f
	for f: String in COPY_FILES:
		if by_file[f]["kind"] != "ok":
			return f
	var oldest: Dictionary = {}
	for f: String in COPY_FILES:
		var c: Dictionary = by_file[f]
		if oldest.is_empty() or c["generation"] < oldest["generation"]:
			oldest = c
	return oldest["file"]


func _delete(slot_id: String) -> Result:
	var n := slot_index(slot_id)
	if n == 0:
		return _arg("unknown_slot")
	var dir := _dir(n)
	if not _fs.dir_exists(dir):
		return Result.success({"committed": true, "cleaned": true})
	var marker := dir + "/" + MARKER_FILE
	if not _fs.file_exists(marker):
		var mtmp := dir + "/" + MARKER_TMP
		if _fs.write(mtmp, MARKER_BYTES.to_ascii_buffer()) != OK or _fs.rename(mtmp, marker) != OK:
			_fs.remove(mtmp)
			return _io("delete_not_committed")
	for f: String in COPY_FILES + [TMP_FILE, MARKER_TMP]:
		if _fs.remove(dir + "/" + f) != OK:
			return Result.failure(Result.INTERNAL_ERROR, {"reason": "cleanup_incomplete", "committed": true})
	if _fs.remove(marker) != OK:
		return Result.failure(Result.INTERNAL_ERROR, {"reason": "cleanup_incomplete", "committed": true})
	return Result.success({"committed": true, "cleaned": true})


## Varredura somente leitura de um slot, com envelopes e validação.
func _scan(n: int) -> Dictionary:
	var dir := _dir(n)
	var s := {"slot": "slot:%d" % n, "state": "empty", "reason": "", "copies": [], "load": {}, "maxCommit": 0,
			"olderValid": false}
	if not _fs.dir_exists(dir):
		return s
	if _fs.file_exists(dir + "/" + MARKER_FILE):
		s["state"] = "deleting"
		return s
	for f: String in COPY_FILES:
		var path: String = dir + "/" + f
		if _fs.file_exists(path):
			s["copies"].append(_read_copy(path, f, n))
	for c: Dictionary in s["copies"]:
		if c["headerTrusted"]:
			s["maxCommit"] = maxi(s["maxCommit"], c["commit"])
	_classify(s)
	return s


func _read_copy(path: String, file: String, n: int) -> Dictionary:
	var raw: Result = _fs.read(path, Format.MAX_FILE)
	if not raw.is_ok:
		var too_big: bool = raw.context.get("reason") == "file_too_large"
		return {"file": file, "kind": "incompatible" if too_big else "io", "reason": raw.context.get("reason"),
				"headerTrusted": false, "generation": 0, "commit": 0}
	var d := Format.decode(raw.value, n)
	d["file"] = file
	if d["kind"] == "ok":
		var v: Result = _validator.call(d["envelope"])
		if v.is_ok:
			d["validated"] = v.value
		else:
			var why: String = str(v.context.get("reason", ""))
			d["kind"] = "incompatible" if (v.code == Result.NOT_IMPLEMENTED or why in INCOMPATIBLE_REASONS) else "corrupt"
			d["reason"] = "snapshot_" + why
			d["careerId"] = _career_id(d["envelope"])
			d.erase("envelope")
	return d


func _classify(s: Dictionary) -> void:
	var copies: Array = s["copies"]
	if copies.is_empty():
		return
	var trusted := copies.filter(func(c: Dictionary) -> bool: return c["headerTrusted"])
	var unknown := copies.size() - trusted.size()
	var gens := {}
	for c: Dictionary in trusted:
		if gens.has(c["generation"]):
			_mark(s, "corrupt", "duplicate_generation")
			return
		gens[c["generation"]] = true
	trusted.sort_custom(func(a: Dictionary, b: Dictionary) -> bool: return a["generation"] > b["generation"])
	var ok := trusted.filter(func(c: Dictionary) -> bool: return c["kind"] == "ok")
	s["load"] = ok[0] if not ok.is_empty() else {}
	var primary: Dictionary = trusted[0] if not trusted.is_empty() else {}
	if not primary.is_empty() and primary["kind"] == "ok" and unknown == 0:
		_mark(s, "ok", "")
	elif not primary.is_empty() and primary["kind"] == "incompatible":
		_mark(s, "incompatible", primary["reason"])
		s["olderValid"] = not ok.is_empty()
	elif not ok.is_empty():
		_mark(s, "recoverable", primary.get("reason", "") if not primary.is_empty() and primary["kind"] != "ok" else "unknown_copy")
		s["olderValid"] = true
	elif copies.any(func(c: Dictionary) -> bool: return c["kind"] == "incompatible"):
		_mark(s, "incompatible", "incompatible_copy")
	elif copies.any(func(c: Dictionary) -> bool: return c["kind"] == "io"):
		_mark(s, "io_error", "read_failed")
	else:
		_mark(s, "corrupt", copies[0]["reason"])


func _mark(s: Dictionary, state: String, reason: String) -> void:
	s["state"] = state
	s["reason"] = reason


func _public(s: Dictionary) -> Dictionary:
	var copies: Array = []
	for c: Dictionary in s["copies"]:
		copies.append({"file": c["file"], "kind": c["kind"], "reason": c["reason"], "generation": c["generation"],
				"commit": c["commit"], "headerTrusted": c["headerTrusted"]})
	var cand: Dictionary = s["load"]
	return {"slot": s["slot"], "state": s["state"], "reason": s["reason"], "copies": copies,
			"maxCommit": s["maxCommit"], "olderValid": s["olderValid"],
			"loadGeneration": cand.get("generation", 0), "loadCommit": cand.get("commit", 0),
			"validated": cand.get("validated")}


func _loaded(pick: Dictionary, recovered: bool) -> Result:
	return Result.success({"envelope": (pick["envelope"] as Dictionary).duplicate(true), "validated": pick["validated"],
			"generation": pick["generation"], "commit": pick["commit"], "recovered": recovered})


func _career_of_slot(s: Dictionary) -> Variant:
	var cand: Dictionary = s["load"]
	return _career_id(cand["envelope"]) if cand.has("envelope") else null


func _careers_in(s: Dictionary) -> Array:
	var out: Array = []
	for c: Dictionary in s["copies"]:
		var id: Variant = _career_id(c["envelope"]) if c.has("envelope") else c.get("careerId")
		if id != null and not out.has(id):
			out.append(id)
	return out


static func _career_id(envelope: Variant) -> Variant:
	if typeof(envelope) != TYPE_DICTIONARY:
		return null
	var payload: Variant = (envelope as Dictionary).get("payload")
	if typeof(payload) != TYPE_DICTIONARY or typeof(payload.get("state")) != TYPE_DICTIONARY:
		return null
	return payload["state"].get("careerId")


func _arg(reason: String) -> Result:
	return Result.failure(Result.INVALID_ARGUMENT, {"reason": reason})


func _io(reason: String) -> Result:
	return Result.failure(Result.INTERNAL_ERROR, {"reason": reason})
