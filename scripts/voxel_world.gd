class_name VoxelWorld
extends Node3D

## Motor de simulación celular 3D v0.5 para "xtoxicojr powder project".
## Incluye: 31 elementos + Borrar (Nuclear, Láser/Espejos, Electrónica LED/Switch/Batería,
## Gravity Pumps, Imanes, Termodinámica °C), Pinceles Pro, Estampas 3D, Misiones y Mapas variables.

signal stats_changed(voxel_count: int)
signal element_changed(element_id: int)
signal brush_size_changed(radius: int)
signal brush_shape_changed(shape: int)
signal brush_overwrite_changed(overwrite: bool)
signal tool_mode_changed(tool_mode: int)
signal paused_changed(is_paused: bool)
signal sim_speed_changed(speed: float)
signal gravity_changed(grav_dir: int)
signal paint_mode_changed(mode: int)
signal drop_height_changed(height: int)
signal slice_y_changed(slice: int)
signal night_mode_changed(is_night: bool)
signal thermal_view_changed(enabled: bool)
signal sound_enabled_changed(enabled: bool)
signal cursor_lock_changed(locked: bool)
signal world_resized(sx: int, sy: int, sz: int)
signal hover_info_changed(info: Dictionary)
signal project_changed(project_name: String, status_message: String)
signal explosion_happened(intensity: float)
signal mission_completed(title: String, desc: String)
signal missions_updated(progress: Dictionary)
signal stamp_selected(stamp_name: String)

const PAINT_MODE_SURFACE: int = 0
const PAINT_MODE_FAUCET: int = 1

const BRUSH_SPHERE: int = 0
const BRUSH_CUBE: int = 1
const BRUSH_HOLLOW: int = 2
const BRUSH_CYLINDER: int = 3
const BRUSH_SPRAY: int = 4

const TOOL_PAINT: int = 0
const TOOL_HEAT: int = 1
const TOOL_COOL: int = 2
const TOOL_PROP: int = 3
const TOOL_INTERACT: int = 4
const TOOL_STAMP: int = 5

const MAX_UNDO_STEPS: int = 12

const MAP_PRESETS: Array[Dictionary] = [
	{"id": "compact", "name": "Compacto (24×24×24)", "size": Vector3i(24, 24, 24)},
	{"id": "normal", "name": "Normal (32×32×32)", "size": Vector3i(32, 32, 32)},
	{"id": "large", "name": "Grande (44×44×44)", "size": Vector3i(44, 44, 44)},
	{"id": "huge", "name": "Enorme (56×40×56)", "size": Vector3i(56, 40, 56)},
]

@export var size_x: int = 32
@export var size_y: int = 32
@export var size_z: int = 32
@export var sim_ticks_per_second: float = 24.0

var grid: PackedByteArray = PackedByteArray()
var color_seed: PackedByteArray = PackedByteArray()
var life: PackedByteArray = PackedByteArray()
var aux_data: PackedByteArray = PackedByteArray()
var temp: PackedFloat32Array = PackedFloat32Array()
var _updated: PackedByteArray = PackedByteArray()
var _layer_active: PackedByteArray = PackedByteArray()

var _snapshot_grid: PackedByteArray = PackedByteArray()
var _snapshot_seed: PackedByteArray = PackedByteArray()
var _snapshot_life: PackedByteArray = PackedByteArray()
var _snapshot_aux: PackedByteArray = PackedByteArray()
var _snapshot_temp: PackedFloat32Array = PackedFloat32Array()

var _undo_stack: Array[Dictionary] = []
var _stroke_active: bool = false

var current_project_name: String = "Bandeja de prueba"
var current_project_id: String = ""

var current_element: int = Elements.SAND
var tool_mode: int = TOOL_PAINT
var brush_radius: int = 1
var brush_shape: int = BRUSH_SPHERE
var brush_overwrite: bool = false
var is_paused: bool = false
var sim_speed: float = 1.0
var gravity_dir: int = -1
var paint_mode: int = PAINT_MODE_SURFACE
var drop_height: int = 24
var slice_y: int = 32
var night_mode: bool = false
var thermal_view: bool = false
var cursor_locked: bool = false
var touch_block_paint: bool = false

var prop_temp: float = 500.0
var prop_aux: int = 0
var prop_life: int = 40
var prop_apply_temp: bool = true
var prop_apply_aux: bool = false
var prop_apply_life: bool = false

var active_stamp: Dictionary = {}
var mission_progress: Dictionary = {}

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
var _tank_visuals_root: Node3D
var _glow_light: OmniLight3D
var _cursor_mesh: MeshInstance3D
var _cursor_material: StandardMaterial3D
var _hover_valid: bool = false
var _hover_cell: Vector3i = Vector3i.ZERO
var _last_hover_sig: String = ""
var _sfx: SoundFX

const HORIZONTAL_DIRS: Array[Vector2i] = [
	Vector2i(1, 0),
	Vector2i(-1, 0),
	Vector2i(0, 1),
	Vector2i(0, -1),
]

const DIAGONAL_DIRS: Array[Vector2i] = [
	Vector2i(1, 0), Vector2i(-1, 0), Vector2i(0, 1), Vector2i(0, -1),
	Vector2i(1, 1), Vector2i(1, -1), Vector2i(-1, 1), Vector2i(-1, -1),
]

const NEIGHBORS_6: Array[Vector3i] = [
	Vector3i(1, 0, 0), Vector3i(-1, 0, 0),
	Vector3i(0, 1, 0), Vector3i(0, -1, 0),
	Vector3i(0, 0, 1), Vector3i(0, 0, -1),
]


func _ready() -> void:
	_sfx = SoundFX.new()
	_sfx.name = "SoundFX"
	add_child(_sfx)

	mission_progress = Missions.load_progress()

	_setup_multimeshes()
	_setup_cursor()
	_setup_dynamic_light()
	_allocate_world(size_x, size_y, size_z)
	_apply_lighting_mode()
	load_template("demo")
	_rebuild_multimesh()
	missions_updated.emit(mission_progress)


func get_world_center() -> Vector3:
	return Vector3(size_x * 0.5, size_y * 0.45, size_z * 0.5)


func get_recommended_camera_distance() -> float:
	var max_dim: float = float(maxi(size_x, maxi(size_y, size_z)))
	return max_dim * 1.62


func record_mission(mission_id: String, amount: int = 1) -> void:
	var def: Dictionary = Missions.get_definition(mission_id)
	if def.is_empty():
		return
	var target: int = int(def["target"])
	var prev: int = int(mission_progress.get(mission_id, 0))
	if prev >= target:
		return
	var now_val: int = mini(target, prev + amount)
	mission_progress[mission_id] = now_val
	if now_val >= target:
		Missions.save_progress(mission_progress)
		mission_completed.emit(str(def["title"]), str(def["desc"]))
		if _sfx != null:
			_sfx.play("spark")
	missions_updated.emit(mission_progress)


func reset_missions() -> void:
	for d in Missions.DEFINITIONS:
		mission_progress[d["id"]] = 0
	Missions.save_progress(mission_progress)
	missions_updated.emit(mission_progress)


func _allocate_world(sx: int, sy: int, sz: int) -> void:
	size_x = clampi(sx, 16, 64)
	size_y = clampi(sy, 16, 64)
	size_z = clampi(sz, 16, 64)
	_total_cells = size_x * size_y * size_z
	slice_y = size_y
	drop_height = clampi(int(size_y * 0.75), 0, size_y - 1)

	grid.resize(_total_cells)
	color_seed.resize(_total_cells)
	life.resize(_total_cells)
	aux_data.resize(_total_cells)
	temp.resize(_total_cells)
	_updated.resize(_total_cells)
	_layer_active.resize(size_y)

	grid.fill(Elements.EMPTY)
	color_seed.fill(0)
	life.fill(0)
	aux_data.fill(0)
	temp.fill(Elements.AMBIENT_TEMP)
	_layer_active.fill(0)

	_opaque_mm.visible_instance_count = 0
	_emissive_mm.visible_instance_count = 0
	_glass_mm.visible_instance_count = 0
	_opaque_mm.instance_count = _total_cells
	_emissive_mm.instance_count = _total_cells
	_glass_mm.instance_count = _total_cells

	_rebuild_tank_visuals()
	if _glow_light != null:
		_glow_light.omni_range = float(maxi(size_x, size_z)) * 0.95
		_glow_light.position = get_world_center()

	_undo_stack.clear()
	_pending_explosions.clear()
	_dirty = true
	world_resized.emit(size_x, size_y, size_z)
	slice_y_changed.emit(slice_y)
	drop_height_changed.emit(drop_height)


func resize_world(sx: int, sy: int, sz: int, keep_contents: bool = false) -> void:
	if sx == size_x and sy == size_y and sz == size_z:
		return
	var old_x: int = size_x
	var old_y: int = size_y
	var old_z: int = size_z
	var old_grid: PackedByteArray = grid.duplicate() if keep_contents else PackedByteArray()
	var old_aux: PackedByteArray = aux_data.duplicate() if keep_contents else PackedByteArray()
	var old_temp: PackedFloat32Array = temp.duplicate() if keep_contents else PackedFloat32Array()

	_allocate_world(sx, sy, sz)

	if keep_contents and old_grid.size() == old_x * old_y * old_z:
		var ox: int = (size_x - old_x) / 2
		var oz: int = (size_z - old_z) / 2
		for y in range(mini(old_y, size_y)):
			for z in range(old_z):
				var nz: int = z + oz
				if nz < 0 or nz >= size_z:
					continue
				for x in range(old_x):
					var nx: int = x + ox
					if nx < 0 or nx >= size_x:
						continue
					var oi: int = x + z * old_x + y * old_x * old_z
					var mat: int = old_grid[oi]
					if mat != Elements.EMPTY:
						var ni: int = _idx(nx, y, nz)
						grid[ni] = mat
						aux_data[ni] = old_aux[oi]
						temp[ni] = old_temp[oi]
						color_seed[ni] = randi() & 0xFF
		_rebuild_seeds_and_life(false)
		_mark_all_layers_active()

	save_snapshot("")
	_dirty = true
	project_changed.emit(current_project_name, "Tamaño de mapa: %d×%d×%d" % [size_x, size_y, size_z])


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
	mm.instance_count = 1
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
	_glow_light.omni_range = 32.0
	_glow_light.omni_attenuation = 1.2
	_glow_light.position = get_world_center()
	add_child(_glow_light)


func _rebuild_tank_visuals() -> void:
	if _tank_visuals_root != null:
		_tank_visuals_root.queue_free()
	_tank_visuals_root = Node3D.new()
	_tank_visuals_root.name = "TankVisuals"
	add_child(_tank_visuals_root)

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
	_tank_visuals_root.add_child(floor_instance)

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

	var grid_step: int = 4 if size_x <= 40 else 8
	for x in range(grid_step, size_x, grid_step):
		imm.surface_add_vertex(Vector3(x, 0.01, 0))
		imm.surface_add_vertex(Vector3(x, 0.01, d))
	for z in range(grid_step, size_z, grid_step):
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
	_tank_visuals_root.add_child(wire_instance)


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
# MODO NOCHE, VISTA TÉRMICA, GRAVEDAD, ESTAMPAS Y SONIDO
# ==============================================================================

func toggle_night_mode() -> void:
	set_night_mode(not night_mode)


func set_night_mode(enabled: bool) -> void:
	night_mode = enabled
	_apply_lighting_mode()
	night_mode_changed.emit(night_mode)


func toggle_thermal_view() -> void:
	set_thermal_view(not thermal_view)


func set_thermal_view(enabled: bool) -> void:
	thermal_view = enabled
	_dirty = true
	thermal_view_changed.emit(thermal_view)


func set_gravity_dir(g: int) -> void:
	gravity_dir = clampi(g, -1, 1)
	gravity_changed.emit(gravity_dir)


func select_stamp(stamp: Dictionary) -> void:
	active_stamp = stamp
	set_tool_mode(TOOL_STAMP)
	stamp_selected.emit(str(stamp.get("name", "Estampa")))
	project_changed.emit(current_project_name, "Estampa activa: %s (haz clic para pegar)" % str(stamp.get("name", "")))


func paste_stamp(anchor: Vector3i, stamp: Dictionary) -> void:
	if stamp.is_empty() or not stamp.has("cells"):
		return
	var sx: int = int(stamp.get("sx", 1))
	var sz: int = int(stamp.get("sz", 1))
	var ox: int = anchor.x - sx / 2
	var oy: int = anchor.y
	var oz: int = anchor.z - sz / 2
	var cells: Array = stamp["cells"]
	for c in cells:
		if not (c is Array) or c.size() < 4:
			continue
		var px: int = ox + int(c[0])
		var py: int = oy + int(c[1])
		var pz: int = oz + int(c[2])
		var mat: int = int(c[3])
		var aux: int = int(c[4]) if c.size() >= 5 else 0
		if _in_bounds(px, py, pz):
			set_voxel(px, py, pz, mat, aux)
	if _sfx != null:
		_sfx.play("tick")


func interact_at_cell(cell: Vector3i) -> void:
	if not _in_bounds(cell.x, cell.y, cell.z):
		return
	var i: int = _idx(cell.x, cell.y, cell.z)
	var mat: int = grid[i]
	match mat:
		Elements.SWITCH:
			# Alternar encendido/apagado (0 <-> 1) en bloque contiguo de interruptor
			var new_state: int = 0 if aux_data[i] >= 1 else 1
			aux_data[i] = new_state
			for off in NEIGHBORS_6:
				var nx: int = cell.x + off.x
				var ny: int = cell.y + off.y
				var nz: int = cell.z + off.z
				if _in_bounds(nx, ny, nz):
					var ni: int = _idx(nx, ny, nz)
					if grid[ni] == Elements.SWITCH:
						aux_data[ni] = new_state
			_dirty = true
			project_changed.emit(current_project_name, "Interruptor: %s" % ("ENCENDIDO" if new_state == 1 else "APAGADO"))
			if _sfx != null:
				_sfx.play("spark" if new_state == 1 else "tick")
		Elements.LASER:
			aux_data[i] = (aux_data[i] + 1) % 6
			_dirty = true
			var dir_names: Array[String] = ["+X", "-X", "+Y", "-Y", "+Z", "-Z"]
			project_changed.emit(current_project_name, "Láser dirección: %s" % dir_names[aux_data[i]])
			if _sfx != null:
				_sfx.play("tick")
		Elements.MIRROR:
			aux_data[i] = (aux_data[i] + 1) % 3
			_dirty = true
			var m_names: Array[String] = ["Diagonal A (+X↔+Z)", "Diagonal B (+X↔-Z)", "Hacia arriba (+Y)"]
			project_changed.emit(current_project_name, "Espejo: %s" % m_names[aux_data[i]])
			if _sfx != null:
				_sfx.play("tick")
		Elements.GPUMP:
			aux_data[i] = (aux_data[i] + 1) % 4
			_dirty = true
			var g_names: Array[String] = ["Atraer", "Elevador ↑", "Repeler", "Elevador Eléctrico"]
			project_changed.emit(current_project_name, "Bomba Gravedad: %s" % g_names[aux_data[i]])
			if _sfx != null:
				_sfx.play("tick")
		Elements.MAGNET:
			aux_data[i] = 1 - (aux_data[i] & 1)
			_dirty = true
			project_changed.emit(current_project_name, "Imán: %s" % ("Repeler" if aux_data[i] == 1 else "Atraer"))
			if _sfx != null:
				_sfx.play("tick")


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
		"temp": temp.duplicate(),
	})
	if _undo_stack.size() > MAX_UNDO_STEPS:
		_undo_stack.pop_front()


func undo() -> void:
	if _undo_stack.is_empty():
		project_changed.emit(current_project_name, "Nada que deshacer")
		return
	var state: Dictionary = _undo_stack.pop_back()
	if state["grid"].size() != _total_cells:
		return
	grid = state["grid"]
	color_seed = state["seed"]
	life = state["life"]
	aux_data = state["aux"]
	temp = state["temp"]
	_pending_explosions.clear()
	_mark_all_layers_active()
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
	_snapshot_temp = temp.duplicate()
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
	temp = _snapshot_temp.duplicate()
	_pending_explosions.clear()
	_mark_all_layers_active()
	_dirty = true
	project_changed.emit(current_project_name, "Escena reiniciada")


func apply_loaded_payload(res: Dictionary) -> bool:
	if not res.get("ok", false):
		project_changed.emit(current_project_name, str(res.get("error", "Error al cargar")))
		return false

	var sx: int = int(res.get("size_x", 32))
	var sy: int = int(res.get("size_y", 32))
	var sz: int = int(res.get("size_z", 32))
	if sx != size_x or sy != size_y or sz != size_z:
		_allocate_world(sx, sy, sz)

	var loaded_grid: PackedByteArray = res["grid"]
	var loaded_aux: PackedByteArray = res["aux"]
	var loaded_temp: PackedFloat32Array = res.get("temp", PackedFloat32Array())
	if loaded_grid.size() != _total_cells:
		project_changed.emit(current_project_name, "Tamaño de rejilla incompatible")
		return false

	push_undo()
	grid = loaded_grid
	aux_data = loaded_aux
	if loaded_temp.size() == _total_cells:
		temp = loaded_temp
		_rebuild_seeds_and_life(false)
	else:
		_rebuild_seeds_and_life(true)

	_pending_explosions.clear()
	_mark_all_layers_active()
	current_project_name = res["name"]
	current_project_id = res["id"]
	save_snapshot("")
	_dirty = true
	project_changed.emit(current_project_name, "Cargado: %s (%d×%d×%d)" % [current_project_name, size_x, size_y, size_z])
	return true


func save_creation_as(display_name: String, thumbnail_b64: String = "") -> Dictionary:
	var res: Dictionary = SaveManager.save_creation(display_name, self, thumbnail_b64)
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
		"grav_mag_lab":
			current_project_name = "Gravedad e Imanes"
			_build_template_grav_mag_lab()
		"nuclear_reactor":
			current_project_name = "Reactor Nuclear 3D"
			_build_template_nuclear_reactor()
		"laser_electronics":
			current_project_name = "Láser y Electrónica"
			_build_template_laser_electronics()
		"ice_garden":
			current_project_name = "Jardín helado"
			_build_template_ice_garden()
		_:
			current_project_name = "Nueva caja vacía"

	_mark_all_layers_active()
	save_snapshot("")
	_dirty = true
	project_changed.emit(current_project_name, "Plantilla lista: %s" % current_project_name)


func _rebuild_seeds_and_life(reset_temps: bool = true) -> void:
	for i in range(_total_cells):
		var mat: int = grid[i]
		color_seed[i] = randi() & 0xFF
		if reset_temps:
			temp[i] = Elements.get_default_temp(mat)
		if mat == Elements.FIRE:
			life[i] = randi_range(12, 30)
		elif mat == Elements.SMOKE:
			life[i] = randi_range(24, 58)
		elif mat == Elements.SPARK:
			life[i] = randi_range(6, 14)
		elif mat == Elements.NITROGEN:
			life[i] = randi_range(55, 130)
		elif mat == Elements.NEUTRON:
			life[i] = randi_range(24, 48)
		elif mat == Elements.PHOTON:
			life[i] = 36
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
	paint_brush(Vector3i(cx, mini(14, size_y - 3), cz), 2, Elements.SAND, BRUSH_SPHERE, false)


func _build_template_volcano() -> void:
	var cx: int = size_x / 2
	var cz: int = size_z / 2
	for x in range(2, size_x - 2):
		for z in range(2, size_z - 2):
			set_voxel(x, 0, z, Elements.STONE)
	var max_h: int = mini(13, size_y - 4)
	for y in range(1, max_h):
		var outer_r: float = 11.0 - float(y) * 0.70
		var inner_r: float = maxf(2.0, outer_r - 2.3)
		for x in range(size_x):
			for z in range(size_z):
				var dist: float = Vector2(x - cx, z - cz).length()
				if dist <= outer_r and dist >= inner_r:
					set_voxel(x, y, z, Elements.STONE)
				elif dist < inner_r and y <= max_h - 3:
					set_voxel(x, y, z, Elements.LAVA)
	for x in range(3, mini(10, cx - 4)):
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
	for x in range(cx + 3, mini(cx + 9, size_x - 1)):
		set_voxel(x, 1, cz, Elements.GUNPOWDER)


func _build_template_acid_lab() -> void:
	var cx: int = size_x / 2
	var cz: int = size_z / 2
	for x in range(4, size_x - 4):
		for z in range(4, size_z - 4):
			set_voxel(x, 0, z, Elements.STONE)
			set_voxel(x, 1, z, Elements.METAL if (x + z) % 2 == 0 else Elements.STONE)
	for y in range(9, mini(17, size_y - 2)):
		for x in range(cx - 4, cx + 5):
			for z in range(cz - 4, cz + 5):
				var wall: bool = (y == 9 or x == cx - 4 or x == cx + 4 or z == cz - 4 or z == cz + 4)
				if wall:
					set_voxel(x, y, z, Elements.GLASS)
				elif y <= 14:
					set_voxel(x, y, z, Elements.ACID)


func _build_template_detonator() -> void:
	var cx: int = size_x / 2
	var cz: int = size_z / 2
	var bx: int = mini(cx + 5, size_x - 7)
	var sx: int = maxi(4, cx - 10)
	for x in range(sx - 1, bx + 6):
		for z in range(cz - 5, cz + 6):
			set_voxel(x, 0, z, Elements.STONE)
	for y in range(1, 6):
		for x in range(bx, bx + 6):
			for z in range(cz - 3, cz + 4):
				if x == bx or x == bx + 5 or z == cz - 3 or z == cz + 3 or y == 5:
					set_voxel(x, y, z, Elements.STONE if y <= 2 else Elements.GLASS)
				else:
					set_voxel(x, y, z, Elements.TNT if y <= 3 else Elements.GUNPOWDER)
	for x in range(sx, bx + 2):
		set_voxel(x, 2, cz, Elements.METAL)
	set_voxel(sx, 1, cz, Elements.METAL)
	set_voxel(sx, 3, cz, Elements.METAL)


func _build_template_grav_mag_lab() -> void:
	var cx: int = size_x / 2
	var cz: int = size_z / 2
	for x in range(3, size_x - 3):
		for z in range(3, size_z - 3):
			set_voxel(x, 0, z, Elements.STONE)
	var gx: int = maxi(6, cx - 6)
	for y in range(1, mini(18, size_y - 3)):
		for dx in range(-2, 3):
			for dz in range(-2, 3):
				if abs(dx) == 2 or abs(dz) == 2:
					set_voxel(gx + dx, y, cz + dz, Elements.GLASS)
	for dx in range(-1, 2):
		for dz in range(-1, 2):
			set_voxel(gx + dx, 1, cz + dz, Elements.GPUMP, 1)
	paint_brush(Vector3i(gx, 4, cz), 1, Elements.SAND, BRUSH_CUBE, false)

	var mx: int = mini(size_x - 7, cx + 6)
	paint_brush(Vector3i(mx, 11, cz), 1, Elements.MAGNET, BRUSH_SPHERE, false)
	paint_brush(Vector3i(mx, 3, cz), 2, Elements.IRON_DUST, BRUSH_SPHERE, false)


func _build_template_nuclear_reactor() -> void:
	var cx: int = size_x / 2
	var cz: int = size_z / 2
	# Base blindada de Grafito
	for x in range(cx - 7, cx + 8):
		for z in range(cz - 7, cz + 8):
			set_voxel(x, 0, z, Elements.GRAPHITE)
	# Vasija de Vidrio transparente rellena de Agua refrigerante
	for y in range(1, 13):
		for x in range(cx - 5, cx + 6):
			for z in range(cz - 5, cz + 6):
				var wall: bool = (x == cx - 5 or x == cx + 5 or z == cz - 5 or z == cz + 5)
				if wall:
					set_voxel(x, y, z, Elements.GLASS)
				elif y <= 9:
					set_voxel(x, y, z, Elements.WATER)
	# 4 barras de combustible de Plutonio en el núcleo
	for y in range(2, 8):
		set_voxel(cx - 2, y, cz, Elements.PLUTONIUM)
		set_voxel(cx + 2, y, cz, Elements.PLUTONIUM)
		set_voxel(cx, y, cz - 2, Elements.PLUTONIUM)
		set_voxel(cx, y, cz + 2, Elements.PLUTONIUM)
	# Barra central de control de Grafito (¡bórrala para provocar reacción en cadena!)
	for y in range(1, 12):
		set_voxel(cx, y, cz, Elements.GRAPHITE)


func _build_template_laser_electronics() -> void:
	var cx: int = size_x / 2
	var cz: int = size_z / 2
	for x in range(3, size_x - 3):
		for z in range(3, size_z - 3):
			set_voxel(x, 0, z, Elements.STONE)
	# Circuito óptico: Láser (+X) -> Espejo (+X -> +Z) -> Arena/Objetivo para fundir en Vidrio!
	var lx: int = maxi(4, cx - 9)
	var mx: int = mini(size_x - 6, cx + 6)
	var tz: int = mini(size_z - 5, cz + 8)
	set_voxel(lx, 3, cz - 4, Elements.LASER, 0) # Dispara +X
	set_voxel(mx, 3, cz - 4, Elements.MIRROR, 0) # Rebota +X hacia +Z
	for dy in range(1, 5):
		for dx in range(-1, 2):
			set_voxel(mx + dx, dy, tz, Elements.SAND)

	# Circuito electrónico: Batería -> Interruptor (ON) -> Metal -> Arco de LEDs RGB!
	var ex: int = maxi(5, cx - 7)
	set_voxel(ex, 1, cz + 5, Elements.BATTERY)
	set_voxel(ex + 1, 1, cz + 5, Elements.SWITCH, 1)
	for x in range(ex + 2, ex + 8):
		set_voxel(x, 1, cz + 5, Elements.METAL)
	for y in range(1, 7):
		set_voxel(ex + 8, y, cz + 5, Elements.LED)
		set_voxel(ex + 9, y, cz + 5, Elements.LED)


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
	paint_brush(Vector3i(cx + 4, 11, cz), 3, Elements.ICE, BRUSH_SPHERE, false)
	paint_brush(Vector3i(cx - 4, 13, cz - 3), 2, Elements.ICE, BRUSH_SPHERE, false)


# ==============================================================================
# BUCLE PRINCIPAL E INPUT
# ==============================================================================

func _process(delta: float) -> void:
	_update_hover_and_paint(delta)

	if not is_paused:
		_sim_accumulator += delta * sim_speed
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
		if event.ctrl_pressed and event.keycode == KEY_Z:
			undo()
			return
		if event.ctrl_pressed and event.keycode == KEY_S:
			save_creation_as(current_project_name)
			return
		match event.keycode:
			KEY_0: set_element(Elements.EMPTY)
			KEY_1: set_element(Elements.SAND)
			KEY_2: set_element(Elements.STONE)
			KEY_3: set_element(Elements.WATER)
			KEY_4: set_element(Elements.WOOD)
			KEY_5: set_element(Elements.FIRE)
			KEY_6: set_element(Elements.SMOKE)
			KEY_7: set_element(Elements.LAVA)
			KEY_8: set_element(Elements.TNT)
			KEY_9: set_element(Elements.ICE)
			KEY_P: set_element(Elements.PLANT)
			KEY_K: set_element(Elements.CLONE)
			KEY_V: set_element(Elements.VOID)
			KEY_X: set_element(Elements.ACID)
			KEY_G: set_element(Elements.GLASS)
			KEY_T: set_element(Elements.METAL)
			KEY_Z: set_element(Elements.SPARK)
			KEY_Y: toggle_cursor_lock()
			KEY_O: set_element(Elements.OIL)
			KEY_B: set_element(Elements.GUNPOWDER)
			KEY_N: set_element(Elements.NITROGEN)
			KEY_U: set_element(Elements.GPUMP)
			KEY_I: set_element(Elements.MAGNET)
			KEY_J: set_element(Elements.IRON_DUST)
			KEY_H: toggle_thermal_view()
			KEY_SPACE: toggle_pause()
			KEY_C: clear_world(true)
			KEY_F2: reset_to_snapshot()
			KEY_BRACKETLEFT: set_brush_radius(brush_radius - 1)
			KEY_BRACKETRIGHT: set_brush_radius(brush_radius + 1)
			KEY_M: toggle_paint_mode()
			KEY_F: cycle_brush_shape()
			KEY_L: toggle_night_mode()
			KEY_Q: set_drop_height(drop_height - 2)
			KEY_E: set_drop_height(drop_height + 2)


func set_element(element_id: int) -> void:
	if not Elements.DATA.has(element_id):
		return
	current_element = element_id
	if tool_mode != TOOL_PAINT:
		set_tool_mode(TOOL_PAINT)
	element_changed.emit(current_element)


func set_tool_mode(mode: int) -> void:
	tool_mode = clampi(mode, TOOL_PAINT, TOOL_STAMP)
	tool_mode_changed.emit(tool_mode)


func set_brush_radius(radius: int) -> void:
	brush_radius = clampi(radius, 0, 8)
	brush_size_changed.emit(brush_radius)


func set_brush_shape(shape: int) -> void:
	brush_shape = clampi(shape, BRUSH_SPHERE, BRUSH_SPRAY)
	brush_shape_changed.emit(brush_shape)


func cycle_brush_shape() -> void:
	set_brush_shape((brush_shape + 1) % 5)


func set_brush_overwrite(enabled: bool) -> void:
	brush_overwrite = enabled
	brush_overwrite_changed.emit(brush_overwrite)


func toggle_cursor_lock() -> void:
	set_cursor_lock(not cursor_locked)


func set_cursor_lock(locked: bool) -> void:
	cursor_locked = locked
	if cursor_locked and not _hover_valid:
		_hover_cell = Vector3i(size_x / 2, mini(drop_height, size_y - 1), size_z / 2)
		_hover_valid = true
	cursor_lock_changed.emit(cursor_locked)
	if cursor_locked:
		project_changed.emit(
			current_project_name,
			"Cursor bloqueado en (%d, %d, %d) [Y]" % [_hover_cell.x, _hover_cell.y, _hover_cell.z]
		)
	else:
		project_changed.emit(current_project_name, "Cursor desbloqueado [Y]")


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
	temp.fill(Elements.AMBIENT_TEMP)
	_layer_active.fill(0)
	_pending_explosions.clear()
	_dirty = true


func _mark_layer_near(y: int) -> void:
	if y >= 0 and y < size_y:
		_layer_active[y] = 1
	if y - 1 >= 0:
		_layer_active[y - 1] = 1
	if y + 1 < size_y:
		_layer_active[y + 1] = 1


func _mark_all_layers_active() -> void:
	_layer_active.fill(1)


func _idx(x: int, y: int, z: int) -> int:
	return x + z * size_x + y * size_x * size_z


func _in_bounds(x: int, y: int, z: int) -> bool:
	return x >= 0 and x < size_x and y >= 0 and y < size_y and z >= 0 and z < size_z


func get_voxel(x: int, y: int, z: int) -> int:
	if not _in_bounds(x, y, z):
		return Elements.STONE
	return grid[_idx(x, y, z)]


func set_voxel(x: int, y: int, z: int, element_id: int, aux_val: int = -1) -> void:
	if not _in_bounds(x, y, z):
		return
	var i: int = _idx(x, y, z)
	grid[i] = element_id
	color_seed[i] = randi() & 0xFF
	aux_data[i] = maxi(0, aux_val)
	temp[i] = Elements.get_default_temp(element_id)
	if element_id == Elements.FIRE:
		life[i] = randi_range(12, 30)
	elif element_id == Elements.SMOKE:
		life[i] = randi_range(24, 58)
	elif element_id == Elements.SPARK:
		life[i] = randi_range(6, 14)
	elif element_id == Elements.NITROGEN:
		life[i] = randi_range(55, 130)
	elif element_id == Elements.NEUTRON:
		life[i] = randi_range(24, 48)
		if aux_val < 0:
			aux_data[i] = randi() % 6
	elif element_id == Elements.PHOTON:
		life[i] = 36
	else:
		life[i] = 0
	if element_id != Elements.EMPTY:
		_mark_layer_near(y)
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
	var tmp_t: float = temp[i1]
	temp[i1] = temp[i2]
	temp[i2] = tmp_t
	_updated[i1] = 1
	_updated[i2] = 1
	_dirty = true


func _move_cell(from_i: int, to_i: int, to_y: int = -1) -> void:
	grid[to_i] = grid[from_i]
	color_seed[to_i] = color_seed[from_i]
	life[to_i] = life[from_i]
	aux_data[to_i] = aux_data[from_i]
	temp[to_i] = temp[from_i]

	grid[from_i] = Elements.EMPTY
	color_seed[from_i] = 0
	life[from_i] = 0
	aux_data[from_i] = 0
	temp[from_i] = Elements.AMBIENT_TEMP

	_updated[to_i] = 1
	if to_y >= 0:
		_mark_layer_near(to_y)
	_dirty = true


func _brush_includes(dx: int, dy: int, dz: int, radius: int, shape: int) -> bool:
	if radius == 0:
		return dx == 0 and dy == 0 and dz == 0
	var r_sq: int = radius * radius
	match shape:
		BRUSH_SPHERE:
			return dx * dx + dy * dy + dz * dz <= r_sq
		BRUSH_CUBE:
			return true
		BRUSH_HOLLOW:
			var d_sq: int = dx * dx + dy * dy + dz * dz
			var inner_r: int = maxi(0, radius - 1)
			return d_sq <= r_sq and d_sq >= inner_r * inner_r
		BRUSH_CYLINDER:
			return dx * dx + dz * dz <= r_sq
		BRUSH_SPRAY:
			return (dx * dx + dy * dy + dz * dz <= r_sq) and randf() < 0.22
	return true


func paint_brush(
	center: Vector3i,
	radius: int,
	element_id: int,
	shape: int = -1,
	allow_overwrite: bool = false
) -> void:
	var use_shape: int = brush_shape if shape == -1 else shape
	var painted_any: bool = false
	var default_aux: int = 0
	if element_id == Elements.GPUMP:
		default_aux = clampi(prop_aux, 0, 3)
	elif element_id == Elements.MAGNET:
		default_aux = clampi(prop_aux, 0, 1)
	elif element_id == Elements.SWITCH:
		default_aux = 1
	elif element_id == Elements.LASER:
		default_aux = clampi(prop_aux, 0, 5)
	elif element_id == Elements.MIRROR:
		default_aux = clampi(prop_aux, 0, 2)

	for dy in range(-radius, radius + 1):
		for dz in range(-radius, radius + 1):
			for dx in range(-radius, radius + 1):
				if not _brush_includes(dx, dy, dz, radius, use_shape):
					continue
				var px: int = center.x + dx
				var py: int = center.y + dy
				var pz: int = center.z + dz
				if not _in_bounds(px, py, pz) or py >= slice_y:
					continue
				var i: int = _idx(px, py, pz)
				if element_id == Elements.SPARK and (grid[i] == Elements.METAL or grid[i] == Elements.LED):
					aux_data[i] = 5
					temp[i] = maxf(temp[i], 320.0)
					_dirty = true
					painted_any = true
					continue
				if element_id != Elements.EMPTY and not allow_overwrite and grid[i] != Elements.EMPTY:
					continue
				set_voxel(px, py, pz, element_id, default_aux)
				painted_any = true

	if painted_any and _sfx != null:
		if element_id == Elements.SPARK:
			_sfx.play("spark")
		else:
			_sfx.play("tick")


func apply_property_brush(center: Vector3i, radius: int, mode: int) -> void:
	var changed: bool = false
	for dy in range(-radius, radius + 1):
		for dz in range(-radius, radius + 1):
			for dx in range(-radius, radius + 1):
				if not _brush_includes(dx, dy, dz, radius, brush_shape):
					continue
				var px: int = center.x + dx
				var py: int = center.y + dy
				var pz: int = center.z + dz
				if not _in_bounds(px, py, pz) or py >= slice_y:
					continue
				var i: int = _idx(px, py, pz)
				if grid[i] == Elements.EMPTY:
					continue
				if mode == TOOL_HEAT:
					temp[i] = clampf(temp[i] + 140.0, -270.0, 3000.0)
					changed = true
				elif mode == TOOL_COOL:
					temp[i] = clampf(temp[i] - 140.0, -270.0, 3000.0)
					changed = true
				elif mode == TOOL_PROP:
					if prop_apply_temp:
						temp[i] = clampf(prop_temp, -270.0, 3000.0)
						changed = true
					if prop_apply_aux:
						aux_data[i] = clampi(prop_aux, 0, 255)
						changed = true
					if prop_apply_life:
						life[i] = clampi(prop_life, 0, 255)
						changed = true
				_mark_layer_near(py)
	if changed:
		_dirty = true
		if _sfx != null:
			_sfx.play("sizzle" if mode == TOOL_HEAT else "tick")


func _update_hover_and_paint(delta: float) -> void:
	_paint_cooldown = maxf(0.0, _paint_cooldown - delta)

	if not Input.is_mouse_button_pressed(MOUSE_BUTTON_LEFT):
		_stroke_active = false

	var over_ui: bool = get_viewport().gui_get_hovered_control() != null
	if over_ui and not cursor_locked:
		_cursor_mesh.visible = false
		_hover_valid = false
		_emit_hover_info({"valid": false})
		return

	var inspect_cell: Vector3i = _hover_cell
	if cursor_locked:
		_hover_valid = _in_bounds(_hover_cell.x, _hover_cell.y, _hover_cell.z)
		inspect_cell = _hover_cell
	else:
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
			inspect_cell = hit.get("inspect_cell", _hover_cell)

	if _hover_valid:
		if _in_bounds(inspect_cell.x, inspect_cell.y, inspect_cell.z):
			var ii: int = _idx(inspect_cell.x, inspect_cell.y, inspect_cell.z)
			var mat: int = grid[ii]
			_emit_hover_info({
				"valid": true,
				"locked": cursor_locked,
				"element_id": mat,
				"name": Elements.get_element_name(mat) if mat != Elements.EMPTY else "Aire",
				"temp": temp[ii],
				"aux": aux_data[ii],
				"life": life[ii],
				"pos": inspect_cell,
			})

		if tool_mode == TOOL_STAMP and not active_stamp.is_empty():
			var sx: float = float(active_stamp.get("sx", 1))
			var sy: float = float(active_stamp.get("sy", 1))
			var sz: float = float(active_stamp.get("sz", 1))
			_cursor_mesh.scale = Vector3(sx, sy, sz)
			_cursor_mesh.position = Vector3(
				float(_hover_cell.x - int(sx) / 2) + sx * 0.5,
				float(_hover_cell.y) + sy * 0.5,
				float(_hover_cell.z - int(sz) / 2) + sz * 0.5
			)
			_cursor_material.albedo_color = Color(0.28, 0.96, 0.72, 0.36)
		else:
			var diameter: float = 1.0 if tool_mode == TOOL_INTERACT else float(brush_radius * 2 + 1)
			_cursor_mesh.scale = Vector3(diameter, diameter, diameter)
			_cursor_mesh.position = Vector3(_hover_cell) + Vector3(0.5, 0.5, 0.5)
			if cursor_locked:
				_cursor_material.albedo_color = Color(1.0, 0.88, 0.18, 0.48)
			elif tool_mode == TOOL_HEAT:
				_cursor_material.albedo_color = Color(1.0, 0.35, 0.08, 0.42)
			elif tool_mode == TOOL_COOL:
				_cursor_material.albedo_color = Color(0.20, 0.78, 1.0, 0.42)
			elif tool_mode == TOOL_PROP:
				_cursor_material.albedo_color = Color(0.75, 0.40, 1.0, 0.42)
			elif tool_mode == TOOL_INTERACT:
				_cursor_material.albedo_color = Color(0.25, 1.0, 0.55, 0.48)
			elif current_element == Elements.EMPTY:
				_cursor_material.albedo_color = Color(1.0, 0.25, 0.25, 0.35)
			else:
				var base_col: Color = Elements.DATA[current_element]["color"]
				_cursor_material.albedo_color = Color(base_col.r, base_col.g, base_col.b, 0.38)
		_cursor_mesh.visible = true

		if not over_ui and not touch_block_paint and Input.is_mouse_button_pressed(MOUSE_BUTTON_LEFT) and _paint_cooldown <= 0.0:
			var shift_interact: bool = Input.is_key_pressed(KEY_SHIFT)
			if tool_mode == TOOL_INTERACT or shift_interact:
				if not _stroke_active:
					interact_at_cell(inspect_cell)
					_stroke_active = true
					_paint_cooldown = 0.22
			elif tool_mode == TOOL_STAMP:
				if not _stroke_active:
					push_undo()
					paste_stamp(_hover_cell, active_stamp)
					_stroke_active = true
					_paint_cooldown = 0.25
			else:
				if not _stroke_active:
					push_undo()
					_stroke_active = true
				if tool_mode == TOOL_PAINT:
					paint_brush(_hover_cell, brush_radius, current_element, -1, brush_overwrite)
				else:
					apply_property_brush(_hover_cell, brush_radius, tool_mode)
				_paint_cooldown = 0.05
	else:
		_cursor_mesh.visible = false
		_emit_hover_info({"valid": false})


func _emit_hover_info(info: Dictionary) -> void:
	var sig: String = ""
	if info.get("valid", false):
		sig = "%s_%d_%d_%d_%d_%d" % [
			str(info.get("locked", false)),
			int(info["element_id"]),
			int(round(float(info["temp"]))),
			int(info["aux"]),
			int(info["pos"].x),
			int(info["pos"].y),
		]
	if sig != _last_hover_sig:
		_last_hover_sig = sig
		hover_info_changed.emit(info)


func _raycast_target(origin: Vector3, dir: Vector3) -> Dictionary:
	if paint_mode == PAINT_MODE_FAUCET and tool_mode == TOOL_PAINT:
		return _intersect_horizontal_plane(origin, dir, mini(drop_height, slice_y - 1))

	var t_range: Vector2 = _intersect_ray_aabb(origin, dir, Vector3.ZERO, Vector3(size_x, slice_y, size_z))
	if t_range.x > t_range.y or t_range.y < 0.0:
		return {"valid": false, "cell": Vector3i.ZERO}

	var t_start: float = maxf(t_range.x, 0.0) + 0.01
	var t_end: float = t_range.y - 0.01
	var step: float = 0.25
	var t: float = t_start
	var last_empty := Vector3i(-1, -1, -1)
	var direct_hit_mode: bool = (
		tool_mode == TOOL_HEAT
		or tool_mode == TOOL_COOL
		or tool_mode == TOOL_PROP
		or tool_mode == TOOL_INTERACT
		or (tool_mode == TOOL_PAINT and (current_element == Elements.EMPTY or brush_overwrite))
	)

	while t <= t_end:
		var p: Vector3 = origin + dir * t
		var cx: int = clampi(int(floor(p.x)), 0, size_x - 1)
		var cy: int = clampi(int(floor(p.y)), 0, slice_y - 1)
		var cz: int = clampi(int(floor(p.z)), 0, size_z - 1)
		var mat: int = grid[_idx(cx, cy, cz)]
		if mat != Elements.EMPTY:
			var hit_cell := Vector3i(cx, cy, cz)
			if direct_hit_mode or (current_element == Elements.SPARK and (mat == Elements.METAL or mat == Elements.LED)):
				return {"valid": true, "cell": hit_cell, "inspect_cell": hit_cell}
			if last_empty.x != -1:
				return {"valid": true, "cell": last_empty, "inspect_cell": hit_cell}
			return {"valid": true, "cell": hit_cell, "inspect_cell": hit_cell}
		last_empty = Vector3i(cx, cy, cz)
		t += step

	var floor_hit: Dictionary = _intersect_horizontal_plane(origin, dir, 0)
	if floor_hit["valid"]:
		return floor_hit

	if last_empty.x != -1:
		return {"valid": true, "cell": last_empty, "inspect_cell": last_empty}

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
		var c := Vector3i(cx, clampi(plane_y, 0, size_y - 1), cz)
		return {"valid": true, "cell": c, "inspect_cell": c}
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
# SIMULACIÓN CELULAR 3D (NUCLEAR + LÁSER + ELECTRÓNICA + TERMO + CAMPOS)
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
			explosion_happened.emit(1.3 if max_r >= 5 else 1.0)
			if _sfx != null:
				_sfx.play("boom")
		else:
			explosion_happened.emit(0.35)
			if _sfx != null:
				_sfx.play("pop")

	var flip_x: bool = (_tick_counter & 1) == 1
	var flip_z: bool = ((_tick_counter >> 1) & 1) == 1
	var do_thermo: bool = (_tick_counter & 1) == 0
	var has_pass2: bool = false

	var y_start: int = 0 if gravity_dir <= 0 else size_y - 1
	var y_end: int = size_y if gravity_dir <= 0 else -1
	var y_step: int = 1 if gravity_dir <= 0 else -1

	for y in range(y_start, y_end, y_step):
		if _layer_active[y] == 0:
			continue
		for xi in range(size_x):
			var x: int = (size_x - 1 - xi) if flip_x else xi
			for zi in range(size_z):
				var z: int = (size_z - 1 - zi) if flip_z else zi
				var i: int = _idx(x, y, z)
				var mat: int = grid[i]
				if mat == Elements.EMPTY:
					continue

				if do_thermo:
					if _step_thermo(x, y, z, i, mat):
						continue
					mat = grid[i]
					if mat == Elements.EMPTY:
						continue

				if (
					mat == Elements.FIRE
					or mat == Elements.SMOKE
					or mat == Elements.SPARK
					or mat == Elements.NEUTRON
					or mat == Elements.PHOTON
				):
					has_pass2 = true
					continue
				if _updated[i] != 0:
					continue

				match mat:
					Elements.SAND, Elements.GUNPOWDER, Elements.IRON_DUST:
						_step_powder(x, y, z, i)
					Elements.PLUTONIUM:
						_step_plutonium(x, y, z, i)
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
					Elements.GPUMP:
						_step_gpump(x, y, z, i)
					Elements.MAGNET:
						_step_magnet(x, y, z, i)
					Elements.LASER:
						_step_laser(x, y, z, i)
					Elements.BATTERY:
						_step_battery(x, y, z)
					Elements.SWITCH:
						if aux_data[i] >= 2:
							_step_switch(x, y, z, i)
					Elements.LED:
						if aux_data[i] > 0:
							_step_led(x, y, z, i)
					Elements.METAL:
						if aux_data[i] > 0:
							_step_metal(x, y, z, i)

	if has_pass2:
		for y in range(size_y - 1, -1, -1):
			if _layer_active[y] == 0:
				continue
			for xi in range(size_x):
				var x: int = (size_x - 1 - xi) if flip_x else xi
				for zi in range(size_z):
					var z: int = (size_z - 1 - zi) if flip_z else zi
					var i: int = _idx(x, y, z)
					var mat: int = grid[i]
					if _updated[i] != 0:
						continue
					match mat:
						Elements.FIRE:
							_step_fire(x, y, z, i)
						Elements.SMOKE:
							_step_smoke(x, y, z, i)
						Elements.SPARK:
							_step_spark(x, y, z, i)
						Elements.NEUTRON:
							_step_neutron(x, y, z, i)
						Elements.PHOTON:
							_step_photon(x, y, z, i)


func _step_thermo(x: int, y: int, z: int, i: int, mat: int) -> bool:
	var t: float = temp[i]

	if absf(t - Elements.AMBIENT_TEMP) > 2.5:
		var cond: float = Elements.get_conductivity(mat)
		for offset in NEIGHBORS_6:
			var nx: int = x + offset.x
			var ny: int = y + offset.y
			var nz: int = z + offset.z
			if not _in_bounds(nx, ny, nz):
				continue
			var ni: int = _idx(nx, ny, nz)
			var nmat: int = grid[ni]
			if nmat == Elements.EMPTY:
				continue
			var nt: float = temp[ni]
			var diff: float = t - nt
			if absf(diff) > 1.5:
				var rate: float = minf(cond, Elements.get_conductivity(nmat)) * 0.28
				var delta_t: float = diff * rate
				t -= delta_t
				temp[ni] = nt + delta_t
				if thermal_view or t > 450.0 or temp[ni] > 450.0:
					_dirty = true
		if mat != Elements.LAVA and mat != Elements.FIRE and mat != Elements.NITROGEN:
			t = lerpf(t, Elements.AMBIENT_TEMP, 0.008)
		temp[i] = t

	match mat:
		Elements.WATER:
			if t <= 0.0:
				grid[i] = Elements.ICE
				color_seed[i] = randi() & 0xFF
				_dirty = true
				record_mission("cryo_master", 1)
				return true
			if t >= 100.0:
				grid[i] = Elements.SMOKE
				life[i] = randi_range(24, 48)
				_dirty = true
				if _sfx != null:
					_sfx.play("sizzle")
				return true
		Elements.ICE:
			if t >= 2.0:
				grid[i] = Elements.WATER
				color_seed[i] = randi() & 0xFF
				_dirty = true
				return true
		Elements.SAND:
			if t >= 1500.0:
				grid[i] = Elements.GLASS
				color_seed[i] = randi() & 0xFF
				_dirty = true
				record_mission("glass_alchemist", 1)
				return true
		Elements.STONE:
			if t >= 1100.0:
				grid[i] = Elements.LAVA
				color_seed[i] = randi() & 0xFF
				_dirty = true
				return true
		Elements.LAVA:
			if t <= 480.0:
				grid[i] = Elements.STONE
				color_seed[i] = randi() & 0xFF
				_dirty = true
				return true
		Elements.WOOD, Elements.PLANT:
			if t >= 280.0:
				grid[i] = Elements.FIRE
				life[i] = randi_range(18, 38)
				temp[i] = maxf(t, 780.0)
				_dirty = true
				return true
		Elements.OIL:
			if t >= 180.0:
				grid[i] = Elements.FIRE
				life[i] = randi_range(18, 36)
				temp[i] = maxf(t, 820.0)
				_dirty = true
				return true
		Elements.TNT, Elements.GUNPOWDER:
			if t >= 280.0:
				grid[i] = Elements.FIRE
				life[i] = 12
				_queue_explosion(Vector3i(x, y, z), 4 if mat == Elements.TNT else 2)
				_dirty = true
				return true
		Elements.IRON_DUST:
			if t >= 1450.0:
				grid[i] = Elements.LAVA
				color_seed[i] = randi() & 0xFF
				_dirty = true
				return true
		Elements.METAL:
			if t >= 1650.0:
				grid[i] = Elements.LAVA
				color_seed[i] = randi() & 0xFF
				aux_data[i] = 0
				_dirty = true
				return true
		Elements.PLUTONIUM:
			if t >= 1550.0:
				grid[i] = Elements.FIRE
				life[i] = 18
				_queue_explosion(Vector3i(x, y, z), 5)
				_dirty = true
				return true

	return false


# --- FÍSICA NUCLEAR Y LÁSER ---

func _step_plutonium(x: int, y: int, z: int, i: int) -> void:
	# Emisión espontánea suave de neutrones + calor residual
	if randf() < 0.015:
		var d: int = randi() % 6
		var off: Vector3i = Elements.DIR_6[d]
		var nx: int = x + off.x
		var ny: int = y + off.y
		var nz: int = z + off.z
		if _in_bounds(nx, ny, nz) and grid[_idx(nx, ny, nz)] == Elements.EMPTY:
			set_voxel(nx, ny, nz, Elements.NEUTRON, d)
			_updated[_idx(nx, ny, nz)] = 1
	_step_powder(x, y, z, i)


func _step_neutron(x: int, y: int, z: int, i: int) -> void:
	if life[i] <= 1:
		grid[i] = Elements.EMPTY
		life[i] = 0
		temp[i] = Elements.AMBIENT_TEMP
		_dirty = true
		return
	life[i] -= 1

	var d: int = aux_data[i] % 6
	var off: Vector3i = Elements.DIR_6[d]
	var nx: int = x + off.x
	var ny: int = y + off.y
	var nz: int = z + off.z
	if not _in_bounds(nx, ny, nz):
		grid[i] = Elements.EMPTY
		life[i] = 0
		_dirty = true
		return

	var ni: int = _idx(nx, ny, nz)
	var nmat: int = grid[ni]
	if nmat == Elements.EMPTY:
		_move_cell(i, ni, ny)
		return
	if nmat == Elements.GRAPHITE:
		# El grafito absorbe neutrones (barras de control!)
		temp[ni] = minf(temp[ni] + 15.0, 2600.0)
		grid[i] = Elements.EMPTY
		life[i] = 0
		_dirty = true
		return
	if nmat == Elements.PLUTONIUM:
		# ¡FISIÓN NUCLEAR!
		temp[ni] = minf(temp[ni] + 720.0, 3000.0)
		record_mission("nuclear_fission", 1)
		if _sfx != null:
			_sfx.play("pop")
		# Emitir 2 neutrones nuevos + fuego
		var spawned: int = 0
		for k in range(6):
			var rd: int = (d + k + 1) % 6
			var roff: Vector3i = Elements.DIR_6[rd]
			var sx: int = nx + roff.x
			var sy: int = ny + roff.y
			var sz: int = nz + roff.z
			if _in_bounds(sx, sy, sz) and grid[_idx(sx, sy, sz)] == Elements.EMPTY:
				set_voxel(sx, sy, sz, Elements.NEUTRON if spawned < 2 else Elements.FIRE, rd)
				_updated[_idx(sx, sy, sz)] = 1
				spawned += 1
				if spawned >= 3:
					break
		grid[i] = Elements.EMPTY
		life[i] = 0
		_dirty = true
		return
	if nmat == Elements.WATER:
		# Modera y calienta el agua (como un reactor de agua a presión!)
		temp[ni] = minf(temp[ni] + 45.0, 400.0)
		aux_data[i] = randi() % 6
		_dirty = true
		return
	if nmat == Elements.GLASS:
		# Atraviesa vidrio
		var gx: int = nx + off.x
		var gy: int = ny + off.y
		var gz: int = nz + off.z
		if _in_bounds(gx, gy, gz) and grid[_idx(gx, gy, gz)] == Elements.EMPTY:
			_move_cell(i, _idx(gx, gy, gz), gy)
			return
	# Rebote aleatorio en otros materiales
	aux_data[i] = randi() % 6


func _step_laser(x: int, y: int, z: int, i: int) -> void:
	if (_tick_counter % 3) != 0:
		return
	var d: int = aux_data[i] % 6
	var off: Vector3i = Elements.DIR_6[d]
	var nx: int = x + off.x
	var ny: int = y + off.y
	var nz: int = z + off.z
	if _in_bounds(nx, ny, nz) and grid[_idx(nx, ny, nz)] == Elements.EMPTY:
		set_voxel(nx, ny, nz, Elements.PHOTON, d)
		_updated[_idx(nx, ny, nz)] = 1


func _reflect_photon_dir(d: int, mirror_mode: int) -> int:
	if mirror_mode == 2:
		return 2 if d != 2 else 0 # Refleja hacia +Y (arriba)
	if mirror_mode == 1:
		match d:
			0: return 5 # +X -> -Z
			5: return 0 # -Z -> +X
			1: return 4 # -X -> +Z
			4: return 1 # +Z -> -X
			2: return 0
			3: return 1
	# Modo 0 (por defecto): +X <-> +Z, -X <-> -Z
	match d:
		0: return 4 # +X -> +Z
		4: return 0 # +Z -> +X
		1: return 5 # -X -> -Z
		5: return 1 # -Z -> -X
		2: return 4
		3: return 5
	return d


func _step_photon(x: int, y: int, z: int, i: int) -> void:
	if life[i] <= 1:
		grid[i] = Elements.EMPTY
		life[i] = 0
		_dirty = true
		return
	life[i] -= 1

	var cx: int = x
	var cy: int = y
	var cz: int = z
	var ci: int = i
	# El fotón avanza hasta 2 celdas por tick para sentirse como un rayo láser rápido
	for _hop in range(2):
		var d: int = aux_data[ci] % 6
		var off: Vector3i = Elements.DIR_6[d]
		var nx: int = cx + off.x
		var ny: int = cy + off.y
		var nz: int = cz + off.z
		if not _in_bounds(nx, ny, nz):
			grid[ci] = Elements.EMPTY
			life[ci] = 0
			_dirty = true
			return
		var ni: int = _idx(nx, ny, nz)
		var nmat: int = grid[ni]
		if nmat == Elements.EMPTY:
			_move_cell(ci, ni, ny)
			cx = nx
			cy = ny
			cz = nz
			ci = ni
			continue
		if nmat == Elements.GLASS:
			var gx: int = nx + off.x
			var gy: int = ny + off.y
			var gz: int = nz + off.z
			if _in_bounds(gx, gy, gz) and grid[_idx(gx, gy, gz)] == Elements.EMPTY:
				var gi: int = _idx(gx, gy, gz)
				_move_cell(ci, gi, gy)
				cx = gx
				cy = gy
				cz = gz
				ci = gi
				continue
		if nmat == Elements.MIRROR:
			var new_d: int = _reflect_photon_dir(d, aux_data[ni])
			aux_data[ci] = new_d
			var roff: Vector3i = Elements.DIR_6[new_d]
			var rx: int = cx + roff.x
			var ry: int = cy + roff.y
			var rz: int = cz + roff.z
			record_mission("laser_mirror", 1)
			if _in_bounds(rx, ry, rz) and grid[_idx(rx, ry, rz)] == Elements.EMPTY:
				var ri: int = _idx(rx, ry, rz)
				_move_cell(ci, ri, ry)
				cx = rx
				cy = ry
				cz = rz
				ci = ri
			return
		# Impacto: transfiere calor concentrado al objetivo!
		temp[ni] = minf(temp[ni] + 280.0, 3000.0)
		_mark_layer_near(ny)
		grid[ci] = Elements.EMPTY
		life[ci] = 0
		_dirty = true
		return


# --- ELECTRÓNICA (BATERÍA, INTERRUPTOR, LED, METAL) ---

func _step_battery(x: int, y: int, z: int) -> void:
	if (_tick_counter % 4) != 0:
		return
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
		elif nmat == Elements.SWITCH and aux_data[ni] == 1:
			aux_data[ni] = 5
			_updated[ni] = 1
			_dirty = true
		elif nmat == Elements.LED:
			aux_data[ni] = 6
			_updated[ni] = 1
			_dirty = true
			if night_mode:
				record_mission("night_leds", 1)


func _step_switch(x: int, y: int, z: int, i: int) -> void:
	var st: int = aux_data[i]
	if st >= 5:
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
			elif nmat == Elements.SWITCH and aux_data[ni] == 1:
				aux_data[ni] = 5
				_updated[ni] = 1
				_dirty = true
			elif nmat == Elements.LED:
				aux_data[ni] = 6
				_updated[ni] = 1
				_dirty = true
				if night_mode:
					record_mission("night_leds", 1)
	# Decae hasta 1 (encendido listo), nunca se apaga solo
	aux_data[i] = maxi(1, st - 1)
	_dirty = true


func _step_led(x: int, y: int, z: int, i: int) -> void:
	var power: int = aux_data[i]
	if power >= 5:
		for offset in NEIGHBORS_6:
			var nx: int = x + offset.x
			var ny: int = y + offset.y
			var nz: int = z + offset.z
			if not _in_bounds(nx, ny, nz):
				continue
			var ni: int = _idx(nx, ny, nz)
			if grid[ni] == Elements.LED and aux_data[ni] < power - 1:
				aux_data[ni] = power
				_updated[ni] = 1
				_dirty = true
				if night_mode:
					record_mission("night_leds", 1)
	aux_data[i] = maxi(0, power - 1)
	_dirty = true


func _has_powered_neighbor(x: int, y: int, z: int) -> bool:
	for offset in NEIGHBORS_6:
		var nx: int = x + offset.x
		var ny: int = y + offset.y
		var nz: int = z + offset.z
		if not _in_bounds(nx, ny, nz):
			continue
		var ni: int = _idx(nx, ny, nz)
		var nmat: int = grid[ni]
		if nmat == Elements.BATTERY or nmat == Elements.SPARK:
			return true
		if nmat == Elements.METAL and aux_data[ni] >= 3:
			return true
		if nmat == Elements.SWITCH and aux_data[ni] >= 3:
			return true
	return false


func _is_mobile_material(mat: int) -> bool:
	return (
		mat == Elements.SAND or mat == Elements.WATER or mat == Elements.OIL
		or mat == Elements.LAVA or mat == Elements.ACID or mat == Elements.GUNPOWDER
		or mat == Elements.NITROGEN or mat == Elements.IRON_DUST or mat == Elements.PLUTONIUM
		or mat == Elements.FIRE or mat == Elements.SMOKE or mat == Elements.SPARK
	)


func _step_gpump(x: int, y: int, z: int, i: int) -> void:
	var mode: int = aux_data[i]
	# Modo 3 = Elevador activable solo por corriente eléctrica!
	if mode == 3 and not _has_powered_neighbor(x, y, z):
		return

	if mode == 1 or mode == 3:
		for dy in range(11, 0, -1):
			var py: int = y + dy
			if py >= size_y - 1:
				continue
			for dx in range(-1, 2):
				for dz in range(-1, 2):
					var px: int = x + dx
					var pz: int = z + dz
					if not _in_bounds(px, py, pz):
						continue
					var pi: int = _idx(px, py, pz)
					if _updated[pi] != 0:
						continue
					if _is_mobile_material(grid[pi]):
						var ti: int = _idx(px, py + 1, pz)
						if grid[ti] == Elements.EMPTY:
							_move_cell(pi, ti, py + 1)
							record_mission("gravity_lift", 1)
		return

	var radius: int = 6
	for _sample in range(72):
		var dx: int = randi_range(-radius, radius)
		var dy: int = randi_range(-radius, radius)
		var dz: int = randi_range(-radius, radius)
		if dx == 0 and dy == 0 and dz == 0:
			continue
		if dx * dx + dy * dy + dz * dz > radius * radius:
			continue
		var px: int = x + dx
		var py: int = y + dy
		var pz: int = z + dz
		if not _in_bounds(px, py, pz):
			continue
		var pi: int = _idx(px, py, pz)
		if _updated[pi] != 0 or not _is_mobile_material(grid[pi]):
			continue

		var step_x: int = signi(dx) if mode == 2 else -signi(dx)
		var step_y: int = signi(dy) if mode == 2 else -signi(dy)
		var step_z: int = signi(dz) if mode == 2 else -signi(dz)
		var tx: int = px + step_x
		var ty: int = py + step_y
		var tz: int = pz + step_z
		if _in_bounds(tx, ty, tz):
			var ti: int = _idx(tx, ty, tz)
			if grid[ti] == Elements.EMPTY:
				_move_cell(pi, ti, ty)
				record_mission("gravity_lift", 1)


func _step_magnet(x: int, y: int, z: int, i: int) -> void:
	var repel: bool = aux_data[i] == 1
	var radius: int = 8

	for dy in range(-radius, radius + 1):
		if dy == 0:
			continue
		var py: int = y + dy
		if py < 0 or py >= size_y:
			continue
		var pi: int = _idx(x, py, z)
		if _updated[pi] == 0 and Elements.is_magnetic(grid[pi]):
			var sy: int = signi(dy) if repel else -signi(dy)
			var ty: int = py + sy
			if ty >= 0 and ty < size_y:
				var ti: int = _idx(x, ty, z)
				if grid[ti] == Elements.EMPTY:
					_move_cell(pi, ti, ty)
					record_mission("magnet_lord", 1)

	for _sample in range(84):
		var dx: int = randi_range(-radius, radius)
		var dy: int = randi_range(-radius, radius)
		var dz: int = randi_range(-radius, radius)
		if dx == 0 and dy == 0 and dz == 0:
			continue
		if dx * dx + dy * dy + dz * dz > radius * radius:
			continue
		var px: int = x + dx
		var py: int = y + dy
		var pz: int = z + dz
		if not _in_bounds(px, py, pz):
			continue
		var pi: int = _idx(px, py, pz)
		if _updated[pi] != 0 or not Elements.is_magnetic(grid[pi]):
			continue

		var sx: int = signi(dx) if repel else -signi(dx)
		var sy: int = signi(dy) if repel else -signi(dy)
		var sz: int = signi(dz) if repel else -signi(dz)
		var tx: int = px + sx
		var ty: int = py + sy
		var tz: int = pz + sz
		if _in_bounds(tx, ty, tz):
			var ti: int = _idx(tx, ty, tz)
			if grid[ti] == Elements.EMPTY:
				_move_cell(pi, ti, ty)
				record_mission("magnet_lord", 1)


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
				if mat == Elements.CLONE or mat == Elements.VOID or mat == Elements.GPUMP or mat == Elements.MAGNET:
					continue
				if (mat == Elements.TNT or mat == Elements.GUNPOWDER) and not (dx == 0 and dy == 0 and dz == 0):
					grid[pi] = Elements.FIRE
					life[pi] = randi_range(10, 22)
					aux_data[pi] = 0
					temp[pi] = 950.0
					_updated[pi] = 1
					_queue_explosion(Vector3i(px, py, pz), 4 if mat == Elements.TNT else 2)
					continue
				if dist_sq >= r_sq - 4 and randf() < 0.55:
					grid[pi] = Elements.FIRE if randf() < 0.65 else Elements.SMOKE
					life[pi] = randi_range(12, 32)
					color_seed[pi] = randi() & 0xFF
					aux_data[pi] = 0
					temp[pi] = 850.0 if grid[pi] == Elements.FIRE else 260.0
				else:
					grid[pi] = Elements.EMPTY
					life[pi] = 0
					aux_data[pi] = 0
					temp[pi] = Elements.AMBIENT_TEMP
				_updated[pi] = 1
				_mark_layer_near(py)
	_dirty = true


func _step_powder(x: int, y: int, z: int, i: int) -> void:
	if gravity_dir == 0:
		return
	var ny: int = y + gravity_dir
	if ny < 0 or ny >= size_y:
		return

	var below_i: int = _idx(x, ny, z)
	var below_mat: int = grid[below_i]
	if below_mat == Elements.EMPTY:
		_move_cell(i, below_i, ny)
		return
	if below_mat == Elements.WATER or below_mat == Elements.OIL or below_mat == Elements.SMOKE or below_mat == Elements.LAVA:
		_swap_cells(i, below_i)
		_mark_layer_near(ny)
		return

	var start: int = randi() % DIAGONAL_DIRS.size()
	for k in range(DIAGONAL_DIRS.size()):
		var dir: Vector2i = DIAGONAL_DIRS[(start + k) % DIAGONAL_DIRS.size()]
		var nx: int = x + dir.x
		var nz: int = z + dir.y
		if _in_bounds(nx, ny, nz):
			var ni: int = _idx(nx, ny, nz)
			var nmat: int = grid[ni]
			if nmat == Elements.EMPTY:
				_move_cell(i, ni, ny)
				return
			if nmat == Elements.WATER or nmat == Elements.OIL:
				_swap_cells(i, ni)
				_mark_layer_near(ny)
				return


func _step_water(x: int, y: int, z: int, i: int) -> void:
	if gravity_dir != 0:
		var ny: int = y + gravity_dir
		if ny >= 0 and ny < size_y:
			var below_i: int = _idx(x, ny, z)
			var below_mat: int = grid[below_i]
			if below_mat == Elements.EMPTY:
				_move_cell(i, below_i, ny)
				return
			if below_mat == Elements.OIL:
				_swap_cells(i, below_i)
				_mark_layer_near(ny)
				return
			var d_start: int = randi() % HORIZONTAL_DIRS.size()
			for k in range(HORIZONTAL_DIRS.size()):
				var dir: Vector2i = HORIZONTAL_DIRS[(d_start + k) % HORIZONTAL_DIRS.size()]
				var nx: int = x + dir.x
				var nz: int = z + dir.y
				if _in_bounds(nx, ny, nz):
					var ni: int = _idx(nx, ny, nz)
					if grid[ni] == Elements.EMPTY:
						_move_cell(i, ni, ny)
						return

	var h_start: int = randi() % HORIZONTAL_DIRS.size()
	for k in range(HORIZONTAL_DIRS.size()):
		var dir: Vector2i = HORIZONTAL_DIRS[(h_start + k) % HORIZONTAL_DIRS.size()]
		var nx: int = x + dir.x
		var nz: int = z + dir.y
		if _in_bounds(nx, y, nz):
			var ni: int = _idx(nx, y, nz)
			if grid[ni] == Elements.EMPTY:
				_move_cell(i, ni, y)
				return


func _step_oil(x: int, y: int, z: int, i: int) -> void:
	if gravity_dir != 0:
		var ny: int = y + gravity_dir
		if ny >= 0 and ny < size_y:
			var below_i: int = _idx(x, ny, z)
			if grid[below_i] == Elements.EMPTY:
				_move_cell(i, below_i, ny)
				return
			var d_start: int = randi() % HORIZONTAL_DIRS.size()
			for k in range(HORIZONTAL_DIRS.size()):
				var dir: Vector2i = HORIZONTAL_DIRS[(d_start + k) % HORIZONTAL_DIRS.size()]
				var nx: int = x + dir.x
				var nz: int = z + dir.y
				if _in_bounds(nx, ny, nz):
					var ni: int = _idx(nx, ny, nz)
					if grid[ni] == Elements.EMPTY:
						_move_cell(i, ni, ny)
						return

	var h_start: int = randi() % HORIZONTAL_DIRS.size()
	for k in range(HORIZONTAL_DIRS.size()):
		var dir: Vector2i = HORIZONTAL_DIRS[(h_start + k) % HORIZONTAL_DIRS.size()]
		var nx: int = x + dir.x
		var nz: int = z + dir.y
		if _in_bounds(nx, y, nz):
			var ni: int = _idx(nx, y, nz)
			if grid[ni] == Elements.EMPTY:
				_move_cell(i, ni, y)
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
			temp[i] = 350.0
			color_seed[i] = randi() & 0xFF
			grid[ni] = Elements.SMOKE
			life[ni] = randi_range(24, 48)
			temp[ni] = 160.0
			_updated[i] = 1
			_updated[ni] = 1
			_dirty = true
			if _sfx != null:
				_sfx.play("sizzle")
			return
		elif nmat == Elements.ICE:
			grid[ni] = Elements.WATER
			temp[ni] = 45.0
			color_seed[ni] = randi() & 0xFF
			_updated[ni] = 1
			_dirty = true
		elif Elements.is_explosive(nmat):
			grid[ni] = Elements.FIRE
			life[ni] = 12
			temp[ni] = 950.0
			_queue_explosion(Vector3i(nx, ny, nz), 4 if nmat == Elements.TNT else 2)
			_updated[ni] = 1
		elif Elements.is_flammable(nmat) and randf() < (0.45 if nmat == Elements.OIL else 0.18):
			grid[ni] = Elements.FIRE
			life[ni] = randi_range(16, 36)
			temp[ni] = 850.0
			color_seed[ni] = randi() & 0xFF
			_updated[ni] = 1
			_dirty = true

	if gravity_dir != 0:
		var ny: int = y + gravity_dir
		if ny >= 0 and ny < size_y:
			var below_i: int = _idx(x, ny, z)
			if grid[below_i] == Elements.EMPTY:
				_move_cell(i, below_i, ny)
				return
			if randf() < 0.45:
				var d_start: int = randi() % HORIZONTAL_DIRS.size()
				for k in range(HORIZONTAL_DIRS.size()):
					var dir: Vector2i = HORIZONTAL_DIRS[(d_start + k) % HORIZONTAL_DIRS.size()]
					var nx: int = x + dir.x
					var nz: int = z + dir.y
					if _in_bounds(nx, ny, nz):
						var ni: int = _idx(nx, ny, nz)
						if grid[ni] == Elements.EMPTY:
							_move_cell(i, ni, ny)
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
					_move_cell(i, ni, y)
					return


func _step_acid(x: int, y: int, z: int, i: int) -> void:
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
				temp[ni] = 75.0 if grid[ni] == Elements.SMOKE else Elements.AMBIENT_TEMP
				_updated[ni] = 1
				if randf() < 0.65:
					grid[i] = Elements.EMPTY
					life[i] = 0
					temp[i] = Elements.AMBIENT_TEMP
				_updated[i] = 1
				_dirty = true
				if _sfx != null:
					_sfx.play("sizzle")
				return

	_step_oil(x, y, z, i)


func _step_nitrogen(x: int, y: int, z: int, i: int) -> void:
	if life[i] <= 1:
		grid[i] = Elements.SMOKE
		life[i] = randi_range(16, 32)
		temp[i] = -60.0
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
			temp[ni] = -40.0
			color_seed[ni] = randi() & 0xFF
			_updated[ni] = 1
			_dirty = true
			record_mission("cryo_master", 1)
		elif nmat == Elements.LAVA:
			grid[ni] = Elements.STONE
			temp[ni] = 120.0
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
			temp[ni] = 40.0
			_updated[ni] = 1
			_dirty = true

	_step_oil(x, y, z, i)


func _step_clone(x: int, y: int, z: int, i: int) -> void:
	var stored: int = aux_data[i]
	if stored == Elements.EMPTY:
		for offset in NEIGHBORS_6:
			var nx: int = x + offset.x
			var ny: int = y + offset.y
			var nz: int = z + offset.z
			if not _in_bounds(nx, ny, nz):
				continue
			var nmat: int = grid[_idx(nx, ny, nz)]
			if nmat != Elements.EMPTY and nmat != Elements.CLONE and nmat != Elements.VOID and nmat != Elements.GPUMP and nmat != Elements.MAGNET:
				aux_data[i] = nmat
				_dirty = true
				return
		return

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
		if nmat != Elements.EMPTY and nmat != Elements.VOID and nmat != Elements.CLONE and nmat != Elements.GPUMP and nmat != Elements.MAGNET:
			grid[ni] = Elements.EMPTY
			life[ni] = 0
			aux_data[ni] = 0
			temp[ni] = Elements.AMBIENT_TEMP
			_updated[ni] = 1
			_dirty = true


func _step_metal(x: int, y: int, z: int, i: int) -> void:
	var charge: int = aux_data[i]
	if charge >= 5:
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
				temp[ni] = maxf(temp[ni], 90.0)
				_updated[ni] = 1
				_dirty = true
			elif nmat == Elements.SWITCH and aux_data[ni] == 1:
				aux_data[ni] = 5
				_updated[ni] = 1
				_dirty = true
			elif nmat == Elements.LED:
				aux_data[ni] = 6
				_updated[ni] = 1
				_dirty = true
				if night_mode:
					record_mission("night_leds", 1)
			elif Elements.is_explosive(nmat):
				grid[ni] = Elements.FIRE
				life[ni] = 12
				temp[ni] = 950.0
				_queue_explosion(Vector3i(nx, ny, nz), 4 if nmat == Elements.TNT else 2)
				record_mission("electric_boom", 1)
				_updated[ni] = 1
			elif Elements.is_flammable(nmat) and randf() < 0.35:
				grid[ni] = Elements.FIRE
				life[ni] = randi_range(16, 32)
				temp[ni] = 850.0
				_updated[ni] = 1
				_dirty = true
	aux_data[i] = charge - 1
	_dirty = true


func _step_spark(x: int, y: int, z: int, i: int) -> void:
	if life[i] <= 1:
		grid[i] = Elements.EMPTY
		life[i] = 0
		temp[i] = Elements.AMBIENT_TEMP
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
			temp[ni] = maxf(temp[ni], 120.0)
			_updated[ni] = 1
			grid[i] = Elements.EMPTY
			life[i] = 0
			_dirty = true
			if _sfx != null:
				_sfx.play("spark")
			return
		elif nmat == Elements.SWITCH and aux_data[ni] == 1:
			aux_data[ni] = 5
			_updated[ni] = 1
			grid[i] = Elements.EMPTY
			life[i] = 0
			_dirty = true
			return
		elif nmat == Elements.LED:
			aux_data[ni] = 6
			_updated[ni] = 1
			grid[i] = Elements.EMPTY
			life[i] = 0
			_dirty = true
			if night_mode:
				record_mission("night_leds", 1)
			return
		elif Elements.is_explosive(nmat):
			grid[ni] = Elements.FIRE
			life[ni] = 12
			temp[ni] = 950.0
			_queue_explosion(Vector3i(nx, ny, nz), 4 if nmat == Elements.TNT else 2)
			_updated[ni] = 1
			return
		elif Elements.is_flammable(nmat):
			grid[ni] = Elements.FIRE
			life[ni] = randi_range(16, 34)
			temp[ni] = 850.0
			_updated[ni] = 1
			_dirty = true

	var dx: int = randi_range(-1, 1)
	var dy: int = randi_range(-1, 1)
	var dz: int = randi_range(-1, 1)
	if _in_bounds(x + dx, y + dy, z + dz):
		var ni: int = _idx(x + dx, y + dy, z + dz)
		if grid[ni] == Elements.EMPTY:
			_move_cell(i, ni, y + dy)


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
			temp[ni] = Elements.AMBIENT_TEMP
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
			temp[i] = 140.0
		else:
			grid[i] = Elements.EMPTY
			life[i] = 0
			temp[i] = Elements.AMBIENT_TEMP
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
			temp[i] = 110.0
			grid[ni] = Elements.EMPTY
			life[ni] = 0
			temp[ni] = Elements.AMBIENT_TEMP
			_updated[i] = 1
			_updated[ni] = 1
			if _sfx != null:
				_sfx.play("sizzle")
			return
		elif nmat == Elements.ICE and randf() < 0.35:
			grid[ni] = Elements.WATER
			temp[ni] = 28.0
			color_seed[ni] = randi() & 0xFF
			_updated[ni] = 1
		elif Elements.is_explosive(nmat):
			grid[ni] = Elements.FIRE
			life[ni] = 12
			temp[ni] = 950.0
			_queue_explosion(Vector3i(nx, ny, nz), 4 if nmat == Elements.TNT else 2)
			_updated[ni] = 1
		elif Elements.is_flammable(nmat) and randf() < (0.48 if nmat == Elements.OIL else 0.12):
			grid[ni] = Elements.FIRE
			life[ni] = randi_range(18, 40)
			temp[ni] = 850.0
			color_seed[ni] = randi() & 0xFF
			_updated[ni] = 1

	var rise_dir: int = 1 if gravity_dir <= 0 else -1
	var ry: int = y + rise_dir
	if ry >= 0 and ry < size_y and randf() < 0.65:
		var dx: int = randi_range(-1, 1)
		var dz: int = randi_range(-1, 1)
		var nx: int = x + dx
		var nz: int = z + dz
		if _in_bounds(nx, ry, nz):
			var ni: int = _idx(nx, ry, nz)
			if grid[ni] == Elements.EMPTY:
				_move_cell(i, ni, ry)


func _step_smoke(x: int, y: int, z: int, i: int) -> void:
	if life[i] <= 1:
		grid[i] = Elements.EMPTY
		life[i] = 0
		temp[i] = Elements.AMBIENT_TEMP
		_dirty = true
		return
	life[i] -= 1

	var rise_dir: int = 1 if gravity_dir <= 0 else -1
	var ry: int = y + rise_dir
	if ry >= 0 and ry < size_y:
		var dx: int = randi_range(-1, 1)
		var dz: int = randi_range(-1, 1)
		var nx: int = x + dx
		var nz: int = z + dz
		if _in_bounds(nx, ry, nz):
			var ni: int = _idx(nx, ry, nz)
			if grid[ni] == Elements.EMPTY:
				_move_cell(i, ni, ry)
				return
		var up_i: int = _idx(x, ry, z)
		if grid[up_i] == Elements.EMPTY:
			_move_cell(i, up_i, ry)
			return

	var dir: Vector2i = HORIZONTAL_DIRS[randi() % HORIZONTAL_DIRS.size()]
	var sx: int = x + dir.x
	var sz: int = z + dir.y
	if _in_bounds(sx, y, sz):
		var si: int = _idx(sx, y, sz)
		if grid[si] == Elements.EMPTY:
			_move_cell(i, si, y)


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
		var layer_has_voxel: bool = false
		for z in range(size_z):
			var pz: float = float(z) + 0.5
			for x in range(size_x):
				var mat: int = grid[idx]
				if mat != Elements.EMPTY:
					layer_has_voxel = true
					total_voxels += 1
					if visible_y:
						var xf := Transform3D(Basis.IDENTITY, Vector3(float(x) + 0.5, py, pz))
						if thermal_view:
							_emissive_mm.set_instance_transform(emissive_count, xf)
							_emissive_mm.set_instance_color(emissive_count, Elements.get_thermal_color(temp[idx]))
							emissive_count += 1
						else:
							var aux: int = aux_data[idx]
							var t: float = temp[idx]
							var col: Color = Elements.get_color(mat, color_seed[idx], aux, t)
							if Elements.is_translucent(mat):
								_glass_mm.set_instance_transform(glass_count, xf)
								_glass_mm.set_instance_color(glass_count, col)
								glass_count += 1
							elif Elements.is_emissive(mat, aux, t):
								_emissive_mm.set_instance_transform(emissive_count, xf)
								_emissive_mm.set_instance_color(emissive_count, col)
								emissive_count += 1
								if mat != Elements.VOID:
									glow_pos_sum += xf.origin
									glow_col_sum += Vector3(col.r, col.g, col.b)
									glow_samples += 1
							else:
								_opaque_mm.set_instance_transform(opaque_count, xf)
								_opaque_mm.set_instance_color(opaque_count, col)
								opaque_count += 1
				idx += 1
		_layer_active[y] = 1 if layer_has_voxel else 0

	_opaque_mm.visible_instance_count = opaque_count
	_emissive_mm.visible_instance_count = emissive_count
	_glass_mm.visible_instance_count = glass_count

	if _glow_light != null:
		if glow_samples > 0 and not thermal_view:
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
