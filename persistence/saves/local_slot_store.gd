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
##
## Correções da auditoria (rodada 1):
## - C01: gravação recusada se QUALQUER cópia do slot for incompatível,
##   ilegível ou de formato desconhecido (sem a assinatura F1KS); só cópias
##   comprovadamente deste formato e corrompidas podem ser substituídas.
##   Cópias válidas de carreiras diferentes no mesmo slot = conflito
##   (`mixed_careers`): nem carga nem gravação. Carga recusada se a mesma
##   carreira aparecer em outro slot.
## - C02: ordem incerta é explícita: `continue_target()` não escolhe
##   sozinho se algum slot ocupado tem cópia sem ordem confiável ou se há
##   empate de commit; gravação recusada (`order_uncertain`) enquanto houver
##   cópia ilegível em qualquer slot (a ordem dela poderia voltar e repetir).
##   Rename feito com releitura falha = `commit_unverified` indeterminado.
## - C04: a varredura guarda só metadados por cópia; o envelope e a sessão
##   validada são relidos apenas para a cópia candidata.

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
## Motivos lógicos tratados como incompatibilidade (não corrupção), qualquer
## que seja o código com que cheguem.
const INCOMPATIBLE_REASONS := ["v1_name_incompatible", "catalog_version_mismatch", "unsupported_phase"]
## DEV-011 (A4): só estes códigos provam que o dado é inválido e permitem
## `corrupt`, que uma gravação posterior pode substituir. Qualquer outro
## (NOT_IMPLEMENTED, INTERNAL_ERROR...) é incompatível: a cópia é preservada.
const CORRUPT_CODES := [Result.INVALID_ARGUMENT, Result.INVALID_STATE]

var _fs
var _root: String
var _validator: Callable
var _summarize: Callable  # sessão validada -> Dictionary primitivo (C05)
var _busy := false


## summarize: resumo compacto da sessão validada para os cartões (C05),
## injetado pela composição; sem ele, o resumo fica vazio.
func _init(fs, root: String, validator: Callable, summarize: Callable = Callable()) -> void:
	_fs = fs
	_root = root
	_validator = validator
	_summarize = summarize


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


## Alvo de "Continuar" (C02): {state: "none"} sem saves; {state: "uncertain",
## reason} quando não se pode saber qual foi o último (slot ocupado com cópia
## sem ordem confiável, ou empate de commit); senão {state: "found", info}.
func continue_target() -> Dictionary:
	return continue_target_of(list_slots())


static func continue_target_of(slots: Array) -> Dictionary:
	var best := {}
	var tie := false
	for info: Dictionary in slots:
		if info["state"] in ["empty", "deleting"]:
			continue
		if info["orderUnknown"]:
			return {"state": "uncertain", "reason": "order_unknown", "slot": info["slot"]}
		if best.is_empty() or info["maxCommit"] > best["maxCommit"]:
			best = info
			tie = false
		elif info["maxCommit"] == best["maxCommit"]:
			tie = true
	if best.is_empty():
		return {"state": "none"}
	if tie:
		return {"state": "uncertain", "reason": "order_tie", "slot": best["slot"]}
	return {"state": "found", "info": best}


## careerIds de todas as cópias legíveis dos cinco slots (C03).
func known_career_ids() -> Array:
	var out: Array = []
	for i in range(1, SLOT_COUNT + 1):
		for id in _careers_in(_scan(i)):
			if not out.has(id):
				out.append(id)
	return out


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
	if not pick.is_empty():
		for other in range(1, SLOT_COUNT + 1):
			if other != n and _careers_in(_scan(other)).has(pick["careerId"]):
				return Result.failure(Result.INVALID_STATE, {"reason": "career_in_other_slot"})
	if s["state"] == "ok" and generation in [0, pick["generation"]]:
		return _loaded(n, pick, false)
	if pick.is_empty():
		return Result.failure(Result.NOT_IMPLEMENTED if s["state"] == "incompatible" else Result.INVALID_STATE,
				{"reason": "slot_" + s["state"], "cause": s["reason"]})
	if generation != pick["generation"]:
		if s["state"] == "incompatible":  # incompatível nunca vira recuperação implícita
			return Result.failure(Result.NOT_IMPLEMENTED, {"reason": "slot_incompatible", "cause": s["reason"],
					"olderGeneration": pick["generation"]})
		return Result.failure(Result.INVALID_STATE, {"reason": "requires_confirmation", "generation": pick["generation"],
				"state": s["state"]})
	return _loaded(n, pick, true)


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
		# O rename aconteceu: o novo save PODE estar publicado. Estado
		# indeterminado — quem chama precisa reconciliar relendo o slot.
		return Result.failure(Result.INTERNAL_ERROR, {"reason": "commit_unverified", "indeterminate": true,
				"generation": order["generation"]})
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
	for c: Dictionary in s["copies"]:
		match c["kind"]:
			"incompatible":
				return "slot_incompatible"  # qualquer cópia, não só a principal
			"foreign":
				return "slot_unknown_copy"
			"io":
				return "slot_unreadable"  # geração desconhecida: poderia duplicar
	var careers := _careers_in(s)
	if careers.size() > 1:
		return "slot_mixed_careers"
	if not careers.is_empty() and careers[0] != career_id:
		return "slot_belongs_to_other_career"
	for other in range(1, SLOT_COUNT + 1):
		if other == n:
			continue
		if _careers_in(all[other]).has(career_id):
			return "career_in_other_slot"
		if all[other]["copies"].any(func(c: Dictionary) -> bool: return c["kind"] == "io"):
			return "order_uncertain"  # a ordem dessa cópia pode voltar e repetir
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


## Alvo: arquivo ausente, depois cópia DESTE formato comprovadamente
## corrompida, depois a válida mais antiga. Nunca a cópia de carga (a mais
## recente válida). Incompatíveis, desconhecidas e ilegíveis já recusaram a
## gravação antes (C01).
func _target_file(s: Dictionary) -> String:
	var by_file := {}
	for c: Dictionary in s["copies"]:
		by_file[c["file"]] = c
	for f: String in COPY_FILES:
		if not by_file.has(f):
			return f
	for f: String in COPY_FILES:
		if by_file[f]["kind"] == "corrupt":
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


## Varredura somente leitura de um slot. Guarda só metadados por cópia
## (C04): envelope e sessão validada são descartados após a classificação.
func _scan(n: int) -> Dictionary:
	var dir := _dir(n)
	var s := {"slot": "slot:%d" % n, "state": "empty", "reason": "", "copies": [], "load": {}, "maxCommit": 0,
			"olderValid": false, "orderUnknown": false}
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
		else:
			s["orderUnknown"] = true
	_classify(s)
	return s


## Metadados de uma cópia: kind ok | corrupt (deste formato) | incompatible
## | foreign (sem a assinatura F1KS: origem desconhecida) | io.
func _read_copy(path: String, file: String, n: int) -> Dictionary:
	var meta := {"file": file, "kind": "io", "reason": "", "headerTrusted": false, "generation": 0, "commit": 0,
			"careerId": null}
	var raw: Result = _fs.read(path, Format.MAX_FILE)
	if not raw.is_ok:
		var too_big: bool = raw.context.get("reason") == "file_too_large"
		meta["kind"] = "incompatible" if too_big else "io"
		meta["reason"] = raw.context.get("reason")
		return meta
	var d := Format.decode(raw.value, n)
	for k in ["kind", "reason", "headerTrusted", "generation", "commit"]:
		meta[k] = d[k]
	if d["reason"] in ["not_a_save", "truncated_header"]:
		meta["kind"] = "foreign"
	if d["kind"] == "ok":
		meta["careerId"] = _career_id(d["envelope"])
		var v: Result = _validator.call(d["envelope"])
		if not v.is_ok:
			var why: String = str(v.context.get("reason", ""))
			meta["kind"] = "corrupt" if v.code in CORRUPT_CODES and not why in INCOMPATIBLE_REASONS else "incompatible"
			meta["reason"] = "snapshot_" + why
	return meta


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
	if _careers_in(s).size() > 1:
		_mark(s, "corrupt", "mixed_careers")  # nunca misturar históricos
		return
	s["load"] = ok[0] if not ok.is_empty() else {}
	var primary: Dictionary = trusted[0] if not trusted.is_empty() else {}
	var any_incompatible := copies.any(func(c: Dictionary) -> bool: return c["kind"] in ["incompatible", "foreign"])
	if not primary.is_empty() and primary["kind"] == "ok" and unknown == 0 and not any_incompatible:
		_mark(s, "ok", "")
	elif any_incompatible:
		var inc: Array = copies.filter(func(c: Dictionary) -> bool: return c["kind"] in ["incompatible", "foreign"])
		_mark(s, "incompatible", inc[0]["reason"])
		s["olderValid"] = not ok.is_empty()
	elif not ok.is_empty():
		_mark(s, "recoverable", primary.get("reason", "") if not primary.is_empty() and primary["kind"] != "ok" else "unknown_copy")
		s["olderValid"] = true
	elif copies.any(func(c: Dictionary) -> bool: return c["kind"] == "io"):
		_mark(s, "io_error", "read_failed")
	else:
		_mark(s, "corrupt", copies[0]["reason"])


func _mark(s: Dictionary, state: String, reason: String) -> void:
	s["state"] = state
	s["reason"] = reason


## DTO público do slot (C05): só valores primitivos e um resumo compacto.
## A sessão restaurada para validar a candidata é descartada aqui mesmo —
## a listagem retém no máximo um snapshot por vez, nunca cinco sessões.
## Se a releitura/validação da candidata falha entre a varredura e o
## resumo, o slot não é apresentado como válido: `ok` vira `io_error`
## (`changed_during_read` / `read_failed`) e nenhuma geração é oferecida.
func _public(s: Dictionary) -> Dictionary:
	var copies: Array = []
	for c: Dictionary in s["copies"]:
		copies.append({"file": c["file"], "kind": c["kind"], "reason": c["reason"], "generation": c["generation"],
				"commit": c["commit"], "headerTrusted": c["headerTrusted"]})
	var cand: Dictionary = s["load"]
	var summary := {}
	var state: String = s["state"]
	var reason: String = s["reason"]
	var older: bool = s["olderValid"]
	if not cand.is_empty():
		var full := _candidate(_slot_n(s), cand)
		if full.is_ok:
			summary = _summary_of(full.value["validated"])
		else:
			cand = {}
			older = false
			if state in ["ok", "recoverable"]:
				state = "io_error"
				reason = str(full.context.get("reason", "read_failed"))
	return {"slot": s["slot"], "state": state, "reason": reason, "copies": copies,
			"maxCommit": s["maxCommit"], "olderValid": older, "orderUnknown": s["orderUnknown"],
			"loadGeneration": cand.get("generation", 0), "loadCommit": cand.get("commit", 0), "summary": summary}


func _summary_of(validated: Variant) -> Dictionary:
	if not _summarize.is_valid():
		return {}
	var out: Variant = _summarize.call(validated)
	if typeof(out) != TYPE_DICTIONARY:
		return {}
	for k in out:  # defensivo: só valores primitivos, nunca objetos
		if typeof(out[k]) == TYPE_OBJECT or typeof(out[k]) in [TYPE_ARRAY, TYPE_DICTIONARY]:
			return {}
	return (out as Dictionary).duplicate()


static func _slot_n(s: Dictionary) -> int:
	return slot_index(s["slot"])


## Relê só a cópia candidata e devolve envelope + sessão validada; recusa
## se o arquivo mudou desde a varredura.
func _candidate(n: int, meta: Dictionary) -> Result:
	var raw: Result = _fs.read("%s/%s" % [_dir(n), meta["file"]], Format.MAX_FILE)
	if not raw.is_ok:
		return Result.failure(Result.INTERNAL_ERROR, {"reason": "read_failed"})
	var d := Format.decode(raw.value, n)
	if d["kind"] != "ok" or d["generation"] != meta["generation"] or d["commit"] != meta["commit"]:
		return Result.failure(Result.INVALID_STATE, {"reason": "changed_during_read"})
	var v: Result = _validator.call(d["envelope"])
	if not v.is_ok:
		return Result.failure(Result.INVALID_STATE, {"reason": "changed_during_read"})
	return Result.success({"envelope": d["envelope"], "validated": v.value})


func _loaded(n: int, pick: Dictionary, recovered: bool) -> Result:
	var full := _candidate(n, pick)
	if not full.is_ok:
		return full
	return Result.success({"envelope": full.value["envelope"], "validated": full.value["validated"],
			"generation": pick["generation"], "commit": pick["commit"], "recovered": recovered})


func _careers_in(s: Dictionary) -> Array:
	var out: Array = []
	for c: Dictionary in s["copies"]:
		var id: Variant = c.get("careerId")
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
