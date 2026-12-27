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
## Gravação (tudo ou nada): só aceita ValidatedSnapshot, já validado por quem o
## capturou (DEV-026A §4.1), e não o valida outra vez -> recusa slot incompatível, corrompido, em
## exclusão, de outra carreira ou carreira já presente em outro slot (abaixo) ->
## escreve `write.tmp` -> relê, confere byte a byte, decodifica e recodifica
## para os mesmos bytes -> PONTO DE COMMIT: rename do temporário sobre o alvo -> relê o alvo e
## confere byte a byte. O alvo é um arquivo ausente, depois uma cópia corrompida, depois a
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
##   (`mixed_careers`): nem carga nem gravação.
## - C02: ordem incerta é explícita: `continue_target()` não escolhe
##   sozinho se algum slot ocupado tem cópia sem ordem confiável ou se há
##   empate de commit; gravação recusada (`order_uncertain`) enquanto houver
##   cópia ilegível em qualquer slot (a ordem dela poderia voltar e repetir).
##   Rename feito com releitura falha = `commit_unverified` indeterminado.
## - C04: a varredura guarda só metadados por cópia; o envelope e a sessão
##   validada são relidos apenas para a cópia candidata.
##
## Conferência proporcional ao uso (PERF-025):
## - Listar e carregar conferem cabeçalho e SHA-256 de todas as cópias, e só a
##   candidata é decodificada e validada; recusada, a próxima passa a candidata.
##   Uma cópia mais antiga íntegra nos bytes mas recusada pela validação só
##   aparece quando chega a sua vez, ou ao gravar.
## - Gravar confere por inteiro TODAS as cópias do próprio slot (C01).
## - Cópia já aprovada por esta instância não é validada outra vez enquanto os
##   bytes forem os mesmos (`_approved`). Recusas nunca são lembradas.
## - DEV-026A §4.7: ao gravar, a cópia do formato 2 com índice igual ao do jogo em
##   uso é compatível sem validação; ela NÃO entra em `_approved`. Índice diferente
##   ou formato 1: validação completa.
##
## A mesma carreira em mais de um slot (DEV-026A §4.8). Slot TRAVADO = com cópia
## incompatível ou `foreign`: não recebe gravação e nada nele é apagado.
## - Se todo outro slot com a carreira está travado, carregar e gravar são livres.
## - Abrir de um slot travado havendo outro destravado: só por escolha
##   (`copy_cannot_be_saved`); essa sessão não pode ser salva em lugar nenhum.
## - Dois ou mais destravados: carregar só por escolha (`career_in_two_slots`), e a
##   sessão grava só no slot de onde veio (`origin`). A escolha não fica em disco.

const ValidatedSnapshot := preload("res://core/domain/career/validated_snapshot.gd")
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
## Limite da memória de cópias aprovadas; existem no máximo 15 cópias vivas.
const MAX_APPROVED := 64
## Tipos de cópia que travam o slot.
const LOCKING_KINDS := ["incompatible", "foreign"]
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
var _validator: Callable  # snapshot -> Result(ValidatedSnapshot)
var _known_index: Callable  # -> CareerSnapshot.current_index do jogo, ou {} se não abriu
var _busy := false
## Impressão digital do arquivo -> resumo do cartão, das cópias já aprovadas.
var _approved := {}
## Impressões das cópias aceitas só pelo índice: compatíveis, nunca validadas.
var _by_index := {}


## `known_index` ausente ou {}: nenhuma cópia é aceita só pelo índice.
func _init(fs, root: String, validator: Callable, known_index: Callable = Callable()) -> void:
	_fs = fs
	_root = root
	_validator = validator
	_known_index = known_index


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


## `inspect` dos cinco, e em cada um `sharedWith`: os outros slots destravados com a
## mesma carreira.
func list_slots() -> Array:
	var out: Array = []
	for id in slot_ids():
		out.append(inspect(id).value)
	for info: Dictionary in out:
		info["sharedWith"] = out.filter(func(o: Dictionary) -> bool:
			return o["slot"] != info["slot"] and not o["locked"] and info["careerId"] != null and o["careerId"] == info["careerId"]).map(
			func(o: Dictionary) -> String: return o["slot"])
	return out


## Alvo de "Continuar" (C02): {state: "none"} sem saves; {state: "uncertain",
## reason} quando não se pode saber qual foi o último (slot ocupado com cópia
## sem ordem confiável, empate de commit, ou a carreira do último em mais de um slot
## destravado); senão {state: "found", info}.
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
	if not best.get("locked", false) and not (best.get("sharedWith", []) as Array).is_empty():
		return {"state": "uncertain", "reason": "career_in_two_slots", "slot": best["slot"]}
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
## `chosen`: o jogador escolheu este slot sabendo que a carreira está em outro.
## value: {envelope: como está no arquivo, validated: ValidatedSnapshot, generation,
## commit, recovered}.
func load_slot(slot_id: String, generation: int = 0, chosen: bool = false) -> Result:
	var n := slot_index(slot_id)
	if n == 0:
		return _arg("unknown_slot")
	var s := _scan(n)
	match s["state"]:
		"empty":
			return Result.failure(Result.NOT_FOUND, {"reason": "slot_empty"})
		"deleting":
			return Result.failure(Result.INVALID_STATE, {"reason": "deletion_pending"})
	var opened := _open_candidate(s)  # pode trocar a candidata e o estado
	var pick: Dictionary = s["load"]
	if not pick.is_empty():
		var others := _unlocked_with(pick["careerId"], n, _scan_others(n))
		if not others.is_empty() and not chosen:
			return Result.failure(Result.INVALID_STATE, {"reason": "copy_cannot_be_saved" if _is_locked(s) else "career_in_two_slots",
					"slots": others})
	if s["state"] == "ok" and generation in [0, pick["generation"]]:
		return _loaded(opened, pick, false)
	if pick.is_empty():
		return Result.failure(Result.NOT_IMPLEMENTED if s["state"] == "incompatible" else Result.INVALID_STATE,
				{"reason": "slot_" + s["state"], "cause": s["reason"]})
	if generation != pick["generation"]:
		if s["state"] == "incompatible":  # incompatível nunca vira recuperação implícita
			return Result.failure(Result.NOT_IMPLEMENTED, {"reason": "slot_incompatible", "cause": s["reason"],
					"olderGeneration": pick["generation"]})
		return Result.failure(Result.INVALID_STATE, {"reason": "requires_confirmation", "generation": pick["generation"],
				"state": s["state"]})
	return _loaded(opened, pick, true)


## Porta: gravação tudo ou nada. `origin`: slot de onde a sessão veio ou onde já foi
## gravada; só ele pode receber uma carreira que está em outro slot destravado.
func write_snapshot(slot_id: String, snapshot: Variant, origin: String = "") -> Result:
	if not snapshot is ValidatedSnapshot:
		return _arg("snapshot_not_validated")
	if _busy:
		return Result.failure(Result.INVALID_STATE, {"reason": "store_busy"})
	_busy = true
	var r := _write(slot_id, snapshot, origin)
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


func _write(slot_id: String, snapshot: ValidatedSnapshot, origin: String) -> Result:
	var n := slot_index(slot_id)
	if n == 0:
		return _arg("unknown_slot")
	var known := _known()
	if not known.is_empty() and not Format.is_current(Format.index_for(snapshot.envelope()), known):
		return _arg("snapshot_of_other_app")
	var all := {}
	for i in range(1, SLOT_COUNT + 1):
		all[i] = _scan(i, i == n)  # uma varredura por slot nesta operação
	var s: Dictionary = all[n]
	var refusal := _write_refusal(n, all, snapshot.career_id(), origin)
	if not refusal.is_empty():
		return Result.failure(Result.INVALID_STATE, {"reason": refusal})
	var order := _next_order(all, n)
	if order.is_empty():
		return Result.failure(Result.INVALID_STATE, {"reason": "counter_overflow"})
	var encoded := Format.encode(n, order["generation"], order["commit"], snapshot.envelope())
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
	var verified := _verify_bytes(tmp, encoded.value)
	# Os bytes gravados voltam a ser um snapshot, e ele recodifica para os mesmos
	# bytes: é o que se validou, sem restaurar uma sessão para conferir.
	if verified.is_ok and Format.decode(encoded.value, n, known)["kind"] != "ok":
		verified = Result.failure(Result.INTERNAL_ERROR, {"reason": "verify_mismatch"})
	if not verified.is_ok:
		_fs.remove(tmp)
		return verified
	var target: String = dir + "/" + _target_file(s)
	if _fs.rename(tmp, target) != OK:
		_fs.remove(tmp)
		return _io("publish_failed")
	# Ponto de commit cumprido. A releitura só confirma; se falhar, as cópias
	# anteriores seguem íntegras e a listagem fará a recuperação.
	var after := _verify_bytes(target, encoded.value)
	if not after.is_ok:
		# O rename aconteceu: o novo save PODE estar publicado. Estado
		# indeterminado — quem chama precisa reconciliar relendo o slot.
		return Result.failure(Result.INTERNAL_ERROR, {"reason": "commit_unverified", "indeterminate": true,
				"generation": order["generation"]})
	_approve(Format.fingerprint(encoded.value), snapshot)
	return Result.success({"generation": order["generation"], "commit": order["commit"]})


func _write_refusal(n: int, all: Dictionary, career_id: String, origin: String) -> String:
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
	if not _unlocked_with(career_id, n, all).is_empty() and (slot_index(origin) != n or careers.is_empty()):
		return "career_in_other_slot"
	for other in range(1, SLOT_COUNT + 1):
		if other != n and all[other]["copies"].any(func(c: Dictionary) -> bool: return c["kind"] == "io"):
			return "order_uncertain"  # a ordem dessa cópia pode voltar e repetir
	return ""


## O arquivo tem exatamente os bytes que se pretendia gravar?
func _verify_bytes(path: String, bytes: PackedByteArray) -> Result:
	var raw: Result = _fs.read(path, Format.MAX_FILE)
	if not raw.is_ok:
		return _io("verify_read_failed")
	return Result.success(null) if raw.value == bytes else Result.failure(Result.INTERNAL_ERROR, {"reason": "verify_mismatch"})


func _scan_others(n: int) -> Dictionary:
	var out := {}
	for other in range(1, SLOT_COUNT + 1):
		if other != n:
			out[other] = _scan(other)
	return out


static func _is_locked(s: Dictionary) -> bool:
	return s["copies"].any(func(c: Dictionary) -> bool: return c["kind"] in LOCKING_KINDS)


## Os slots destravados, fora `n`, com cópia de `career_id`.
func _unlocked_with(career_id: Variant, n: int, all: Dictionary) -> Array[String]:
	var out: Array[String] = []
	for other in range(1, SLOT_COUNT + 1):
		if other != n and not _is_locked(all[other]) and _careers_in(all[other]).has(career_id):
			out.append(all[other]["slot"])
	return out


## Índice do que este jogo grava, ou {}.
func _known() -> Dictionary:
	return _known_index.call() if _known_index.is_valid() else {}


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
## Sem `validate`, "ok" quer dizer íntegra nos bytes (ver _open_candidate).
func _scan(n: int, validate: bool = false) -> Dictionary:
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
			s["copies"].append(_read_copy(path, f, n, validate))
	for c: Dictionary in s["copies"]:
		if c["headerTrusted"]:
			s["maxCommit"] = maxi(s["maxCommit"], c["commit"])
		else:
			s["orderUnknown"] = true
	_classify(s)
	return s


## Metadados de uma cópia: kind ok | corrupt (deste formato) | incompatible
## | foreign (sem a assinatura F1KS: origem desconhecida) | io.
func _read_copy(path: String, file: String, n: int, validate: bool) -> Dictionary:
	var meta := {"file": file, "kind": "io", "reason": "", "headerTrusted": false, "generation": 0, "commit": 0,
			"careerId": null, "fingerprint": ""}
	var known := _known()
	var raw: Result = _fs.read(path, Format.MAX_FILE)
	if not raw.is_ok:
		var too_big: bool = raw.context.get("reason") == "file_too_large"
		meta["kind"] = "incompatible" if too_big else "io"
		meta["reason"] = raw.context.get("reason")
		return meta
	var d := Format.peek(raw.value, n, known)
	for k in ["kind", "reason", "headerTrusted", "generation", "commit"]:
		meta[k] = d[k]
	if d["reason"] in ["not_a_save", "truncated_header"]:
		meta["kind"] = "foreign"
	meta["careerId"] = d.get("careerId")
	if d["kind"] == "ok":
		meta["fingerprint"] = Format.fingerprint(raw.value)
		if validate and not _approved.has(meta["fingerprint"]) and not _by_index.has(meta["fingerprint"]):
			if Format.is_current(d.get("index", {}), known):
				_remember(_by_index, meta["fingerprint"], true)
			else:
				_check_content(meta, raw.value, n)
	return meta


## Decodifica e valida uma cópia íntegra nos bytes. Sucesso: {envelope,
## validated}. Recusa: null, e `meta` passa a dizer por quê.
func _check_content(meta: Dictionary, bytes: PackedByteArray, n: int) -> Variant:
	var d := Format.decode(bytes, n, _known())
	if d["kind"] != "ok":
		meta["kind"] = d["kind"]
		meta["reason"] = d["reason"]
		meta["careerId"] = null
		return null
	var v: Result = _validator.call(d["envelope"])
	if v.is_ok:
		_approve(meta["fingerprint"], v.value)
		return {"envelope": d["envelope"], "validated": v.value}
	var why: String = str(v.context.get("reason", ""))
	meta["kind"] = "corrupt" if v.code in CORRUPT_CODES and not why in INCOMPATIBLE_REASONS else "incompatible"
	meta["reason"] = "snapshot_" + why
	return null


func _approve(fingerprint: String, validated: ValidatedSnapshot) -> void:
	_remember(_approved, fingerprint, validated.summary())


static func _remember(memory: Dictionary, fingerprint: String, value: Variant) -> void:
	if memory.size() >= MAX_APPROVED:
		memory.clear()
	memory[fingerprint] = value


func _classify(s: Dictionary) -> void:
	var copies: Array = s["copies"]
	s["olderValid"] = false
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
	var any_incompatible := _is_locked(s)
	if not primary.is_empty() and primary["kind"] == "ok" and unknown == 0 and not any_incompatible:
		_mark(s, "ok", "")
	elif any_incompatible:
		var inc: Array = copies.filter(func(c: Dictionary) -> bool: return c["kind"] in LOCKING_KINDS)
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
## O snapshot da candidata é descartado aqui mesmo: a listagem retém no máximo um
## por vez. `locked`: há cópia de outra versão ou desconhecida. `careerId`: da
## candidata, só para comparar slots; não é mostrado.
## Se a releitura da candidata falha entre a varredura e o
## resumo, o slot não é apresentado como válido: `ok` vira `io_error`
## (`changed_during_read` / `read_failed`) e nenhuma geração é oferecida.
func _public(s: Dictionary) -> Dictionary:
	var full := _open_candidate(s, true)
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
		if full.is_ok:
			summary = (_approved[cand["fingerprint"]] as Dictionary).duplicate()
		else:
			cand = {}
			older = false
			if state in ["ok", "recoverable"]:
				state = "io_error"
				reason = str(full.context.get("reason", "read_failed"))
	return {"slot": s["slot"], "state": state, "reason": reason, "copies": copies,
			"maxCommit": s["maxCommit"], "olderValid": older, "orderUnknown": s["orderUnknown"],
			"loadGeneration": cand.get("generation", 0), "loadCommit": cand.get("commit", 0), "summary": summary,
			"locked": _is_locked(s), "careerId": cand.get("careerId"), "newestLoads": _is_newest(s, cand)}


## A candidata é a mais recente do slot, até onde se sabe a ordem?
static func _is_newest(s: Dictionary, cand: Dictionary) -> bool:
	return not cand.is_empty() and not s["orderUnknown"] \
			and s["copies"].all(func(c: Dictionary) -> bool: return c["generation"] <= cand["generation"])


## Relê a candidata de `s` e a valida. Recusada pelo conteúdo, `s` é reclassificado
## e a seguinte passa a candidata. Falha se o arquivo mudou desde a varredura.
## Sucesso: {envelope, validated}, ou null se não há candidata. Com
## `summary_only`, null também para a já aprovada: o resumo está em `_approved`.
func _open_candidate(s: Dictionary, summary_only: bool = false) -> Result:
	var n := slot_index(s["slot"])
	while not s["load"].is_empty():
		var meta: Dictionary = s["load"]
		var raw: Result = _fs.read("%s/%s" % [_dir(n), meta["file"]], Format.MAX_FILE)
		if not raw.is_ok:
			return Result.failure(Result.INTERNAL_ERROR, {"reason": "read_failed"})
		if Format.peek(raw.value, n, _known())["kind"] != "ok" or Format.fingerprint(raw.value) != meta["fingerprint"]:
			return Result.failure(Result.INVALID_STATE, {"reason": "changed_during_read"})
		if summary_only and _approved.has(meta["fingerprint"]):
			break
		var content: Variant = _check_content(meta, raw.value, n)
		if content != null:
			return Result.success(content)
		_classify(s)
	return Result.success(null)


func _loaded(opened: Result, pick: Dictionary, recovered: bool) -> Result:
	return opened if not opened.is_ok else Result.success(opened.value.merged({"generation": pick["generation"],
			"commit": pick["commit"], "recovered": recovered}))


func _careers_in(s: Dictionary) -> Array:
	var out: Array = []
	for c: Dictionary in s["copies"]:
		var id: Variant = c.get("careerId")
		if id != null and not out.has(id):
			out.append(id)
	return out


func _arg(reason: String) -> Result:
	return Result.failure(Result.INVALID_ARGUMENT, {"reason": reason})


func _io(reason: String) -> Result:
	return Result.failure(Result.INTERNAL_ERROR, {"reason": reason})
