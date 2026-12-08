extends RefCounted
## TEC-002.1 — relatório ZIP do diagnóstico e compartilhamento manual (só na prévia).
##
## O ZIP fica na pasta interna do app (user://.../exportacao/, só o mais
## recente é mantido) e contém:
##   LEIAME.txt      o que é o relatório e o que NÃO é registrado;
##   resumo.txt      resumo legível (aparelho, aberturas, contagens, desempenho);
##   dispositivo.json informações técnicas do aparelho (lista fechada);
##   eventos.json    todos os eventos estruturados;
##   eventos.txt     os mesmos eventos, uma linha legível por evento.
## Compartilhar só acontece quando o jogador toca no botão: abre a folha de
## compartilhamento do Android (ACTION_SEND) com o arquivo exposto pelo
## FileProvider que já vem no APK do Godot (${applicationId}.fileprovider,
## files-path "/"). Sem rede, servidor ou permissão nova; o destino é
## escolhido pelo jogador. Fora do Android, informa o caminho do arquivo.

const README := """Relatório de diagnóstico local — prévia experimental (TESTE DEV-006).

Gerado no próprio aparelho, só quando você tocou em "Compartilhar relatório".
Nada é enviado automaticamente: não há servidor, internet ou telemetria.

Como funciona a privacidade: só entra no relatório o que pertence a listas
fechadas definidas no jogo. Tudo o que está fora delas é omitido.

O que contém: etapas visitadas, toques em botões (só rótulos da interface e
nomes dos catálogos do jogo; outros rótulos aparecem como "[rótulo não
catalogado]"), comandos e consultas com tempos de resposta e códigos de
resultado da lista do jogo, erros e exceções como categoria, arquivo do jogo
e linha (sem o texto da mensagem), FPS, memória, ciclo de vida do app
(pausa, retomada, fechamento), dados técnicos do aparelho (modelo, versão do
Android, tela, GPU, memória total) e a versão e a fonte desta compilação.

O que NÃO contém: texto digitado (nome da equipe, cores; só o número de
caracteres), texto de mensagens de erro, identificadores do aparelho, número
de série, contas, localização, rede, caminhos de arquivos do aparelho ou
credenciais.

Arquivos: resumo.txt, eventos.txt (legíveis), eventos.json e dispositivo.json
(estruturados).
"""
const FILES: Array[String] = ["LEIAME.txt", "resumo.txt", "dispositivo.json", "eventos.json", "eventos.txt"]
const MIME := "application/zip"


## Gera o ZIP. Devolve {"ok", "caminho", "bytes", "eventos", "erro"}.
## Monta num arquivo ".parcial", confere cada etapa (inclusive o fechamento) e
## relê o resultado; só então substitui o relatório anterior. Em qualquer
## falha, o parcial é descartado e o último relatório íntegro é preservado.
## `name_base`: só para testes (nome fixo, para provocar colisão).
static func build_zip(store, device: Dictionary, name_base := "") -> Dictionary:
	var export_dir: String = store.dir.path_join(store.EXPORT_DIR)
	if DirAccess.make_dir_recursive_absolute(export_dir) != OK:
		return {"ok": false, "erro": "pasta de exportação indisponível"}
	var data: Dictionary = store.read_events()
	var events: Array = data["eventos"]
	var stamp := Time.get_datetime_string_from_system(true).replace(":", "").replace("-", "")
	var partial := export_dir.path_join("relatorio" + store.PARTIAL_SUFFIX)
	if FileAccess.file_exists(partial) and not store._remove(partial):
		return {"ok": false, "erro": "relatório parcial anterior não removido"}
	var contents := {
		"LEIAME.txt": README,
		"resumo.txt": summary_text(store, device, events, data["linhas_invalidas"]),
		"dispositivo.json": JSON.stringify(device, "  "),
		"eventos.json": JSON.stringify({"esquema": store.SCHEMA, "abertura_atual": store.launch_number,
				"abertura_anterior": store.previous_launch, "linhas_invalidas": data["linhas_invalidas"],
				"linhas_de_outro_esquema": data["linhas_de_outro_esquema"], "eventos": events}, "  "),
		"eventos.txt": events_text(events),
	}
	var err := _write_zip(partial, contents)
	if err.is_empty():
		err = _check_zip(partial, contents)
	# Publica o novo ANTES de remover o anterior (C05): nome livre, sem colisão.
	var path := _free_name(export_dir, name_base if not name_base.is_empty() else "diagnostico-tec002-%s" % stamp)
	if err.is_empty() and (path.is_empty() or DirAccess.rename_absolute(partial, path) != OK):
		err = "não foi possível publicar o ZIP"
	if not err.is_empty():
		store._remove(partial)
		return {"ok": false, "erro": err}  # o último relatório íntegro continua lá
	var warning := ""
	for old in store.export_files():
		if old != path and not store._remove(old):
			warning = "relatório anterior não removido"
	var f := FileAccess.open(path, FileAccess.READ)
	var size := f.get_length() if f != null else 0
	return {"ok": size > 0, "caminho": path, "bytes": size, "eventos": events.size(),
			"erro": "" if size > 0 else "ZIP vazio", "aviso": warning}


## Caminho ainda inexistente para o relatório (sufixo -2, -3... se o nome já existe).
static func _free_name(export_dir: String, base: String) -> String:
	for n in 100:
		var name := base + (".zip" if n == 0 else "-%d.zip" % (n + 1))
		var p := export_dir.path_join(name)
		if not FileAccess.file_exists(p) and not DirAccess.dir_exists_absolute(p):
			return p
	return ""


static func _write_zip(path: String, contents: Dictionary) -> String:
	var zip := ZIPPacker.new()
	if zip.open(path) != OK:
		return "não foi possível criar o ZIP"
	for name: String in FILES:
		if zip.start_file(name) != OK or zip.write_file((contents[name] as String).to_utf8_buffer()) != OK or zip.close_file() != OK:
			zip.close()
			return "falha ao gravar %s no ZIP" % name
	if zip.close() != OK:
		return "falha ao fechar o ZIP"
	return ""


## Relê o ZIP montado: todos os arquivos presentes e com o conteúdo gravado.
static func _check_zip(path: String, contents: Dictionary) -> String:
	var r := ZIPReader.new()
	if r.open(path) != OK:
		return "ZIP ilegível após a gravação"
	var err := ""
	for name: String in FILES:
		if r.read_file(name) != (contents[name] as String).to_utf8_buffer():
			err = "conteúdo de %s não confere" % name
			break
	r.close()
	return err


static func summary_text(store, device: Dictionary, events: Array, invalid: int) -> String:
	var counts := {}
	var fps: Array = []
	var mem_peak := -1.0
	var rss_peak := -1.0  # -1: indisponível (distinto de zero, C03)
	for ev: Dictionary in events:
		var k := str(ev.get("tipo", "?"))
		counts[k] = int(counts.get(k, 0)) + 1
		if k == "metricas":
			var d: Dictionary = ev.get("dados", {})
			fps.append(float(d.get("fps", 0)))
			mem_peak = maxf(mem_peak, float(d.get("memoria_godot_estatica_pico_mb", -1)))
			rss_peak = maxf(rss_peak, float(d.get("memoria_processo_pico_mb", -1)))
	var lines: Array[String] = ["RESUMO DO DIAGNÓSTICO — prévia TEC-002.1", ""]
	lines.append("Aparelho: %s, %s %s, %s núcleos, %s MB de RAM" % [device.get("modelo", "?"), device.get("sistema", "?"),
			device.get("versao_sistema", "?"), device.get("nucleos", "?"), device.get("memoria_fisica_mb", "?")])
	lines.append("Tela: %s px, janela %s px, área segura %s, %s Hz" % [device.get("tela_px"), device.get("janela_px"),
			device.get("area_segura_px"), device.get("taxa_atualizacao_hz")])
	lines.append("GPU: %s (%s), %s; renderizador %s" % [device.get("gpu"), device.get("gpu_fabricante"), device.get("api_grafica"), device.get("renderizador")])
	lines.append("Godot %s; build de depuração: %s" % [device.get("godot"), device.get("build_debug")])
	var b: Dictionary = device.get("compilacao", {}) if typeof(device.get("compilacao")) == TYPE_DICTIONARY else {}
	if b.get("disponivel", false):
		lines.append("Compilação: %s versão %s (%s), commit %s, árvore %s" % [b.get("pacote"), b.get("versao_nome"),
				b.get("versao_codigo"), b.get("commit"), b.get("arvore")])
	else:
		lines.append("Compilação: metadados indisponíveis (execução fora do APK experimental)")
	lines.append("")
	lines.append("Abertura atual do app: nº %d" % store.launch_number)
	var prev: Dictionary = store.previous_launch
	if prev.is_empty():
		lines.append("Abertura anterior: nenhuma registrada")
	elif prev.get("encerramento_limpo", false):
		lines.append("Abertura anterior (nº %s): encerrou normalmente" % prev.get("abertura"))
	else:
		lines.append("Abertura anterior (nº %s): SEM encerramento normal; último ciclo \"%s\" em %s. %s" % [prev.get("abertura"),
				prev.get("ultimo_ciclo"), prev.get("utc"), classify(prev)])
	lines.append("Eventos: %d (linhas inválidas ignoradas: %d)" % [events.size(), invalid])
	var keys := counts.keys()
	keys.sort()
	for k in keys:
		lines.append("  %s: %d" % [k, counts[k]])
	if not fps.is_empty():
		lines.append("FPS (amostras de %d s): mín %.1f, média %.1f, máx %.1f" % [10, fps.min(),
				fps.reduce(func(a, b): return a + b, 0.0) / fps.size(), fps.max()])
		lines.append("Memória: pico da RAM do processo %s; pico da memória estática do Godot %s" % [_mb(rss_peak), _mb(mem_peak)])
	lines.append("Armazenamento: %d de %d bytes" % [store.total_bytes(), store.capacity_bytes()])
	return "\n".join(lines) + "\n"


## Interpretação da abertura anterior sem encerramento normal.
## Valor em MB ou "indisponível" (negativo = não medido; nunca mostrado como zero).
static func _mb(v: float) -> String:
	return "indisponível" if v < 0.0 else "%.1f MB" % v


static func classify(prev: Dictionary) -> String:
	if str(prev.get("ultimo_ciclo", "")) in ["pausa", "foco_perdido"]:
		return "Provável encerramento pelo Android com o app em segundo plano (pode ser normal)."
	return "Provável fechamento inesperado (falha ou travamento) com o app em uso."


static func events_text(events: Array) -> String:
	var out := PackedStringArray()
	for ev: Dictionary in events:
		out.append("%s  abertura %s  #%s  %-14s %s" % [ev.get("utc", ""), ev.get("abertura", ""), ev.get("seq", ""),
				ev.get("tipo", ""), JSON.stringify(ev.get("dados", {}))])
	return "\n".join(out) + "\n"


## Abre a folha de compartilhamento do Android. Devolve {"ok", "metodo", "mensagem"}.
## Só age quando chamado pelo toque no botão; nunca envia nada sozinho.
static func share(zip_path: String) -> Dictionary:
	var abs_path := ProjectSettings.globalize_path(zip_path)
	if not OS.has_feature("android"):
		return {"ok": false, "metodo": "indisponivel", "caminho": abs_path,
				"mensagem": "Compartilhamento disponível só no Android. Relatório %s salvo na pasta interna do app." % zip_path.get_file()}
	if Engine.has_singleton("AndroidRuntime"):
		var rt = Engine.get_singleton("AndroidRuntime")
		var activity = rt.getActivity()
		var Intent = JavaClassWrapper.wrap("android.content.Intent")
		var FileClass = JavaClassWrapper.wrap("java.io.File")
		var Provider = JavaClassWrapper.wrap("androidx.core.content.FileProvider")
		if activity != null and Intent != null and FileClass != null and Provider != null:
			var uri = Provider.getUriForFile(activity, str(activity.getPackageName()) + ".fileprovider", FileClass.File(abs_path))
			if uri != null and JavaClassWrapper.get_exception() == null:
				var intent = Intent.Intent(Intent.ACTION_SEND)
				intent.setType(MIME)
				intent.putExtra(Intent.EXTRA_STREAM, uri)  # putExtra(String, Parcelable): Uri é Parcelable
				intent.addFlags(Intent.FLAG_GRANT_READ_URI_PERMISSION)
				var chooser = Intent.createChooser(intent, "Compartilhar diagnóstico")
				chooser.addFlags(Intent.FLAG_GRANT_READ_URI_PERMISSION)
				activity.startActivity(chooser)
				var ex = JavaClassWrapper.get_exception()
				if ex == null:
					return {"ok": true, "metodo": "android_send", "mensagem": "Folha de compartilhamento aberta. Escolha o app de destino."}
	# Alternativa: abrir o arquivo pelo visualizador do Android (o Godot usa o mesmo FileProvider).
	if OS.shell_open(abs_path) == OK:
		return {"ok": true, "metodo": "shell_open", "mensagem": "Compartilhamento direto indisponível; o arquivo foi aberto no visualizador do Android."}
	return {"ok": false, "metodo": "falhou", "caminho": abs_path,
			"mensagem": "Não foi possível abrir o compartilhamento. Relatório %s salvo na pasta interna do app." % zip_path.get_file()}
