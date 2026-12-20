class_name SettingsManager
extends Object

## Gestión persistente de ajustes de usuario (audio, gráficos, cámara, auto-guardado).
## Se guarda en user://settings.json.

const SAVE_PATH: String = "user://settings.json"

static var _loaded: bool = false
static var data: Dictionary = {
	"master_volume": 0.85,
	"sound_enabled": true,
	"bloom_enabled": true,
	"bloom_intensity": 0.55,
	"camera_sensitivity": 1.0,
	"default_sim_speed": 1.0,
	"fullscreen": false,
	"autosave_enabled": true,
}


static func ensure_loaded() -> void:
	if _loaded:
		return
	_loaded = true
	if not FileAccess.file_exists(SAVE_PATH):
		return
	var f := FileAccess.open(SAVE_PATH, FileAccess.READ)
	if f == null:
		return
	var parsed: Variant = JSON.parse_string(f.get_as_text())
	f.close()
	if parsed is Dictionary:
		for k in data.keys():
			if parsed.has(k):
				data[k] = parsed[k]


static func save() -> void:
	var f := FileAccess.open(SAVE_PATH, FileAccess.WRITE)
	if f != null:
		f.store_string(JSON.stringify(data, "\t"))
		f.close()


static func get_val(key: String, default_val: Variant = null) -> Variant:
	ensure_loaded()
	return data.get(key, default_val)


static func set_val(key: String, value: Variant) -> void:
	ensure_loaded()
	data[key] = value
	save()


static func apply_fullscreen(enabled: bool) -> void:
	set_val("fullscreen", enabled)
	if OS.has_feature("web") or DisplayServer.get_name() == "headless":
		return
	DisplayServer.window_set_mode(
		DisplayServer.WINDOW_MODE_FULLSCREEN if enabled else DisplayServer.WINDOW_MODE_WINDOWED
	)
