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

const README := """Relatório de diagnóstico local — prévia experimental TEC-002.1 (TESTE DEV-006).

Gerado no próprio aparelho, só quando você tocou em "Compartilhar relatório".
Nada é enviado automaticamente: não há servidor, internet ou telemetria.

O que contém: navegação entre etapas, toques em botões (rótulo do botão),
comandos e consultas da sessão com tempos de resposta, erros, avisos e
exceções do jogo, FPS, memória, ciclo de vida do app (pausa, retomada,
fechamento) e informações técnicas do aparelho (modelo, versão do Android,
tela, GPU, memória total).

O que NÃO contém: o nome digitado da equipe nem qualquer texto digitado
(só o número de caracteres), cores digitadas, identificadores do aparelho,
número de série, contas, localização, rede, credenciais ou dados pessoais.

Arquivos: resumo.txt, eventos.txt (legíveis), eventos.json e dispositivo.json
(estruturados).
"""
const FILES: Array[String] = ["LEIAME.txt", "resumo.txt", "dispositivo.json", "eventos.json", "eventos.txt"]
const MIME := "application/zip"


## Gera o ZIP. Devolve {"ok", "caminho", "bytes", "eventos", "erro"}.
static func build_zip(store, device: Dictionary) -> Dictionary:
	var export_dir: String = store.dir.path_join(store.EXPORT_DIR)
	if DirAccess.make_dir_recursive_absolute(export_dir) != OK:
		return {"ok": false, "erro": "pasta de exportação indisponível"}
	for old in store.export_files():
		DirAccess.remove_absolute(old)
	var data: Dictionary = store.read_events()
	var events: Array = data["eventos"]
	var stamp := Time.get_datetime_string_from_system(true).replace(":", "").replace("-", "")
	var path := export_dir.path_join("diagnostico-tec002-%s.zip" % stamp)
	var zip := ZIPPacker.new()
	if zip.open(path) != OK:
		return {"ok": false, "erro": "não foi possível criar o ZIP"}
	var contents := {
		"LEIAME.txt": README,
		"resumo.txt": summary_text(store, device, events, data["linhas_invalidas"]),
		"dispositivo.json": JSON.stringify(device, "  "),
		"eventos.json": JSON.stringify({"abertura_atual": store.launch_number, "abertura_anterior": store.previous_launch,
				"linhas_invalidas": data["linhas_invalidas"], "eventos": events}, "  "),
		"eventos.txt": events_text(events),
	}
	for name: String in FILES:
		if zip.start_file(name) != OK or zip.write_file((contents[name] as String).to_utf8_buffer()) != OK or zip.close_file() != OK:
			zip.close()
			DirAccess.remove_absolute(path)
			return {"ok": false, "erro": "falha ao gravar %s no ZIP" % name}
	zip.close()
	var f := FileAccess.open(path, FileAccess.READ)
	var size := f.get_length() if f != null else 0
	return {"ok": size > 0, "caminho": path, "bytes": size, "eventos": events.size(), "erro": "" if size > 0 else "ZIP vazio"}


static func summary_text(store, device: Dictionary, events: Array, invalid: int) -> String:
	var counts := {}
	var fps: Array = []
	var mem_peak := 0.0
	for ev: Dictionary in events:
		var k := str(ev.get("tipo", "?"))
		counts[k] = int(counts.get(k, 0)) + 1
		if k == "metricas":
			var d: Dictionary = ev.get("dados", {})
			fps.append(float(d.get("fps", 0)))
			mem_peak = maxf(mem_peak, float(d.get("memoria_pico_mb", 0)))
	var lines: Array[String] = ["RESUMO DO DIAGNÓSTICO — prévia TEC-002.1", ""]
	lines.append("Aparelho: %s, %s %s, %s núcleos, %s MB de RAM" % [device.get("modelo", "?"), device.get("sistema", "?"),
			device.get("versao_sistema", "?"), device.get("nucleos", "?"), device.get("memoria_fisica_mb", "?")])
	lines.append("Tela: %s px, janela %s px, área segura %s, %s Hz" % [device.get("tela_px"), device.get("janela_px"),
			device.get("area_segura_px"), device.get("taxa_atualizacao_hz")])
	lines.append("GPU: %s (%s), %s; renderizador %s" % [device.get("gpu"), device.get("gpu_fabricante"), device.get("api_grafica"), device.get("renderizador")])
	lines.append("Godot %s; build de depuração: %s" % [device.get("godot"), device.get("build_debug")])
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
		lines.append("FPS (amostras de %d s): mín %.1f, média %.1f, máx %.1f; pico de memória %.1f MB" % [10, fps.min(),
				fps.reduce(func(a, b): return a + b, 0.0) / fps.size(), fps.max(), mem_peak])
	lines.append("Armazenamento: %d de %d bytes" % [store.total_bytes(), store.capacity_bytes()])
	return "\n".join(lines) + "\n"


## Interpretação da abertura anterior sem encerramento normal.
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
