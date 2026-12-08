extends RefCounted
## TEC-002.1 — intermediário de diagnóstico da sessão (só na prévia).
##
## Repassa cada `execute` e `query` à sessão REAL, sem alterar comando,
## consulta nem resultado (o mesmo objeto Result é devolvido), e mede o tempo
## de resposta. Não é uma sessão falsa: não guarda estado, não decide nada e
## não fabrica resultados. A tela continua falando só com a interface pública
## que já usava (query/execute).
## Registra: todo comando (tipo, tempo, resultado e o patch descrito pela
## privacidade, sem textos livres; IDs de seleção só se o domínio aceitou o
## comando); consultas só quando falham ou passam de SLOW_QUERY_US. As demais
## consultas entram nas estatísticas agregadas. Um erro do motor durante o
## execute é registrado pelo logger só como categoria, sem texto.

const SET_DRAFT := "career:set_draft"
const SLOW_QUERY_US := 50000

var inner = null    # CareerSession real
var store = null    # diag_store.gd
var privacy = null  # diag_privacy.gd
## {tipo: {"n": int, "total_us": int, "max_us": int}} desde a última coleta.
var stats: Dictionary = {}


func _init(real_session, diag_store, diag_privacy) -> void:
	inner = real_session
	store = diag_store
	privacy = diag_privacy


func execute(command):
	var t0 := Time.get_ticks_usec()
	var r = inner.execute(command)
	var us := Time.get_ticks_usec() - t0
	var type: String = privacy.safe_type(command.type) if command != null else ""
	_count("comando " + type, us)
	var data := {"tipo": type, "tempo_ms": snappedf(us / 1000.0, 0.01), "resultado": privacy.describe_result(r)}
	if type == SET_DRAFT and command != null:
		var accepted: bool = r != null and ("is_ok" in r) and r.is_ok
		data["alteracoes"] = privacy.describe_patch(command.payload(), accepted)
	store.append("comando", data)
	return r


func query(q):
	var t0 := Time.get_ticks_usec()
	var r = inner.query(q)
	var us := Time.get_ticks_usec() - t0
	var type: String = privacy.safe_type(q.type) if q != null else ""
	_count("consulta " + type, us)
	if r == null or not r.is_ok or us > SLOW_QUERY_US:
		store.append("consulta", {"tipo": type, "tempo_ms": snappedf(us / 1000.0, 0.01),
				"resultado": privacy.describe_result(r), "lenta": us > SLOW_QUERY_US})
	return r


## Estatísticas acumuladas desde a última coleta (e zera o acumulador).
func take_stats() -> Dictionary:
	var out := {}
	for k: String in stats:
		var s: Dictionary = stats[k]
		out[k] = {"n": s["n"], "media_ms": snappedf(s["total_us"] / 1000.0 / maxi(1, s["n"]), 0.01),
				"max_ms": snappedf(s["max_us"] / 1000.0, 0.01)}
	stats.clear()
	return out


func _count(key: String, us: int) -> void:
	var s: Dictionary = stats.get(key, {"n": 0, "total_us": 0, "max_us": 0})
	s["n"] += 1
	s["total_us"] += us
	s["max_us"] = maxi(s["max_us"], us)
	stats[key] = s
