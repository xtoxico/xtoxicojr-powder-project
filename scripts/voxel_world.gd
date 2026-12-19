class_name VoxelWorld
extends Node3D

## Motor de simulación celular 3D (vóxeles) para "xtoxicojr powder project".

signal stats_changed(voxel_count: int)
signal element_changed(element_id: int)
signal brush_size_changed(radius: int)
signal paused_changed(is_paused: bool)
signal paint_mode_changed(mode: int)
signal drop_height_changed(height: int)
signal project_changed(project_name: String, status_message: String)

const PAINT_MODE_SURFACE: int = 0
const PAINT_MODE_FAUCET: int = 1

@export var size_x: int = 32
@export var size_y: int = 32
@export var size_z: int = 32
@export var sim_ticks_per_second: float = 24.0

var grid: PackedByteArray = PackedByteArray()
var color_seed: PackedByteArray = PackedByteArray()
var life: PackedByteArray = PackedByteArray()
var _updated: PackedByteArray = PackedByteArray()

# Punto de control en memoria para "Reiniciar" un experimento al instante
var _snapshot_grid: PackedByteArray = PackedByteArray()
var _snapshot_seed: PackedByteArray = PackedByteArray()
var _snapshot_life: PackedByteArray = PackedByteArray()
var current_project_name: String = "Bandeja de prueba"
var current_project_id: String = ""

var current_element: int = Elements.SAND
var brush_radius: int = 1
var is_paused: bool = false
var paint_mode: int = PAINT_MODE_SURFACE
var drop_height: int = 24

var _total_cells: int = 0
var _sim_accumulator: float = 0.0
var _paint_cooldown: float = 0.0
var _dirty: bool = true
var _voxel_count: int = 0
var _tick_counter: int = 0
var _pending_explosions: Array[Vector3i] = []

var _multimesh_instance: MultiMeshInstance3D
var _multimesh: MultiMesh
var _cursor_mesh: MeshInstance3D
var _cursor_material: StandardMaterial3D
var _hover_valid: bool = false
var _hover_cell: Vector3i = Vector3i.ZERO

const HORIZONTAL_DIRS: Array[Vector2i] = [
	Vector2i(1, 0),
	Vector2i(-1, 0),
	Vector2i(0, 1),
	Vector2i(0, -1),
]

const DIAGONAL_DIRS: Array[Vector2i] = [
	Vector2i(1, 0),
	Vector2i(-1, 0),
	Vector2i(0, 1),
	Vector2i(0, -1),
	Vector2i(1, 1),
	Vector2i(1, -1),
	Vector2i(-1, 1),
	Vector2i(-1, -1),
]

const NEIGHBORS_6: Array[Vector3i] = [
	Vector3i(1, 0, 0),
	Vector3i(-1, 0, 0),
	Vector3i(0, 1, 0),
	Vector3i(0, -1, 0),
	Vector3i(0, 0, 1),
	Vector3i(0, 0, -1),
]


func _ready() -> void:
	_total_cells = size_x * size_y * size_z
	grid.resize(_total_cells)
	color_seed.resize(_total_cells)
	life.resize(_total_cells)
	_updated.resize(_total_cells)
	clear_world()

	_setup_multimesh()
	_setup_tank_visuals()
	_setup_cursor()
	load_template("demo")
	_rebuild_multimesh()


func get_world_center() -> Vector3:
	return Vector3(size_x * 0.5, size_y * 0.45, size_z * 0.5)


func _setup_multimesh() -> void:
	_multimesh_instance = MultiMeshInstance3D.new()
	_multimesh_instance.name = "VoxelMultiMesh"

	var box := BoxMesh.new()
	box.size = Vector3(0.96, 0.96, 0.96)

	var mat := StandardMaterial3D.new()
	mat.vertex_color_use_as_albedo = true
	mat.roughness = 0.70
	mat.metallic = 0.05
	box.material = mat

	_multimesh = MultiMesh.new()
	_multimesh.transform_format = MultiMesh.TRANSFORM_3D
	_multimesh.use_colors = true
	_multimesh.mesh = box
	_multimesh.instance_count = _total_cells
	_multimesh.visible_instance_count = 0

	_multimesh_instance.multimesh = _multimesh
	add_child(_multimesh_instance)


func _setup_tank_visuals() -> void:
	var floor_mesh := PlaneMesh.new()
	floor_mesh.size = Vector2(size_x + 2.0, size_z + 2.0)

	var floor_mat := StandardMaterial3D.new()
	floor_mat.albedo_color = Color(0.11, 0.13, 0.18, 1.0)
	floor_mat.roughness = 0.9

	var floor_instance := MeshInstance3D.new()
	floor_instance.name = "TankFloor"
	floor_instance.mesh = floor_mesh
	floor_instance.material_override = floor_mat
	floor_instance.position = Vector3(size_x * 0.5, -0.02, size_z * 0.5)
	add_child(floor_instance)

	var imm := ImmediateMesh.new()
	imm.surface_begin(Mesh.PRIMITIVE_LINES)

	var w: float = float(size_x)
	var h: float = float(size_y)
	var d: float = float(size_z)

	var corners: Array[Vector3] = [
		Vector3(0, 0, 0), Vector3(w, 0, 0), Vector3(w, 0, d), Vector3(0, 0, d),
		Vector3(0, h, 0), Vector3(w, h, 0), Vector3(w, h, d), Vector3(0, h, d),
	]
	var edges: Array[Vector2i] = [
		Vector2i(0, 1), Vector2i(1, 2), Vector2i(2, 3), Vector2i(3, 0),
		Vector2i(4, 5), Vector2i(5, 6), Vector2i(6, 7), Vector2i(7, 4),
		Vector2i(0, 4), Vector2i(1, 5), Vector2i(2, 6), Vector2i(3, 7),
	]
	for e in edges:
		imm.surface_add_vertex(corners[e.x])
		imm.surface_add_vertex(corners[e.y])

	for x in range(4, size_x, 4):
		imm.surface_add_vertex(Vector3(x, 0.01, 0))
		imm.surface_add_vertex(Vector3(x, 0.01, d))
	for z in range(4, size_z, 4):
		imm.surface_add_vertex(Vector3(0, 0.01, z))
		imm.surface_add_vertex(Vector3(w, 0.01, z))

	imm.surface_end()

	var wire_mat := StandardMaterial3D.new()
	wire_mat.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	wire_mat.albedo_color = Color(0.35, 0.55, 0.85, 0.45)
	wire_mat.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA

	var wire_instance := MeshInstance3D.new()
	wire_instance.name = "TankBounds"
	wire_instance.mesh = imm
	wire_instance.material_override = wire_mat
	add_child(wire_instance)


func _setup_cursor() -> void:
	_cursor_mesh = MeshInstance3D.new()
	_cursor_mesh.name = "BrushCursor"

	var box := BoxMesh.new()
	box.size = Vector3.ONE

	_cursor_material = StandardMaterial3D.new()
	_cursor_material.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	_cursor_material.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	_cursor_material.albedo_color = Color(1.0, 0.9, 0.4, 0.35)
	_cursor_material.cull_mode = BaseMaterial3D.CULL_DISABLED

	_cursor_mesh.mesh = box
	_cursor_mesh.material_override = _cursor_material
	_cursor_mesh.visible = false
	add_child(_cursor_mesh)


# ==============================================================================
# CREACIONES: Plantillas, Guardar, Cargar, Reiniciar (Snapshot)
# ==============================================================================

func save_snapshot(status_msg: String = "Punto de reinicio guardado") -> void:
	_snapshot_grid = grid.duplicate()
	_snapshot_seed = color_seed.duplicate()
	_snapshot_life = life.duplicate()
	if not status_msg.is_empty():
		project_changed.emit(current_project_name, status_msg)


func reset_to_snapshot() -> void:
	if _snapshot_grid.size() != _total_cells:
		clear_world()
		project_changed.emit(current_project_name, "Pecera limpiada")
		return
	grid = _snapshot_grid.duplicate()
	color_seed = _snapshot_seed.duplicate()
	life = _snapshot_life.duplicate()
	_pending_explosions.clear()
	_dirty = true
	project_changed.emit(current_project_name, "Escena reiniciada")


func save_creation_as(display_name: String) -> Dictionary:
	var res: Dictionary = SaveManager.save_creation(display_name, self)
	if res.get("ok", false):
		current_project_name = res["name"]
		current_project_id = res["id"]
		save_snapshot("")
		project_changed.emit(current_project_name, "Guardado: %s" % current_project_name)
	else:
		project_changed.emit(current_project_name, str(res.get("error", "Error al guardar")))
	return res


func load_saved_creation(file_id: String) -> bool:
	var res: Dictionary = SaveManager.load_creation(file_id)
	if not res.get("ok", false):
		project_changed.emit(current_project_name, str(res.get("error", "Error al cargar")))
		return false

	var loaded_grid: PackedByteArray = res["grid"]
	if loaded_grid.size() != _total_cells:
		project_changed.emit(current_project_name, "Tamaño de rejilla incompatible")
		return false

	grid = loaded_grid
	_rebuild_seeds_and_life()
	_pending_explosions.clear()
	current_project_name = res["name"]
	current_project_id = res["id"]
	save_snapshot("")
	_dirty = true
	project_changed.emit(current_project_name, "Cargado: %s" % current_project_name)
	return true


func load_template(template_id: String) -> void:
	clear_world()
	_pending_explosions.clear()
	current_project_id = ""

	match template_id:
		"empty":
			current_project_name = "Nueva caja vacía"
		"demo":
			current_project_name = "Bandeja de prueba"
			_build_template_demo()
		"volcano":
			current_project_name = "Volcán 3D"
			_build_template_volcano()
		"tnt_castle":
			current_project_name = "Castillo explosivo"
			_build_template_tnt_castle()
		"ice_garden":
			current_project_name = "Jardín helado"
			_build_template_ice_garden()
		_:
			current_project_name = "Nueva caja vacía"

	save_snapshot("")
	_dirty = true
	project_changed.emit(current_project_name, "Plantilla lista: %s" % current_project_name)


func _rebuild_seeds_and_life() -> void:
	for i in range(_total_cells):
		var mat: int = grid[i]
		color_seed[i] = randi() & 0xFF
		if mat == Elements.FIRE:
			life[i] = randi_range(12, 30)
		elif mat == Elements.SMOKE:
			life[i] = randi_range(24, 58)
		else:
			life[i] = 0


func _build_template_demo() -> void:
	var cx: int = size_x / 2
	var cz: int = size_z / 2
	for x in range(cx - 5, cx + 6):
		for z in range(cz - 5, cz + 6):
			var is_border: bool = (x == cx - 5 or x == cx + 5 or z == cz - 5 or z == cz + 5)
			set_voxel(x, 0, z, Elements.STONE)
			if is_border:
				set_voxel(x, 1, z, Elements.STONE)
				set_voxel(x, 2, z, Elements.STONE)
	paint_sphere(Vector3i(cx, 14, cz), 2, Elements.SAND)


func _build_template_volcano() -> void:
	var cx: int = size_x / 2
	var cz: int = size_z / 2
	# Base de piedra y lago de agua en un lado
	for x in range(2, size_x - 2):
		for z in range(2, size_z - 2):
			set_voxel(x, 0, z, Elements.STONE)
	# Cono del volcán
	for y in range(1, 13):
		var outer_r: float = 11.5 - float(y) * 0.72
		var inner_r: float = maxf(2.0, outer_r - 2.3)
		for x in range(size_x):
			for z in range(size_z):
				var dist: float = Vector2(x - cx, z - cz).length()
				if dist <= outer_r and dist >= inner_r:
					set_voxel(x, y, z, Elements.STONE)
				elif dist < inner_r and y <= 10:
					set_voxel(x, y, z, Elements.LAVA)
	# Charco de agua en el borde
	for x in range(3, 10):
		for z in range(3, size_z - 3):
			if grid[_idx(x, 1, z)] == Elements.EMPTY:
				set_voxel(x, 1, z, Elements.WATER)
				set_voxel(x, 2, z, Elements.WATER)


func _build_template_tnt_castle() -> void:
	var cx: int = size_x / 2
	var cz: int = size_z / 2
	# Suelo de piedra
	for x in range(cx - 8, cx + 9):
		for z in range(cz - 8, cz + 9):
			set_voxel(x, 0, z, Elements.STONE)
	# Murallas de piedra y madera
	for y in range(1, 9):
		for x in range(cx - 6, cx + 7):
			for z in range(cz - 6, cz + 7):
				var on_wall: bool = (x == cx - 6 or x == cx + 6 or z == cz - 6 or z == cz + 6)
				var is_corner: bool = (abs(x - cx) >= 5 and abs(z - cz) >= 5)
				if on_wall:
					if is_corner or y <= 3:
						set_voxel(x, y, z, Elements.STONE)
					elif y <= 7:
						set_voxel(x, y, z, Elements.WOOD)
	# Almenas y techo de madera
	for x in range(cx - 5, cx + 6):
		for z in range(cz - 5, cz + 6):
			set_voxel(x, 7, z, Elements.WOOD)
	# Núcleo de TNT en el centro + mecha de madera
	for y in range(1, 5):
		for x in range(cx - 2, cx + 3):
			for z in range(cz - 2, cz + 3):
				set_voxel(x, y, z, Elements.TNT)
	for x in range(cx + 3, cx + 9):
		set_voxel(x, 1, cz, Elements.WOOD)


func _build_template_ice_garden() -> void:
	var cx: int = size_x / 2
	var cz: int = size_z / 2
	# Base de piedra + arena
	for x in range(4, size_x - 4):
		for z in range(4, size_z - 4):
			set_voxel(x, 0, z, Elements.STONE)
			if x < cx:
				set_voxel(x, 1, z, Elements.SAND)
			else:
				set_voxel(x, 1, z, Elements.WATER)
				set_voxel(x, 2, z, Elements.WATER)
	# Plantas iniciales junto al borde del agua
	for z in range(8, size_z - 8, 3):
		set_voxel(cx - 1, 2, z, Elements.PLANT)
		set_voxel(cx - 1, 3, z, Elements.PLANT)
	# Iceberg de hielo flotando arriba
	paint_sphere(Vector3i(cx + 5, 11, cz), 3, Elements.ICE)
	paint_sphere(Vector3i(cx - 5, 13, cz - 3), 2, Elements.ICE)


# ==============================================================================
# BUCLE PRINCIPAL E INPUT
# ==============================================================================

func _process(delta: float) -> void:
	_update_hover_and_paint(delta)

	if not is_paused:
		_sim_accumulator += delta
		var step_time: float = 1.0 / sim_ticks_per_second
		var steps: int = 0
		while _sim_accumulator >= step_time and steps < 2:
			_sim_accumulator -= step_time
			_simulate_step()
			steps += 1

	if _dirty:
		_rebuild_multimesh()
		_dirty = false


func _is_typing_in_ui() -> bool:
	var focused: Control = get_viewport().gui_get_focus_owner()
	return focused is LineEdit or focused is TextEdit


func _unhandled_input(event: InputEvent) -> void:
	if _is_typing_in_ui():
		return

	if event is InputEventKey and event.pressed and not event.echo:
		if event.ctrl_pressed and event.keycode == KEY_S:
			save_creation_as(current_project_name)
			return
		match event.keycode:
			KEY_0:
				set_element(Elements.EMPTY)
			KEY_1:
				set_element(Elements.SAND)
			KEY_2:
				set_element(Elements.STONE)
			KEY_3:
				set_element(Elements.WATER)
			KEY_4:
				set_element(Elements.WOOD)
			KEY_5:
				set_element(Elements.FIRE)
			KEY_6:
				set_element(Elements.SMOKE)
			KEY_7:
				set_element(Elements.LAVA)
			KEY_8:
				set_element(Elements.TNT)
			KEY_9:
				set_element(Elements.ICE)
			KEY_P:
				set_element(Elements.PLANT)
			KEY_SPACE:
				toggle_pause()
			KEY_C:
				clear_world()
			KEY_F2:
				reset_to_snapshot()
			KEY_BRACKETLEFT:
				set_brush_radius(brush_radius - 1)
			KEY_BRACKETRIGHT:
				set_brush_radius(brush_radius + 1)
			KEY_M:
				toggle_paint_mode()
			KEY_Q:
				set_drop_height(drop_height - 2)
			KEY_E:
				set_drop_height(drop_height + 2)


func set_element(element_id: int) -> void:
	if not Elements.DATA.has(element_id):
		return
	current_element = element_id
	element_changed.emit(current_element)


func set_brush_radius(radius: int) -> void:
	brush_radius = clampi(radius, 0, 4)
	brush_size_changed.emit(brush_radius)


func toggle_pause() -> void:
	is_paused = not is_paused
	paused_changed.emit(is_paused)


func set_paint_mode(mode: int) -> void:
	paint_mode = mode
	paint_mode_changed.emit(paint_mode)


func toggle_paint_mode() -> void:
	set_paint_mode(PAINT_MODE_FAUCET if paint_mode == PAINT_MODE_SURFACE else PAINT_MODE_SURFACE)


func set_drop_height(h: int) -> void:
	drop_height = clampi(h, 0, size_y - 1)
	drop_height_changed.emit(drop_height)


func clear_world() -> void:
	grid.fill(Elements.EMPTY)
	color_seed.fill(0)
	life.fill(0)
	_dirty = true


func _idx(x: int, y: int, z: int) -> int:
	return x + z * size_x + y * size_x * size_z


func _in_bounds(x: int, y: int, z: int) -> bool:
	return x >= 0 and x < size_x and y >= 0 and y < size_y and z >= 0 and z < size_z


func get_voxel(x: int, y: int, z: int) -> int:
	if not _in_bounds(x, y, z):
		return Elements.STONE
	return grid[_idx(x, y, z)]


func set_voxel(x: int, y: int, z: int, element_id: int) -> void:
	if not _in_bounds(x, y, z):
		return
	var i: int = _idx(x, y, z)
	grid[i] = element_id
	color_seed[i] = randi() & 0xFF
	if element_id == Elements.FIRE:
		life[i] = randi_range(12, 30)
	elif element_id == Elements.SMOKE:
		life[i] = randi_range(24, 58)
	else:
		life[i] = 0
	_dirty = true


func _swap_cells(i1: int, i2: int) -> void:
	var tmp_g: int = grid[i1]
	grid[i1] = grid[i2]
	grid[i2] = tmp_g

	var tmp_c: int = color_seed[i1]
	color_seed[i1] = color_seed[i2]
	color_seed[i2] = tmp_c

	var tmp_l: int = life[i1]
	life[i1] = life[i2]
	life[i2] = tmp_l

	_updated[i1] = 1
	_updated[i2] = 1
	_dirty = true


func _move_cell(from_i: int, to_i: int) -> void:
	grid[to_i] = grid[from_i]
	color_seed[to_i] = color_seed[from_i]
	life[to_i] = life[from_i]

	grid[from_i] = Elements.EMPTY
	color_seed[from_i] = 0
	life[from_i] = 0

	_updated[to_i] = 1
	_dirty = true


func paint_sphere(center: Vector3i, radius: int, element_id: int) -> void:
	var r_sq: int = radius * radius
	for dy in range(-radius, radius + 1):
		for dz in range(-radius, radius + 1):
			for dx in range(-radius, radius + 1):
				if dx * dx + dy * dy + dz * dz <= r_sq:
					var px: int = center.x + dx
					var py: int = center.y + dy
					var pz: int = center.z + dz
					if not _in_bounds(px, py, pz):
						continue
					if element_id != Elements.EMPTY and grid[_idx(px, py, pz)] != Elements.EMPTY:
						continue
					set_voxel(px, py, pz, element_id)


func _update_hover_and_paint(delta: float) -> void:
	_paint_cooldown = maxf(0.0, _paint_cooldown - delta)

	if get_viewport().gui_get_hovered_control() != null:
		_cursor_mesh.visible = false
		_hover_valid = false
		return

	var cam: Camera3D = get_viewport().get_camera_3d()
	if cam == null:
		return

	var mouse_pos: Vector2 = get_viewport().get_mouse_position()
	var ray_origin: Vector3 = cam.project_ray_origin(mouse_pos)
	var ray_dir: Vector3 = cam.project_ray_normal(mouse_pos)

	var hit: Dictionary = _raycast_target(ray_origin, ray_dir)
	_hover_valid = hit["valid"]

	if _hover_valid:
		_hover_cell = hit["cell"]
		var diameter: float = float(brush_radius * 2 + 1)
		_cursor_mesh.scale = Vector3(diameter, diameter, diameter)
		_cursor_mesh.position = Vector3(_hover_cell) + Vector3(0.5, 0.5, 0.5)
		var base_col: Color = Elements.DATA[current_element]["color"]
		if current_element == Elements.EMPTY:
			_cursor_material.albedo_color = Color(1.0, 0.25, 0.25, 0.35)
		else:
			_cursor_material.albedo_color = Color(base_col.r, base_col.g, base_col.b, 0.38)
		_cursor_mesh.visible = true

		if Input.is_mouse_button_pressed(MOUSE_BUTTON_LEFT) and _paint_cooldown <= 0.0:
			paint_sphere(_hover_cell, brush_radius, current_element)
			_paint_cooldown = 0.045
	else:
		_cursor_mesh.visible = false


func _raycast_target(origin: Vector3, dir: Vector3) -> Dictionary:
	if paint_mode == PAINT_MODE_FAUCET:
		return _intersect_horizontal_plane(origin, dir, drop_height)

	var t_range: Vector2 = _intersect_ray_aabb(origin, dir, Vector3.ZERO, Vector3(size_x, size_y, size_z))
	if t_range.x > t_range.y or t_range.y < 0.0:
		return {"valid": false, "cell": Vector3i.ZERO}

	var t_start: float = maxf(t_range.x, 0.0) + 0.01
	var t_end: float = t_range.y - 0.01
	var step: float = 0.2
	var t: float = t_start
	var last_empty := Vector3i(-1, -1, -1)

	while t <= t_end:
		var p: Vector3 = origin + dir * t
		var cx: int = clampi(int(floor(p.x)), 0, size_x - 1)
		var cy: int = clampi(int(floor(p.y)), 0, size_y - 1)
		var cz: int = clampi(int(floor(p.z)), 0, size_z - 1)
		var mat: int = grid[_idx(cx, cy, cz)]
		if mat != Elements.EMPTY:
			if current_element == Elements.EMPTY:
				return {"valid": true, "cell": Vector3i(cx, cy, cz)}
			if last_empty.x != -1:
				return {"valid": true, "cell": last_empty}
			return {"valid": true, "cell": Vector3i(cx, cy, cz)}
		last_empty = Vector3i(cx, cy, cz)
		t += step

	var floor_hit: Dictionary = _intersect_horizontal_plane(origin, dir, 0)
	if floor_hit["valid"]:
		return floor_hit

	if last_empty.x != -1:
		return {"valid": true, "cell": last_empty}

	return {"valid": false, "cell": Vector3i.ZERO}


func _intersect_horizontal_plane(origin: Vector3, dir: Vector3, plane_y: int) -> Dictionary:
	if absf(dir.y) < 0.0001:
		return {"valid": false, "cell": Vector3i.ZERO}
	var target_y: float = float(plane_y) + 0.5
	var t: float = (target_y - origin.y) / dir.y
	if t <= 0.0:
		return {"valid": false, "cell": Vector3i.ZERO}
	var p: Vector3 = origin + dir * t
	var cx: int = int(floor(p.x))
	var cz: int = int(floor(p.z))
	if cx >= 0 and cx < size_x and cz >= 0 and cz < size_z:
		return {"valid": true, "cell": Vector3i(cx, clampi(plane_y, 0, size_y - 1), cz)}
	return {"valid": false, "cell": Vector3i.ZERO}


func _intersect_ray_aabb(origin: Vector3, dir: Vector3, bmin: Vector3, bmax: Vector3) -> Vector2:
	var tmin: float = -1e20
	var tmax: float = 1e20

	for axis in range(3):
		var o: float = origin[axis]
		var d: float = dir[axis]
		if absf(d) < 1e-6:
			if o < bmin[axis] or o > bmax[axis]:
				return Vector2(1.0, -1.0)
		else:
			var inv_d: float = 1.0 / d
			var t1: float = (bmin[axis] - o) * inv_d
			var t2: float = (bmax[axis] - o) * inv_d
			if t1 > t2:
				var tmp: float = t1
				t1 = t2
				t2 = tmp
			tmin = maxf(tmin, t1)
			tmax = minf(tmax, t2)
			if tmin > tmax:
				return Vector2(1.0, -1.0)

	return Vector2(tmin, tmax)


# ==============================================================================
# SIMULACIÓN CELULAR 3D
# ==============================================================================

func _simulate_step() -> void:
	_tick_counter += 1
	_updated.fill(0)

	# Procesar explosiones encadenadas del tick anterior
	if not _pending_explosions.is_empty():
		var batch: Array[Vector3i] = _pending_explosions.duplicate()
		_pending_explosions.clear()
		for pos in batch:
			_detonate_at(pos, 4)

	var flip_x: bool = (_tick_counter & 1) == 1
	var flip_z: bool = ((_tick_counter >> 1) & 1) == 1

	# Pasada 1: elementos que caen y sólidos reactivos (de abajo hacia arriba)
	for y in range(size_y):
		for xi in range(size_x):
			var x: int = (size_x - 1 - xi) if flip_x else xi
			for zi in range(size_z):
				var z: int = (size_z - 1 - zi) if flip_z else zi
				var i: int = _idx(x, y, z)
				if _updated[i] != 0:
					continue
				var mat: int = grid[i]
				if mat == Elements.SAND:
					_step_sand(x, y, z, i)
				elif mat == Elements.WATER:
					_step_water(x, y, z, i)
				elif mat == Elements.LAVA:
					_step_lava(x, y, z, i)
				elif mat == Elements.PLANT:
					_step_plant(x, y, z, i)

	# Pasada 2: gases y fuego (de arriba hacia abajo)
	for y in range(size_y - 1, -1, -1):
		for xi in range(size_x):
			var x: int = (size_x - 1 - xi) if flip_x else xi
			for zi in range(size_z):
				var z: int = (size_z - 1 - zi) if flip_z else zi
				var i: int = _idx(x, y, z)
				if _updated[i] != 0:
					continue
				var mat: int = grid[i]
				if mat == Elements.FIRE:
					_step_fire(x, y, z, i)
				elif mat == Elements.SMOKE:
					_step_smoke(x, y, z, i)


func _detonate_at(center: Vector3i, radius: int) -> void:
	var r_sq: int = radius * radius
	for dy in range(-radius, radius + 1):
		for dz in range(-radius, radius + 1):
			for dx in range(-radius, radius + 1):
				var dist_sq: int = dx * dx + dy * dy + dz * dz
				if dist_sq > r_sq:
					continue
				var px: int = center.x + dx
				var py: int = center.y + dy
				var pz: int = center.z + dz
				if not _in_bounds(px, py, pz):
					continue
				var pi: int = _idx(px, py, pz)
				var mat: int = grid[pi]
				# Si otro bloque de TNT está en el radio, ¡reacción en cadena en el siguiente tick!
				if mat == Elements.TNT and not (dx == 0 and dy == 0 and dz == 0):
					grid[pi] = Elements.FIRE
					life[pi] = randi_range(10, 22)
					_updated[pi] = 1
					if _pending_explosions.size() < 24:
						_pending_explosions.append(Vector3i(px, py, pz))
					continue
				# Núcleo vacío o fuego/humo en el borde
				if dist_sq >= r_sq - 4 and randf() < 0.55:
					grid[pi] = Elements.FIRE if randf() < 0.65 else Elements.SMOKE
					life[pi] = randi_range(12, 32)
					color_seed[pi] = randi() & 0xFF
				else:
					grid[pi] = Elements.EMPTY
					life[pi] = 0
				_updated[pi] = 1
	_dirty = true


func _step_sand(x: int, y: int, z: int, i: int) -> void:
	if y <= 0:
		return

	var below_i: int = _idx(x, y - 1, z)
	var below_mat: int = grid[below_i]
	if below_mat == Elements.EMPTY:
		_move_cell(i, below_i)
		return
	if below_mat == Elements.WATER or below_mat == Elements.SMOKE or below_mat == Elements.LAVA:
		_swap_cells(i, below_i)
		return

	var start: int = randi() % DIAGONAL_DIRS.size()
	for k in range(DIAGONAL_DIRS.size()):
		var dir: Vector2i = DIAGONAL_DIRS[(start + k) % DIAGONAL_DIRS.size()]
		var nx: int = x + dir.x
		var nz: int = z + dir.y
		if _in_bounds(nx, y - 1, nz):
			var ni: int = _idx(nx, y - 1, nz)
			var nmat: int = grid[ni]
			if nmat == Elements.EMPTY:
				_move_cell(i, ni)
				return
			if nmat == Elements.WATER:
				_swap_cells(i, ni)
				return


func _step_water(x: int, y: int, z: int, i: int) -> void:
	if y > 0:
		var below_i: int = _idx(x, y - 1, z)
		if grid[below_i] == Elements.EMPTY:
			_move_cell(i, below_i)
			return

		var d_start: int = randi() % HORIZONTAL_DIRS.size()
		for k in range(HORIZONTAL_DIRS.size()):
			var dir: Vector2i = HORIZONTAL_DIRS[(d_start + k) % HORIZONTAL_DIRS.size()]
			var nx: int = x + dir.x
			var nz: int = z + dir.y
			if _in_bounds(nx, y - 1, nz):
				var ni: int = _idx(nx, y - 1, nz)
				if grid[ni] == Elements.EMPTY:
					_move_cell(i, ni)
					return

	var h_start: int = randi() % HORIZONTAL_DIRS.size()
	for k in range(HORIZONTAL_DIRS.size()):
		var dir: Vector2i = HORIZONTAL_DIRS[(h_start + k) % HORIZONTAL_DIRS.size()]
		var nx: int = x + dir.x
		var nz: int = z + dir.y
		if _in_bounds(nx, y, nz):
			var ni: int = _idx(nx, y, nz)
			if grid[ni] == Elements.EMPTY:
				_move_cell(i, ni)
				return


func _step_lava(x: int, y: int, z: int, i: int) -> void:
	# Parpadeo sutil de brillo de lava
	if randf() < 0.12:
		color_seed[i] = randi() & 0xFF
		_dirty = true

	# Reacciones de la lava con vecinos
	for offset in NEIGHBORS_6:
		var nx: int = x + offset.x
		var ny: int = y + offset.y
		var nz: int = z + offset.z
		if not _in_bounds(nx, ny, nz):
			continue
		var ni: int = _idx(nx, ny, nz)
		var nmat: int = grid[ni]
		if nmat == Elements.WATER:
			# Lava + Agua = Piedra + Vapor/Humo
			grid[i] = Elements.STONE
			color_seed[i] = randi() & 0xFF
			grid[ni] = Elements.SMOKE
			life[ni] = randi_range(24, 48)
			_updated[i] = 1
			_updated[ni] = 1
			_dirty = true
			return
		elif nmat == Elements.ICE:
			# La lava derrite el hielo al instante
			grid[ni] = Elements.WATER
			color_seed[ni] = randi() & 0xFF
			_updated[ni] = 1
			_dirty = true
		elif Elements.is_explosive(nmat):
			grid[ni] = Elements.FIRE
			life[ni] = 12
			_pending_explosions.append(Vector3i(nx, ny, nz))
			_updated[ni] = 1
		elif Elements.is_flammable(nmat) and randf() < 0.18:
			grid[ni] = Elements.FIRE
			life[ni] = randi_range(16, 36)
			color_seed[ni] = randi() & 0xFF
			_updated[ni] = 1
			_dirty = true

	# La lava es viscosa: cae siempre pero fluye lateralmente más despacio que el agua
	if y > 0:
		var below_i: int = _idx(x, y - 1, z)
		if grid[below_i] == Elements.EMPTY:
			_move_cell(i, below_i)
			return
		if randf() < 0.45:
			var d_start: int = randi() % HORIZONTAL_DIRS.size()
			for k in range(HORIZONTAL_DIRS.size()):
				var dir: Vector2i = HORIZONTAL_DIRS[(d_start + k) % HORIZONTAL_DIRS.size()]
				var nx: int = x + dir.x
				var nz: int = z + dir.y
				if _in_bounds(nx, y - 1, nz):
					var ni: int = _idx(nx, y - 1, nz)
					if grid[ni] == Elements.EMPTY:
						_move_cell(i, ni)
						return

	if randf() < 0.25:
		var h_start: int = randi() % HORIZONTAL_DIRS.size()
		for k in range(HORIZONTAL_DIRS.size()):
			var dir: Vector2i = HORIZONTAL_DIRS[(h_start + k) % HORIZONTAL_DIRS.size()]
			var nx: int = x + dir.x
			var nz: int = z + dir.y
			if _in_bounds(nx, y, nz):
				var ni: int = _idx(nx, y, nz)
				if grid[ni] == Elements.EMPTY:
					_move_cell(i, ni)
					return


func _step_plant(x: int, y: int, z: int, _i: int) -> void:
	# Si la planta toca agua, absorbe una gota y brota un nuevo bloque verde
	if randf() > 0.18:
		return
	for offset in NEIGHBORS_6:
		var nx: int = x + offset.x
		var ny: int = y + offset.y
		var nz: int = z + offset.z
		if not _in_bounds(nx, ny, nz):
			continue
		var ni: int = _idx(nx, ny, nz)
		if grid[ni] == Elements.WATER:
			# Consume el agua y crece hacia arriba o hacia donde estaba el agua
			grid[ni] = Elements.EMPTY
			_updated[ni] = 1
			if y < size_y - 1 and grid[_idx(x, y + 1, z)] == Elements.EMPTY and randf() < 0.65:
				set_voxel(x, y + 1, z, Elements.PLANT)
				_updated[_idx(x, y + 1, z)] = 1
			else:
				set_voxel(nx, ny, nz, Elements.PLANT)
				_updated[ni] = 1
			_dirty = true
			return


func _step_fire(x: int, y: int, z: int, i: int) -> void:
	if life[i] <= 1:
		if randf() < 0.45:
			grid[i] = Elements.SMOKE
			life[i] = randi_range(20, 48)
		else:
			grid[i] = Elements.EMPTY
			life[i] = 0
		_dirty = true
		return
	life[i] -= 1
	color_seed[i] = randi() & 0xFF
	_dirty = true

	for offset in NEIGHBORS_6:
		var nx: int = x + offset.x
		var ny: int = y + offset.y
		var nz: int = z + offset.z
		if not _in_bounds(nx, ny, nz):
			continue
		var ni: int = _idx(nx, ny, nz)
		var nmat: int = grid[ni]
		if nmat == Elements.WATER:
			grid[i] = Elements.SMOKE
			life[i] = randi_range(18, 36)
			grid[ni] = Elements.EMPTY
			life[ni] = 0
			_updated[i] = 1
			_updated[ni] = 1
			return
		elif nmat == Elements.ICE and randf() < 0.35:
			grid[ni] = Elements.WATER
			color_seed[ni] = randi() & 0xFF
			_updated[ni] = 1
		elif Elements.is_explosive(nmat):
			grid[ni] = Elements.FIRE
			life[ni] = 12
			_pending_explosions.append(Vector3i(nx, ny, nz))
			_updated[ni] = 1
		elif Elements.is_flammable(nmat) and randf() < 0.10:
			grid[ni] = Elements.FIRE
			life[ni] = randi_range(16, 36)
			color_seed[ni] = randi() & 0xFF
			_updated[ni] = 1

	if y < size_y - 1 and randf() < 0.65:
		var dx: int = randi_range(-1, 1)
		var dz: int = randi_range(-1, 1)
		var nx: int = x + dx
		var nz: int = z + dz
		if _in_bounds(nx, y + 1, nz):
			var ni: int = _idx(nx, y + 1, nz)
			if grid[ni] == Elements.EMPTY:
				_move_cell(i, ni)


func _step_smoke(x: int, y: int, z: int, i: int) -> void:
	if life[i] <= 1:
		grid[i] = Elements.EMPTY
		life[i] = 0
		_dirty = true
		return
	life[i] -= 1

	if y < size_y - 1:
		var dx: int = randi_range(-1, 1)
		var dz: int = randi_range(-1, 1)
		var nx: int = x + dx
		var nz: int = z + dz
		if _in_bounds(nx, y + 1, nz):
			var ni: int = _idx(nx, y + 1, nz)
			if grid[ni] == Elements.EMPTY:
				_move_cell(i, ni)
				return
		var up_i: int = _idx(x, y + 1, z)
		if grid[up_i] == Elements.EMPTY:
			_move_cell(i, up_i)
			return

	var dir: Vector2i = HORIZONTAL_DIRS[randi() % HORIZONTAL_DIRS.size()]
	var sx: int = x + dir.x
	var sz: int = z + dir.y
	if _in_bounds(sx, y, sz):
		var si: int = _idx(sx, y, sz)
		if grid[si] == Elements.EMPTY:
			_move_cell(i, si)


func _rebuild_multimesh() -> void:
	var count: int = 0
	var idx: int = 0
	for y in range(size_y):
		var py: float = float(y) + 0.5
		for z in range(size_z):
			var pz: float = float(z) + 0.5
			for x in range(size_x):
				var mat: int = grid[idx]
				if mat != Elements.EMPTY:
					_multimesh.set_instance_transform(
						count,
						Transform3D(Basis.IDENTITY, Vector3(float(x) + 0.5, py, pz))
					)
					_multimesh.set_instance_color(count, Elements.get_color(mat, color_seed[idx]))
					count += 1
				idx += 1

	_multimesh.visible_instance_count = count
	if count != _voxel_count:
		_voxel_count = count
		stats_changed.emit(_voxel_count)
