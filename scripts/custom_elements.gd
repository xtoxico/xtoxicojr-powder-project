class_name CustomElements
extends Object

## Registro LOCAL y PRIVADO de partículas nuevas descubiertas por el jugador (#119 .. #155).
## Se guarda únicamente en user://custom_elements.json (nunca se sube a servidores ni GitHub).

const MIN_Z: int = 119
const MAX_Z: int = 155
const MAX_SLOTS: int = 37 # 119..155 -> IDs 219..255
const SAVE_PATH: String = "user://custom_elements.json"

# Estados físicos de partículas personalizadas
const CSTATE_SOLID: int = 0
const CSTATE_POWDER: int = 1
const CSTATE_LIQUID: int = 2
const CSTATE_GAS: int = 3

const STATE_NAMES: Array[String] = ["Sólido", "Polvo", "Líquido", "Gas"]

# Diccionario en memoria: { int(z): Dictionary }
static var _items: Dictionary = {}
static var _loaded: bool = false


static func reload_for_profile() -> void:
	_loaded = false
	ensure_loaded()


static func ensure_loaded() -> void:
	if _loaded:
		return
	_loaded = true
	_items.clear()
	var path: String = ProfileManager.get_profile_file("custom_elements")
	if not FileAccess.file_exists(path):
		return
	var f := FileAccess.open(path, FileAccess.READ)
	if f == null:
		return
	var parsed: Variant = JSON.parse_string(f.get_as_text())
	f.close()
	if parsed is Dictionary:
		for k in parsed.keys():
			var z: int = int(k)
			if z >= MIN_Z and z <= MAX_Z and parsed[k] is Dictionary:
				_items[z] = _sanitize_entry(z, parsed[k])


static func _sanitize_entry(z: int, raw: Dictionary) -> Dictionary:
	var c_arr: Variant = raw.get("color", [0.45, 0.90, 1.0])
	var r: float = 0.45
	var g: float = 0.90
	var b: float = 1.0
	if c_arr is Array and c_arr.size() >= 3:
		r = clampf(float(c_arr[0]), 0.0, 1.0)
		g = clampf(float(c_arr[1]), 0.0, 1.0)
		b = clampf(float(c_arr[2]), 0.0, 1.0)
	var nm: String = str(raw.get("name", "Partícula-%d" % z)).strip_edges()
	if nm.is_empty():
		nm = "Partícula-%d" % z
	var sym: String = str(raw.get("symbol", "X%d" % (z - 118))).strip_edges()
	if sym.is_empty():
		sym = "X%d" % (z - 118)
	sym = sym.substr(0, 3)
	return {
		"z": z,
		"name": nm.substr(0, 28),
		"symbol": sym,
		"color": [r, g, b],
		"state": clampi(int(raw.get("state", CSTATE_SOLID)), 0, 3),
		"melt_c": clampf(float(raw.get("melt_c", 900.0)), -250.0, 3000.0),
		"emissive": bool(raw.get("emissive", true)),
		"explosive": bool(raw.get("explosive", false)),
		"flammable": bool(raw.get("flammable", false)),
		"radioactive": bool(raw.get("radioactive", false)),
		"conductive": bool(raw.get("conductive", false)),
		"magnetic": bool(raw.get("magnetic", false)),
		"acid_proof": bool(raw.get("acid_proof", false)),
		"corrosive": bool(raw.get("corrosive", false)),
	}


static func save_all() -> void:
	var out: Dictionary = {}
	for z in _items.keys():
		out[str(z)] = _items[z]
	var path: String = ProfileManager.get_profile_file("custom_elements")
	var f := FileAccess.open(path, FileAccess.WRITE)
	if f != null:
		f.store_string(JSON.stringify(out, "\t"))
		f.close()


static func is_custom_id(element_id: int) -> bool:
	return element_id >= PeriodicTable.CHEM_BASE + MIN_Z and element_id <= PeriodicTable.CHEM_BASE + MAX_Z


static func id_to_z(element_id: int) -> int:
	return element_id - PeriodicTable.CHEM_BASE


static func z_to_id(z: int) -> int:
	return PeriodicTable.CHEM_BASE + clampi(z, MIN_Z, MAX_Z)


static func has_z(z: int) -> bool:
	ensure_loaded()
	return _items.has(z)


static func get_entry(z: int) -> Dictionary:
	ensure_loaded()
	if _items.has(z):
		return _items[z]
	# Placeholder por defecto si aún no ha sido nombrada
	return {
		"z": z,
		"name": "Desconocida #%d" % z,
		"symbol": "N%d" % (z - 118),
		"color": [0.82, 0.42, 1.0],
		"state": CSTATE_POWDER,
		"melt_c": 1200.0,
		"emissive": true,
		"explosive": false,
		"flammable": false,
		"radioactive": false,
		"conductive": false,
		"magnetic": false,
		"acid_proof": false,
		"corrosive": false,
	}


static func register_or_update(z: int, entry: Dictionary, persist: bool = true) -> Dictionary:
	ensure_loaded()
	z = clampi(z, MIN_Z, MAX_Z)
	var clean: Dictionary = _sanitize_entry(z, entry)
	_items[z] = clean
	if persist:
		save_all()
	return clean


static func delete_z(z: int, persist: bool = true) -> void:
	ensure_loaded()
	if _items.has(z):
		_items.erase(z)
		if persist:
			save_all()


static func list_all() -> Array[Dictionary]:
	ensure_loaded()
	var keys: Array = _items.keys()
	keys.sort()
	var out: Array[Dictionary] = []
	for z in keys:
		out.append(_items[z])
	return out


static func get_color(z: int, aux: int = 0) -> Color:
	var e: Dictionary = get_entry(z)
	if bool(e["conductive"]) and aux >= 4:
		return Color(1.0, 0.94, 0.35, 1.0)
	var c: Array = e["color"]
	return Color(float(c[0]), float(c[1]), float(c[2]), 1.0)


static func pack_for_native() -> Dictionary:
	## Empaqueta los 37 slots (Z=119..155) en buffers compactos para C++20 nativo.
	ensure_loaded()
	var states := PackedByteArray()
	var flags := PackedByteArray() # bit0=emiss, 1=expl, 2=flam, 3=radio, 4=cond, 5=mag, 6=acid_proof, 7=corrosive
	var colors := PackedFloat32Array() # 37 * 3 (r, g, b)
	var melts := PackedFloat32Array()
	states.resize(MAX_SLOTS)
	flags.resize(MAX_SLOTS)
	colors.resize(MAX_SLOTS * 3)
	melts.resize(MAX_SLOTS)

	for s in range(MAX_SLOTS):
		var z: int = MIN_Z + s
		var e: Dictionary = get_entry(z)
		states[s] = int(e["state"])
		var f: int = 0
		if bool(e["emissive"]): f |= 1
		if bool(e["explosive"]): f |= 2
		if bool(e["flammable"]): f |= 4
		if bool(e["radioactive"]): f |= 8
		if bool(e["conductive"]): f |= 16
		if bool(e["magnetic"]): f |= 32
		if bool(e["acid_proof"]): f |= 64
		if bool(e["corrosive"]): f |= 128
		flags[s] = f
		var c: Array = e["color"]
		colors[s * 3] = float(c[0])
		colors[s * 3 + 1] = float(c[1])
		colors[s * 3 + 2] = float(c[2])
		melts[s] = float(e["melt_c"])

	return {
		"states": states,
		"flags": flags,
		"colors": colors,
		"melts": melts,
	}
