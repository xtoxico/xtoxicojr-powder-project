class_name StampManager
extends Object

## Gestión de Estampas 3D (capturar, guardar, listar y pegar bloques 3D).

const STAMP_DIR: String = "user://stamps"


static func _ensure_dir() -> void:
	if not DirAccess.dir_exists_absolute(STAMP_DIR):
		DirAccess.make_dir_recursive_absolute(STAMP_DIR)


static func builtin_stamps() -> Array[Dictionary]:
	return [
		_make_builtin_tnt_cube(),
		_make_builtin_mini_reactor(),
		_make_builtin_laser_cannon(),
		_make_builtin_led_pillar(),
	]


static func _make_builtin_tnt_cube() -> Dictionary:
	var cells: Array = []
	for y in range(3):
		for z in range(3):
			for x in range(3):
				var mat: int = Elements.TNT if (x == 1 and z == 1) or y == 1 else Elements.GUNPOWDER
				cells.append([x, y, z, mat, 0])
	return {"id": "builtin_tnt", "name": "Bomba TNT 3×3", "sx": 3, "sy": 3, "sz": 3, "cells": cells, "source": "builtin"}


static func _make_builtin_mini_reactor() -> Dictionary:
	var cells: Array = []
	for y in range(5):
		for z in range(5):
			for x in range(5):
				var border: bool = (x == 0 or x == 4 or z == 0 or z == 4 or y == 0 or y == 4)
				if border:
					cells.append([x, y, z, Elements.GLASS, 0])
				elif x == 2 and z == 2 and y >= 1 and y <= 3:
					cells.append([x, y, z, Elements.PLUTONIUM, 0])
				elif (x == 1 or x == 3) and z == 2 and y == 2:
					cells.append([x, y, z, Elements.GRAPHITE, 0])
				else:
					cells.append([x, y, z, Elements.WATER, 0])
	return {"id": "builtin_reactor", "name": "Mini Reactor 5×5", "sx": 5, "sy": 5, "sz": 5, "cells": cells, "source": "builtin"}


static func _make_builtin_laser_cannon() -> Dictionary:
	var cells: Array = [
		[0, 0, 0, Elements.STONE, 0],
		[1, 0, 0, Elements.STONE, 0],
		[0, 1, 0, Elements.LASER, 0],
		[1, 1, 0, Elements.GLASS, 0],
	]
	return {"id": "builtin_laser", "name": "Cañón Láser (+X)", "sx": 2, "sy": 2, "sz": 1, "cells": cells, "source": "builtin"}


static func _make_builtin_led_pillar() -> Dictionary:
	var cells: Array = [
		[0, 0, 0, Elements.BATTERY, 0],
		[0, 1, 0, Elements.SWITCH, 1],
		[0, 2, 0, Elements.METAL, 0],
		[0, 3, 0, Elements.LED, 0],
		[0, 4, 0, Elements.LED, 0],
		[0, 5, 0, Elements.LED, 0],
	]
	return {"id": "builtin_led", "name": "Torre LED RGB", "sx": 1, "sy": 6, "sz": 1, "cells": cells, "source": "builtin"}


static func capture_from_world(display_name: String, world: VoxelWorld) -> Dictionary:
	var min_x: int = world.size_x
	var min_y: int = world.size_y
	var min_z: int = world.size_z
	var max_x: int = -1
	var max_y: int = -1
	var max_z: int = -1

	for y in range(world.size_y):
		for z in range(world.size_z):
			for x in range(world.size_x):
				var mat: int = world.grid[world._idx(x, y, z)]
				if mat != Elements.EMPTY:
					min_x = mini(min_x, x)
					min_y = mini(min_y, y)
					min_z = mini(min_z, z)
					max_x = maxi(max_x, x)
					max_y = maxi(max_y, y)
					max_z = maxi(max_z, z)

	if max_x < min_x:
		return {"ok": false, "error": "La pecera está vacía, no hay nada que capturar."}

	var sx: int = max_x - min_x + 1
	var sy: int = max_y - min_y + 1
	var sz: int = max_z - min_z + 1
	if sx > 24 or sy > 24 or sz > 24:
		return {"ok": false, "error": "La estampa es demasiado grande (máximo 24×24×24)."}

	var cells: Array = []
	for y in range(min_y, max_y + 1):
		for z in range(min_z, max_z + 1):
			for x in range(min_x, max_x + 1):
				var i: int = world._idx(x, y, z)
				var mat: int = world.grid[i]
				if mat != Elements.EMPTY:
					cells.append([x - min_x, y - min_y, z - min_z, mat, world.aux_data[i]])

	var clean_name: String = display_name.strip_edges()
	if clean_name.is_empty():
		clean_name = "Mi Estampa"
	var sid: String = SaveManager.sanitize_id(clean_name)
	return {
		"ok": true,
		"id": sid,
		"name": clean_name,
		"sx": sx,
		"sy": sy,
		"sz": sz,
		"cells": cells,
		"timestamp": Time.get_unix_time_from_system(),
		"source": "local",
	}


static func save_stamp(stamp: Dictionary) -> Dictionary:
	_ensure_dir()
	var sid: String = str(stamp.get("id", "estampa"))
	var path: String = "%s/%s.json" % [STAMP_DIR, sid]
	var f := FileAccess.open(path, FileAccess.WRITE)
	if f == null:
		return {"ok": false, "error": "No se pudo guardar la estampa."}
	f.store_string(JSON.stringify(stamp))
	f.close()
	return {"ok": true, "stamp": stamp}


static func delete_stamp(stamp_id: String) -> bool:
	var path: String = "%s/%s.json" % [STAMP_DIR, stamp_id]
	if FileAccess.file_exists(path):
		return DirAccess.remove_absolute(path) == OK
	return false


static func list_local_stamps() -> Array[Dictionary]:
	_ensure_dir()
	var out: Array[Dictionary] = []
	var dir := DirAccess.open(STAMP_DIR)
	if dir == null:
		return out
	dir.list_dir_begin()
	var fname: String = dir.get_next()
	while not fname.is_empty():
		if not dir.current_is_dir() and fname.ends_with(".json"):
			var f := FileAccess.open("%s/%s" % [STAMP_DIR, fname], FileAccess.READ)
			if f != null:
				var parsed: Variant = JSON.parse_string(f.get_as_text())
				f.close()
				if parsed is Dictionary and parsed.has("cells"):
					var d: Dictionary = parsed
					d["source"] = "local"
					out.append(d)
		fname = dir.get_next()
	dir.list_dir_end()
	return out
