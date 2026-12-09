extends SceneTree
## VIS-LAB-002 — roda num projeto TEMPORÁRIO (fora do repositório), depois da
## importação do editor: compara a cena importada (ResourceImporterScene) com a
## leitura direta (GLTFDocument) e registra superfícies, materiais e LODs.
## Chamado por import_check.sh; não é carregado pelo projeto do jogo.

const FILES := ["empire_bronze_lab_modular", "empire_bronze_lab_merged", "empire_silver_lab_modular",
	"empire_silver_lab_merged", "empire_gold_lab_modular", "empire_gold_lab_merged"]


func _initialize() -> void:
	var fails := 0
	var report := []
	print("import_check | Godot %s | %s" % [Engine.get_version_info().string,
		ProjectSettings.get_setting("rendering/renderer/rendering_method")])
	for f in FILES:
		var path := "res://%s.glb" % f
		var packed: PackedScene = load(path)
		if packed == null:
			printerr("FAIL não importou: ", path)
			fails += 1
			continue
		var imported := packed.instantiate()
		var a := _stats(imported)
		var doc := GLTFDocument.new()
		var st := GLTFState.new()
		var err := doc.append_from_file(ProjectSettings.globalize_path(path), st)
		var direct := doc.generate_scene(st)
		var b := _stats(direct)
		var same: bool = err == OK and a["tris"] == b["tris"] and a["surfaces"] == b["surfaces"] \
			and a["materials"] == b["materials"]
		fails += int(not same)
		var row := {"file": f, "imported": a, "direct": b, "same": same,
			"import_file": FileAccess.get_file_as_string(path + ".import").contains("importer=\"scene\"")}
		report.append(row)
		print("%s %s: importado %d tri / %d sup / LOD mínimo %d tri / materiais %s | direto %d tri / %d sup" % [
			"PASS" if same else "FAIL", f, a["tris"], a["surfaces"], a["tris_lowest_lod"], a["materials"], b["tris"], b["surfaces"]])
		imported.free()
		direct.free()
	var out := FileAccess.open("res://import_check.json", FileAccess.WRITE)
	out.store_string(JSON.stringify(report, " "))
	print("import_check: %d arquivos, %d falhas" % [FILES.size(), fails])
	quit(0 if fails == 0 else 1)


func _stats(root: Node) -> Dictionary:
	var tris := 0
	var surfaces := 0
	var lods := []
	var mats := {}
	var lod_min_tris := 0
	var stack: Array[Node] = [root]
	while not stack.is_empty():
		var n: Node = stack.pop_back()
		for c in n.get_children():
			stack.append(c)
		if not n is MeshInstance3D:
			continue
		var mesh: Mesh = (n as MeshInstance3D).mesh
		for s in mesh.get_surface_count():
			var arr := mesh.surface_get_arrays(s)
			var idx: PackedInt32Array = arr[Mesh.ARRAY_INDEX]
			tris += idx.size() / 3
			surfaces += 1
			var m := mesh.surface_get_material(s)
			mats[m.resource_name if m != null else "-"] = true
			# LODs gerados pelo importador (meshes/generate_lods): índices do LOD mais simples
			var d := RenderingServer.mesh_get_surface(mesh.get_rid(), s)
			var l: Array = d.get("lods", [])
			var vcount: int = d.get("vertex_count", 0)
			var bytes_per_index := 2 if vcount <= 65535 else 4
			var min_tris := idx.size() / 3
			for lod in l:
				min_tris = mini(min_tris, (lod["index_data"] as PackedByteArray).size() / bytes_per_index / 3)
			lods.append(l.size())
			lod_min_tris += min_tris
	var names := mats.keys()
	names.sort()
	return {"tris": tris, "surfaces": surfaces, "materials": names, "lod_levels_per_surface": lods,
		"tris_lowest_lod": lod_min_tris}
