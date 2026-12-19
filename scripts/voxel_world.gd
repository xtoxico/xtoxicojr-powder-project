class_name VoxelWorld
extends Node3D

## Motor de simulación celular 3D (vóxeles) para "xtoxicojr powder project".

signal stats_changed(voxel_count: int)
signal element_changed(element_id: int)
signal brush_size_changed(radius: int)
signal paused_changed(is_paused: bool)
signal paint_mode_changed(mode: int)
signal drop_height_changed(height: int)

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
	_build_starter_demo()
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
	mat.roughness = 0.72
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
	# Base del laboratorio debajo de la pecera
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

	# Líneas del marco 3D de la pecera + cuadrícula del suelo
	var imm := ImmediateMesh.new()
	imm.surface_begin(Mesh.PRIMITIVE_LINES)

	var w: float = float(size_x)
	var h: float = float(size_y)
	var d: float = float(size_z)

	# 12 aristas de la caja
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

	# Cuadrícula suave en el suelo cada 4 bloques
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


func _build_starter_demo() -> void:
	# Una pequeña bandeja de piedra con un poco de arena cayendo para que se vea vivo al abrirlo
	var cx: int = size_x / 2
	var cz: int = size_z / 2
	for x in range(cx - 5, cx + 6):
		for z in range(cz - 5, cz + 6):
			var is_border: bool = (x == cx - 5 or x == cx + 5 or z == cz - 5 or z == cz + 5)
			set_voxel(x, 0, z, Elements.STONE)
			if is_border:
				set_voxel(x, 1, z, Elements.STONE)
				set_voxel(x, 2, z, Elements.STONE)
	# Pequeña nube de arena arriba que caerá al iniciar
	paint_sphere(Vector3i(cx, 14, cz), 2, Elements.SAND)


func _process(delta: float) -> void:
	_update_hover_and_paint(delta)

	if not is_paused:
		_sim_accumulator += delta
		var step_time: float = 1.0 / sim_ticks_per_second
		# Limitamos a máximo 2 ticks por frame para evitar espirales de lag
		var steps: int = 0
		while _sim_accumulator >= step_time and steps < 2:
			_sim_accumulator -= step_time
			_simulate_step()
			steps += 1

	if _dirty:
		_rebuild_multimesh()
		_dirty = false


func _unhandled_input(event: InputEvent) -> void:
	if event is InputEventKey and event.pressed and not event.echo:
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
			KEY_SPACE:
				toggle_pause()
			KEY_C:
				clear_world()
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
					# Si estamos pintando un material, no sobreescribimos bloques sólidos ya existentes
					if element_id != Elements.EMPTY and grid[_idx(px, py, pz)] != Elements.EMPTY:
						continue
					set_voxel(px, py, pz, element_id)


func _update_hover_and_paint(delta: float) -> void:
	_paint_cooldown = maxf(0.0, _paint_cooldown - delta)

	# No pintar si el ratón está encima de un botón o panel de la interfaz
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

		# Clic izquierdo para pintar / borrar
		if Input.is_mouse_button_pressed(MOUSE_BUTTON_LEFT) and _paint_cooldown <= 0.0:
			paint_sphere(_hover_cell, brush_radius, current_element)
			_paint_cooldown = 0.045
	else:
		_cursor_mesh.visible = false


func _raycast_target(origin: Vector3, dir: Vector3) -> Dictionary:
	# Modo Grifo aéreo: intersectar directamente con el plano horizontal Y = drop_height
	if paint_mode == PAINT_MODE_FAUCET:
		return _intersect_horizontal_plane(origin, dir, drop_height)

	# Modo Superficie: raymarch dentro de la caja 3D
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

	# Si el rayo no chocó con ningún vóxel, probamos si apunta al suelo de la pecera (Y = 0)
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


func _simulate_step() -> void:
	_tick_counter += 1
	_updated.fill(0)

	var flip_x: bool = (_tick_counter & 1) == 1
	var flip_z: bool = ((_tick_counter >> 1) & 1) == 1

	# Pasada 1: elementos que caen (de abajo hacia arriba)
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

	# Pasada 2: gases y fuego (de arriba hacia abajo para que suban con fluidez)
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


func _step_sand(x: int, y: int, z: int, i: int) -> void:
	if y <= 0:
		return

	# 1. Caer recto hacia abajo (o hundirse en agua)
	var below_i: int = _idx(x, y - 1, z)
	var below_mat: int = grid[below_i]
	if below_mat == Elements.EMPTY:
		_move_cell(i, below_i)
		return
	if below_mat == Elements.WATER or below_mat == Elements.SMOKE:
		_swap_cells(i, below_i)
		return

	# 2. Deslizarse en diagonal hacia abajo formando montañitas 3D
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
	# 1. Caer recto hacia abajo
	if y > 0:
		var below_i: int = _idx(x, y - 1, z)
		if grid[below_i] == Elements.EMPTY:
			_move_cell(i, below_i)
			return

		# 2. Caer en diagonal hacia abajo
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

	# 3. Fluir lateralmente en el mismo nivel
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


func _step_fire(x: int, y: int, z: int, i: int) -> void:
	# Envejecer el fuego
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
	# Parpadeo de color del fuego
	color_seed[i] = randi() & 0xFF
	_dirty = true

	# Reacciones con vecinos (agua apaga fuego -> vapor; madera se incendia)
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
			_updated[i] = 1
			_updated[ni] = 1
			return
		elif Elements.is_flammable(nmat) and randf() < 0.08:
			grid[ni] = Elements.FIRE
			life[ni] = randi_range(16, 36)
			color_seed[ni] = randi() & 0xFF
			_updated[ni] = 1

	# El fuego tiende a subir o desplazarse ligeramente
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

	# Subir hacia arriba con deriva lateral suave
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

	# Si está bloqueado arriba, se extiende hacia los lados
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
