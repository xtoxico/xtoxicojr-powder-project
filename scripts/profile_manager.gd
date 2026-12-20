class_name ProfileManager
extends Object

## Perfiles familiares locales (XtoxicoJr, Papá, Invitado y perfiles personalizados).
## Cada perfil separa sus propios Retos, Enciclopedia de Reacciones, Partículas Privadas y Auto-guardado.

const SAVE_PATH: String = "user://profiles.json"

static var _loaded: bool = false
static var active_profile_id: String = "xtoxicojr"
static var profiles: Array[Dictionary] = []


static func ensure_loaded() -> void:
	if _loaded:
		return
	_loaded = true
	profiles = [
		{"id": "xtoxicojr", "name": "XtoxicoJr", "color": [0.32, 0.88, 1.0]},
		{"id": "papa", "name": "Papá", "color": [0.98, 0.78, 0.30]},
		{"id": "invitado", "name": "Invitado", "color": [0.68, 0.72, 0.86]},
	]
	active_profile_id = "xtoxicojr"
	if not FileAccess.file_exists(SAVE_PATH):
		return
	var f := FileAccess.open(SAVE_PATH, FileAccess.READ)
	if f == null:
		return
	var parsed: Variant = JSON.parse_string(f.get_as_text())
	f.close()
	if parsed is Dictionary:
		if parsed.has("profiles") and parsed["profiles"] is Array and not parsed["profiles"].is_empty():
			profiles.clear()
			for p in parsed["profiles"]:
				if p is Dictionary and p.has("id") and p.has("name"):
					profiles.append(p)
		var aid: String = str(parsed.get("active", "xtoxicojr"))
		if has_profile(aid):
			active_profile_id = aid


static func save() -> void:
	var f := FileAccess.open(SAVE_PATH, FileAccess.WRITE)
	if f != null:
		f.store_string(JSON.stringify({"active": active_profile_id, "profiles": profiles}, "\t"))
		f.close()


static func has_profile(pid: String) -> bool:
	for p in profiles:
		if str(p["id"]) == pid:
			return true
	return false


static func get_active() -> Dictionary:
	ensure_loaded()
	for p in profiles:
		if str(p["id"]) == active_profile_id:
			return p
	return profiles[0]


static func get_active_id() -> String:
	ensure_loaded()
	return active_profile_id


static func get_active_name() -> String:
	return str(get_active().get("name", "XtoxicoJr"))


static func set_active(pid: String) -> void:
	ensure_loaded()
	if has_profile(pid):
		active_profile_id = pid
		save()
		# Recargar partículas privadas del perfil activo
		CustomElements.reload_for_profile()


static func create_profile(display_name: String) -> Dictionary:
	ensure_loaded()
	var clean: String = display_name.strip_edges().substr(0, 20)
	if clean.is_empty():
		clean = "Jugador"
	var pid: String = clean.to_lower().replace(" ", "_")
	var safe_id: String = ""
	for idx in range(pid.length()):
		var ch: String = pid[idx]
		if (ch >= "a" and ch <= "z") or (ch >= "0" and ch <= "9") or ch == "_" or ch == "-":
			safe_id += ch
	if safe_id.is_empty():
		safe_id = "player_%d" % int(Time.get_unix_time_from_system())
	if has_profile(safe_id):
		return get_active()
	var col := Color.from_hsv(randf(), 0.72, 1.0)
	var entry := {"id": safe_id, "name": clean, "color": [col.r, col.g, col.b]}
	profiles.append(entry)
	active_profile_id = safe_id
	save()
	CustomElements.reload_for_profile()
	return entry


static func list_profiles() -> Array[Dictionary]:
	ensure_loaded()
	return profiles


static func get_profile_file(kind: String) -> String:
	ensure_loaded()
	var pid: String = active_profile_id
	if pid == "xtoxicojr":
		# Compatibilidad hacia atrás con archivos v0.7-v0.9 del perfil principal
		if kind == "missions": return "user://missions.json"
		if kind == "custom_elements": return "user://custom_elements.json"
	return "user://profile_%s_%s.json" % [pid, kind]
