class_name AppUpdater
extends Node

## Auto-actualizador desde GitHub Releases para "xtoxicojr powder project" (Linux Desktop).
## Consulta https://api.github.com/repos/xtoxico/xtoxicojr-powder-project/releases/latest,
## notifica al usuario y descarga + instala + reinicia automáticamente si está activado.

const APP_VERSION: String = "0.9.0"
const GITHUB_REPO: String = "xtoxico/xtoxicojr-powder-project"
const ASSET_NAME: String = "xtoxicojr-powder-linux-x86_64.tar.gz"
const CONFIG_PATH: String = "user://updater_config.json"

signal update_available(latest_version: String, release_notes: String, download_url: String, auto_starting: bool)
signal update_progress(downloaded: int, total: int, status_text: String)
signal update_error(message: String)
signal up_to_date(current_version: String)
signal auto_update_changed(enabled: bool)

var auto_update_enabled: bool = true
var latest_version: String = ""
var latest_notes: String = ""
var latest_download_url: String = ""
var is_checking: bool = false
var is_downloading: bool = false

var _http_check: HTTPRequest
var _http_download: HTTPRequest
var _manual_check: bool = false
var _tmp_dir: String = "/tmp/xtoxicojr-powder-update"
var _archive_path: String = "/tmp/xtoxicojr-powder-update/release.tar.gz"


func _ready() -> void:
	_load_config()
	if OS.has_feature("web"):
		return

	_http_check = HTTPRequest.new()
	_http_check.timeout = 12.0
	_http_check.request_completed.connect(_on_check_completed)
	add_child(_http_check)

	_http_download = HTTPRequest.new()
	_http_download.timeout = 180.0
	_http_download.request_completed.connect(_on_download_completed)
	add_child(_http_download)

	# Comprobar actualizaciones 2.5s después de arrancar (no frena el inicio)
	var timer := get_tree().create_timer(2.5)
	timer.timeout.connect(func() -> void: check_for_updates(false))


func _process(_delta: float) -> void:
	if is_downloading and _http_download != null:
		var got: int = _http_download.get_downloaded_bytes()
		var total: int = _http_download.get_body_size()
		var mb_got: float = float(got) / (1024.0 * 1024.0)
		var txt: String = ""
		if total > 0:
			var pct: float = clampf(float(got) / float(total) * 100.0, 0.0, 100.0)
			var mb_tot: float = float(total) / (1024.0 * 1024.0)
			txt = "Descargando v%s: %.1f / %.1f MB (%.0f%%)..." % [latest_version, mb_got, mb_tot, pct]
		else:
			txt = "Descargando v%s: %.1f MB..." % [latest_version, mb_got]
		update_progress.emit(got, total, txt)


func _load_config() -> void:
	if not FileAccess.file_exists(CONFIG_PATH):
		return
	var f := FileAccess.open(CONFIG_PATH, FileAccess.READ)
	if f == null:
		return
	var parsed: Variant = JSON.parse_string(f.get_as_text())
	f.close()
	if parsed is Dictionary:
		auto_update_enabled = bool(parsed.get("auto_update", true))


func set_auto_update(enabled: bool) -> void:
	auto_update_enabled = enabled
	var f := FileAccess.open(CONFIG_PATH, FileAccess.WRITE)
	if f != null:
		f.store_string(JSON.stringify({"auto_update": auto_update_enabled}))
		f.close()
	auto_update_changed.emit(auto_update_enabled)


func can_self_update() -> bool:
	return (not OS.has_feature("web")) and (not OS.has_feature("editor")) and OS.get_name() == "Linux"


static func parse_semver(ver: String) -> Vector3i:
	var s: String = ver.strip_edges()
	if s.begins_with("v") or s.begins_with("V"):
		s = s.substr(1)
	var dash_idx: int = s.find("-")
	if dash_idx != -1:
		s = s.substr(0, dash_idx)
	var parts: PackedStringArray = s.split(".")
	var maj: int = int(parts[0]) if parts.size() >= 1 else 0
	var min_v: int = int(parts[1]) if parts.size() >= 2 else 0
	var pat: int = int(parts[2]) if parts.size() >= 3 else 0
	return Vector3i(maj, min_v, pat)


static func is_newer_version(candidate: String, current: String) -> bool:
	var a: Vector3i = parse_semver(candidate)
	var b: Vector3i = parse_semver(current)
	if a.x != b.x: return a.x > b.x
	if a.y != b.y: return a.y > b.y
	return a.z > b.z


func check_for_updates(manual: bool = false) -> void:
	if OS.has_feature("web") or is_checking or is_downloading:
		return
	_manual_check = manual
	is_checking = true
	var url: String = "https://api.github.com/repos/%s/releases/latest" % GITHUB_REPO
	var headers: PackedStringArray = PackedStringArray([
		"User-Agent: xtoxicojr-powder-project/%s" % APP_VERSION,
		"Accept: application/vnd.github+json",
	])
	var err: Error = _http_check.request(url, headers)
	if err != OK:
		is_checking = false
		if _manual_check:
			update_error.emit("No se pudo conectar con GitHub (error %d)" % err)


func _on_check_completed(result: int, response_code: int, _headers: PackedStringArray, body: PackedByteArray) -> void:
	is_checking = false
	if result != HTTPRequest.RESULT_SUCCESS or response_code < 200 or response_code >= 300:
		if _manual_check:
			update_error.emit("Sin acceso a GitHub Releases (HTTP %d)" % response_code)
		return

	var parsed: Variant = JSON.parse_string(body.get_string_from_utf8())
	if not (parsed is Dictionary):
		return

	var tag: String = str(parsed.get("tag_name", "")).strip_edges()
	if tag.is_empty():
		return
	var clean_ver: String = tag.substr(1) if (tag.begins_with("v") or tag.begins_with("V")) else tag

	if not is_newer_version(clean_ver, APP_VERSION):
		if _manual_check:
			up_to_date.emit(APP_VERSION)
		return

	var dl_url: String = ""
	var assets: Variant = parsed.get("assets", [])
	if assets is Array:
		for a in assets:
			if a is Dictionary:
				var aname: String = str(a.get("name", ""))
				if aname == ASSET_NAME or (dl_url.is_empty() and aname.ends_with(".tar.gz") and aname.find("linux") != -1):
					dl_url = str(a.get("browser_download_url", ""))
					if aname == ASSET_NAME:
						break

	latest_version = clean_ver
	latest_notes = str(parsed.get("body", "")).strip_edges()
	latest_download_url = dl_url

	var will_auto: bool = auto_update_enabled and can_self_update() and not dl_url.is_empty()
	update_available.emit(latest_version, latest_notes, dl_url, will_auto)

	if will_auto:
		start_update_download()


func start_update_download() -> void:
	if is_downloading or latest_download_url.is_empty():
		return
	if not can_self_update():
		update_error.emit("Auto-actualización disponible en el binario Linux instalado (ejecutando en Editor).")
		return

	DirAccess.make_dir_recursive_absolute(_tmp_dir)
	if FileAccess.file_exists(_archive_path):
		DirAccess.remove_absolute(_archive_path)

	is_downloading = true
	_http_download.download_file = _archive_path
	var headers: PackedStringArray = PackedStringArray([
		"User-Agent: xtoxicojr-powder-project/%s" % APP_VERSION,
		"Accept: application/octet-stream",
	])
	var err: Error = _http_download.request(latest_download_url, headers)
	if err != OK:
		is_downloading = false
		update_error.emit("Error al iniciar descarga (código %d)" % err)


func _on_download_completed(result: int, response_code: int, _headers: PackedStringArray, _body: PackedByteArray) -> void:
	is_downloading = false
	if result != HTTPRequest.RESULT_SUCCESS or response_code < 200 or response_code >= 300:
		update_error.emit("Fallo al descargar actualización (HTTP %d)" % response_code)
		return

	var f := FileAccess.open(_archive_path, FileAccess.READ)
	if f == null or f.get_length() < 1024 * 512:
		update_error.emit("Archivo de actualización incompleto o corrupto.")
		return
	f.close()

	update_progress.emit(1, 1, "Instalando v%s y reiniciando..." % latest_version)
	_launch_apply_script_and_quit()


func _launch_apply_script_and_quit() -> void:
	var exe_path: String = OS.get_executable_path()
	var app_dir: String = exe_path.get_base_dir()
	var pid: int = OS.get_process_id()
	var script_path: String = _tmp_dir + "/apply_update.sh"

	var script_content: String = """#!/usr/bin/env bash
set -euo pipefail
PID=%d
APP_DIR=%s
EXE_PATH=%s
ARCHIVE=%s
STAGE="%s/stage"

# Esperar a que la app actual cierre limpiamente
for _ in $(seq 1 40); do
  if ! kill -0 "$PID" 2>/dev/null; then break; fi
  sleep 0.25
done

rm -rf "$STAGE"
mkdir -p "$STAGE"
tar -xzf "$ARCHIVE" -C "$STAGE"

# Localizar la carpeta con el binario extraído
SRC_DIR="$(dirname "$(find "$STAGE" -maxdepth 3 -name 'xtoxicojr-powder.x86_64' | head -n 1)")"
if [ -z "$SRC_DIR" ] || [ ! -f "$SRC_DIR/xtoxicojr-powder.x86_64" ]; then
  exit 1
fi

# Reemplazo atómico seguro (evita 'Text file busy')
for fname in xtoxicojr-powder.x86_64 xtoxicojr-powder.pck libpowder_native.linux.x86_64.so; do
  if [ -f "$SRC_DIR/$fname" ]; then
    cp -f "$SRC_DIR/$fname" "$APP_DIR/$fname.new"
    mv -f "$APP_DIR/$fname.new" "$APP_DIR/$fname"
  fi
done
chmod +x "$APP_DIR/xtoxicojr-powder.x86_64"

# Actualizar icono si viene incluido
if [ -f "$SRC_DIR/icon.svg" ]; then
  cp -f "$SRC_DIR/icon.svg" "$APP_DIR/icon.svg" 2>/dev/null || true
fi

rm -rf "%s"
nohup "$EXE_PATH" >/dev/null 2>&1 &
""" % [
		pid,
		_sh_quote(app_dir),
		_sh_quote(exe_path),
		_sh_quote(_archive_path),
		_tmp_dir,
		_tmp_dir,
	]

	var sf := FileAccess.open(script_path, FileAccess.WRITE)
	if sf == null:
		update_error.emit("No se pudo escribir el script de actualización.")
		return
	sf.store_string(script_content)
	sf.close()

	OS.execute("/bin/chmod", PackedStringArray(["+x", script_path]))
	OS.create_process("/bin/bash", PackedStringArray([script_path]))
	get_tree().quit(0)


static func _sh_quote(s: String) -> String:
	return "'" + s.replace("'", "'\"'\"'") + "'"
