class_name VoxelWorld
extends Node3D

## Motor de simulación celular 3D (vóxeles) v0.3 para "xtoxicojr powder project".
## Incluye: 19 elementos, vidrio translúcido, emisivos con luz dinámica + Modo Noche,
## cámara lenta, pincel Esfera/Cubo, corte Rayos X (Y), Deshacer (Ctrl+Z) y sonidos FX.

signal stats_changed(voxel_count: int)
signal element_changed(element_id: int)
signal brush_size_changed(radius: int)
signal brush_shape_changed(shape: int)
signal paused_changed(is_paused: bool)
signal sim_speed_changed(speed: float)
signal paint_mode_changed(mode: int)
signal drop_height_changed(height: int)
signal slice_y_changed(slice: int)
signal night_mode_changed(is_night: bool)
signal sound_enabled_changed(enabled: bool)
signal project_changed(project_name: String, status_message: String)
signal explosion_happened(intensity: float)

const PAINT_MODE_SURFACE: int = 0
const PAINT_MODE_FAUCET: int = 1

const BRUSH_SPHERE: int = 0
const BRUSH_CUBE: int = 1

const MAX_UNDO_STEPS: int = 15

@export var size_x: int = 32
@export var size_y: int = 32
@export var size_z: int = 32
@export var sim_ticks_per_second: float = 24.0

var grid: PackedByteArray = PackedByteArray()
var color_seed: PackedByteArray = PackedByteArray()
var life: PackedByteArray = PackedByteArray()
var aux_data: PackedByteArray = PackedByteArray()
var _updated: PackedByteArray = PackedByteArray()

# Punto de control en memoria para "Reiniciar" (F2)
var _snapshot_grid: PackedByteArray = PackedByteArray()
var _snapshot_seed: PackedByteArray = PackedByteArray()
var _snapshot_life: PackedByteArray = PackedByteArray()
var _snapshot_aux: PackedByteArray = PackedByteArray()

# Historial de Deshacer (Ctrl+Z)
var _undo_stack: Array[Dictionary] = []
var _stroke_active: bool = false

var current_project_name: String = "Bandeja de prueba"
var current_project_id: String = ""

var current_element: int = Elements.SAND
var brush_radius: int = 1
var brush_shape: int = BRUSH_SPHERE
var is_paused: bool = false
var sim_speed: float = 1.0
var paint_mode: int = PAINT_MODE_SURFACE
var drop_height: int = 24
var slice_y: int = 32
var night_mode: bool = false

var _total_cells: int = 0
var _sim_accumulator: float = 0.0
var _paint_cooldown: float = 0.0
var _dirty: bool = true
var _voxel_count: int = 0
var _tick_counter: int = 0
var _pending_explosions: Array[Dictionary] = []

var _opaque_mm: MultiMesh
var _emissive_mm: MultiMesh
var _glass_mm: MultiMesh
var _glow_light: OmniLight3D
var _cursor_mesh: MeshInstance3D
var _cursor_material: StandardMaterial3D
var _hover_valid: bool = false
var _hover_cell: Vector3i = Vector3i.ZERO
var _sfx: SoundFX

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
	slice_y = size_y
	grid.resize(_total_cells)
	color_seed.resize(_total_cells)
	life.resize(_total_cells)
	aux_data.resize(_total_cells)
	_updated.resize(_total_cells)
	clear_world(false)

	_sfx = SoundFX.new()
	_sfx.name = "SoundFX"
	add_child(_sfx)

	_setup_multimeshes()
	_setup_tank_visuals()
	_setup_cursor()
	_setup_dynamic_light()
	_apply_lighting_mode()
	load_template("demo")
	_rebuild_multimesh()


func get_world_center() -> Vector3:
	return Vector3(size_x * 0.5, size_y * 0.45, size_z * 0.5)


func _create_mm_layer(layer_name: String, mat: StandardMaterial3D, box_size: float) -> MultiMesh:
	var mmi := MultiMeshInstance3D.new()
	mmi.name = layer_name

	var box := BoxMesh.new()
	box.size = Vector3(box_size, box_size, box_size)
	box.material = mat

	var mm := MultiMesh.new()
	mm.transform_format = MultiMesh.TRANSFORM_3D
	mm.use_colors = true
	mm.mesh = box
	mm.instance_count = _total_cells
	mm.visible_instance_count = 0

	mmi.multimesh = mm
	add_child(mmi)
	return mm


func _setup_multimeshes() -> void:
	var opaque_mat := StandardMaterial3D.new()
	opaque_mat.vertex_color_use_as_albedo = true
	opaque_mat.roughness = 0.72
	opaque_mat.metallic = 0.08
	_opaque_mm = _create_mm_layer("OpaqueVoxels", opaque_mat, 0.96)

	var emissive_mat := StandardMaterial3D.new()
	emissive_mat.vertex_color_use_as_albedo = true
	emissive_mat.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	_emissive_mm = _create_mm_layer("EmissiveVoxels", emissive_mat, 0.97)

	var glass_mat := StandardMaterial3D.new()
	glass_mat.vertex_color_use_as_albedo = true
	glass_mat.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	glass_mat.roughness = 0.12
	glass_mat.metallic = 0.10
	glass_mat.depth_draw_mode = BaseMaterial3D.DEPTH_DRAW_OPAQUE_ONLY
	_glass_mm = _create_mm_layer("GlassVoxels", glass_mat, 0.98)


func _setup_dynamic_light() -> void:
	_glow_light = OmniLight3D.new()
	_glow_light.name = "EmissiveGlowLight"
	_glow_light.light_color = Color(1.0, 0.55, 0.22, 1.0)
	_glow_light.light_energy = 0.0
	_glow_light.omni_range = 28.0
	_glow_light.omni_attenuation = 1.2
	_glow_light.position = get_world_center()
	add_child(_glow_light)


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
# MODO NOCHE / DÍA Y SONIDO
# ==============================================================================

func toggle_night_mode() -> void:
	set_night_mode(not night_mode)


func set_night_mode(enabled: bool) -> void:
	night_mode = enabled
	_apply_lighting_mode()
	night_mode_changed.emit(night_mode)


func _apply_lighting_mode() -> void:
	var parent_node: Node = get_parent()
	if parent_node == null:
		return
	var env_node: WorldEnvironment = parent_node.get_node_or_null("WorldEnvironment") as WorldEnvironment
	var sun: DirectionalLight3D = parent_node.get_node_or_null("SunLight") as DirectionalLight3D
	var fill: DirectionalLight3D = parent_node.get_node_or_null("FillLight") as DirectionalLight3D

	if sun != null:
		sun.light_energy = 0.22 if night_mode else 1.2
	if fill != null:
		fill.light_energy = 0.14 if night_mode else 0.45

	if env_node != null and env_node.environment != null:
		var env: Environment = env_node.environment
		env.ambient_light_energy = 0.22 if night_mode else 0.7
		env.glow_enabled = night_mode
		env.glow_intensity = 0.85
		env.glow_bloom = 0.25
		if env.sky != null and env.sky.sky_material is ProceduralSkyMaterial:
			var sky_mat: ProceduralSkyMaterial = env.sky.sky_material
			if night_mode:
				sky_mat.sky_top_color = Color(0.015, 0.02, 0.05, 1.0)
				sky_mat.sky_horizon_color = Color(0.04, 0.05, 0.10, 1.0)
				sky_mat.ground_bottom_color = Color(0.01, 0.01, 0.02, 1.0)
				sky_mat.ground_horizon_color = Color(0.03, 0.04, 0.07, 1.0)
			else:
				sky_mat.sky_top_color = Color(0.11, 0.15, 0.24, 1.0)
				sky_mat.sky_horizon_color = Color(0.20, 0.25, 0.36, 1.0)
				sky_mat.ground_bottom_color = Color(0.06, 0.07, 0.10, 1.0)
				sky_mat.ground_horizon_color = Color(0.15, 0.18, 0.25, 1.0)


func toggle_sound() -> void:
	if _sfx == null:
		return
	_sfx.enabled = not _sfx.enabled
	sound_enabled_changed.emit(_sfx.enabled)


func is_sound_enabled() -> bool:
	return _sfx != null and _sfx.enabled


# ==============================================================================
# DESHACER (Ctrl+Z)
# ==============================================================================

func push_undo() -> void:
	_undo_stack.append({
		"grid": grid.duplicate(),
		"seed": color_seed.duplicate(),
		"life": life.duplicate(),
		"aux": aux_data.duplicate(),
	})
	if _undo_stack.size() > MAX_UNDO_STEPS:
		_undo_stack.pop_front()


func undo() -> void:
	if _undo_stack.is_empty():
		project_changed.emit(current_project_name, "Nada que deshacer")
		return
	var state: Dictionary = _undo_stack.pop_back()
	grid = state["grid"]
	color_seed = state["seed"]
	life = state["life"]
	aux_data = state["aux"]
	_pending_explosions.clear()
	_dirty = true
	project_changed.emit(current_project_name, "Deshacer aplicado")


# ==============================================================================
# CREACIONES: Plantillas, Guardar, Cargar, Reiniciar (Snapshot)
# ==============================================================================

func save_snapshot(status_msg: String = "Punto de reinicio guardado") -> void:
	_snapshot_grid = grid.duplicate()
	_snapshot_seed = color_seed.duplicate()
	_snapshot_life = life.duplicate()
	_snapshot_aux = aux_data.duplicate()
	if not status_msg.is_empty():
		project_changed.emit(current_project_name, status_msg)


func reset_to_snapshot() -> void:
	if _snapshot_grid.size() != _total_cells:
		clear_world(true)
		project_changed.emit(current_project_name, "Pecera limpiada")
		return
	push_undo()
	grid = _snapshot_grid.duplicate()
	color_seed = _snapshot_seed.duplicate()
	life = _snapshot_life.duplicate()
	aux_data = _snapshot_aux.duplicate()
	_pending_explosions.clear()
	_dirty = true
	project_changed.emit(current_project_name, "Escena reiniciada")


func apply_loaded_payload(res: Dictionary) -> bool:
	if not res.get("ok", false):
		project_changed.emit(current_project_name, str(res.get("error", "Error al cargar")))
		return false
	var loaded_grid: PackedByteArray = res["grid"]
	var loaded_aux: PackedByteArray = res["aux"]
	if loaded_grid.size() != _total_cells:
		project_changed.emit(current_project_name, "Tamaño de rejilla incompatible")
		return false

	push_undo()
	grid = loaded_grid
	aux_data = loaded_aux
	_rebuild_seeds_and_life()
	_pending_explosions.clear()
	current_project_name = res["name"]
	current_project_id = res["id"]
	save_snapshot("")
	_dirty = true
	project_changed.emit(current_project_name, "Cargado: %s" % current_project_name)
	return true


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
	return apply_loaded_payload(res)


func load_template(template_id: String) -> void:
	clear_world(false)
	_undo_stack.clear()
	_pending_explosions.clear()
	current_project_id = ""
	set_slice_y(size_y)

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
		"acid_lab":
			current_project_name = "Laboratorio de Ácido"
			_build_template_acid_lab()
		"detonator":
			current_project_name = "Circuito Detonador"
			_build_template_detonator()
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
		elif mat == Elements.SPARK:
			life[i] = randi_range(6, 14)
		elif mat == Elements.NITROGEN:
			life[i] = randi_range(50, 120)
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
	paint_brush(Vector3i(cx, 14, cz), 2, Elements.SAND, BRUSH_SPHERE)


func _build_template_volcano() -> void:
	var cx: int = size_x / 2
	var cz: int = size_z / 2
	for x in range(2, size_x - 2):
		for z in range(2, size_z - 2):
			set_voxel(x, 0, z, Elements.STONE)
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
	for x in range(3, 10):
		for z in range(3, size_z - 3):
			if grid[_idx(x, 1, z)] == Elements.EMPTY:
				set_voxel(x, 1, z, Elements.WATER)
				set_voxel(x, 2, z, Elements.WATER)


func _build_template_tnt_castle() -> void:
	var cx: int = size_x / 2
	var cz: int = size_z / 2
	for x in range(cx - 8, cx + 9):
		for z in range(cz - 8, cz + 9):
			set_voxel(x, 0, z, Elements.STONE)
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
	for x in range(cx - 5, cx + 6):
		for z in range(cz - 5, cz + 6):
			set_voxel(x, 7, z, Elements.WOOD)
	for y in range(1, 5):
		for x in range(cx - 2, cx + 3):
			for z in range(cz - 2, cz + 3):
				set_voxel(x, y, z, Elements.TNT)
	for x in range(cx + 3, cx + 9):
		set_voxel(x, 1, cz, Elements.GUNPOWDER)


func _build_template_acid_lab() -> void:
	var cx: int = size_x / 2
	var cz: int = size_z / 2
	# Suelo de piedra y metal debajo
	for x in range(4, size_x - 4):
		for z in range(4, size_z - 4):
			set_voxel(x, 0, z, Elements.STONE)
			set_voxel(x, 1, z, Elements.METAL if (x + z) % 2 == 0 else Elements.STONE)
	# Tanque de vidrio transparente elevado lleno de ácido
	for y in range(9, 17):
		for x in range(cx - 4, cx + 5):
			for z in range(cz - 4, cz + 5):
				var wall: bool = (y == 9 or x == cx - 4 or x == cx + 4 or z == cz - 4 or z == cz + 4)
				if wall:
					set_voxel(x, y, z, Elements.GLASS)
				elif y <= 14:
					set_voxel(x, y, z, Elements.ACID)


func _build_template_detonator() -> void:
	var cz: int = size_z / 2
	# Base de piedra
	for x in range(3, size_x - 3):
		for z in range(cz - 6, cz + 7):
			set_voxel(x, 0, z, Elements.STONE)
	# Búnker de TNT y Pólvora en x=20..26
	for y in range(1, 6):
		for x in range(21, 27):
			for z in range(cz - 3, cz + 4):
				if x == 21 or x == 26 or z == cz - 3 or z == cz + 3 or y == 5:
					set_voxel(x, y, z, Elements.STONE if y <= 2 else Elements.GLASS)
				else:
					set_voxel(x, y, z, Elements.TNT if y <= 3 else Elements.GUNPOWDER)
	# Cable largo de Metal desde x=5 hasta entrar al búnker en x=22
	for x in range(5, 23):
		set_voxel(x, 2, cz, Elements.METAL)
	# Plataforma detonadora en x=5
	set_voxel(5, 1, cz, Elements.METAL)
	set_voxel(5, 3, cz, Elements.METAL)


func _build_template_ice_garden() -> void:
	var cx: int = size_x / 2
	var cz: int = size_z / 2
	for x in range(4, size_x - 4):
		for z in range(4, size_z - 4):
			set_voxel(x, 0, z, Elements.STONE)
			if x < cx:
				set_voxel(x, 1, z, Elements.SAND)
			else:
				set_voxel(x, 1, z, Elements.WATER)
				set_voxel(x, 2, z, Elements.WATER)
	for z in range(8, size_z - 8, 3):
		set_voxel(cx - 1, 2, z, Elements.PLANT)
		set_voxel(cx - 1, 3, z, Elements.PLANT)
	paint_brush(Vector3i(cx + 5, 11, cz), 3, Elements.ICE, BRUSH_SPHERE)
	paint_brush(Vector3i(cx - 5, 13, cz - 3), 2, Elements.ICE, BRUSH_SPHERE)


# ==============================================================================
# BUCLE PRINCIPAL E INPUT
# ==============================================================================

func _process(delta: float) -> void:
	_update_hover_and_paint(delta)

	if not is_paused:
		_sim_accumulator += delta * sim_speed
		var step_time: float = 1.0 / sim_ticks_per_second
		var steps: int = 0
		while _sim_accumulator >= step_time and steps < 3:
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
		if event.ctrl_pressed and event.keycode == KEY_Z:
			undo()
			return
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
			KEY_K:
				set_element(Elements.CLONE)
			KEY_V:
				set_element(Elements.VOID)
			KEY_X:
				set_element(Elements.ACID)
			KEY_G:
				set_element(Elements.GLASS)
			KEY_T:
				set_element(Elements.METAL)
			KEY_Y:
				set_element(Elements.SPARK)
			KEY_O:
				set_element(Elements.OIL)
			KEY_B:
				set_element(Elements.GUNPOWDER)
			KEY_N:
				set_element(Elements.NITROGEN)
			KEY_SPACE:
				toggle_pause()
			KEY_C:
				clear_world(true)
			KEY_F2:
				reset_to_snapshot()
			KEY_BRACKETLEFT:
				set_brush_radius(brush_radius - 1)
			KEY_BRACKETRIGHT:
				set_brush_radius(brush_radius + 1)
			KEY_M:
				toggle_paint_mode()
			KEY_F:
				toggle_brush_shape()
			KEY_L:
				toggle_night_mode()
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


func set_brush_shape(shape: int) -> void:
	brush_shape = shape
	brush_shape_changed.emit(brush_shape)


func toggle_brush_shape() -> void:
	set_brush_shape(BRUSH_CUBE if brush_shape == BRUSH_SPHERE else BRUSH_SPHERE)


func toggle_pause() -> void:
	is_paused = not is_paused
	paused_changed.emit(is_paused)


func set_sim_speed(speed: float) -> void:
	sim_speed = clampf(speed, 0.25, 2.0)
	sim_speed_changed.emit(sim_speed)


func set_paint_mode(mode: int) -> void:
	paint_mode = mode
	paint_mode_changed.emit(paint_mode)


func toggle_paint_mode() -> void:
	set_paint_mode(PAINT_MODE_FAUCET if paint_mode == PAINT_MODE_SURFACE else PAINT_MODE_SURFACE)


func set_drop_height(h: int) -> void:
	drop_height = clampi(h, 0, size_y - 1)
	drop_height_changed.emit(drop_height)


func set_slice_y(y_max: int) -> void:
	slice_y = clampi(y_max, 1, size_y)
	_dirty = true
	slice_y_changed.emit(slice_y)


func clear_world(record_undo: bool = true) -> void:
	if record_undo:
		push_undo()
	grid.fill(Elements.EMPTY)
	color_seed.fill(0)
	life.fill(0)
	aux_data.fill(0)
	_pending_explosions.clear()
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
	aux_data[i] = 0
	if element_id == Elements.FIRE:
		life[i] = randi_range(12, 30)
	elif element_id == Elements.SMOKE:
		life[i] = randi_range(24, 58)
	elif element_id == Elements.SPARK:
		life[i] = randi_range(6, 14)
	elif element_id == Elements.NITROGEN:
		life[i] = randi_range(55, 130)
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

	var tmp_a: int = aux_data[i1]
	aux_data[i1] = aux_data[i2]
	aux_data[i2] = tmp_a

	_updated[i1] = 1
	_updated[i2] = 1
	_dirty = true


func _move_cell(from_i: int, to_i: int) -> void:
	grid[to_i] = grid[from_i]
	color_seed[to_i] = color_seed[from_i]
	life[to_i] = life[from_i]
	aux_data[to_i] = aux_data[from_i]

	grid[from_i] = Elements.EMPTY
	color_seed[from_i] = 0
	life[from_i] = 0
	aux_data[from_i] = 0

	_updated[to_i] = 1
	_dirty = true


func paint_brush(center: Vector3i, radius: int, element_id: int, shape: int = -1) -> void:
	var use_shape: int = brush_shape if shape == -1 else shape
	var r_sq: int = radius * radius
	var painted_any: bool = false
	for dy in range(-radius, radius + 1):
		for dz in range(-radius, radius + 1):
			for dx in range(-radius, radius + 1):
				if use_shape == BRUSH_SPHERE and (dx * dx + dy * dy + dz * dz > r_sq):
					continue
				var px: int = center.x + dx
				var py: int = center.y + dy
				var pz: int = center.z + dz
				if not _in_bounds(px, py, pz) or py >= slice_y:
					continue
				var i: int = _idx(px, py, pz)
				# Si pintamos Chispa sobre Metal, electrificamos el metal directamente
				if element_id == Elements.SPARK and grid[i] == Elements.METAL:
					aux_data[i] = 5
					_dirty = true
					painted_any = true
					continue
				if element_id != Elements.EMPTY and grid[i] != Elements.EMPTY:
					continue
				set_voxel(px, py, pz, element_id)
				painted_any = true
	if painted_any and _sfx != null:
		if element_id == Elements.SPARK:
			_sfx.play("spark")
		else:
			_sfx.play("tick")


func _update_hover_and_paint(delta: float) -> void:
	_paint_cooldown = maxf(0.0, _paint_cooldown - delta)

	if not Input.is_mouse_button_pressed(MOUSE_BUTTON_LEFT):
		_stroke_active = false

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
			if not _stroke_active:
				push_undo()
				_stroke_active = true
			paint_brush(_hover_cell, brush_radius, current_element)
			_paint_cooldown = 0.045
	else:
		_cursor_mesh.visible = false


func _raycast_target(origin: Vector3, dir: Vector3) -> Dictionary:
	if paint_mode == PAINT_MODE_FAUCET:
		return _intersect_horizontal_plane(origin, dir, mini(drop_height, slice_y - 1))

	var t_range: Vector2 = _intersect_ray_aabb(origin, dir, Vector3.ZERO, Vector3(size_x, slice_y, size_z))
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
		var cy: int = clampi(int(floor(p.y)), 0, slice_y - 1)
		var cz: int = clampi(int(floor(p.z)), 0, size_z - 1)
		var mat: int = grid[_idx(cx, cy, cz)]
		if mat != Elements.EMPTY:
			if current_element == Elements.EMPTY or (current_element == Elements.SPARK and mat == Elements.METAL):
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

	if not _pending_explosions.is_empty():
		var batch: Array[Dictionary] = _pending_explosions.duplicate()
		_pending_explosions.clear()
		var max_r: int = 0
		for item in batch:
			var r: int = int(item["radius"])
			max_r = maxi(max_r, r)
			_detonate_at(item["pos"], r)
		if max_r >= 4:
			explosion_happened.emit(1.0)
			if _sfx != null:
				_sfx.play("boom")
		else:
			explosion_happened.emit(0.35)
			if _sfx != null:
				_sfx.play("pop")

	var flip_x: bool = (_tick_counter & 1) == 1
	var flip_z: bool = ((_tick_counter >> 1) & 1) == 1

	# Pasada 1: polvos, líquidos y bloques activos (de abajo hacia arriba)
	var has_pass2: bool = false
	for y in range(size_y):
		for xi in range(size_x):
			var x: int = (size_x - 1 - xi) if flip_x else xi
			for zi in range(size_z):
				var z: int = (size_z - 1 - zi) if flip_z else zi
				var i: int = _idx(x, y, z)
				var mat: int = grid[i]
				if mat == Elements.EMPTY:
					continue
				if mat == Elements.FIRE or mat == Elements.SMOKE or mat == Elements.SPARK:
					has_pass2 = true
					continue
				if _updated[i] != 0:
					continue
				match mat:
					Elements.SAND:
						_step_powder(x, y, z, i)
					Elements.GUNPOWDER:
						_step_powder(x, y, z, i)
					Elements.WATER:
						_step_water(x, y, z, i)
					Elements.OIL:
						_step_oil(x, y, z, i)
					Elements.LAVA:
						_step_lava(x, y, z, i)
					Elements.ACID:
						_step_acid(x, y, z, i)
					Elements.NITROGEN:
						_step_nitrogen(x, y, z, i)
					Elements.PLANT:
						_step_plant(x, y, z, i)
					Elements.CLONE:
						_step_clone(x, y, z, i)
					Elements.VOID:
						_step_void(x, y, z)
					Elements.METAL:
						if aux_data[i] > 0:
							_step_metal(x, y, z, i)

	# Pasada 2: gases, fuego y chispas (solo si existen en la pecera)
	if has_pass2:
		for y in range(size_y - 1, -1, -1):
			for xi in range(size_x):
				var x: int = (size_x - 1 - xi) if flip_x else xi
				for zi in range(size_z):
					var z: int = (size_z - 1 - zi) if flip_z else zi
					var i: int = _idx(x, y, z)
					var mat: int = grid[i]
					if mat != Elements.FIRE and mat != Elements.SMOKE and mat != Elements.SPARK:
						continue
					if _updated[i] != 0:
						continue
					if mat == Elements.FIRE:
						_step_fire(x, y, z, i)
					elif mat == Elements.SMOKE:
						_step_smoke(x, y, z, i)
					elif mat == Elements.SPARK:
						_step_spark(x, y, z, i)


func _queue_explosion(pos: Vector3i, radius: int) -> void:
	if _pending_explosions.size() < 28:
		_pending_explosions.append({"pos": pos, "radius": radius})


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
				if mat == Elements.CLONE or mat == Elements.VOID:
					continue
				if (mat == Elements.TNT or mat == Elements.GUNPOWDER) and not (dx == 0 and dy == 0 and dz == 0):
					grid[pi] = Elements.FIRE
					life[pi] = randi_range(10, 22)
					aux_data[pi] = 0
					_updated[pi] = 1
					_queue_explosion(Vector3i(px, py, pz), 4 if mat == Elements.TNT else 2)
					continue
				if dist_sq >= r_sq - 4 and randf() < 0.55:
					grid[pi] = Elements.FIRE if randf() < 0.65 else Elements.SMOKE
					life[pi] = randi_range(12, 32)
					color_seed[pi] = randi() & 0xFF
					aux_data[pi] = 0
				else:
					grid[pi] = Elements.EMPTY
					life[pi] = 0
					aux_data[pi] = 0
				_updated[pi] = 1
	_dirty = true


func _step_powder(x: int, y: int, z: int, i: int) -> void:
	if y <= 0:
		return

	var below_i: int = _idx(x, y - 1, z)
	var below_mat: int = grid[below_i]
	if below_mat == Elements.EMPTY:
		_move_cell(i, below_i)
		return
	if below_mat == Elements.WATER or below_mat == Elements.OIL or below_mat == Elements.SMOKE or below_mat == Elements.LAVA:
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
			if nmat == Elements.WATER or nmat == Elements.OIL:
				_swap_cells(i, ni)
				return


func _step_water(x: int, y: int, z: int, i: int) -> void:
	if y > 0:
		var below_i: int = _idx(x, y - 1, z)
		var below_mat: int = grid[below_i]
		if below_mat == Elements.EMPTY:
			_move_cell(i, below_i)
			return
		# El agua es más densa que el aceite -> el aceite flota arriba
		if below_mat == Elements.OIL:
			_swap_cells(i, below_i)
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


func _step_oil(x: int, y: int, z: int, i: int) -> void:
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
	if randf() < 0.12:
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
			grid[i] = Elements.STONE
			color_seed[i] = randi() & 0xFF
			grid[ni] = Elements.SMOKE
			life[ni] = randi_range(24, 48)
			_updated[i] = 1
			_updated[ni] = 1
			_dirty = true
			if _sfx != null:
				_sfx.play("sizzle")
			return
		elif nmat == Elements.ICE:
			grid[ni] = Elements.WATER
			color_seed[ni] = randi() & 0xFF
			_updated[ni] = 1
			_dirty = true
		elif Elements.is_explosive(nmat):
			grid[ni] = Elements.FIRE
			life[ni] = 12
			_queue_explosion(Vector3i(nx, ny, nz), 4 if nmat == Elements.TNT else 2)
			_updated[ni] = 1
		elif Elements.is_flammable(nmat) and randf() < (0.45 if nmat == Elements.OIL else 0.18):
			grid[ni] = Elements.FIRE
			life[ni] = randi_range(16, 36)
			color_seed[ni] = randi() & 0xFF
			_updated[ni] = 1
			_dirty = true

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


func _step_acid(x: int, y: int, z: int, i: int) -> void:
	# El ácido corroe cualquier vecino que no sea a prueba de ácido (Vidrio sí resiste)
	var start_n: int = randi() % NEIGHBORS_6.size()
	for k in range(NEIGHBORS_6.size()):
		var offset: Vector3i = NEIGHBORS_6[(start_n + k) % NEIGHBORS_6.size()]
		var nx: int = x + offset.x
		var ny: int = y + offset.y
		var nz: int = z + offset.z
		if not _in_bounds(nx, ny, nz):
			continue
		var ni: int = _idx(nx, ny, nz)
		var nmat: int = grid[ni]
		if nmat != Elements.EMPTY and not Elements.is_acid_proof(nmat):
			if randf() < 0.30:
				grid[ni] = Elements.SMOKE if randf() < 0.45 else Elements.EMPTY
				life[ni] = randi_range(16, 36) if grid[ni] == Elements.SMOKE else 0
				aux_data[ni] = 0
				_updated[ni] = 1
				# El ácido se consume al disolver
				if randf() < 0.65:
					grid[i] = Elements.EMPTY
					life[i] = 0
				_updated[i] = 1
				_dirty = true
				if _sfx != null:
					_sfx.play("sizzle")
				return

	# Fluye como líquido
	_step_oil(x, y, z, i)


func _step_nitrogen(x: int, y: int, z: int, i: int) -> void:
	if life[i] <= 1:
		grid[i] = Elements.SMOKE
		life[i] = randi_range(16, 32)
		_dirty = true
		return
	life[i] -= 1

	for offset in NEIGHBORS_6:
		var nx: int = x + offset.x
		var ny: int = y + offset.y
		var nz: int = z + offset.z
		if not _in_bounds(nx, ny, nz):
			continue
		var ni: int = _idx(nx, ny, nz)
		var nmat: int = grid[ni]
		if nmat == Elements.WATER:
			grid[ni] = Elements.ICE
			color_seed[ni] = randi() & 0xFF
			_updated[ni] = 1
			_dirty = true
		elif nmat == Elements.LAVA:
			grid[ni] = Elements.STONE
			color_seed[ni] = randi() & 0xFF
			grid[i] = Elements.SMOKE
			life[i] = randi_range(20, 40)
			_updated[i] = 1
			_updated[ni] = 1
			_dirty = true
			if _sfx != null:
				_sfx.play("sizzle")
			return
		elif nmat == Elements.FIRE:
			grid[ni] = Elements.SMOKE
			life[ni] = randi_range(14, 28)
			_updated[ni] = 1
			_dirty = true

	_step_oil(x, y, z, i)


func _step_clone(x: int, y: int, z: int, i: int) -> void:
	var stored: int = aux_data[i]
	if stored == Elements.EMPTY:
		# Aprende el primer elemento no-especial que lo toque
		for offset in NEIGHBORS_6:
			var nx: int = x + offset.x
			var ny: int = y + offset.y
			var nz: int = z + offset.z
			if not _in_bounds(nx, ny, nz):
				continue
			var nmat: int = grid[_idx(nx, ny, nz)]
			if nmat != Elements.EMPTY and nmat != Elements.CLONE and nmat != Elements.VOID:
				aux_data[i] = nmat
				_dirty = true
				return
		return

	# Emite copias del elemento memorizado en celdas vecinas vacías
	if randf() > 0.35:
		return
	var start: int = randi() % NEIGHBORS_6.size()
	for k in range(NEIGHBORS_6.size()):
		var offset: Vector3i = NEIGHBORS_6[(start + k) % NEIGHBORS_6.size()]
		var nx: int = x + offset.x
		var ny: int = y + offset.y
		var nz: int = z + offset.z
		if not _in_bounds(nx, ny, nz):
			continue
		var ni: int = _idx(nx, ny, nz)
		if grid[ni] == Elements.EMPTY:
			set_voxel(nx, ny, nz, stored)
			_updated[ni] = 1
			return


func _step_void(x: int, y: int, z: int) -> void:
	for offset in NEIGHBORS_6:
		var nx: int = x + offset.x
		var ny: int = y + offset.y
		var nz: int = z + offset.z
		if not _in_bounds(nx, ny, nz):
			continue
		var ni: int = _idx(nx, ny, nz)
		var nmat: int = grid[ni]
		if nmat != Elements.EMPTY and nmat != Elements.VOID and nmat != Elements.CLONE:
			grid[ni] = Elements.EMPTY
			life[ni] = 0
			aux_data[ni] = 0
			_updated[ni] = 1
			_dirty = true


func _step_metal(x: int, y: int, z: int, i: int) -> void:
	var charge: int = aux_data[i]
	if charge >= 5:
		# Propaga la chispa a metales vecinos neutros e ignita explosivos/inflamables
		for offset in NEIGHBORS_6:
			var nx: int = x + offset.x
			var ny: int = y + offset.y
			var nz: int = z + offset.z
			if not _in_bounds(nx, ny, nz):
				continue
			var ni: int = _idx(nx, ny, nz)
			var nmat: int = grid[ni]
			if nmat == Elements.METAL and aux_data[ni] == 0:
				aux_data[ni] = 5
				_updated[ni] = 1
				_dirty = true
			elif Elements.is_explosive(nmat):
				grid[ni] = Elements.FIRE
				life[ni] = 12
				_queue_explosion(Vector3i(nx, ny, nz), 4 if nmat == Elements.TNT else 2)
				_updated[ni] = 1
			elif Elements.is_flammable(nmat) and randf() < 0.35:
				grid[ni] = Elements.FIRE
				life[ni] = randi_range(16, 32)
				_updated[ni] = 1
				_dirty = true
	aux_data[i] = charge - 1
	_dirty = true


func _step_spark(x: int, y: int, z: int, i: int) -> void:
	if life[i] <= 1:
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
		if nmat == Elements.METAL and aux_data[ni] == 0:
			aux_data[ni] = 5
			_updated[ni] = 1
			grid[i] = Elements.EMPTY
			life[i] = 0
			_dirty = true
			if _sfx != null:
				_sfx.play("spark")
			return
		elif Elements.is_explosive(nmat):
			grid[ni] = Elements.FIRE
			life[ni] = 12
			_queue_explosion(Vector3i(nx, ny, nz), 4 if nmat == Elements.TNT else 2)
			_updated[ni] = 1
			return
		elif Elements.is_flammable(nmat):
			grid[ni] = Elements.FIRE
			life[ni] = randi_range(16, 34)
			_updated[ni] = 1
			_dirty = true

	# Movimiento aleatorio chisporroteante
	var dx: int = randi_range(-1, 1)
	var dy: int = randi_range(-1, 1)
	var dz: int = randi_range(-1, 1)
	if _in_bounds(x + dx, y + dy, z + dz):
		var ni: int = _idx(x + dx, y + dy, z + dz)
		if grid[ni] == Elements.EMPTY:
			_move_cell(i, ni)


func _step_plant(x: int, y: int, z: int, _i: int) -> void:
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
			if _sfx != null:
				_sfx.play("sizzle")
			return
		elif nmat == Elements.ICE and randf() < 0.35:
			grid[ni] = Elements.WATER
			color_seed[ni] = randi() & 0xFF
			_updated[ni] = 1
		elif Elements.is_explosive(nmat):
			grid[ni] = Elements.FIRE
			life[ni] = 12
			_queue_explosion(Vector3i(nx, ny, nz), 4 if nmat == Elements.TNT else 2)
			_updated[ni] = 1
		elif Elements.is_flammable(nmat) and randf() < (0.48 if nmat == Elements.OIL else 0.12):
			grid[ni] = Elements.FIRE
			life[ni] = randi_range(18, 40)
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
	var opaque_count: int = 0
	var emissive_count: int = 0
	var glass_count: int = 0
	var total_voxels: int = 0

	var glow_pos_sum := Vector3.ZERO
	var glow_col_sum := Vector3.ZERO
	var glow_samples: int = 0

	var idx: int = 0
	for y in range(size_y):
		var py: float = float(y) + 0.5
		var visible_y: bool = y < slice_y
		for z in range(size_z):
			var pz: float = float(z) + 0.5
			for x in range(size_x):
				var mat: int = grid[idx]
				if mat != Elements.EMPTY:
					total_voxels += 1
					if visible_y:
						var aux: int = aux_data[idx]
						var col: Color = Elements.get_color(mat, color_seed[idx], aux)
						var xf := Transform3D(Basis.IDENTITY, Vector3(float(x) + 0.5, py, pz))
						if Elements.is_translucent(mat):
							_glass_mm.set_instance_transform(glass_count, xf)
							_glass_mm.set_instance_color(glass_count, col)
							glass_count += 1
						elif Elements.is_emissive(mat, aux):
							_emissive_mm.set_instance_transform(emissive_count, xf)
							_emissive_mm.set_instance_color(emissive_count, col)
							emissive_count += 1
							if mat == Elements.FIRE or mat == Elements.LAVA or mat == Elements.SPARK or mat == Elements.ACID or mat == Elements.METAL:
								glow_pos_sum += xf.origin
								glow_col_sum += Vector3(col.r, col.g, col.b)
								glow_samples += 1
						else:
							_opaque_mm.set_instance_transform(opaque_count, xf)
							_opaque_mm.set_instance_color(opaque_count, col)
							opaque_count += 1
				idx += 1

	_opaque_mm.visible_instance_count = opaque_count
	_emissive_mm.visible_instance_count = emissive_count
	_glass_mm.visible_instance_count = glass_count

	if _glow_light != null:
		if glow_samples > 0:
			var inv: float = 1.0 / float(glow_samples)
			_glow_light.position = glow_pos_sum * inv + Vector3(0.0, 2.0, 0.0)
			var avg_c: Vector3 = glow_col_sum * inv
			_glow_light.light_color = Color(clampf(avg_c.x, 0.1, 1.0), clampf(avg_c.y, 0.1, 1.0), clampf(avg_c.z, 0.1, 1.0))
			var base_energy: float = 3.2 if night_mode else 1.1
			_glow_light.light_energy = clampf(float(glow_samples) / 18.0, 0.35, 1.0) * base_energy
		else:
			_glow_light.light_energy = 0.0

	if total_voxels != _voxel_count:
		_voxel_count = total_voxels
		stats_changed.emit(_voxel_count)
