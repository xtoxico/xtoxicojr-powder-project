class_name SaveManager
extends Object

## Gestión de creaciones guardadas (Nuevo, Guardar, Cargar, Borrar) con RLE y miniaturas PNG.

const SAVE_DIR: String = "user://creations"

const TEMPLATES: Array[Dictionary] = [
	{"id": "demo", "name": "Bandeja de prueba", "description": "Bandeja de piedra con arena cayendo."},
	{"id": "empty", "name": "Caja vacía", "description": "Empieza desde cero con la pecera limpia."},
	{"id": "volcano", "name": "Volcán 3D", "description": "Montaña de piedra con cráter de lava y lago de agua."},
	{"id": "tnt_castle", "name": "Castillo explosivo", "description": "Torre de madera y piedra cargada de TNT."},
	{"id": "acid_lab", "name": "Lab de Ácido", "description": "Tanque de vidrio transparente con ácido."},
	{"id": "detonator", "name": "Circuito Detonador", "description": "Cable de metal hasta un búnker de TNT."},
	{"id": "grav_mag_lab", "name": "Gravedad e Imanes", "description": "Elevador de gravedad + imán aéreo con hierro."},
	{"id": "nuclear_reactor", "name": "Reactor Nuclear", "description": "Núcleo de Plutonio con agua y barras de Grafito."},
	{"id": "laser_electronics", "name": "Láser y LEDs", "description": "Láser rebotando en espejo + Batería, Switch y LEDs."},
	{"id": "music_machine", "name": "Máquina Musical", "description": "Secuenciador musical con notas Do-Do+, LEDs y cañón de fuegos artificiales."},
	{"id": "disaster_fort", "name": "Fortaleza Desastres", "description": "Refugio blindado con cañón y hormigas, listo para meteoritos o tormenta."},
	{"id": "chem_lab", "name": "Lab Químico (118)", "description": "Uranio (U-92), Sodio+Agua, Neón eléctrico y Mercurio líquido."},
	{"id": "ice_garden", "name": "Jardín helado", "description": "Plantas, bloques de hielo y agua."},
	{"id": "universe_star", "name": "Estrella + Planeta", "description": "Núcleo Estelar con Hidrógeno y Mini-Planeta 360° en gravedad cero."},
	{"id": "tokamak_motor", "name": "Tokamak + Motor 3D", "description": "Reactor de Plasma magnético + Motor Rotatorio 3D con aspas giratorias."},
	{"id": "antimatter_lab", "name": "Lab Antimateria", "description": "Anti-Agujero Negro y botella magnética CERN con Antielementos."},
]


static func _ensure_dir() -> void:
	if not DirAccess.dir_exists_absolute(SAVE_DIR):
		DirAccess.make_dir_recursive_absolute(SAVE_DIR)


static func sanitize_id(display_name: String) -> String:
	var cleaned: String = display_name.strip_edges().to_lower()
	var out: String = ""
	for i in range(cleaned.length()):
		var ch: String = cleaned.substr(i, 1)
		if (ch >= "a" and ch <= "z") or (ch >= "0" and ch <= "9") or ch == "-" or ch == "_":
			out += ch
		elif ch == " ":
			out += "_"
	while out.contains("__"):
		out = out.replace("__", "_")
	out = out.trim_prefix("_").trim_suffix("_")
	if out.is_empty():
		out = "creacion_%d" % Time.get_unix_time_from_system()
	return out


static func encode_rle(arr: PackedByteArray) -> Array:
	var rle: Array = []
	var n: int = arr.size()
	if n == 0:
		return rle
	var current: int = arr[0]
	var run: int = 1
	for i in range(1, n):
		var val: int = arr[i]
		if val == current:
			run += 1
		else:
			rle.append([current, run])
			current = val
			run = 1
	rle.append([current, run])
	return rle


static func decode_rle(rle: Array, expected_size: int) -> PackedByteArray:
	var arr := PackedByteArray()
	arr.resize(expected_size)
	arr.fill(0)
	var pos: int = 0
	for pair in rle:
		if not (pair is Array) or pair.size() < 2:
			continue
		var val: int = int(pair[0])
		var count: int = int(pair[1])
		for _k in range(count):
			if pos >= expected_size:
				return arr
			arr[pos] = val
			pos += 1
	return arr


static func encode_temp_rle(temps: PackedFloat32Array) -> Array:
	var rle: Array = []
	var n: int = temps.size()
	if n == 0:
		return rle
	var current: int = int(round(temps[0] / 5.0)) * 5
	var run: int = 1
	for i in range(1, n):
		var val: int = int(round(temps[i] / 5.0)) * 5
		if val == current:
			run += 1
		else:
			rle.append([current, run])
			current = val
			run = 1
	rle.append([current, run])
	return rle


static func decode_temp_rle(rle: Array, expected_size: int) -> PackedFloat32Array:
	var arr := PackedFloat32Array()
	arr.resize(expected_size)
	arr.fill(Elements.AMBIENT_TEMP)
	var pos: int = 0
	for pair in rle:
		if not (pair is Array) or pair.size() < 2:
			continue
		var val: float = float(pair[0])
		var count: int = int(pair[1])
		for _k in range(count):
			if pos >= expected_size:
				return arr
			arr[pos] = val
			pos += 1
	return arr


static func decode_thumbnail_texture(b64: String) -> ImageTexture:
	if b64.is_empty():
		return null
	var raw: PackedByteArray = Marshalls.base64_to_raw(b64)
	if raw.is_empty():
		return null
	var img := Image.new()
	if img.load_png_from_buffer(raw) != OK:
		return null
	return ImageTexture.create_from_image(img)


static func build_payload(display_name: String, world: VoxelWorld, thumbnail_b64: String = "", author_name: String = "xtoxicojr") -> Dictionary:
	var clean_name: String = display_name.strip_edges()
	if clean_name.is_empty():
		clean_name = "Mi creación"
	var clean_author: String = author_name.strip_edges()
	if clean_author.is_empty():
		clean_author = "xtoxicojr"
	var file_id: String = sanitize_id(clean_name)

	var voxel_count: int = 0
	for i in range(world.grid.size()):
		if world.grid[i] != Elements.EMPTY:
			voxel_count += 1

	var now_str: String = Time.get_datetime_string_from_system(false, true)
	return {
		"version": 6,
		"id": file_id,
		"name": clean_name,
		"author": clean_author,
		"updated_at": now_str,
		"timestamp": Time.get_unix_time_from_system(),
		"size_x": world.size_x,
		"size_y": world.size_y,
		"size_z": world.size_z,
		"voxel_count": voxel_count,
		"thumbnail": thumbnail_b64,
		"rle": encode_rle(world.grid),
		"aux_rle": encode_rle(world.aux_data),
		"temp_rle": encode_temp_rle(world.temp),
		"anti_rle": encode_rle(world.matter_flags),
	}


static func parse_payload(data: Dictionary, fallback_id: String = "") -> Dictionary:
	var sx: int = int(data.get("size_x", 32))
	var sy: int = int(data.get("size_y", 32))
	var sz: int = int(data.get("size_z", 32))
	var total: int = sx * sy * sz
	var rle: Array = data.get("rle", [])
	var aux_rle: Array = data.get("aux_rle", [])
	var temp_rle: Array = data.get("temp_rle", [])
	var anti_rle: Array = data.get("anti_rle", [])

	var grid: PackedByteArray = decode_rle(rle, total)
	var aux: PackedByteArray = decode_rle(aux_rle, total) if not aux_rle.is_empty() else PackedByteArray()
	if aux.size() != total:
		aux.resize(total)
		aux.fill(0)
	var temps: PackedFloat32Array = decode_temp_rle(temp_rle, total) if not temp_rle.is_empty() else PackedFloat32Array()
	var anti: PackedByteArray = decode_rle(anti_rle, total) if not anti_rle.is_empty() else PackedByteArray()
	if anti.size() != total:
		anti.resize(total)
		anti.fill(0)

	return {
		"ok": true,
		"id": str(data.get("id", fallback_id)),
		"name": str(data.get("name", fallback_id)),
		"author": str(data.get("author", "xtoxicojr")),
		"size_x": sx,
		"size_y": sy,
		"size_z": sz,
		"grid": grid,
		"aux": aux,
		"temp": temps,
		"anti": anti,
	}


static func save_autosave(world: VoxelWorld) -> void:
	var path: String = ProfileManager.get_profile_file("autosave")
	var payload: Dictionary = build_payload(world.current_project_name, world, "", ProfileManager.get_active_name())
	var f := FileAccess.open(path, FileAccess.WRITE)
	if f != null:
		f.store_string(JSON.stringify(payload))
		f.close()


static func has_autosave() -> bool:
	return FileAccess.file_exists(ProfileManager.get_profile_file("autosave"))


static func load_autosave() -> Dictionary:
	var path: String = ProfileManager.get_profile_file("autosave")
	if not FileAccess.file_exists(path):
		return {"ok": false}
	var f := FileAccess.open(path, FileAccess.READ)
	if f == null:
		return {"ok": false}
	var parsed: Variant = JSON.parse_string(f.get_as_text())
	f.close()
	if not (parsed is Dictionary):
		return {"ok": false}
	return parse_payload(parsed, "autosave")


static func save_creation(display_name: String, world: VoxelWorld, thumbnail_b64: String = "", author_name: String = "xtoxicojr") -> Dictionary:
	_ensure_dir()
	var payload: Dictionary = build_payload(display_name, world, thumbnail_b64, author_name)
	var path: String = "%s/%s.json" % [SAVE_DIR, payload["id"]]

	var file := FileAccess.open(path, FileAccess.WRITE)
	if file == null:
		return {"ok": false, "error": "No se pudo escribir el archivo."}
	file.store_string(JSON.stringify(payload))
	file.close()
	return {
		"ok": true,
		"id": payload["id"],
		"name": payload["name"],
		"voxel_count": payload["voxel_count"],
		"payload": payload,
	}


static func load_creation(file_id: String) -> Dictionary:
	var path: String = "%s/%s.json" % [SAVE_DIR, file_id]
	if not FileAccess.file_exists(path):
		return {"ok": false, "error": "No se encontró la creación."}
	var file := FileAccess.open(path, FileAccess.READ)
	if file == null:
		return {"ok": false, "error": "No se pudo abrir la creación."}
	var parsed: Variant = JSON.parse_string(file.get_as_text())
	file.close()
	if not (parsed is Dictionary):
		return {"ok": false, "error": "Archivo de guardado dañado."}
	return parse_payload(parsed, file_id)


static func delete_creation(file_id: String) -> bool:
	var path: String = "%s/%s.json" % [SAVE_DIR, file_id]
	if not FileAccess.file_exists(path):
		return false
	return DirAccess.remove_absolute(path) == OK


static func list_creations() -> Array[Dictionary]:
	_ensure_dir()
	var results: Array[Dictionary] = []
	var dir := DirAccess.open(SAVE_DIR)
	if dir == null:
		return results

	dir.list_dir_begin()
	var fname: String = dir.get_next()
	while not fname.is_empty():
		if not dir.current_is_dir() and fname.ends_with(".json"):
			var path: String = "%s/%s" % [SAVE_DIR, fname]
			var file := FileAccess.open(path, FileAccess.READ)
			if file != null:
				var parsed: Variant = JSON.parse_string(file.get_as_text())
				file.close()
				if parsed is Dictionary:
					var d: Dictionary = parsed
					results.append({
						"id": str(d.get("id", fname.get_basename())),
						"name": str(d.get("name", fname.get_basename())),
						"author": str(d.get("author", "xtoxicojr")),
						"updated_at": str(d.get("updated_at", "")),
						"timestamp": int(d.get("timestamp", 0)),
						"voxel_count": int(d.get("voxel_count", 0)),
						"thumbnail": str(d.get("thumbnail", "")),
						"size_label": "%d×%d×%d" % [int(d.get("size_x", 32)), int(d.get("size_y", 32)), int(d.get("size_z", 32))],
						"source": "local",
					})
		fname = dir.get_next()
	dir.list_dir_end()

	results.sort_custom(func(a: Dictionary, b: Dictionary) -> bool:
		return int(a["timestamp"]) > int(b["timestamp"])
	)
	return results
