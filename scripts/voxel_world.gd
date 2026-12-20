class_name VoxelWorld
extends Node3D

## Motor de simulación celular 3D v0.6 ("Ultimate Edition") para "xtoxicojr powder project".
## Incluye: 40 elementos + Borrar, Clima y Desastres, Fuegos Artificiales/Hormigas/Virus,
## Bloques Musicales/Temporizador/Puerta NOT/Cañón, Estilos Visuales + Estrellas 3D y Estampas.

signal stats_changed(voxel_count: int)
signal element_changed(element_id: int)
signal brush_size_changed(radius: int)
signal brush_shape_changed(shape: int)
signal brush_overwrite_changed(overwrite: bool)
signal tool_mode_changed(tool_mode: int)
signal paused_changed(is_paused: bool)
signal reactions_enabled_changed(enabled: bool)
signal sim_speed_changed(speed: float)
signal gravity_changed(grav_dir: int)
signal weather_changed(weather: int)
signal visual_style_changed(style: int)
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
signal new_particle_discovered(serial_z: int)
signal custom_elements_changed()
signal anti_paint_mode_changed(enabled: bool)
signal codex_updated(discovered: Dictionary)
signal reaction_discovered(title: String, formula: String)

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

const WEATHER_NONE: int = 0
const WEATHER_RAIN: int = 1
const WEATHER_SNOW: int = 2
const WEATHER_STORM: int = 3
const WEATHER_ACID: int = 4
const WEATHER_METEOR: int = 5

const STYLE_CUBES: int = 0
const STYLE_BLOCKS: int = 1
const STYLE_SPHERES: int = 2

const MAX_UNDO_STEPS: int = 12

const MAP_PRESETS: Array[Dictionary] = [
	{"id": "compact", "name": "Compacto (24×24×24)", "size": Vector3i(24, 24, 24)},
	{"id": "normal", "name": "Normal (32×32×32)", "size": Vector3i(32, 32, 32)},
	{"id": "large", "name": "Grande (44×44×44)", "size": Vector3i(44, 44, 44)},
	{"id": "huge", "name": "Enorme (56×40×56)", "size": Vector3i(56, 40, 56)},
]

const DESKTOP_EXTRA_PRESETS: Array[Dictionary] = [
	{"id": "mega", "name": "Mega (64×64×64)", "size": Vector3i(64, 64, 64)},
	{"id": "ultra", "name": "Ultra (80×64×80)", "size": Vector3i(80, 64, 80)},
	{"id": "titan", "name": "Titán (96×64×96)", "size": Vector3i(96, 64, 96)},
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
var matter_flags: PackedByteArray = PackedByteArray() # 0=normal, 1=antimateria
var _updated: PackedByteArray = PackedByteArray()
var _layer_active: PackedByteArray = PackedByteArray()

var _snapshot_grid: PackedByteArray = PackedByteArray()
var _snapshot_seed: PackedByteArray = PackedByteArray()
var _snapshot_life: PackedByteArray = PackedByteArray()
var _snapshot_aux: PackedByteArray = PackedByteArray()
var _snapshot_temp: PackedFloat32Array = PackedFloat32Array()
var _snapshot_anti: PackedByteArray = PackedByteArray()

var _undo_stack: Array[Dictionary] = []
var _stroke_active: bool = false

var current_project_name: String = "Bandeja de prueba"
var current_project_id: String = ""
var current_author: String = "xtoxicojr"

var current_element: int = Elements.SAND
var tool_mode: int = TOOL_PAINT
var brush_radius: int = 1
var brush_shape: int = BRUSH_SPHERE
var brush_overwrite: bool = false
var is_paused: bool = false
var reactions_enabled: bool = true
var sim_speed: float = 1.0
var gravity_dir: int = -1
var weather_mode: int = WEATHER_NONE
var visual_style: int = STYLE_CUBES
var paint_mode: int = PAINT_MODE_SURFACE
var drop_height: int = 24
var slice_y: int = 32
var night_mode: bool = false
var thermal_view: bool = false
var cursor_locked: bool = false
var touch_block_paint: bool = false
var anti_paint_mode: bool = false
var has_unsaved_changes: bool = false
var codex_discovered: Dictionary = {}
var _collected_chem: Dictionary = {}
var _chem_seen_times: PackedFloat32Array = PackedFloat32Array()
var _chem_scan_timer: float = 0.0
var _autosave_timer: float = 0.0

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
var _bh_stomach: PackedInt32Array = PackedInt32Array()
var _custom_native_cache: Dictionary = {}
var _custom_native_dirty: bool = true

var _opaque_mm: MultiMesh
var _emissive_mm: MultiMesh
var _glass_mm: MultiMesh
var _opaque_mat: StandardMaterial3D
var _emissive_mat: StandardMaterial3D
var _glass_mat: StandardMaterial3D
var _starfield_mmi: MultiMeshInstance3D
var _tank_visuals_root: Node3D
var _glow_light: OmniLight3D
var _cursor_mesh: MeshInstance3D
var _cursor_material: StandardMaterial3D
var _hover_valid: bool = false
var _hover_cell: Vector3i = Vector3i.ZERO
var _last_hover_sig: String = ""
var _sfx: SoundFX
var _native_accel: Variant = null
var _native_info: Dictionary = {}

const HORIZONTAL_DIRS: Array[Vector2i] = [
	Vector2i(1, 0), Vector2i(-1, 0), Vector2i(0, 1), Vector2i(0, -1),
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
	SettingsManager.ensure_loaded()
	ProfileManager.ensure_loaded()
	CustomElements.ensure_loaded()
	Elements.refresh_custom_luts()
	_bh_stomach.resize(256)
	_bh_stomach.fill(0)
	_chem_seen_times.resize(119)
	_chem_seen_times.fill(-1000.0)
	_custom_native_dirty = true
	current_author = ProfileManager.get_active_name()
	if not OS.has_feature("web") and ClassDB.class_exists(&"NativeVoxelAccel"):
		_native_accel = ClassDB.instantiate(&"NativeVoxelAccel")
		if _native_accel != null:
			_native_info = _native_accel.call("get_info")

	_sfx = SoundFX.new()
	_sfx.name = "SoundFX"
	add_child(_sfx)

	mission_progress = Missions.load_progress()
	codex_discovered = ReactionsCodex.load_discovered()
	_load_collected_chem()

	_setup_multimeshes()
	_setup_starfield()
	_setup_cursor()
	_setup_dynamic_light()
	_allocate_world(size_x, size_y, size_z)
	apply_settings()
	load_template("demo")
	has_unsaved_changes = false
	_rebuild_multimesh()
	missions_updated.emit(mission_progress)
	codex_updated.emit(codex_discovered)


func apply_settings() -> void:
	SettingsManager.ensure_loaded()
	if _sfx != null:
		_sfx.enabled = bool(SettingsManager.get_val("sound_enabled", true))
		_sfx.set_master_volume(float(SettingsManager.get_val("master_volume", 0.85)))
		sound_enabled_changed.emit(_sfx.enabled)
	set_sim_speed(float(SettingsManager.get_val("default_sim_speed", 1.0)))
	_apply_lighting_mode()


func reload_for_active_profile() -> void:
	current_author = ProfileManager.get_active_name()
	mission_progress = Missions.load_progress()
	codex_discovered = ReactionsCodex.load_discovered()
	_load_collected_chem()
	_chem_seen_times.fill(-1000.0)
	notify_custom_elements_updated()
	missions_updated.emit(mission_progress)
	codex_updated.emit(codex_discovered)


func _load_collected_chem() -> void:
	_collected_chem.clear()
	var path: String = ProfileManager.get_profile_file("chem_collection")
	if FileAccess.file_exists(path):
		var f := FileAccess.open(path, FileAccess.READ)
		if f != null:
			var parsed: Variant = JSON.parse_string(f.get_as_text())
			f.close()
			if parsed is Dictionary:
				_collected_chem = parsed


func _save_collected_chem() -> void:
	var path: String = ProfileManager.get_profile_file("chem_collection")
	var f := FileAccess.open(path, FileAccess.WRITE)
	if f != null:
		f.store_string(JSON.stringify(_collected_chem))
		f.close()


func record_codex(reaction_id: String) -> void:
	if codex_discovered.has(reaction_id):
		return
	var def: Dictionary = ReactionsCodex.get_definition(reaction_id)
	if def.is_empty():
		return
	codex_discovered[reaction_id] = true
	ReactionsCodex.save_discovered(codex_discovered)
	codex_updated.emit(codex_discovered)
	reaction_discovered.emit(str(def["title"]), str(def["formula"]))


func set_anti_paint_mode(enabled: bool) -> void:
	anti_paint_mode = enabled
	anti_paint_mode_changed.emit(anti_paint_mode)


func _scan_chem_collection() -> void:
	var now_s: float = float(Time.get_ticks_msec()) / 1000.0
	var present: PackedByteArray = PackedByteArray()
	present.resize(119)
	present.fill(0)
	for i in range(grid.size()):
		var m: int = grid[i]
		if m > PeriodicTable.CHEM_BASE and m <= PeriodicTable.CHEM_BASE + PeriodicTable.MAX_Z:
			present[m - PeriodicTable.CHEM_BASE] = 1
	var col_changed: bool = false
	var count_10s: int = 0
	for z in range(1, 119):
		if present[z] != 0:
			_chem_seen_times[z] = now_s
			var zk: String = str(z)
			if not _collected_chem.has(zk):
				_collected_chem[zk] = true
				col_changed = true
		if now_s - _chem_seen_times[z] <= 10.0:
			count_10s += 1
	if col_changed:
		_save_collected_chem()
	var total_col: int = _collected_chem.size()
	if total_col > int(mission_progress.get("all_elements", 0)):
		record_mission("all_elements", total_col - int(mission_progress.get("all_elements", 0)))
	if count_10s > int(mission_progress.get("all_elements_10s", 0)):
		record_mission("all_elements_10s", count_10s - int(mission_progress.get("all_elements_10s", 0)))


func is_native_accel_active() -> bool:
	return _native_accel != null


func get_native_threads() -> int:
	return int(_native_info.get("threads", 1))


func get_map_presets() -> Array[Dictionary]:
	var out: Array[Dictionary] = []
	for mp in MAP_PRESETS:
		out.append(mp)
	if is_native_accel_active():
		for mp in DESKTOP_EXTRA_PRESETS:
			out.append(mp)
	return out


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
			_sfx.play_note(7)
	missions_updated.emit(mission_progress)


func reset_missions() -> void:
	for d in Missions.DEFINITIONS:
		mission_progress[d["id"]] = 0
	Missions.save_progress(mission_progress)
	missions_updated.emit(mission_progress)


func _allocate_world(sx: int, sy: int, sz: int) -> void:
	_bh_stomach.resize(256)
	_bh_stomach.fill(0)
	var max_dim: int = 128 if is_native_accel_active() else 64
	size_x = clampi(sx, 16, max_dim)
	size_y = clampi(sy, 16, max_dim)
	size_z = clampi(sz, 16, max_dim)
	_total_cells = size_x * size_y * size_z
	slice_y = size_y
	drop_height = clampi(int(size_y * 0.75), 0, size_y - 1)

	grid.resize(_total_cells)
	color_seed.resize(_total_cells)
	life.resize(_total_cells)
	aux_data.resize(_total_cells)
	temp.resize(_total_cells)
	matter_flags.resize(_total_cells)
	_updated.resize(_total_cells)
	_layer_active.resize(size_y)

	grid.fill(Elements.EMPTY)
	color_seed.fill(0)
	life.fill(0)
	aux_data.fill(0)
	temp.fill(Elements.AMBIENT_TEMP)
	matter_flags.fill(0)
	_layer_active.fill(0)

	_opaque_mm.visible_instance_count = 0
	_emissive_mm.visible_instance_count = 0
	_glass_mm.visible_instance_count = 0
	if is_native_accel_active():
		# En modo nativo las capacidades crecen bajo demanda con buffer directo (ahorra >100 MB VRAM en mapas 96³)
		_opaque_mm.instance_count = 0
		_emissive_mm.instance_count = 0
		_glass_mm.instance_count = 0
	else:
		_opaque_mm.instance_count = _total_cells
		_emissive_mm.instance_count = _total_cells
		_glass_mm.instance_count = _total_cells

	_rebuild_tank_visuals()
	if _glow_light != null:
		_glow_light.omni_range = float(maxi(size_x, size_z)) * 0.95
		_glow_light.position = get_world_center()
	if _starfield_mmi != null:
		_starfield_mmi.position = get_world_center()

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
	var old_anti: PackedByteArray = matter_flags.duplicate() if keep_contents else PackedByteArray()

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
						matter_flags[ni] = old_anti[oi]
						color_seed[ni] = randi() & 0xFF
		_rebuild_seeds_and_life(false)
		_mark_all_layers_active()

	save_snapshot("")
	_dirty = true
	project_changed.emit(current_project_name, "Tamaño de mapa: %d×%d×%d" % [size_x, size_y, size_z])


func _make_style_mesh(mat: StandardMaterial3D, is_glass: bool = false) -> Mesh:
	if visual_style == STYLE_SPHERES and not is_glass:
		var sph := SphereMesh.new()
		sph.radius = 0.52
		sph.height = 1.04
		sph.radial_segments = 8
		sph.rings = 4
		sph.material = mat
		return sph
	var box := BoxMesh.new()
	var s: float = 1.0 if visual_style == STYLE_BLOCKS else (0.98 if is_glass else 0.96)
	box.size = Vector3(s, s, s)
	box.material = mat
	return box


func _create_mm_layer(layer_name: String, mat: StandardMaterial3D, is_glass: bool = false) -> MultiMesh:
	var mmi := MultiMeshInstance3D.new()
	mmi.name = layer_name
	var mm := MultiMesh.new()
	mm.transform_format = MultiMesh.TRANSFORM_3D
	mm.use_colors = true
	mm.mesh = _make_style_mesh(mat, is_glass)
	mm.instance_count = 1
	mm.visible_instance_count = 0
	mmi.multimesh = mm
	add_child(mmi)
	return mm


func _setup_multimeshes() -> void:
	_opaque_mat = StandardMaterial3D.new()
	_opaque_mat.vertex_color_use_as_albedo = true
	_opaque_mat.roughness = 0.72
	_opaque_mat.metallic = 0.08
	_opaque_mm = _create_mm_layer("OpaqueVoxels", _opaque_mat, false)

	_emissive_mat = StandardMaterial3D.new()
	_emissive_mat.vertex_color_use_as_albedo = true
	_emissive_mat.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	_emissive_mm = _create_mm_layer("EmissiveVoxels", _emissive_mat, false)

	_glass_mat = StandardMaterial3D.new()
	_glass_mat.vertex_color_use_as_albedo = true
	_glass_mat.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	_glass_mat.roughness = 0.12
	_glass_mat.metallic = 0.10
	_glass_mat.depth_draw_mode = BaseMaterial3D.DEPTH_DRAW_OPAQUE_ONLY
	_glass_mm = _create_mm_layer("GlassVoxels", _glass_mat, true)


func set_visual_style(style: int) -> void:
	visual_style = clampi(style, STYLE_CUBES, STYLE_SPHERES)
	if _opaque_mm != null:
		_opaque_mm.mesh = _make_style_mesh(_opaque_mat, false)
	if _emissive_mm != null:
		_emissive_mm.mesh = _make_style_mesh(_emissive_mat, false)
	if _glass_mm != null:
		_glass_mm.mesh = _make_style_mesh(_glass_mat, true)
	visual_style_changed.emit(visual_style)


func _setup_starfield() -> void:
	_starfield_mmi = MultiMeshInstance3D.new()
	_starfield_mmi.name = "NightStarfield"

	var star_box := BoxMesh.new()
	star_box.size = Vector3(0.75, 0.75, 0.75)
	var star_mat := StandardMaterial3D.new()
	star_mat.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	star_mat.vertex_color_use_as_albedo = true
	star_box.material = star_mat

	var mm := MultiMesh.new()
	mm.transform_format = MultiMesh.TRANSFORM_3D
	mm.use_colors = true
	mm.mesh = star_box
	var star_count: int = 320
	mm.instance_count = star_count
	for i in range(star_count):
		var theta: float = randf() * TAU
		var phi: float = acos(randf_range(-0.6, 1.0))
		var dist: float = randf_range(115.0, 170.0)
		var pos := Vector3(sin(phi) * cos(theta), cos(phi), sin(phi) * sin(theta)) * dist
		var sc: float = randf_range(0.55, 1.6)
		mm.set_instance_transform(i, Transform3D(Basis.IDENTITY.scaled(Vector3(sc, sc, sc)), pos))
		var tint: float = randf()
		var col: Color = Color(0.82, 0.90, 1.0) if tint < 0.6 else (Color(1.0, 0.94, 0.75) if tint < 0.88 else Color(0.75, 0.82, 1.0))
		mm.set_instance_color(i, col)

	_starfield_mmi.multimesh = mm
	_starfield_mmi.visible = false
	add_child(_starfield_mmi)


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
# CLIMA Y DESASTRES NATURALES
# ==============================================================================

func set_weather_mode(mode: int) -> void:
	weather_mode = clampi(mode, WEATHER_NONE, WEATHER_METEOR)
	weather_changed.emit(weather_mode)


func trigger_lightning() -> void:
	var lx: int = randi_range(2, size_x - 3)
	var lz: int = randi_range(2, size_z - 3)
	var hit_y: int = 0
	for y in range(size_y - 1, -1, -1):
		var mat: int = grid[_idx(lx, y, lz)]
		if mat != Elements.EMPTY:
			hit_y = y
			if mat == Elements.METAL or mat == Elements.LED:
				aux_data[_idx(lx, y, lz)] = 5
			elif PeriodicTable.is_chem_id(mat) and (PeriodicTable.is_conductive_metal(PeriodicTable.id_to_z(mat)) or PeriodicTable.get_family(PeriodicTable.id_to_z(mat)) == PeriodicTable.FAM_NOBLE):
				aux_data[_idx(lx, y, lz)] = 6
			elif Elements.is_explosive(mat):
				_queue_explosion(Vector3i(lx, y, lz), 4)
			elif Elements.is_flammable(mat):
				set_voxel(lx, y, lz, Elements.FIRE)
			else:
				temp[_idx(lx, y, lz)] = minf(temp[_idx(lx, y, lz)] + 600.0, 2500.0)
			break
		set_voxel(lx, y, lz, Elements.SPARK)
		if randf() < 0.35 and lx + 1 < size_x:
			lx = clampi(lx + randi_range(-1, 1), 1, size_x - 2)
	if hit_y < size_y - 1:
		set_voxel(lx, mini(hit_y + 1, size_y - 1), lz, Elements.FIRE)
	explosion_happened.emit(0.45)
	if _sfx != null:
		_sfx.play("spark")
	_dirty = true


func trigger_meteor() -> void:
	var mx: int = randi_range(3, size_x - 4)
	var mz: int = randi_range(3, size_z - 4)
	var impact_y: int = 1
	for y in range(size_y - 2, 0, -1):
		if grid[_idx(mx, y, mz)] != Elements.EMPTY:
			impact_y = y
			break
	# Estela de fuego arriba + explosión con lava en el impacto
	for y in range(impact_y + 1, mini(size_y - 1, impact_y + 10)):
		if grid[_idx(mx, y, mz)] == Elements.EMPTY:
			set_voxel(mx, y, mz, Elements.FIRE if randf() < 0.6 else Elements.SMOKE)
	_queue_explosion(Vector3i(mx, impact_y, mz), 3)
	# Núcleo fundido del meteorito
	paint_brush(Vector3i(mx, mini(size_y - 2, impact_y + 3), mz), 1, Elements.LAVA, BRUSH_SPHERE, true)
	if _sfx != null:
		_sfx.play("boom")


func _step_weather() -> void:
	if weather_mode == WEATHER_NONE:
		return
	var top_y: int = size_y - 1
	match weather_mode:
		WEATHER_RAIN:
			for _k in range(3):
				var rx: int = randi() % size_x
				var rz: int = randi() % size_z
				if grid[_idx(rx, top_y, rz)] == Elements.EMPTY:
					set_voxel(rx, top_y, rz, Elements.WATER)
		WEATHER_SNOW:
			for _k in range(2):
				var sx: int = randi() % size_x
				var sz: int = randi() % size_z
				if grid[_idx(sx, top_y, sz)] == Elements.EMPTY:
					set_voxel(sx, top_y, sz, Elements.SNOW)
		WEATHER_ACID:
			for _k in range(2):
				var ax: int = randi() % size_x
				var az: int = randi() % size_z
				if grid[_idx(ax, top_y, az)] == Elements.EMPTY:
					set_voxel(ax, top_y, az, Elements.ACID)
		WEATHER_STORM:
			for _k in range(3):
				var rx: int = randi() % size_x
				var rz: int = randi() % size_z
				if grid[_idx(rx, top_y, rz)] == Elements.EMPTY:
					set_voxel(rx, top_y, rz, Elements.WATER)
			if (_tick_counter % 22) == 0:
				trigger_lightning()
		WEATHER_METEOR:
			if (_tick_counter % 28) == 0:
				trigger_meteor()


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
	for c in stamp["cells"]:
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
		Elements.NOTE_BLOCK:
			var note: int = ((aux_data[i] & 7) + 1) % 8
			aux_data[i] = (5 << 3) | note
			_dirty = true
			project_changed.emit(current_project_name, "Nota Musical: %s" % Elements.NOTE_NAMES[note])
			if _sfx != null:
				_sfx.play_note(note)
		Elements.LASER, Elements.CANNON:
			aux_data[i] = (aux_data[i] + 1) % 6
			_dirty = true
			var dir_names: Array[String] = ["+X", "-X", "+Y", "-Y", "+Z", "-Z"]
			var label: String = "Láser" if mat == Elements.LASER else "Cañón"
			project_changed.emit(current_project_name, "%s dirección: %s" % [label, dir_names[aux_data[i]]])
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
		Elements.VOID:
			var cur_lv: int = clampi(aux_data[i], 1, 5)
			aux_data[i] = 1 if cur_lv >= 5 else (cur_lv + 1)
			life[i] = maxi(life[i], 180)
			_dirty = true
			project_changed.emit(current_project_name, "Agujero Negro: Nivel %d (crecimiento manual)" % aux_data[i])
			if _sfx != null:
				_sfx.play("tick")
		Elements.CLONE:
			aux_data[i] = Elements.EMPTY
			_dirty = true
			project_changed.emit(current_project_name, "Clonador: memoria reiniciada")
			if _sfx != null:
				_sfx.play("tick")
		Elements.ANTI_VOID:
			var cur_alv: int = clampi(aux_data[i], 1, 5)
			aux_data[i] = 1 if cur_alv >= 5 else (cur_alv + 1)
			life[i] = maxi(life[i], 180)
			_dirty = true
			project_changed.emit(current_project_name, "Anti-Agujero Negro: Nivel %d" % aux_data[i])
			if _sfx != null:
				_sfx.play("tick")
		Elements.ROTARY_MOTOR:
			aux_data[i] = (aux_data[i] + 1) % 6
			_dirty = true
			var rnames: Array[String] = ["Eje Y ↻", "Eje X ↻", "Eje Z ↻", "Eje Y ↺", "Eje X ↺", "Eje Z ↺"]
			project_changed.emit(current_project_name, "Motor Rotatorio: %s" % rnames[aux_data[i]])
			if _sfx != null:
				_sfx.play("tick")
		Elements.THRUSTER:
			aux_data[i] = (aux_data[i] + 1) % 6
			_dirty = true
			var dnames: Array[String] = ["Empuje +X", "Empuje -X", "Empuje +Y ↑", "Empuje -Y ↓", "Empuje +Z", "Empuje -Z"]
			project_changed.emit(current_project_name, "Propulsor 3D: %s" % dnames[aux_data[i]])
			if _sfx != null:
				_sfx.play("tick")


func _apply_lighting_mode() -> void:
	if _starfield_mmi != null:
		_starfield_mmi.visible = night_mode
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
		var is_desktop: bool = not OS.has_feature("web")
		var bloom_on: bool = bool(SettingsManager.get_val("bloom_enabled", true))
		var bloom_scale: float = float(SettingsManager.get_val("bloom_intensity", 0.55))
		env.ambient_light_energy = 0.22 if night_mode else 0.7
		env.glow_enabled = bloom_on and (night_mode or is_desktop)
		env.glow_intensity = (0.95 if night_mode else 0.45) * clampf(bloom_scale * 1.4, 0.2, 2.0)
		env.glow_bloom = 0.28 if night_mode else 0.14
		env.glow_hdr_threshold = 0.85 if night_mode else 0.95
		if env.sky != null and env.sky.sky_material is ProceduralSkyMaterial:
			var sky_mat: ProceduralSkyMaterial = env.sky.sky_material
			if night_mode:
				sky_mat.sky_top_color = Color(0.01, 0.015, 0.04, 1.0)
				sky_mat.sky_horizon_color = Color(0.03, 0.04, 0.09, 1.0)
				sky_mat.ground_bottom_color = Color(0.01, 0.01, 0.02, 1.0)
				sky_mat.ground_horizon_color = Color(0.02, 0.03, 0.06, 1.0)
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
# DESHACER Y CREACIONES
# ==============================================================================

func push_undo() -> void:
	has_unsaved_changes = true
	_undo_stack.append({
		"grid": grid.duplicate(),
		"seed": color_seed.duplicate(),
		"life": life.duplicate(),
		"aux": aux_data.duplicate(),
		"temp": temp.duplicate(),
		"anti": matter_flags.duplicate(),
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
	if state.has("anti") and state["anti"].size() == _total_cells:
		matter_flags = state["anti"]
	else:
		matter_flags.fill(0)
	_pending_explosions.clear()
	_mark_all_layers_active()
	_dirty = true
	project_changed.emit(current_project_name, "Deshacer aplicado")


func save_snapshot(status_msg: String = "Punto de reinicio guardado") -> void:
	_snapshot_grid = grid.duplicate()
	_snapshot_seed = color_seed.duplicate()
	_snapshot_life = life.duplicate()
	_snapshot_aux = aux_data.duplicate()
	_snapshot_temp = temp.duplicate()
	_snapshot_anti = matter_flags.duplicate()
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
	if _snapshot_anti.size() == _total_cells:
		matter_flags = _snapshot_anti.duplicate()
	else:
		matter_flags.fill(0)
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
	var loaded_anti: PackedByteArray = res.get("anti", PackedByteArray())
	if loaded_grid.size() != _total_cells:
		project_changed.emit(current_project_name, "Tamaño de rejilla incompatible")
		return false

	push_undo()
	grid = loaded_grid
	aux_data = loaded_aux
	if loaded_anti.size() == _total_cells:
		matter_flags = loaded_anti
	else:
		matter_flags.fill(0)
	if loaded_temp.size() == _total_cells:
		temp = loaded_temp
		_rebuild_seeds_and_life(false)
	else:
		_rebuild_seeds_and_life(true)

	_pending_explosions.clear()
	_mark_all_layers_active()
	current_project_name = res["name"]
	current_project_id = res["id"]
	if res.has("author") and not str(res["author"]).is_empty():
		current_author = str(res["author"])
	save_snapshot("")
	has_unsaved_changes = false
	_dirty = true
	project_changed.emit(current_project_name, "Cargado: %s (%d×%d×%d)" % [current_project_name, size_x, size_y, size_z])
	return true


func save_creation_as(display_name: String, thumbnail_b64: String = "", author_name: String = "") -> Dictionary:
	var use_author: String = author_name.strip_edges() if not author_name.strip_edges().is_empty() else current_author
	current_author = use_author
	var res: Dictionary = SaveManager.save_creation(display_name, self, thumbnail_b64, use_author)
	if res.get("ok", false):
		current_project_name = res["name"]
		current_project_id = res["id"]
		has_unsaved_changes = false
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
	set_weather_mode(WEATHER_NONE)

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
		"music_machine":
			current_project_name = "Máquina Musical RGB"
			_build_template_music_machine()
		"disaster_fort":
			current_project_name = "Fortaleza vs Desastres"
			_build_template_disaster_fort()
		"chem_lab":
			current_project_name = "Lab Químico (118)"
			_build_template_chem_lab()
		"ice_garden":
			current_project_name = "Jardín helado"
			_build_template_ice_garden()
		"universe_star":
			current_project_name = "Estrella + Planeta 360°"
			_build_template_universe_star()
		"tokamak_motor":
			current_project_name = "Tokamak + Motor 3D"
			_build_template_tokamak_motor()
		"antimatter_lab":
			current_project_name = "Lab Antimateria CERN"
			_build_template_antimatter_lab()
		_:
			current_project_name = "Nueva caja vacía"

	_mark_all_layers_active()
	save_snapshot("")
	has_unsaved_changes = false
	_dirty = true
	project_changed.emit(current_project_name, "Plantilla lista: %s" % current_project_name)


func _rebuild_seeds_and_life(reset_temps: bool = true) -> void:
	for i in range(_total_cells):
		var mat: int = grid[i]
		color_seed[i] = randi() & 0xFF
		if reset_temps:
			temp[i] = Elements.get_default_temp(mat)
		if mat == Elements.FIRE: life[i] = randi_range(12, 30)
		elif mat == Elements.SMOKE: life[i] = randi_range(24, 58)
		elif mat == Elements.SPARK: life[i] = randi_range(6, 14)
		elif mat == Elements.NITROGEN: life[i] = randi_range(55, 130)
		elif mat == Elements.NEUTRON: life[i] = randi_range(24, 48)
		elif mat == Elements.PHOTON: life[i] = 36
		elif mat == Elements.FIREWORK: life[i] = randi_range(14, 24)
		else: life[i] = 0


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
					if is_corner or y <= 3: set_voxel(x, y, z, Elements.STONE)
					elif y <= 7: set_voxel(x, y, z, Elements.WOOD)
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
				if wall: set_voxel(x, y, z, Elements.GLASS)
				elif y <= 14: set_voxel(x, y, z, Elements.ACID)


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
	for x in range(cx - 7, cx + 8):
		for z in range(cz - 7, cz + 8):
			set_voxel(x, 0, z, Elements.GRAPHITE)
	for y in range(1, 13):
		for x in range(cx - 5, cx + 6):
			for z in range(cz - 5, cz + 6):
				var wall: bool = (x == cx - 5 or x == cx + 5 or z == cz - 5 or z == cz + 5)
				if wall: set_voxel(x, y, z, Elements.GLASS)
				elif y <= 9: set_voxel(x, y, z, Elements.WATER)
	for y in range(2, 8):
		set_voxel(cx - 2, y, cz, Elements.PLUTONIUM)
		set_voxel(cx + 2, y, cz, Elements.PLUTONIUM)
		set_voxel(cx, y, cz - 2, Elements.PLUTONIUM)
		set_voxel(cx, y, cz + 2, Elements.PLUTONIUM)
	for y in range(1, 12):
		set_voxel(cx, y, cz, Elements.GRAPHITE)


func _build_template_laser_electronics() -> void:
	var cx: int = size_x / 2
	var cz: int = size_z / 2
	for x in range(3, size_x - 3):
		for z in range(3, size_z - 3):
			set_voxel(x, 0, z, Elements.STONE)
	var lx: int = maxi(4, cx - 9)
	var mx: int = mini(size_x - 6, cx + 6)
	var tz: int = mini(size_z - 5, cz + 8)
	set_voxel(lx, 3, cz - 4, Elements.LASER, 0)
	set_voxel(mx, 3, cz - 4, Elements.MIRROR, 0)
	for dy in range(1, 5):
		for dx in range(-1, 2):
			set_voxel(mx + dx, dy, tz, Elements.SAND)
	var ex: int = maxi(5, cx - 7)
	set_voxel(ex, 1, cz + 5, Elements.BATTERY)
	set_voxel(ex + 1, 1, cz + 5, Elements.SWITCH, 1)
	for x in range(ex + 2, ex + 8):
		set_voxel(x, 1, cz + 5, Elements.METAL)
	for y in range(1, 7):
		set_voxel(ex + 8, y, cz + 5, Elements.LED)
		set_voxel(ex + 9, y, cz + 5, Elements.LED)


func _build_template_music_machine() -> void:
	var cz: int = size_z / 2
	for x in range(2, size_x - 2):
		for z in range(cz - 4, cz + 5):
			set_voxel(x, 0, z, Elements.STONE)
	# Secuenciador musical: NOT_GATE (reloj) -> Switch -> cadena de DELAY + NOTE_BLOCK (Do..Do+) + LEDs!
	set_voxel(3, 1, cz, Elements.NOT_GATE, 0)
	set_voxel(4, 1, cz, Elements.SWITCH, 1)
	var x_pos: int = 5
	for note in range(8):
		if x_pos + 2 >= size_x - 2:
			break
		set_voxel(x_pos, 1, cz, Elements.DELAY, 0)
		set_voxel(x_pos + 1, 1, cz, Elements.METAL, 0)
		set_voxel(x_pos + 1, 2, cz, Elements.NOTE_BLOCK, note)
		set_voxel(x_pos + 1, 3, cz, Elements.LED, 0)
		set_voxel(x_pos + 1, 4, cz, Elements.LED, 0)
		x_pos += 2
	# Cañón de fuegos artificiales al final de la melodía!
	if x_pos < size_x - 2:
		set_voxel(x_pos, 1, cz, Elements.CANNON, 2) # Dispara hacia arriba (+Y)!


func _build_template_disaster_fort() -> void:
	var cx: int = size_x / 2
	var cz: int = size_z / 2
	for x in range(2, size_x - 2):
		for z in range(2, size_z - 2):
			set_voxel(x, 0, z, Elements.STONE)
			if abs(x - cx) > 6 or abs(z - cz) > 6:
				set_voxel(x, 1, z, Elements.SAND)
	# Refugio blindado de Grafito + cúpula de Vidrio
	for y in range(1, 8):
		for x in range(cx - 5, cx + 6):
			for z in range(cz - 5, cz + 6):
				var wall: bool = (x == cx - 5 or x == cx + 5 or z == cz - 5 or z == cz + 5)
				if wall:
					set_voxel(x, y, z, Elements.GRAPHITE if y <= 4 else Elements.GLASS)
	for x in range(cx - 5, cx + 6):
		for z in range(cz - 5, cz + 6):
			set_voxel(x, 8, z, Elements.GLASS)
	# Cañón antiaéreo en la azotea con interruptor
	set_voxel(cx, 9, cz, Elements.CANNON, 2)
	set_voxel(cx + 1, 9, cz, Elements.SWITCH, 0)
	set_voxel(cx + 2, 9, cz, Elements.BATTERY)
	# Plantas y Hormigas 3D alrededor
	for k in range(6):
		var px: int = clampi(cx - 9 + k * 3, 3, size_x - 4)
		set_voxel(px, 2, cz + 8, Elements.PLANT)
		set_voxel(px, 3, cz + 8, Elements.PLANT)
		set_voxel(px, 2, cz - 8, Elements.ANT)


func _build_template_chem_lab() -> void:
	var cx: int = size_x / 2
	var cz: int = size_z / 2
	for x in range(3, size_x - 3):
		for z in range(3, size_z - 3):
			set_voxel(x, 0, z, Elements.STONE)

	# 1. Izquierda: Tanque de Agua con Sodio (Na-11) listo arriba
	var sx: int = maxi(6, cx - 8)
	for y in range(1, 7):
		for dx in range(-2, 3):
			for dz in range(-2, 3):
				if abs(dx) == 2 or abs(dz) == 2:
					set_voxel(sx + dx, y, cz + dz, Elements.GLASS)
				elif y <= 4:
					set_voxel(sx + dx, y, cz + dz, Elements.WATER)
	# Tapa de piedra con Sodio encima (borra la tapa para ver Sodio + Agua!)
	for dx in range(-1, 2):
		for dz in range(-1, 2):
			set_voxel(sx + dx, 6, cz + dz, Elements.STONE)
	set_voxel(sx, 7, cz, PeriodicTable.z_to_id(11)) # Na-11 Sodio
	set_voxel(sx, 8, cz, PeriodicTable.z_to_id(11))

	# 2. Centro: Reactor de Uranio (U-92) con barras de Carbono (C-6)
	for y in range(1, 7):
		for dx in range(-2, 3):
			for dz in range(-2, 3):
				if abs(dx) == 2 or abs(dz) == 2:
					set_voxel(cx + dx, y, cz + dz, Elements.GLASS)
	for y in range(1, 5):
		set_voxel(cx - 1, y, cz, PeriodicTable.z_to_id(92)) # U-92 Uranio
		set_voxel(cx + 1, y, cz, PeriodicTable.z_to_id(92))
		set_voxel(cx, y, cz, PeriodicTable.z_to_id(6)) # C-6 Carbono moderador

	# 3. Derecha: Tubo de Neón (Ne-10) electrificado + piscina de Mercurio (Hg-80) + Oro (Au-79)
	var rx: int = mini(size_x - 6, cx + 8)
	set_voxel(rx, 1, cz - 3, Elements.BATTERY)
	set_voxel(rx, 2, cz - 3, Elements.SWITCH, 1)
	for y in range(3, 10):
		set_voxel(rx, y, cz - 3, PeriodicTable.z_to_id(10)) # Ne-10 Neón!
		for off in HORIZONTAL_DIRS:
			set_voxel(rx + off.x, y, cz - 3 + off.y, Elements.GLASS)
	set_voxel(rx, 10, cz - 3, Elements.GLASS) # Tapa del tubo de Neón para retener el gas!
	# Piscina de Mercurio (Hg-80) con lingote de Oro (Au-79)
	for dx in range(-2, 3):
		for dz in range(1, 6):
			if abs(dx) == 2 or dz == 1 or dz == 5:
				set_voxel(rx + dx, 1, cz + dz, Elements.STONE)
				set_voxel(rx + dx, 2, cz + dz, Elements.STONE)
			else:
				set_voxel(rx + dx, 1, cz + dz, PeriodicTable.z_to_id(80)) # Hg-80 Mercurio
	set_voxel(rx, 3, cz + 3, PeriodicTable.z_to_id(79)) # Au-79 Oro


func _build_template_ice_garden() -> void:
	var cx: int = size_x / 2
	var cz: int = size_z / 2
	for x in range(4, size_x - 4):
		for z in range(4, size_z - 4):
			set_voxel(x, 0, z, Elements.STONE)
			if x < cx: set_voxel(x, 1, z, Elements.SAND)
			else:
				set_voxel(x, 1, z, Elements.WATER)
				set_voxel(x, 2, z, Elements.WATER)
	for z in range(8, size_z - 8, 3):
		set_voxel(cx - 1, 2, z, Elements.PLANT)
		set_voxel(cx - 1, 3, z, Elements.PLANT)
	paint_brush(Vector3i(cx + 4, 11, cz), 3, Elements.ICE, BRUSH_SPHERE, false)
	paint_brush(Vector3i(cx - 4, 13, cz - 3), 2, Elements.ICE, BRUSH_SPHERE, false)


func _build_template_universe_star() -> void:
	set_gravity_dir(0)
	set_night_mode(true)
	var cx: int = size_x / 2
	var cy: int = size_y / 2
	var cz: int = size_z / 2
	# Estrella 3D rodeada de Hidrógeno (H-1) a la izquierda
	var sx: int = maxi(6, cx - 7)
	set_voxel(sx, cy, cz, Elements.STAR_CORE, 1)
	paint_brush(Vector3i(sx, cy, cz), 3, PeriodicTable.z_to_id(1), BRUSH_HOLLOW, false)
	# Mini-Planeta 360° con corteza de arena y océano de agua a la derecha
	var px: int = mini(size_x - 7, cx + 7)
	set_voxel(px, cy, cz, Elements.PLANET_CORE, 0)
	paint_brush(Vector3i(px, cy, cz), 2, Elements.SAND, BRUSH_HOLLOW, false)
	paint_brush(Vector3i(px, cy, cz), 3, Elements.WATER, BRUSH_HOLLOW, false)


func _build_template_tokamak_motor() -> void:
	set_gravity_dir(0)
	var cx: int = size_x / 2
	var cy: int = size_y / 2
	var cz: int = size_z / 2
	# Izquierda: Anillo Tokamak de Imanes + Metal con Plasma ionizado en el centro
	var tx: int = maxi(7, cx - 7)
	for a in range(8):
		var ang: float = float(a) * TAU / 8.0
		var mx: int = tx + int(round(cos(ang) * 4.0))
		var mz: int = cz + int(round(sin(ang) * 4.0))
		set_voxel(mx, cy, mz, Elements.MAGNET, 1) # Repeler hacia el centro!
		set_voxel(mx, cy + 1, mz, Elements.METAL)
		set_voxel(mx, cy + 2, mz, Elements.LED)
	paint_brush(Vector3i(tx, cy, cz), 1, Elements.PLASMA, BRUSH_SPHERE, false)
	# Derecha: Motor Rotatorio 3D con aspas de Metal/Madera + Batería
	var rx: int = mini(size_x - 7, cx + 7)
	set_voxel(rx, cy - 1, cz, Elements.BATTERY)
	set_voxel(rx, cy, cz, Elements.ROTARY_MOTOR, 0) # Eje Y
	for d in range(1, 5):
		set_voxel(rx + d, cy, cz, Elements.WOOD)
		set_voxel(rx - d, cy, cz, Elements.WOOD)
		set_voxel(rx, cy, cz + d, Elements.METAL)
		set_voxel(rx, cy, cz - d, Elements.METAL)


func _build_template_antimatter_lab() -> void:
	set_gravity_dir(0)
	set_night_mode(true)
	var cx: int = size_x / 2
	var cy: int = size_y / 2
	var cz: int = size_z / 2
	# Izquierda: Anti-Agujero Negro alimentado por Clonador de Hidrógeno
	var ax: int = maxi(7, cx - 7)
	set_voxel(ax, cy, cz, Elements.ANTI_VOID, 1)
	set_voxel(ax - 4, cy, cz, Elements.CLONE, PeriodicTable.z_to_id(1))
	# Derecha: Botella magnética CERN conteniendo Anti-Oro y Anti-Hierro
	var bx: int = mini(size_x - 7, cx + 7)
	for off in [Vector3i(3,0,0), Vector3i(-3,0,0), Vector3i(0,3,0), Vector3i(0,-3,0), Vector3i(0,0,3), Vector3i(0,0,-3)]:
		set_voxel(bx + off.x, cy + off.y, cz + off.z, Elements.MAGNET, 1)
	set_voxel(bx, cy, cz, PeriodicTable.z_to_id(79), 0, true)
	set_voxel(bx + 1, cy, cz, PeriodicTable.z_to_id(26), 0, true)
	set_voxel(bx - 1, cy, cz, PeriodicTable.z_to_id(1), 0, true)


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

		_chem_scan_timer += delta
		if _chem_scan_timer >= 0.4:
			_chem_scan_timer = 0.0
			_scan_chem_collection()

		if bool(SettingsManager.get_val("autosave_enabled", true)) and has_unsaved_changes and DisplayServer.get_name() != "headless":
			_autosave_timer += delta
			if _autosave_timer >= 90.0:
				_autosave_timer = 0.0
				SaveManager.save_autosave(self)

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
			KEY_F3: toggle_reactions()
			KEY_BRACKETLEFT: set_brush_radius(brush_radius - 1)
			KEY_BRACKETRIGHT: set_brush_radius(brush_radius + 1)
			KEY_M: toggle_paint_mode()
			KEY_F: cycle_brush_shape()
			KEY_L: toggle_night_mode()
			KEY_Q: set_drop_height(drop_height - 2)
			KEY_E: set_drop_height(drop_height + 2)


func set_element(element_id: int) -> void:
	if not Elements.is_valid_id(element_id):
		return
	current_element = element_id
	if tool_mode != TOOL_PAINT:
		set_tool_mode(TOOL_PAINT)
	element_changed.emit(current_element)


func toggle_reactions() -> void:
	set_reactions_enabled(not reactions_enabled)


func set_reactions_enabled(enabled: bool) -> void:
	reactions_enabled = enabled
	reactions_enabled_changed.emit(reactions_enabled)
	project_changed.emit(
		current_project_name,
		"Reacciones elementales: %s [F3]" % ("ACTIVADAS" if reactions_enabled else "BLOQUEADAS (seguro)")
	)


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
		project_changed.emit(current_project_name, "Cursor bloqueado en (%d, %d, %d) [Y]" % [_hover_cell.x, _hover_cell.y, _hover_cell.z])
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
	matter_flags.fill(0)
	_layer_active.fill(0)
	_pending_explosions.clear()
	if _bh_stomach.size() == 256:
		_bh_stomach.fill(0)
	_dirty = true


func _mark_layer_near(y: int) -> void:
	if y >= 0 and y < size_y: _layer_active[y] = 1
	if y - 1 >= 0: _layer_active[y - 1] = 1
	if y + 1 < size_y: _layer_active[y + 1] = 1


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


func set_voxel(x: int, y: int, z: int, element_id: int, aux_val: int = -1, is_anti: bool = false) -> void:
	if not _in_bounds(x, y, z):
		return
	var i: int = _idx(x, y, z)
	grid[i] = element_id
	color_seed[i] = randi() & 0xFF
	matter_flags[i] = 1 if (is_anti and element_id != Elements.EMPTY and not Elements.is_blackhole_part(element_id)) else 0
	if aux_val >= 0:
		aux_data[i] = aux_val
	elif element_id == Elements.SWITCH:
		aux_data[i] = 1
	elif element_id == Elements.NEUTRON:
		aux_data[i] = randi() % 6
	elif element_id == Elements.ANT:
		aux_data[i] = randi() % 4
	elif element_id == Elements.NOTE_BLOCK:
		aux_data[i] = randi() % 8
	elif element_id == Elements.VOID or element_id == Elements.ANTI_VOID:
		aux_data[i] = 1
	elif element_id == Elements.THRUSTER:
		aux_data[i] = 2 # Empuja hacia +Y por defecto
	else:
		aux_data[i] = 0
	temp[i] = Elements.get_default_temp(element_id)
	if element_id == Elements.FIRE: life[i] = randi_range(16, 36)
	elif element_id == Elements.SMOKE: life[i] = randi_range(26, 56)
	elif element_id == Elements.SPARK: life[i] = randi_range(8, 16)
	elif element_id == Elements.NITROGEN: life[i] = randi_range(65, 135)
	elif element_id == Elements.NEUTRON: life[i] = randi_range(36, 72)
	elif element_id == Elements.PHOTON: life[i] = 48
	elif element_id == Elements.FIREWORK: life[i] = randi_range(14, 24)
	elif element_id == Elements.VOID or element_id == Elements.ANTI_VOID: life[i] = 180
	elif element_id == Elements.STAR_CORE: life[i] = 220
	elif element_id == Elements.PLASMA: life[i] = randi_range(40, 85)
	elif element_id == Elements.EVENT_HORIZON: life[i] = 6
	else:
		life[i] = 0
	if element_id != Elements.EMPTY:
		_mark_layer_near(y)
	_dirty = true


func _swap_cells(i1: int, i2: int) -> void:
	var tmp_g: int = grid[i1]; grid[i1] = grid[i2]; grid[i2] = tmp_g
	var tmp_c: int = color_seed[i1]; color_seed[i1] = color_seed[i2]; color_seed[i2] = tmp_c
	var tmp_l: int = life[i1]; life[i1] = life[i2]; life[i2] = tmp_l
	var tmp_a: int = aux_data[i1]; aux_data[i1] = aux_data[i2]; aux_data[i2] = tmp_a
	var tmp_t: float = temp[i1]; temp[i1] = temp[i2]; temp[i2] = tmp_t
	var tmp_f: int = matter_flags[i1]; matter_flags[i1] = matter_flags[i2]; matter_flags[i2] = tmp_f
	_updated[i1] = 1
	_updated[i2] = 1
	_dirty = true


func _move_cell(from_i: int, to_i: int, to_y: int = -1) -> void:
	grid[to_i] = grid[from_i]
	color_seed[to_i] = color_seed[from_i]
	life[to_i] = life[from_i]
	aux_data[to_i] = aux_data[from_i]
	temp[to_i] = temp[from_i]
	matter_flags[to_i] = matter_flags[from_i]
	grid[from_i] = Elements.EMPTY
	color_seed[from_i] = 0
	life[from_i] = 0
	aux_data[from_i] = 0
	temp[from_i] = Elements.AMBIENT_TEMP
	matter_flags[from_i] = 0
	_updated[to_i] = 1
	if to_y >= 0: _mark_layer_near(to_y)
	_dirty = true


func _brush_includes(dx: int, dy: int, dz: int, radius: int, shape: int) -> bool:
	if radius == 0:
		return dx == 0 and dy == 0 and dz == 0
	var r_sq: int = radius * radius
	match shape:
		BRUSH_SPHERE: return dx * dx + dy * dy + dz * dz <= r_sq
		BRUSH_CUBE: return true
		BRUSH_HOLLOW:
			var d_sq: int = dx * dx + dy * dy + dz * dz
			var inner_r: int = maxi(0, radius - 1)
			return d_sq <= r_sq and d_sq >= inner_r * inner_r
		BRUSH_CYLINDER: return dx * dx + dz * dz <= r_sq
		BRUSH_SPRAY: return (dx * dx + dy * dy + dz * dz <= r_sq) and randf() < 0.22
	return true


func paint_brush(center: Vector3i, radius: int, element_id: int, shape: int = -1, allow_overwrite: bool = false) -> void:
	var use_shape: int = brush_shape if shape == -1 else shape
	var painted_any: bool = false
	var default_aux: int = -1
	if element_id == Elements.GPUMP: default_aux = clampi(prop_aux, 0, 3)
	elif element_id == Elements.MAGNET: default_aux = clampi(prop_aux, 0, 1)
	elif element_id == Elements.VOID or element_id == Elements.ANTI_VOID: default_aux = clampi(maxi(1, prop_aux), 1, 5)
	elif element_id == Elements.SWITCH: default_aux = 1
	elif element_id == Elements.LASER or element_id == Elements.CANNON or element_id == Elements.ROTARY_MOTOR: default_aux = clampi(prop_aux, 0, 5)
	elif element_id == Elements.THRUSTER: default_aux = 2 if prop_aux == 0 else clampi(prop_aux, 0, 5)
	elif element_id == Elements.MIRROR: default_aux = clampi(prop_aux, 0, 2)
	elif element_id == Elements.NOTE_BLOCK: default_aux = clampi(center.y + prop_aux, 0, 7) % 8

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
				if element_id == Elements.SPARK:
					var cur_m: int = grid[i]
					if cur_m == Elements.METAL or cur_m == Elements.LED:
						aux_data[i] = 6 if cur_m == Elements.LED else 5
						temp[i] = maxf(temp[i], 320.0)
						_dirty = true; painted_any = true; continue
					elif cur_m == Elements.SWITCH and aux_data[i] >= 1:
						aux_data[i] = 5; _dirty = true; painted_any = true; continue
					elif cur_m == Elements.DELAY and aux_data[i] == 0:
						aux_data[i] = 10; _dirty = true; painted_any = true; continue
					elif cur_m == Elements.NOTE_BLOCK and aux_data[i] < 8:
						var ni_note: int = aux_data[i] & 7
						aux_data[i] = (5 << 3) | ni_note
						if _sfx != null: _sfx.play_note(ni_note)
						_dirty = true; painted_any = true; continue
					elif cur_m == Elements.CANNON and life[i] == 0:
						life[i] = 16; _fire_cannon(px, py, pz, aux_data[i])
						_dirty = true; painted_any = true; continue
					elif PeriodicTable.is_chem_id(cur_m):
						var cz: int = PeriodicTable.id_to_z(cur_m)
						if PeriodicTable.is_conductive_metal(cz) or PeriodicTable.get_family(cz) == PeriodicTable.FAM_NOBLE:
							aux_data[i] = 6 if PeriodicTable.get_family(cz) == PeriodicTable.FAM_NOBLE else 5
							_dirty = true; painted_any = true; continue
				if element_id != Elements.EMPTY and not allow_overwrite and grid[i] != Elements.EMPTY:
					continue
				set_voxel(px, py, pz, element_id, default_aux, anti_paint_mode)
				painted_any = true

	if painted_any and _sfx != null:
		if element_id == Elements.SPARK: _sfx.play("spark")
		elif element_id == Elements.NOTE_BLOCK: _sfx.play_note(maxi(0, default_aux))
		else: _sfx.play("tick")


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
			var is_a: bool = matter_flags[ii] != 0
			var ename_h: String = Elements.get_element_name(mat) if mat != Elements.EMPTY else "Aire"
			if is_a and mat != Elements.EMPTY:
				ename_h = "ANTI-" + ename_h
			_emit_hover_info({
				"valid": true, "locked": cursor_locked, "element_id": mat, "is_anti": is_a,
				"name": ename_h,
				"temp": temp[ii], "aux": aux_data[ii], "life": life[ii], "pos": inspect_cell,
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
			if cursor_locked: _cursor_material.albedo_color = Color(1.0, 0.88, 0.18, 0.48)
			elif tool_mode == TOOL_HEAT: _cursor_material.albedo_color = Color(1.0, 0.35, 0.08, 0.42)
			elif tool_mode == TOOL_COOL: _cursor_material.albedo_color = Color(0.20, 0.78, 1.0, 0.42)
			elif tool_mode == TOOL_PROP: _cursor_material.albedo_color = Color(0.75, 0.40, 1.0, 0.42)
			elif tool_mode == TOOL_INTERACT: _cursor_material.albedo_color = Color(0.25, 1.0, 0.55, 0.48)
			elif current_element == Elements.EMPTY: _cursor_material.albedo_color = Color(1.0, 0.25, 0.25, 0.35)
			else:
				var base_col: Color = Elements.get_color(current_element, 128)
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
			str(info.get("locked", false)), int(info["element_id"]),
			int(round(float(info["temp"]))), int(info["aux"]),
			int(info["pos"].x), int(info["pos"].y),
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
		tool_mode == TOOL_HEAT or tool_mode == TOOL_COOL
		or tool_mode == TOOL_PROP or tool_mode == TOOL_INTERACT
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
				var tmp: float = t1; t1 = t2; t2 = tmp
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
	_step_weather()

	if _native_accel != null:
		_simulate_step_native()
		return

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
			if _sfx != null: _sfx.play("boom")
		else:
			explosion_happened.emit(0.35)
			if _sfx != null: _sfx.play("pop")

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

				if do_thermo and reactions_enabled:
					if _step_thermo(x, y, z, i, mat):
						continue
					mat = grid[i]
					if mat == Elements.EMPTY:
						continue

				if (
					mat == Elements.FIRE or mat == Elements.SMOKE
					or mat == Elements.SPARK or mat == Elements.NEUTRON
					or mat == Elements.PHOTON or mat == Elements.FIREWORK
					or mat == Elements.PLASMA
				):
					has_pass2 = true
					continue
				if _updated[i] != 0:
					continue

				# Aniquilación Materia + Antimateria (E = mc²)!
				if matter_flags[i] != 0 and reactions_enabled and not Elements.is_blackhole_part(mat):
					if _step_antimatter_annihilate(x, y, z, i, mat):
						continue

				if CustomElements.is_custom_id(mat):
					_step_custom(x, y, z, i, mat)
					continue
				if PeriodicTable.is_chem_id(mat):
					_step_chem(x, y, z, i, mat)
					continue

				match mat:
					Elements.SAND, Elements.GUNPOWDER, Elements.IRON_DUST:
						_step_powder(x, y, z, i)
					Elements.SNOW:
						_step_snow(x, y, z, i)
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
					Elements.CURE:
						_step_cure(x, y, z, i)
					Elements.PLANT:
						_step_plant(x, y, z, i)
					Elements.ANT:
						_step_ant(x, y, z, i)
					Elements.VIRUS:
						_step_virus(x, y, z, i)
					Elements.CLONE:
						_step_clone(x, y, z, i)
					Elements.VOID:
						_step_void(x, y, z, i)
					Elements.ANTI_VOID:
						_step_anti_void(x, y, z, i)
					Elements.EVENT_HORIZON:
						_step_event_horizon(x, y, z, i)
					Elements.LIGHT_BLOCK:
						_step_light_block(x, y, z, i)
					Elements.ROTARY_MOTOR:
						_step_rotary_motor(x, y, z, i)
					Elements.STAR_CORE:
						_step_star_core(x, y, z, i)
					Elements.PLANET_CORE:
						_step_planet_core(x, y, z, i)
					Elements.THRUSTER:
						_step_thruster(x, y, z, i)
					Elements.GPUMP:
						_step_gpump(x, y, z, i)
					Elements.MAGNET:
						_step_magnet(x, y, z, i)
					Elements.LASER:
						_step_laser(x, y, z, i)
					Elements.BATTERY:
						_step_battery(x, y, z)
					Elements.NOT_GATE:
						_step_not_gate(x, y, z, i)
					Elements.CANNON:
						_step_cannon(x, y, z, i)
					Elements.DELAY:
						if aux_data[i] > 0:
							_step_delay(x, y, z, i)
					Elements.NOTE_BLOCK:
						if aux_data[i] >= 8:
							_step_note_block(i)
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
					if _updated[i] != 0:
						continue
					match grid[i]:
						Elements.FIRE: _step_fire(x, y, z, i)
						Elements.SMOKE: _step_smoke(x, y, z, i)
						Elements.SPARK: _step_spark(x, y, z, i)
						Elements.NEUTRON: _step_neutron(x, y, z, i)
						Elements.PHOTON: _step_photon(x, y, z, i)
						Elements.FIREWORK: _step_firework(x, y, z, i)
						Elements.PLASMA: _step_plasma(x, y, z, i)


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
				record_codex("water_freeze")
				return true
			if t >= 100.0:
				grid[i] = Elements.SMOKE
				life[i] = randi_range(24, 48)
				_dirty = true
				record_codex("water_boil")
				if _sfx != null: _sfx.play("sizzle")
				return true
		Elements.ICE, Elements.SNOW:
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
				record_codex("sand_to_glass")
				return true
		Elements.SMOKE:
			if t >= 2000.0:
				set_voxel(x, y, z, Elements.PLASMA)
				record_codex("plasma_tokamak")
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
		Elements.VIRUS:
			if t >= 240.0:
				grid[i] = Elements.FIRE
				life[i] = randi_range(16, 32)
				temp[i] = maxf(t, 760.0)
				_dirty = true
				return true
			if t <= -50.0:
				grid[i] = Elements.EMPTY
				life[i] = 0
				temp[i] = t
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
		_:
			if PeriodicTable.is_chem_id(mat):
				var cz: int = PeriodicTable.id_to_z(mat)
				var cfam: int = PeriodicTable.get_family(cz)
				if PeriodicTable.get_state(cz) == PeriodicTable.STATE_GAS and t >= 2000.0:
					set_voxel(x, y, z, Elements.PLASMA)
					record_codex("plasma_tokamak")
					return true
				if cz == 1 and t >= 500.0:
					grid[i] = Elements.FIRE
					life[i] = 16
					temp[i] = 1200.0
					_queue_explosion(Vector3i(x, y, z), 3)
					_dirty = true
					return true
				if cz == 16 and t >= 260.0:
					grid[i] = Elements.FIRE
					life[i] = randi_range(18, 36)
					temp[i] = maxf(t, 780.0)
					_dirty = true
					return true
				if cfam == PeriodicTable.FAM_ALKALI and t >= 320.0:
					grid[i] = Elements.FIRE
					life[i] = 18
					temp[i] = 1050.0
					if cz >= 19:
						_queue_explosion(Vector3i(x, y, z), 2 if cz == 19 else 3)
					_dirty = true
					return true
				if cfam == PeriodicTable.FAM_ALKALINE and (cz == 12 or cz == 20 or cz == 38 or cz == 56) and t >= 520.0:
					grid[i] = Elements.SPARK if randf() < 0.45 else Elements.FIRE
					life[i] = randi_range(16, 30)
					aux_data[i] = 0
					temp[i] = maxf(t, 1200.0)
					_dirty = true
					return true
			elif CustomElements.is_custom_id(mat):
				var cz2: int = CustomElements.id_to_z(mat)
				var ce: Dictionary = CustomElements.get_entry(cz2)
				if bool(ce["explosive"]) and t >= 300.0:
					grid[i] = Elements.FIRE; life[i] = 16; temp[i] = 1100.0
					_queue_explosion(Vector3i(x, y, z), 3); _dirty = true; return true
				if bool(ce["flammable"]) and t >= 280.0:
					grid[i] = Elements.FIRE; life[i] = randi_range(18, 36); temp[i] = maxf(t, 820.0)
					_dirty = true; return true
	return false


# --- VIDA, FUEGOS ARTIFICIALES, HORMIGAS, VIRUS, CURA Y NIEVE ---

func _step_snow(x: int, y: int, z: int, i: int) -> void:
	if randf() < 0.45:
		return # La nieve cae suavemente más despacio que la arena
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
	if below_mat == Elements.WATER:
		# La nieve flota sobre el agua y se derrite suavemente si el agua está templada
		if reactions_enabled and temp[below_i] > 8.0 and randf() < 0.08:
			grid[i] = Elements.WATER
			temp[i] = 4.0
			color_seed[i] = randi() & 0xFF
			_dirty = true
		return
	if below_mat == Elements.OIL or below_mat == Elements.SMOKE or below_mat == Elements.FIRE or below_mat == Elements.LAVA:
		_swap_cells(i, below_i)
		_mark_layer_near(ny)
		return
	var start: int = randi() % DIAGONAL_DIRS.size()
	for k in range(DIAGONAL_DIRS.size()):
		var dir: Vector2i = DIAGONAL_DIRS[(start + k) % DIAGONAL_DIRS.size()]
		var nx: int = x + dir.x; var nz: int = z + dir.y
		if _in_bounds(nx, ny, nz):
			var ni: int = _idx(nx, ny, nz)
			if grid[ni] == Elements.EMPTY:
				_move_cell(i, ni, ny)
				return


func _step_firework(x: int, y: int, z: int, i: int) -> void:
	var burst: bool = (life[i] <= 1 or y >= size_y - 2)
	if not burst:
		var up_i: int = _idx(x, y + 1, z)
		if grid[up_i] != Elements.EMPTY:
			burst = true
		else:
			life[i] -= 1
			var hue_seed: int = color_seed[i]
			_move_cell(i, up_i, y + 1)
			color_seed[up_i] = hue_seed
			# Estela de humo/chispa debajo
			if randf() < 0.65:
				set_voxel(x, y, z, Elements.SMOKE)
				life[i] = randi_range(6, 14)
				_updated[i] = 1
			return

	# ¡EXPLOSIÓN MULTICOLOR DE FUEGOS ARTIFICIALES!
	var base_hue: int = color_seed[i]
	grid[i] = Elements.EMPTY
	life[i] = 0
	var r: int = 3
	for dy in range(-r, r + 1):
		for dz in range(-r, r + 1):
			for dx in range(-r, r + 1):
				var dsq: int = dx * dx + dy * dy + dz * dz
				if dsq > r * r or dsq < 2 or randf() > 0.48:
					continue
				var px: int = x + dx
				var py: int = y + dy
				var pz: int = z + dz
				if _in_bounds(px, py, pz) and grid[_idx(px, py, pz)] == Elements.EMPTY:
					var spark_hue: int = (base_hue + randi_range(-24, 24)) & 0xFF
					if spark_hue == 0: spark_hue = 1
					set_voxel(px, py, pz, Elements.SPARK, spark_hue)
					life[_idx(px, py, pz)] = randi_range(12, 24)
					_updated[_idx(px, py, pz)] = 1
	if _sfx != null:
		_sfx.play("pop")
	_dirty = true


func _step_ant(x: int, y: int, z: int, i: int) -> void:
	if (_tick_counter & 1) == 1:
		return
	# Reacción a peligros adyacentes (lava/ácido/agua)
	if reactions_enabled:
		for off in NEIGHBORS_6:
			var hx: int = x + off.x; var hy: int = y + off.y; var hz: int = z + off.z
			if not _in_bounds(hx, hy, hz): continue
			var hmat: int = grid[_idx(hx, hy, hz)]
			if hmat == Elements.LAVA or hmat == Elements.FIRE:
				set_voxel(x, y, z, Elements.FIRE)
				return
			if hmat == Elements.ACID and randf() < 0.35:
				grid[i] = Elements.SMOKE; life[i] = 14; _dirty = true
				return
	if gravity_dir != 0:
		var below_y: int = y + gravity_dir
		if below_y >= 0 and below_y < size_y:
			var bi: int = _idx(x, below_y, z)
			var bmat: int = grid[bi]
			if bmat == Elements.EMPTY:
				_move_cell(i, bi, below_y)
				return
			if bmat == Elements.WATER and y - gravity_dir >= 0 and y - gravity_dir < size_y:
				# Intenta mantenerse a flote sobre el agua
				var up_i: int = _idx(x, y - gravity_dir, z)
				if grid[up_i] == Elements.EMPTY and randf() < 0.5:
					_move_cell(i, up_i, y - gravity_dir)
					return
			# Ocasionalmente excava hacia abajo en arena/nieve para crear túneles 3D!
			if reactions_enabled and (bmat == Elements.SAND or bmat == Elements.SNOW) and randf() < 0.12:
				grid[bi] = Elements.EMPTY
				_move_cell(i, bi, below_y)
				return
	var dir_idx: int = aux_data[i] & 3
	if randf() < 0.22:
		dir_idx = randi() & 3
		aux_data[i] = dir_idx
	var d: Vector2i = HORIZONTAL_DIRS[dir_idx]
	var nx: int = x + d.x; var nz: int = z + d.y
	if not _in_bounds(nx, y, nz):
		aux_data[i] = (dir_idx + 1 + (randi() & 1)) & 3
		return
	var ni: int = _idx(nx, y, nz)
	var nmat: int = grid[ni]
	if nmat == Elements.EMPTY:
		_move_cell(i, ni, y)
		return
	if reactions_enabled and (nmat == Elements.SAND or nmat == Elements.SNOW):
		grid[ni] = Elements.EMPTY
		_move_cell(i, ni, y)
		return
	if reactions_enabled and nmat == Elements.WOOD and randf() < 0.08:
		grid[ni] = Elements.EMPTY
		_move_cell(i, ni, y)
		return
	if reactions_enabled and nmat == Elements.PLANT:
		grid[ni] = Elements.EMPTY
		_move_cell(i, ni, y)
		if randf() < 0.20 and _voxel_count < _total_cells / 2:
			set_voxel(x, y, z, Elements.ANT)
			_updated[i] = 1
		return
	if y + 1 < size_y:
		var up_ni: int = _idx(nx, y + 1, nz)
		var up_mat: int = grid[up_ni]
		if up_mat == Elements.EMPTY:
			_move_cell(i, up_ni, y + 1)
			return
		if reactions_enabled and (up_mat == Elements.SAND or up_mat == Elements.SNOW) and randf() < 0.25:
			grid[up_ni] = Elements.EMPTY
			_move_cell(i, up_ni, y + 1)
			return
	aux_data[i] = (dir_idx + 1 + (randi() % 3)) & 3


func _step_virus(x: int, y: int, z: int, _i: int) -> void:
	if not reactions_enabled or randf() > 0.16:
		return
	var off: Vector3i = NEIGHBORS_6[randi() % 6]
	var nx: int = x + off.x; var ny: int = y + off.y; var nz: int = z + off.z
	if not _in_bounds(nx, ny, nz):
		return
	var ni: int = _idx(nx, ny, nz)
	var nmat: int = grid[ni]
	if (
		nmat == Elements.WOOD or nmat == Elements.PLANT or nmat == Elements.ICE
		or nmat == Elements.ANT or nmat == Elements.SAND or nmat == Elements.SNOW
	):
		set_voxel(nx, ny, nz, Elements.VIRUS)
		_updated[ni] = 1


func _step_cure(x: int, y: int, z: int, i: int) -> void:
	if reactions_enabled:
		var cured_any: bool = false
		for off in NEIGHBORS_6:
			var nx: int = x + off.x; var ny: int = y + off.y; var nz: int = z + off.z
			if not _in_bounds(nx, ny, nz): continue
			var ni: int = _idx(nx, ny, nz)
			if grid[ni] == Elements.VIRUS:
				cured_any = true
				# Propagación de antídoto: una parte se vuelve Cura activa para limpiar toda la plaga
				var roll: float = randf()
				if roll < 0.42:
					set_voxel(nx, ny, nz, Elements.CURE)
				elif roll < 0.80:
					set_voxel(nx, ny, nz, Elements.PLANT)
				else:
					set_voxel(nx, ny, nz, Elements.EMPTY)
				_updated[ni] = 1
		if cured_any and randf() < 0.55:
			grid[i] = Elements.EMPTY
			_dirty = true
			return
	_step_oil(x, y, z, i)


# --- SIMULACIÓN COMPLETA DE LOS 118 ELEMENTOS DE LA TABLA PERIÓDICA ---

func _step_chem(x: int, y: int, z: int, i: int, mat: int) -> void:
	var atomic_z: int = PeriodicTable.id_to_z(mat)
	var fam: int = PeriodicTable.get_family(atomic_z)
	var state: int = PeriodicTable.get_state(atomic_z)
	var melt_c: float = PeriodicTable.get_melting_point(atomic_z)

	# 1. Conducción eléctrica en metales químicos y brillo neón en gases nobles
	if aux_data[i] > 0:
		if PeriodicTable.is_conductive_metal(atomic_z):
			if aux_data[i] >= 5:
				_energize_neighbors(x, y, z, true)
			aux_data[i] -= 1
			_dirty = true
		elif fam == PeriodicTable.FAM_NOBLE:
			if aux_data[i] >= 4:
				for off in NEIGHBORS_6:
					var nx: int = x + off.x; var ny: int = y + off.y; var nz: int = z + off.z
					if _in_bounds(nx, ny, nz):
						var ni: int = _idx(nx, ny, nz)
						if grid[ni] == mat and aux_data[ni] < 5:
							aux_data[ni] = 6
							_updated[ni] = 1
							_dirty = true
			aux_data[i] -= 1
			_dirty = true

	# 2. Reacciones químicas y desintegración/transmutación nuclear (solo si Reacciones [F3] = ON)
	if reactions_enabled:
		# A. Metales Alcalinos (Li, Na, K, Rb, Cs, Fr) + Agua -> ¡EXPLOSIÓN!
		if fam == PeriodicTable.FAM_ALKALI:
			for off in NEIGHBORS_6:
				var nx: int = x + off.x; var ny: int = y + off.y; var nz: int = z + off.z
				if not _in_bounds(nx, ny, nz): continue
				var ni: int = _idx(nx, ny, nz)
				if grid[ni] == Elements.WATER:
					var blast_r: int = 1 if atomic_z == 3 else (2 if atomic_z == 11 else (3 if atomic_z == 19 else 4))
					grid[i] = Elements.FIRE
					life[i] = 18
					temp[i] = 1100.0
					grid[ni] = Elements.SMOKE
					life[ni] = 24
					_queue_explosion(Vector3i(x, y, z), blast_r)
					_dirty = true
					return

		# B. Radiactivos (U-92, Pu-94, Ra-88, Th-90, Po-84, etc.): emiten neutrones y transmutan!
		if PeriodicTable.is_radioactive(atomic_z):
			if randf() < (0.025 if atomic_z >= 92 else 0.012):
				var rd: int = randi() % 6
				var roff: Vector3i = Elements.DIR_6[rd]
				var nx: int = x + roff.x; var ny: int = y + roff.y; var nz: int = z + roff.z
				if _in_bounds(nx, ny, nz) and grid[_idx(nx, ny, nz)] == Elements.EMPTY:
					set_voxel(nx, ny, nz, Elements.NEUTRON, rd)
					_updated[_idx(nx, ny, nz)] = 1
			# Desintegración radiactiva natural: el Uranio/radiactivos se convierten en Plomo (Pb-82) o Bario (Ba-56)!
			if randf() < (0.0025 if atomic_z >= 92 else 0.0018):
				var daughter_z: int = 56 if (atomic_z == 92 and randf() < 0.5) else 82
				var cur_t: float = temp[i]
				set_voxel(x, y, z, PeriodicTable.z_to_id(daughter_z))
				temp[i] = minf(cur_t + 180.0, 2600.0)
				_dirty = true
				return
			# Sobrecarga nuclear por calor extremo
			if (atomic_z == 92 or atomic_z == 94) and temp[i] >= 1550.0:
				grid[i] = Elements.FIRE
				life[i] = 18
				_queue_explosion(Vector3i(x, y, z), 5)
				_dirty = true
				return

		# C. Halógenos reactivos (Flúor F-9, Cloro Cl-17, Bromo Br-35): corroen materiales no resistentes
		if fam == PeriodicTable.FAM_HALOGEN and atomic_z <= 35 and randf() < 0.16:
			var off: Vector3i = NEIGHBORS_6[randi() % 6]
			var nx: int = x + off.x; var ny: int = y + off.y; var nz: int = z + off.z
			if _in_bounds(nx, ny, nz):
				var ni: int = _idx(nx, ny, nz)
				var nmat: int = grid[ni]
				if nmat != Elements.EMPTY and not Elements.is_acid_proof(nmat):
					grid[ni] = Elements.SMOKE
					life[ni] = 20
					_updated[ni] = 1
					if randf() < 0.5:
						grid[i] = Elements.EMPTY
					_dirty = true
					if _sfx != null: _sfx.play("sizzle")
					return

		# D. Fósforo (P-15) se incendia solo a partir de 44 °C!
		if atomic_z == 15 and temp[i] >= 44.0:
			set_voxel(x, y, z, Elements.FIRE)
			return

		# E. Oxígeno (O-8) aviva llamas y con Hidrógeno (H-1) caliente sintetiza Agua (2H2 + O2 -> 2H2O)!
		if atomic_z == 8:
			var has_fire: bool = temp[i] >= 350.0
			var h_idx: int = -1
			for off in NEIGHBORS_6:
				var nx: int = x + off.x; var ny: int = y + off.y; var nz: int = z + off.z
				if not _in_bounds(nx, ny, nz): continue
				var ni: int = _idx(nx, ny, nz)
				var nm: int = grid[ni]
				if nm == Elements.FIRE or nm == Elements.SPARK or nm == Elements.LAVA:
					has_fire = true
				elif nm == PeriodicTable.z_to_id(1):
					h_idx = ni
			if has_fire:
				if h_idx >= 0:
					grid[i] = Elements.WATER; temp[i] = 85.0; color_seed[i] = randi() & 0xFF
					grid[h_idx] = Elements.WATER; temp[h_idx] = 85.0; color_seed[h_idx] = randi() & 0xFF
					_updated[i] = 1; _updated[h_idx] = 1; _dirty = true
					_queue_explosion(Vector3i(x, y, z), 2)
					return
				set_voxel(x, y, z, Elements.FIRE)
				temp[i] = 1150.0
				return

	# 3. Movimiento físico según estado (Gas / Líquido o Metal fundido / Sólido)
	if state == PeriodicTable.STATE_GAS:
		# Gases ligeros (H, He, N, Ne) suben; gases más pesados (O, F, Cl, Ar, Kr, Xe, Rn) flotan/se dispersan
		var light_gas: bool = (atomic_z == 1 or atomic_z == 2 or atomic_z == 7 or atomic_z == 10)
		var dy: int = 0
		if gravity_dir == 0:
			dy = randi_range(-1, 1)
		else:
			dy = (1 if randf() < 0.65 else 0) if light_gas else randi_range(-1, 1)
			if gravity_dir > 0: dy = -dy
		var dx: int = randi_range(-1, 1)
		var dz: int = randi_range(-1, 1)
		var nx: int = x + dx; var ny: int = y + dy; var nz: int = z + dz
		if _in_bounds(nx, ny, nz) and grid[_idx(nx, ny, nz)] == Elements.EMPTY:
			_move_cell(i, _idx(nx, ny, nz), ny)
		return

	# Líquidos naturales (Hg, Br, Cn) o sólidos fundidos por temperatura (ej. Galio a 30 °C, Oro a 1064 °C!)
	var is_molten: bool = (state != PeriodicTable.STATE_LIQUID and reactions_enabled and temp[i] >= melt_c)
	if state == PeriodicTable.STATE_LIQUID or is_molten:
		# Templado rápido: metal fundido muy caliente + Agua -> vapor y enfriamiento!
		if is_molten and temp[i] > 300.0:
			for off in NEIGHBORS_6:
				var wx: int = x + off.x; var wy: int = y + off.y; var wz: int = z + off.z
				if not _in_bounds(wx, wy, wz): continue
				var wi: int = _idx(wx, wy, wz)
				if grid[wi] == Elements.WATER:
					temp[i] = maxf(Elements.AMBIENT_TEMP, temp[i] - 350.0)
					grid[wi] = Elements.SMOKE; life[wi] = randi_range(20, 40); temp[wi] = 140.0
					_updated[wi] = 1; _dirty = true
					if _sfx != null: _sfx.play("sizzle")
					break
		# Mercurio (Hg-80) y metales fundidos son muy densos: se hunden bajo líquidos más ligeros!
		if (atomic_z == 80 or is_molten or atomic_z == 35) and gravity_dir != 0:
			var ny: int = y + gravity_dir
			if ny >= 0 and ny < size_y:
				var bi: int = _idx(x, ny, z)
				var bmat: int = grid[bi]
				if (
					bmat == Elements.WATER or bmat == Elements.OIL
					or bmat == Elements.ACID or bmat == Elements.NITROGEN or bmat == Elements.CURE
					or (atomic_z == 80 and bmat == Elements.LAVA)
				):
					_swap_cells(i, bi)
					_mark_layer_near(ny)
					return
		_step_oil(x, y, z, i)
		return

	# Polvos químicos (Sodio/Potasio/Fósforo/Azufre caen si no tienen soporte? Mejor: sólidos se quedan firmes salvo polvos como S-16 y P-15)
	if atomic_z == 16 or atomic_z == 15:
		_step_powder(x, y, z, i)


# --- SIMULACIÓN DE PARTÍCULAS PERSONALIZADAS PRIVADAS (#119..#155) ---

func notify_custom_elements_updated() -> void:
	Elements.refresh_custom_luts()
	_custom_native_dirty = true
	_dirty = true
	custom_elements_changed.emit()


func _ensure_custom_native_cache() -> Dictionary:
	if _custom_native_dirty or _custom_native_cache.is_empty():
		_custom_native_cache = CustomElements.pack_for_native()
		_custom_native_dirty = false
	return _custom_native_cache


func _step_custom(x: int, y: int, z: int, i: int, mat: int) -> void:
	var cz: int = CustomElements.id_to_z(mat)
	var e: Dictionary = CustomElements.get_entry(cz)
	var st: int = int(e["state"])
	var melt_c: float = float(e["melt_c"])

	if aux_data[i] > 0 and bool(e["conductive"]):
		if aux_data[i] >= 5:
			_energize_neighbors(x, y, z, true)
		aux_data[i] -= 1
		_dirty = true

	if reactions_enabled:
		if bool(e["radioactive"]) and randf() < 0.022:
			var rd: int = randi() % 6
			var roff: Vector3i = Elements.DIR_6[rd]
			var nx: int = x + roff.x; var ny: int = y + roff.y; var nz: int = z + roff.z
			if _in_bounds(nx, ny, nz) and grid[_idx(nx, ny, nz)] == Elements.EMPTY:
				set_voxel(nx, ny, nz, Elements.NEUTRON, rd)
				_updated[_idx(nx, ny, nz)] = 1
		if bool(e["corrosive"]) and randf() < 0.22:
			var coff: Vector3i = NEIGHBORS_6[randi() % 6]
			var nx: int = x + coff.x; var ny: int = y + coff.y; var nz: int = z + coff.z
			if _in_bounds(nx, ny, nz):
				var ni: int = _idx(nx, ny, nz)
				var nm: int = grid[ni]
				if nm != Elements.EMPTY and nm != mat and not Elements.is_acid_proof(nm):
					grid[ni] = Elements.SMOKE if randf() < 0.45 else Elements.EMPTY
					life[ni] = randi_range(14, 30) if grid[ni] == Elements.SMOKE else 0
					_updated[ni] = 1
					if randf() < 0.45:
						grid[i] = Elements.EMPTY; life[i] = 0
					_dirty = true
					if _sfx != null: _sfx.play("sizzle")
					return

	if st == CustomElements.CSTATE_GAS:
		var dy: int = randi_range(-1, 1)
		var dx: int = randi_range(-1, 1); var dz: int = randi_range(-1, 1)
		var nx: int = x + dx; var ny: int = y + dy; var nz: int = z + dz
		if _in_bounds(nx, ny, nz) and grid[_idx(nx, ny, nz)] == Elements.EMPTY:
			_move_cell(i, _idx(nx, ny, nz), ny)
		return
	if st == CustomElements.CSTATE_LIQUID or (reactions_enabled and temp[i] >= melt_c):
		_step_oil(x, y, z, i)
		return
	if st == CustomElements.CSTATE_POWDER:
		_step_powder(x, y, z, i)


# --- ELECTRÓNICA UNIFICADA (BATERÍA, METAL, SWITCH, LED, NOTA, DELAY, NOT, CAÑÓN) ---

func _energize_neighbors(x: int, y: int, z: int, from_metal: bool = false) -> void:
	for offset in NEIGHBORS_6:
		var nx: int = x + offset.x
		var ny: int = y + offset.y
		var nz: int = z + offset.z
		if not _in_bounds(nx, ny, nz):
			continue
		var ni: int = _idx(nx, ny, nz)
		var nmat: int = grid[ni]
		match nmat:
			Elements.METAL:
				if aux_data[ni] == 0:
					aux_data[ni] = 5
					temp[ni] = maxf(temp[ni], 90.0)
					_updated[ni] = 1
					_dirty = true
			Elements.SWITCH:
				if aux_data[ni] == 1:
					aux_data[ni] = 5
					_updated[ni] = 1
					_dirty = true
			Elements.LED:
				aux_data[ni] = 6
				_updated[ni] = 1
				_dirty = true
				if night_mode:
					record_mission("night_leds", 1)
			Elements.NOTE_BLOCK:
				if aux_data[ni] < 8:
					var note_i: int = aux_data[ni] & 7
					aux_data[ni] = (5 << 3) | note_i
					_updated[ni] = 1
					_dirty = true
					if _sfx != null:
						_sfx.play_note(note_i)
			Elements.DELAY:
				if aux_data[ni] == 0:
					aux_data[ni] = 10
					_updated[ni] = 1
					_dirty = true
			Elements.CANNON:
				if life[ni] == 0:
					life[ni] = 16 # Cooldown del cañón
					_fire_cannon(nx, ny, nz, aux_data[ni])
			Elements.TNT, Elements.GUNPOWDER:
				if from_metal and reactions_enabled:
					grid[ni] = Elements.FIRE
					life[ni] = 12
					temp[ni] = 950.0
					_queue_explosion(Vector3i(nx, ny, nz), 4 if nmat == Elements.TNT else 2)
					record_mission("electric_boom", 1)
					_updated[ni] = 1
			_:
				if CustomElements.is_custom_id(nmat):
					var ccz: int = CustomElements.id_to_z(nmat)
					var cce: Dictionary = CustomElements.get_entry(ccz)
					if bool(cce["conductive"]) and aux_data[ni] == 0:
						aux_data[ni] = 5; _updated[ni] = 1; _dirty = true
					elif from_metal and reactions_enabled and bool(cce["explosive"]):
						grid[ni] = Elements.FIRE; life[ni] = 16
						_queue_explosion(Vector3i(nx, ny, nz), 3); _updated[ni] = 1
				elif PeriodicTable.is_chem_id(nmat):
					var cz: int = PeriodicTable.id_to_z(nmat)
					if PeriodicTable.is_conductive_metal(cz) and aux_data[ni] == 0:
						aux_data[ni] = 5
						_updated[ni] = 1
						_dirty = true
					elif PeriodicTable.get_family(cz) == PeriodicTable.FAM_NOBLE:
						aux_data[ni] = 6
						_updated[ni] = 1
						_dirty = true
					elif from_metal and reactions_enabled and cz == 1:
						# Hidrógeno + chispa eléctrica = explosión!
						grid[ni] = Elements.FIRE
						life[ni] = 16
						_queue_explosion(Vector3i(nx, ny, nz), 3)
						_updated[ni] = 1
				elif from_metal and reactions_enabled and Elements.is_flammable(nmat) and randf() < 0.35:
					grid[ni] = Elements.FIRE
					life[ni] = randi_range(16, 32)
					temp[ni] = 850.0
					_updated[ni] = 1
					_dirty = true


func _fire_cannon(x: int, y: int, z: int, dir_val: int) -> void:
	var d: int = dir_val % 6
	var off: Vector3i = Elements.DIR_6[d]
	var nx: int = x + off.x
	var ny: int = y + off.y
	var nz: int = z + off.z
	if not _in_bounds(nx, ny, nz) or grid[_idx(nx, ny, nz)] != Elements.EMPTY:
		return

	# Comprobar si hay munición cargada justo detrás del cañón (-off)
	var bx: int = x - off.x; var by: int = y - off.y; var bz: int = z - off.z
	var ammo: int = Elements.EMPTY
	if _in_bounds(bx, by, bz):
		var bmat: int = grid[_idx(bx, by, bz)]
		if (
			bmat == Elements.TNT or bmat == Elements.FIREWORK or _is_mobile_cell(bmat, _idx(bx, by, bz))
		):
			ammo = bmat

	if ammo != Elements.EMPTY:
		# Dispara el material cargado hacia delante con impulso de hasta 5 bloques!
		var far_p := Vector3i(nx, ny, nz)
		for dist in range(1, 6):
			var px: int = x + off.x * dist
			var py: int = y + off.y * dist
			var pz: int = z + off.z * dist
			if _in_bounds(px, py, pz) and grid[_idx(px, py, pz)] == Elements.EMPTY:
				far_p = Vector3i(px, py, pz)
				if dist <= 2:
					set_voxel(px, py, pz, Elements.SMOKE)
					life[_idx(px, py, pz)] = 8
			else:
				break
		var ammo_aux: int = d if (ammo == Elements.NEUTRON or ammo == Elements.PHOTON) else -1
		set_voxel(far_p.x, far_p.y, far_p.z, ammo, ammo_aux)
		_updated[_idx(far_p.x, far_p.y, far_p.z)] = 1
	elif d == 2:
		# Apuntando hacia arriba -> ¡lanza un Fuego Artificial multicolor!
		set_voxel(nx, ny, nz, Elements.FIREWORK)
	else:
		# Sin munición trasera -> ¡ráfaga de plasma/fuego + núcleo de lava con mayor alcance!
		for dist in range(1, 6):
			var px: int = x + off.x * dist
			var py: int = y + off.y * dist
			var pz: int = z + off.z * dist
			if _in_bounds(px, py, pz) and grid[_idx(px, py, pz)] == Elements.EMPTY:
				var proj: int = Elements.LAVA if dist == 4 else (Elements.SPARK if dist == 5 else Elements.FIRE)
				set_voxel(px, py, pz, proj)
				_updated[_idx(px, py, pz)] = 1
			else:
				break
	if _sfx != null:
		_sfx.play("pop")


func _step_cannon(_x: int, _y: int, _z: int, i: int) -> void:
	if life[i] > 0:
		life[i] -= 1


func _step_battery(x: int, y: int, z: int) -> void:
	if (_tick_counter % 4) != 0:
		return
	_energize_neighbors(x, y, z, false)


func _step_not_gate(x: int, y: int, z: int, i: int) -> void:
	var powered: bool = _has_powered_neighbor(x, y, z)
	var new_aux: int = 1 if powered else 0
	if aux_data[i] != new_aux:
		aux_data[i] = new_aux
		_dirty = true
	if not powered and (_tick_counter % 10) == 0:
		_energize_neighbors(x, y, z, false)


func _step_delay(x: int, y: int, z: int, i: int) -> void:
	var v: int = aux_data[i]
	if v == 2:
		_energize_neighbors(x, y, z, true)
	aux_data[i] = maxi(0, v - 1)
	_dirty = true


func _step_note_block(i: int) -> void:
	var v: int = aux_data[i]
	var note: int = v & 7
	var flash: int = v >> 3
	if flash > 1:
		aux_data[i] = ((flash - 1) << 3) | note
	else:
		aux_data[i] = note
	_dirty = true


func _step_switch(x: int, y: int, z: int, i: int) -> void:
	var st: int = aux_data[i]
	if st >= 5:
		_energize_neighbors(x, y, z, false)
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


func _step_metal(x: int, y: int, z: int, i: int) -> void:
	var charge: int = aux_data[i]
	if charge >= 5:
		_energize_neighbors(x, y, z, true)
	aux_data[i] = charge - 1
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
		if nmat == Elements.BATTERY or nmat == Elements.SPARK: return true
		if nmat == Elements.METAL and aux_data[ni] >= 3: return true
		if nmat == Elements.SWITCH and aux_data[ni] >= 3: return true
		if nmat == Elements.DELAY and aux_data[ni] == 2: return true
		if nmat == Elements.NOT_GATE and aux_data[ni] == 0: return true
		if PeriodicTable.is_chem_id(nmat) and PeriodicTable.is_conductive_metal(PeriodicTable.id_to_z(nmat)) and aux_data[ni] >= 3:
			return true
		if CustomElements.is_custom_id(nmat) and bool(CustomElements.get_entry(CustomElements.id_to_z(nmat))["conductive"]) and aux_data[ni] >= 3:
			return true
	return false


# --- FÍSICA NUCLEAR, LÁSER Y ELEMENTOS BASE ---

func _step_plutonium(x: int, y: int, z: int, i: int) -> void:
	if reactions_enabled and randf() < 0.015:
		var d: int = randi() % 6
		var off: Vector3i = Elements.DIR_6[d]
		var nx: int = x + off.x; var ny: int = y + off.y; var nz: int = z + off.z
		if _in_bounds(nx, ny, nz) and grid[_idx(nx, ny, nz)] == Elements.EMPTY:
			set_voxel(nx, ny, nz, Elements.NEUTRON, d)
			_updated[_idx(nx, ny, nz)] = 1
	_step_powder(x, y, z, i)


func _step_neutron(x: int, y: int, z: int, i: int) -> void:
	if life[i] <= 1:
		grid[i] = Elements.EMPTY; life[i] = 0; temp[i] = Elements.AMBIENT_TEMP; _dirty = true; return
	life[i] -= 1

	var d: int = aux_data[i] % 6
	var off: Vector3i = Elements.DIR_6[d]
	var nx: int = x + off.x; var ny: int = y + off.y; var nz: int = z + off.z
	if not _in_bounds(nx, ny, nz):
		grid[i] = Elements.EMPTY; life[i] = 0; _dirty = true; return

	var ni: int = _idx(nx, ny, nz)
	var nmat: int = grid[ni]
	if nmat == Elements.EMPTY:
		_move_cell(i, ni, ny)
		return
	if not reactions_enabled:
		aux_data[i] = randi() % 6
		return
	if nmat == Elements.GRAPHITE or nmat == PeriodicTable.z_to_id(6):
		temp[ni] = minf(temp[ni] + 15.0, 2600.0)
		grid[i] = Elements.EMPTY; life[i] = 0; _dirty = true; return
	if nmat == Elements.PLUTONIUM or (PeriodicTable.is_chem_id(nmat) and PeriodicTable.is_radioactive(PeriodicTable.id_to_z(nmat))):
		# ¡FISIÓN Y TRANSMUTACIÓN NUCLEAR! El Uranio (U-92) se convierte en Bario (Ba-56) + Kriptón (Kr-36)!
		var is_uranium: bool = (nmat == PeriodicTable.z_to_id(92))
		temp[ni] = minf(temp[ni] + 720.0, 3000.0)
		if is_uranium:
			set_voxel(nx, ny, nz, PeriodicTable.z_to_id(56)) # Bario (Ba-56)
			temp[ni] = 1100.0
		record_mission("nuclear_fission", 1)
		if _sfx != null: _sfx.play("pop")
		var spawned: int = 0
		for k in range(6):
			var rd: int = (d + k + 1) % 6
			var roff: Vector3i = Elements.DIR_6[rd]
			var sx: int = nx + roff.x; var sy: int = ny + roff.y; var sz: int = nz + roff.z
			if not _in_bounds(sx, sy, sz): continue
			var si: int = _idx(sx, sy, sz)
			var smat: int = grid[si]
			if smat == Elements.EMPTY:
				var prod: int = Elements.NEUTRON if spawned < 2 else (PeriodicTable.z_to_id(36) if is_uranium else Elements.FIRE)
				set_voxel(sx, sy, sz, prod, rd)
				_updated[si] = 1
				spawned += 1
				if spawned >= 3: break
			elif smat == Elements.PLUTONIUM or (PeriodicTable.is_chem_id(smat) and PeriodicTable.is_radioactive(PeriodicTable.id_to_z(smat))):
				temp[si] = minf(temp[si] + 180.0, 3000.0)
		grid[i] = Elements.EMPTY; life[i] = 0; _dirty = true; return
	if nmat == Elements.WATER:
		temp[ni] = minf(temp[ni] + 45.0, 400.0)
		aux_data[i] = randi() % 6
		_dirty = true
		return
	if nmat == Elements.GLASS:
		var gx: int = nx + off.x; var gy: int = ny + off.y; var gz: int = nz + off.z
		for _step_g in range(8):
			if not _in_bounds(gx, gy, gz): break
			var gmat: int = grid[_idx(gx, gy, gz)]
			if gmat == Elements.EMPTY:
				_move_cell(i, _idx(gx, gy, gz), gy)
				return
			if gmat != Elements.GLASS: break
			gx += off.x; gy += off.y; gz += off.z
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
	if mirror_mode == 2: return 2 if d != 2 else 0
	if mirror_mode == 1:
		match d:
			0: return 5
			5: return 0
			1: return 4
			4: return 1
			2: return 0
			3: return 1
	match d:
		0: return 4
		4: return 0
		1: return 5
		5: return 1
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
			cx = nx; cy = ny; cz = nz; ci = ni
			continue
		if nmat == Elements.GLASS:
			var gx: int = nx + off.x; var gy: int = ny + off.y; var gz: int = nz + off.z
			var passed_glass: bool = false
			for _step_g in range(8):
				if not _in_bounds(gx, gy, gz): break
				var gmat: int = grid[_idx(gx, gy, gz)]
				if gmat == Elements.EMPTY:
					var gi: int = _idx(gx, gy, gz)
					_move_cell(ci, gi, gy)
					cx = gx; cy = gy; cz = gz; ci = gi
					passed_glass = true
					break
				if gmat != Elements.GLASS: break
				gx += off.x; gy += off.y; gz += off.z
			if passed_glass:
				continue
		if nmat == Elements.MIRROR:
			var new_d: int = _reflect_photon_dir(d, aux_data[ni])
			aux_data[ci] = new_d
			var roff: Vector3i = Elements.DIR_6[new_d]
			var rx: int = cx + roff.x; var ry: int = cy + roff.y; var rz: int = cz + roff.z
			record_mission("laser_mirror", 1)
			if _in_bounds(rx, ry, rz) and grid[_idx(rx, ry, rz)] == Elements.EMPTY:
				var ri: int = _idx(rx, ry, rz)
				_move_cell(ci, ri, ry)
				cx = rx; cy = ry; cz = rz; ci = ri
			return
		if reactions_enabled:
			temp[ni] = minf(temp[ni] + 280.0, 3000.0)
		_mark_layer_near(ny)
		grid[ci] = Elements.EMPTY
		life[ci] = 0
		_dirty = true
		return


func _is_mobile_cell(mat: int, idx_cell: int) -> bool:
	if mat <= 48:
		return (
			mat == Elements.SAND or mat == Elements.SNOW or mat == Elements.WATER or mat == Elements.OIL
			or mat == Elements.LAVA or mat == Elements.ACID or mat == Elements.GUNPOWDER
			or mat == Elements.NITROGEN or mat == Elements.IRON_DUST or mat == Elements.PLUTONIUM
			or mat == Elements.CURE or mat == Elements.FIRE or mat == Elements.SMOKE or mat == Elements.SPARK
			or mat == Elements.NEUTRON or mat == Elements.PHOTON or mat == Elements.FIREWORK or mat == Elements.ANT
			or mat == Elements.PLASMA
		)
	if CustomElements.is_custom_id(mat):
		var cz: int = CustomElements.id_to_z(mat)
		var ce: Dictionary = CustomElements.get_entry(cz)
		var cst: int = int(ce["state"])
		if cst != CustomElements.CSTATE_SOLID:
			return true
		return reactions_enabled and temp[idx_cell] >= float(ce["melt_c"])
	if PeriodicTable.is_chem_id(mat):
		var z: int = PeriodicTable.id_to_z(mat)
		var st: int = PeriodicTable.get_state(z)
		if st == PeriodicTable.STATE_GAS or st == PeriodicTable.STATE_LIQUID or z == 15 or z == 16:
			return true
		return reactions_enabled and temp[idx_cell] >= PeriodicTable.get_melting_point(z)
	return false


func _is_void_indestructible(mat: int) -> bool:
	return mat == Elements.EMPTY or Elements.is_blackhole_part(mat) or Elements.is_special_block(mat)


func _record_bh_eaten(mat: int) -> void:
	if mat > 0 and mat < 256 and not Elements.is_blackhole_part(mat):
		if _bh_stomach.size() != 256:
			_bh_stomach.resize(256)
			_bh_stomach.fill(0)
		_bh_stomach[mat] += 1


func _pull_cell_step(pi: int, px: int, py: int, pz: int, step_x: int, step_y: int, step_z: int, absorb_void: bool) -> bool:
	# Intenta paso diagonal directo primero; si está bloqueado, desliza por los ejes libres
	var targets: Array[Vector3i] = [Vector3i(px + step_x, py + step_y, pz + step_z)]
	if step_y != 0: targets.append(Vector3i(px, py + step_y, pz))
	if step_x != 0: targets.append(Vector3i(px + step_x, py, pz))
	if step_z != 0: targets.append(Vector3i(px, py, pz + step_z))
	for tp in targets:
		if not _in_bounds(tp.x, tp.y, tp.z): continue
		var ti: int = _idx(tp.x, tp.y, tp.z)
		var tmat: int = grid[ti]
		if tmat == Elements.EMPTY or (absorb_void and tmat == Elements.LIGHT_BLOCK and aux_data[ti] >= 1):
			_move_cell(pi, ti, tp.y)
			return true
		if absorb_void and (tmat == Elements.VOID or tmat == Elements.EVENT_HORIZON):
			_record_bh_eaten(grid[pi])
			grid[pi] = Elements.EMPTY; life[pi] = 0; aux_data[pi] = 0; temp[pi] = Elements.AMBIENT_TEMP
			_updated[pi] = 1; _mark_layer_near(py); _dirty = true
			return true
	return false


func _step_gpump(x: int, y: int, z: int, i: int) -> void:
	var mode: int = aux_data[i]
	if mode == 3 and not _has_powered_neighbor(x, y, z):
		return
	if mode == 1 or mode == 3:
		for dy in range(11, 0, -1):
			var py: int = y + dy
			if py >= size_y - 1: continue
			for dx in range(-1, 2):
				for dz in range(-1, 2):
					var px: int = x + dx; var pz: int = z + dz
					if not _in_bounds(px, py, pz): continue
					var pi: int = _idx(px, py, pz)
					if _updated[pi] != 0: continue
					if _is_mobile_cell(grid[pi], pi):
						var ti: int = _idx(px, py + 1, pz)
						if grid[ti] == Elements.EMPTY:
							_move_cell(pi, ti, py + 1)
							record_mission("gravity_lift", 1)
		return
	var radius: int = 6
	for _sample in range(84):
		var dx: int = randi_range(-radius, radius); var dy: int = randi_range(-radius, radius); var dz: int = randi_range(-radius, radius)
		if (dx == 0 and dy == 0 and dz == 0) or dx * dx + dy * dy + dz * dz > radius * radius: continue
		var px: int = x + dx; var py: int = y + dy; var pz: int = z + dz
		if not _in_bounds(px, py, pz): continue
		var pi: int = _idx(px, py, pz)
		if _updated[pi] != 0 or not _is_mobile_cell(grid[pi], pi): continue
		var sx_s: int = signi(dx) if mode == 2 else -signi(dx)
		var sy_s: int = signi(dy) if mode == 2 else -signi(dy)
		var sz_s: int = signi(dz) if mode == 2 else -signi(dz)
		if _pull_cell_step(pi, px, py, pz, sx_s, sy_s, sz_s, false):
			record_mission("gravity_lift", 1)


func _step_magnet(x: int, y: int, z: int, i: int) -> void:
	var repel: bool = aux_data[i] == 1
	var radius: int = 8
	for dy in range(-radius, radius + 1):
		if dy == 0: continue
		var py: int = y + dy
		if py < 0 or py >= size_y: continue
		var pi: int = _idx(x, py, z)
		if _updated[pi] == 0 and (Elements.is_magnetic(grid[pi]) or matter_flags[pi] != 0):
			var ty: int = py + (signi(dy) if repel else -signi(dy))
			if ty >= 0 and ty < size_y and grid[_idx(x, ty, z)] == Elements.EMPTY:
				_move_cell(pi, _idx(x, ty, z), ty)
				record_mission("magnet_lord", 1)
	for _sample in range(96):
		var dx: int = randi_range(-radius, radius); var dy: int = randi_range(-radius, radius); var dz: int = randi_range(-radius, radius)
		if (dx == 0 and dy == 0 and dz == 0) or dx * dx + dy * dy + dz * dz > radius * radius: continue
		var px: int = x + dx; var py: int = y + dy; var pz: int = z + dz
		if not _in_bounds(px, py, pz): continue
		var pi: int = _idx(px, py, pz)
		if _updated[pi] != 0 or (not Elements.is_magnetic(grid[pi]) and matter_flags[pi] == 0): continue
		var sx_s: int = signi(dx) if repel else -signi(dx)
		var sy_s: int = signi(dy) if repel else -signi(dy)
		var sz_s: int = signi(dz) if repel else -signi(dz)
		if _pull_cell_step(pi, px, py, pz, sx_s, sy_s, sz_s, false):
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
				if dist_sq > r_sq: continue
				var px: int = center.x + dx; var py: int = center.y + dy; var pz: int = center.z + dz
				if not _in_bounds(px, py, pz): continue
				var pi: int = _idx(px, py, pz)
				var mat: int = grid[pi]
				if mat == Elements.CLONE or mat == Elements.VOID or mat == Elements.GPUMP or mat == Elements.MAGNET:
					continue
				if Elements.is_explosive(mat) and not (dx == 0 and dy == 0 and dz == 0):
					grid[pi] = Elements.FIRE; life[pi] = randi_range(10, 22); aux_data[pi] = 0; temp[pi] = 950.0; _updated[pi] = 1
					var chain_r: int = 4 if mat == Elements.TNT else (3 if mat == PeriodicTable.z_to_id(1) else 2)
					_queue_explosion(Vector3i(px, py, pz), chain_r)
					continue
				if dist_sq >= r_sq - 4 and randf() < 0.55:
					grid[pi] = Elements.FIRE if randf() < 0.65 else Elements.SMOKE
					life[pi] = randi_range(12, 32); color_seed[pi] = randi() & 0xFF; aux_data[pi] = 0
					temp[pi] = 850.0 if grid[pi] == Elements.FIRE else 260.0
				else:
					grid[pi] = Elements.EMPTY; life[pi] = 0; aux_data[pi] = 0; temp[pi] = Elements.AMBIENT_TEMP
				_updated[pi] = 1
				_mark_layer_near(py)
	_dirty = true


func _is_powder_sinkable(mat: int) -> bool:
	if (
		mat == Elements.WATER or mat == Elements.OIL or mat == Elements.SMOKE or mat == Elements.LAVA
		or mat == Elements.ACID or mat == Elements.NITROGEN or mat == Elements.CURE or mat == Elements.FIRE
	):
		return true
	if CustomElements.is_custom_id(mat):
		var cst: int = int(CustomElements.get_entry(CustomElements.id_to_z(mat))["state"])
		return cst == CustomElements.CSTATE_GAS or cst == CustomElements.CSTATE_LIQUID
	if PeriodicTable.is_chem_id(mat):
		return PeriodicTable.get_state(PeriodicTable.id_to_z(mat)) == PeriodicTable.STATE_GAS
	return false


func _step_powder(x: int, y: int, z: int, i: int) -> void:
	if gravity_dir == 0: return
	var ny: int = y + gravity_dir
	if ny < 0 or ny >= size_y: return
	var below_i: int = _idx(x, ny, z)
	var below_mat: int = grid[below_i]
	if below_mat == Elements.EMPTY:
		_move_cell(i, below_i, ny)
		return
	if _is_powder_sinkable(below_mat):
		_swap_cells(i, below_i); _mark_layer_near(ny); return
	var start: int = randi() % DIAGONAL_DIRS.size()
	for k in range(DIAGONAL_DIRS.size()):
		var dir: Vector2i = DIAGONAL_DIRS[(start + k) % DIAGONAL_DIRS.size()]
		var nx: int = x + dir.x; var nz: int = z + dir.y
		if _in_bounds(nx, ny, nz):
			var ni: int = _idx(nx, ny, nz)
			var nmat: int = grid[ni]
			if nmat == Elements.EMPTY: _move_cell(i, ni, ny); return
			if nmat == Elements.WATER or nmat == Elements.OIL or nmat == Elements.ACID or nmat == Elements.NITROGEN or nmat == Elements.CURE:
				_swap_cells(i, ni); _mark_layer_near(ny); return


func _step_water(x: int, y: int, z: int, i: int) -> void:
	if gravity_dir != 0:
		var ny: int = y + gravity_dir
		if ny >= 0 and ny < size_y:
			var below_i: int = _idx(x, ny, z)
			var below_mat: int = grid[below_i]
			if below_mat == Elements.EMPTY: _move_cell(i, below_i, ny); return
			if below_mat == Elements.OIL: _swap_cells(i, below_i); _mark_layer_near(ny); return
			var d_start: int = randi() % HORIZONTAL_DIRS.size()
			for k in range(HORIZONTAL_DIRS.size()):
				var dir: Vector2i = HORIZONTAL_DIRS[(d_start + k) % HORIZONTAL_DIRS.size()]
				var nx: int = x + dir.x; var nz: int = z + dir.y
				if _in_bounds(nx, ny, nz) and grid[_idx(nx, ny, nz)] == Elements.EMPTY:
					_move_cell(i, _idx(nx, ny, nz), ny); return
	var h_start: int = randi() % HORIZONTAL_DIRS.size()
	for k in range(HORIZONTAL_DIRS.size()):
		var dir: Vector2i = HORIZONTAL_DIRS[(h_start + k) % HORIZONTAL_DIRS.size()]
		var nx: int = x + dir.x; var nz: int = z + dir.y
		if _in_bounds(nx, y, nz) and grid[_idx(nx, y, nz)] == Elements.EMPTY:
			_move_cell(i, _idx(nx, y, nz), y); return


func _step_oil(x: int, y: int, z: int, i: int) -> void:
	if gravity_dir != 0:
		# Flotabilidad del aceite: si tiene agua o ácido encima, sube flotando
		var above_y: int = y - gravity_dir
		if grid[i] == Elements.OIL and above_y >= 0 and above_y < size_y:
			var above_i: int = _idx(x, above_y, z)
			var amat: int = grid[above_i]
			if amat == Elements.WATER or amat == Elements.ACID:
				_swap_cells(i, above_i); _mark_layer_near(above_y); return
		var ny: int = y + gravity_dir
		if ny >= 0 and ny < size_y:
			var below_i: int = _idx(x, ny, z)
			if grid[below_i] == Elements.EMPTY: _move_cell(i, below_i, ny); return
			var d_start: int = randi() % HORIZONTAL_DIRS.size()
			for k in range(HORIZONTAL_DIRS.size()):
				var dir: Vector2i = HORIZONTAL_DIRS[(d_start + k) % HORIZONTAL_DIRS.size()]
				var nx: int = x + dir.x; var nz: int = z + dir.y
				if _in_bounds(nx, ny, nz) and grid[_idx(nx, ny, nz)] == Elements.EMPTY:
					_move_cell(i, _idx(nx, ny, nz), ny); return
	var h_start: int = randi() % HORIZONTAL_DIRS.size()
	for k in range(HORIZONTAL_DIRS.size()):
		var dir: Vector2i = HORIZONTAL_DIRS[(h_start + k) % HORIZONTAL_DIRS.size()]
		var nx: int = x + dir.x; var nz: int = z + dir.y
		if _in_bounds(nx, y, nz) and grid[_idx(nx, y, nz)] == Elements.EMPTY:
			_move_cell(i, _idx(nx, y, nz), y); return


func _step_lava(x: int, y: int, z: int, i: int) -> void:
	if randf() < 0.12: color_seed[i] = randi() & 0xFF; _dirty = true
	if reactions_enabled:
		for offset in NEIGHBORS_6:
			var nx: int = x + offset.x; var ny: int = y + offset.y; var nz: int = z + offset.z
			if not _in_bounds(nx, ny, nz): continue
			var ni: int = _idx(nx, ny, nz)
			var nmat: int = grid[ni]
			if nmat == Elements.WATER:
				grid[i] = Elements.STONE; temp[i] = 350.0; color_seed[i] = randi() & 0xFF
				grid[ni] = Elements.SMOKE; life[ni] = randi_range(24, 48); temp[ni] = 160.0
				_updated[i] = 1; _updated[ni] = 1; _dirty = true
				if _sfx != null: _sfx.play("sizzle")
				return
			elif nmat == Elements.ICE or nmat == Elements.SNOW:
				grid[ni] = Elements.WATER; temp[ni] = 45.0; color_seed[ni] = randi() & 0xFF; _updated[ni] = 1; _dirty = true
			elif Elements.is_explosive(nmat):
				grid[ni] = Elements.FIRE; life[ni] = 12; temp[ni] = 950.0
				_queue_explosion(Vector3i(nx, ny, nz), 4 if nmat == Elements.TNT else 2); _updated[ni] = 1
			elif Elements.is_flammable(nmat) and randf() < (0.45 if nmat == Elements.OIL else 0.18):
				grid[ni] = Elements.FIRE; life[ni] = randi_range(16, 36); temp[ni] = 850.0; color_seed[ni] = randi() & 0xFF; _updated[ni] = 1; _dirty = true
	if gravity_dir != 0:
		var ny: int = y + gravity_dir
		if ny >= 0 and ny < size_y:
			if grid[_idx(x, ny, z)] == Elements.EMPTY: _move_cell(i, _idx(x, ny, z), ny); return
			if randf() < 0.45:
				var d_start: int = randi() % HORIZONTAL_DIRS.size()
				for k in range(HORIZONTAL_DIRS.size()):
					var dir: Vector2i = HORIZONTAL_DIRS[(d_start + k) % HORIZONTAL_DIRS.size()]
					var nx: int = x + dir.x; var nz: int = z + dir.y
					if _in_bounds(nx, ny, nz) and grid[_idx(nx, ny, nz)] == Elements.EMPTY:
						_move_cell(i, _idx(nx, ny, nz), ny); return
	if randf() < 0.25:
		var h_start: int = randi() % HORIZONTAL_DIRS.size()
		for k in range(HORIZONTAL_DIRS.size()):
			var dir: Vector2i = HORIZONTAL_DIRS[(h_start + k) % HORIZONTAL_DIRS.size()]
			var nx: int = x + dir.x; var nz: int = z + dir.y
			if _in_bounds(nx, y, nz) and grid[_idx(nx, y, nz)] == Elements.EMPTY:
				_move_cell(i, _idx(nx, y, nz), y); return


func _step_acid(x: int, y: int, z: int, i: int) -> void:
	if reactions_enabled:
		var start_n: int = randi() % NEIGHBORS_6.size()
		for k in range(NEIGHBORS_6.size()):
			var offset: Vector3i = NEIGHBORS_6[(start_n + k) % NEIGHBORS_6.size()]
			var nx: int = x + offset.x; var ny: int = y + offset.y; var nz: int = z + offset.z
			if not _in_bounds(nx, ny, nz): continue
			var ni: int = _idx(nx, ny, nz)
			var nmat: int = grid[ni]
			if nmat != Elements.EMPTY and not Elements.is_acid_proof(nmat):
				if randf() < 0.30:
					grid[ni] = Elements.SMOKE if randf() < 0.45 else Elements.EMPTY
					life[ni] = randi_range(16, 36) if grid[ni] == Elements.SMOKE else 0
					aux_data[ni] = 0; temp[ni] = 75.0 if grid[ni] == Elements.SMOKE else Elements.AMBIENT_TEMP; _updated[ni] = 1
					if randf() < 0.65: grid[i] = Elements.EMPTY; life[i] = 0; temp[i] = Elements.AMBIENT_TEMP
					_updated[i] = 1; _dirty = true
					if _sfx != null: _sfx.play("sizzle")
					return
	# El ácido es más denso que el agua y el aceite: se hunde bajo ellos
	if gravity_dir != 0:
		var ny: int = y + gravity_dir
		if ny >= 0 and ny < size_y:
			var bi: int = _idx(x, ny, z)
			var bmat: int = grid[bi]
			if bmat == Elements.OIL or bmat == Elements.WATER:
				_swap_cells(i, bi); _mark_layer_near(ny); return
	_step_oil(x, y, z, i)


func _step_nitrogen(x: int, y: int, z: int, i: int) -> void:
	if reactions_enabled:
		if life[i] <= 1:
			grid[i] = Elements.SMOKE; life[i] = randi_range(16, 32); temp[i] = -60.0; _dirty = true; return
		life[i] -= 1
		for offset in NEIGHBORS_6:
			var nx: int = x + offset.x; var ny: int = y + offset.y; var nz: int = z + offset.z
			if not _in_bounds(nx, ny, nz): continue
			var ni: int = _idx(nx, ny, nz)
			var nmat: int = grid[ni]
			if nmat == Elements.WATER:
				grid[ni] = Elements.ICE; temp[ni] = -40.0; color_seed[ni] = randi() & 0xFF; _updated[ni] = 1; _dirty = true
				life[i] = maxi(1, life[i] - 5)
				record_mission("cryo_master", 1)
			elif nmat == Elements.LAVA:
				grid[ni] = Elements.STONE; temp[ni] = 120.0; color_seed[ni] = randi() & 0xFF
				grid[i] = Elements.SMOKE; life[i] = randi_range(20, 40); _updated[i] = 1; _updated[ni] = 1; _dirty = true
				if _sfx != null: _sfx.play("sizzle")
				return
			elif nmat == Elements.FIRE:
				grid[ni] = Elements.SMOKE; life[ni] = randi_range(14, 28); temp[ni] = 40.0; _updated[ni] = 1; _dirty = true
			elif nmat == Elements.VIRUS:
				grid[ni] = Elements.EMPTY; life[ni] = 0; temp[ni] = -80.0; _updated[ni] = 1; _dirty = true
	_step_oil(x, y, z, i)


func _step_clone(x: int, y: int, z: int, i: int) -> void:
	var stored: int = aux_data[i]
	if stored == Elements.EMPTY:
		for offset in NEIGHBORS_6:
			var nx: int = x + offset.x; var ny: int = y + offset.y; var nz: int = z + offset.z
			if not _in_bounds(nx, ny, nz): continue
			var nmat: int = grid[_idx(nx, ny, nz)]
			if nmat != Elements.EMPTY and nmat != Elements.CLONE and nmat != Elements.VOID and nmat != Elements.GPUMP and nmat != Elements.MAGNET:
				aux_data[i] = nmat; _dirty = true; return
		return
	if randf() > 0.35: return
	var start: int = randi() % NEIGHBORS_6.size()
	for k in range(NEIGHBORS_6.size()):
		var d: int = (start + k) % NEIGHBORS_6.size()
		var offset: Vector3i = Elements.DIR_6[d]
		var nx: int = x + offset.x; var ny: int = y + offset.y; var nz: int = z + offset.z
		if _in_bounds(nx, ny, nz) and grid[_idx(nx, ny, nz)] == Elements.EMPTY:
			var spawn_aux: int = d if (stored == Elements.NEUTRON or stored == Elements.PHOTON) else -1
			set_voxel(nx, ny, nz, stored, spawn_aux); _updated[_idx(nx, ny, nz)] = 1; return


func _step_event_horizon(x: int, y: int, z: int, i: int) -> void:
	# Capa exterior negra del Agujero Negro: absorbe todo lo que la toca y se desvanece si muere la singularidad
	for off in NEIGHBORS_6:
		var nx: int = x + off.x; var ny: int = y + off.y; var nz: int = z + off.z
		if not _in_bounds(nx, ny, nz): continue
		var ni: int = _idx(nx, ny, nz)
		var nm: int = grid[ni]
		if nm != Elements.EMPTY and not Elements.is_blackhole_part(nm) and not Elements.is_special_block(nm):
			_record_bh_eaten(nm)
			grid[ni] = Elements.EMPTY; life[ni] = 0; aux_data[ni] = 0; temp[ni] = Elements.AMBIENT_TEMP
			_updated[ni] = 1; _mark_layer_near(ny); _dirty = true
	if life[i] <= 1:
		grid[i] = Elements.EMPTY; life[i] = 0; aux_data[i] = 0; temp[i] = Elements.AMBIENT_TEMP
		_dirty = true
	else:
		life[i] -= 1


func _step_light_block(_x: int, _y: int, _z: int, i: int) -> void:
	# aux == 0: Bloque de luz pintado manualmente (permanente). aux >= 1: Anillo de Einstein orbital!
	if aux_data[i] >= 1:
		color_seed[i] = (color_seed[i] + 19) & 0xFF
		_dirty = true
		if life[i] <= 1:
			grid[i] = Elements.EMPTY; life[i] = 0; aux_data[i] = 0; temp[i] = Elements.AMBIENT_TEMP
		else:
			life[i] -= 1


func _handle_bh_discoveries(discovered_z: Array[int]) -> void:
	for fz in discovered_z:
		if fz < CustomElements.MIN_Z or fz > CustomElements.MAX_Z:
			continue
		if CustomElements.has_z(fz):
			var nm: String = str(CustomElements.get_entry(fz)["name"])
			project_changed.emit(current_project_name, "Fusión completada: %s (#%d)" % [nm, fz])
		else:
			record_mission("chemistry_master", 1)
			new_particle_discovered.emit(fz)


func _explode_blackhole(cx: int, cy: int, cz: int, level: int) -> void:
	# 1. Limpiar singularidad y su capa exterior/anillo cercano
	var clean_r: int = level + 3
	var clean_r_sq: int = clean_r * clean_r
	for dy in range(-clean_r, clean_r + 1):
		var py: int = cy + dy
		if py < 0 or py >= size_y: continue
		for dz in range(-clean_r, clean_r + 1):
			var pz: int = cz + dz
			if pz < 0 or pz >= size_z: continue
			for dx in range(-clean_r, clean_r + 1):
				if dx * dx + dy * dy + dz * dz > clean_r_sq: continue
				var px: int = cx + dx
				if px < 0 or px >= size_x: continue
				var pi: int = _idx(px, py, pz)
				if Elements.is_blackhole_part(grid[pi]):
					grid[pi] = Elements.EMPTY; life[pi] = 0; aux_data[pi] = 0; temp[pi] = Elements.AMBIENT_TEMP
					_updated[pi] = 1; _mark_layer_near(py)

	# 2. Calcular fusiones por pares iguales (cada elemento solo se fusiona consigo mismo: Z + Z -> Z + 1)
	var eject_list: Array[int] = []
	var discovered_z: Array[int] = []
	var seen_disc: Dictionary = {}
	for mat in range(1, 256):
		var cnt: int = _bh_stomach[mat]
		if cnt <= 0:
			continue
		var pairs: int = cnt / 2
		var rem: int = cnt & 1
		if pairs > 0:
			var fz: int = Elements.fusion_next_z(mat)
			var fid: int = PeriodicTable.CHEM_BASE + fz
			var spawn_n: int = mini(pairs, 48)
			for _k in range(spawn_n):
				eject_list.append(fid)
			if fz >= CustomElements.MIN_Z and fz <= CustomElements.MAX_Z and not seen_disc.has(fz):
				seen_disc[fz] = true
				discovered_z.append(fz)
		if rem > 0 and eject_list.size() < 240:
			eject_list.append(mat)
	_bh_stomach.fill(0)

	# 3. Explosión masiva por todo el mapa lanzando la materia fusionada + destello de luz
	var max_span: int = maxi(8, mini(mini(size_x, size_z) / 2, 10 + level * 3))
	var placed: int = 0
	for fid in eject_list:
		if placed >= 220:
			break
		for _try in range(6):
			var rx: int = cx + randi_range(-max_span, max_span)
			var ry: int = cy + randi_range(-mini(max_span, size_y / 2), mini(max_span, size_y / 2))
			var rz: int = cz + randi_range(-max_span, max_span)
			if not _in_bounds(rx, ry, rz): continue
			var ri: int = _idx(rx, ry, rz)
			var rmat: int = grid[ri]
			if rmat == Elements.EMPTY or rmat == Elements.SMOKE or rmat == Elements.FIRE:
				set_voxel(rx, ry, rz, fid)
				_updated[ri] = 1
				placed += 1
				break

	# Destello luminoso de radiación final
	for _s in range(28 + level * 10):
		var sx: int = cx + randi_range(-4 - level, 4 + level)
		var sy: int = cy + randi_range(-4 - level, 4 + level)
		var sz: int = cz + randi_range(-4 - level, 4 + level)
		if _in_bounds(sx, sy, sz) and grid[_idx(sx, sy, sz)] == Elements.EMPTY:
			set_voxel(sx, sy, sz, Elements.SPARK, 36) # Chispas doradas
			life[_idx(sx, sy, sz)] = randi_range(16, 30)
			_updated[_idx(sx, sy, sz)] = 1

	explosion_happened.emit(1.4)
	if _sfx != null:
		_sfx.play("boom")
	_dirty = true
	if not discovered_z.is_empty():
		record_codex("new_particle")
		_handle_bh_discoveries(discovered_z)
	if placed > 0:
		record_codex("bh_fusion")


# --- ANTIMATERIA, ANTI-AGUJERO NEGRO, MOTOR ROTATORIO, ESTRELLA, PLANETA, PLASMA, PROPULSOR ---

func _step_antimatter_annihilate(x: int, y: int, z: int, i: int, mat: int) -> bool:
	for off in NEIGHBORS_6:
		var nx: int = x + off.x; var ny: int = y + off.y; var nz: int = z + off.z
		if not _in_bounds(nx, ny, nz): continue
		var ni: int = _idx(nx, ny, nz)
		var nm: int = grid[ni]
		if nm == Elements.EMPTY or matter_flags[ni] != 0 or Elements.is_blackhole_part(nm) or Elements.is_special_block(nm):
			continue
		# ¡ANIQUILACIÓN E = mc²! Explosión escalada por masa atómica Z + fotones gamma!
		var mass_z: int = PeriodicTable.id_to_z(mat) if PeriodicTable.is_chem_id(mat) else (CustomElements.id_to_z(mat) if CustomElements.is_custom_id(mat) else 20)
		var blast_r: int = clampi(2 + mass_z / 28, 2, 6)
		grid[i] = Elements.PHOTON; aux_data[i] = randi() % 6; life[i] = 48; matter_flags[i] = 0; temp[i] = 2600.0
		grid[ni] = Elements.PLASMA; aux_data[ni] = 0; life[ni] = 45; matter_flags[ni] = 0; temp[ni] = 2800.0
		_updated[i] = 1; _updated[ni] = 1
		_queue_explosion(Vector3i(x, y, z), blast_r)
		record_mission("antimatter_lab", 1)
		record_codex("antimatter_boom")
		_dirty = true
		return true
	return false


func _explode_anti_blackhole(cx: int, cy: int, cz: int, level: int) -> void:
	# Limpiar anti-singularidad, horizonte blanco y anillo azul-violeta
	var clean_r: int = level + 3
	var clean_r_sq: int = clean_r * clean_r
	for dy in range(-clean_r, clean_r + 1):
		var py: int = cy + dy
		if py < 0 or py >= size_y: continue
		for dz in range(-clean_r, clean_r + 1):
			var pz: int = cz + dz
			if pz < 0 or pz >= size_z: continue
			for dx in range(-clean_r, clean_r + 1):
				if dx * dx + dy * dy + dz * dz > clean_r_sq: continue
				var px: int = cx + dx
				if px < 0 or px >= size_x: continue
				var pi: int = _idx(px, py, pz)
				if Elements.is_blackhole_part(grid[pi]):
					grid[pi] = Elements.EMPTY; life[pi] = 0; aux_data[pi] = 0; matter_flags[pi] = 0; temp[pi] = Elements.AMBIENT_TEMP
					_updated[pi] = 1; _mark_layer_near(py)

	# Convierte materia normal tragada en su ANTIELEMENTO del MISMO Z (ej: H-1 -> Anti-H-1)!
	var eject_list: Array[int] = []
	for mat in range(1, 256):
		var cnt: int = _bh_stomach[mat]
		if cnt <= 0: continue
		var spawn_n: int = mini(cnt, 40)
		for _k in range(spawn_n):
			eject_list.append(mat)
	_bh_stomach.fill(0)

	var max_span: int = maxi(8, mini(mini(size_x, size_z) / 2, 10 + level * 3))
	var placed: int = 0
	for fid in eject_list:
		if placed >= 200: break
		for _try in range(6):
			var rx: int = cx + randi_range(-max_span, max_span)
			var ry: int = cy + randi_range(-mini(max_span, size_y / 2), mini(max_span, size_y / 2))
			var rz: int = cz + randi_range(-max_span, max_span)
			if not _in_bounds(rx, ry, rz): continue
			var ri: int = _idx(rx, ry, rz)
			if grid[ri] == Elements.EMPTY:
				set_voxel(rx, ry, rz, fid, -1, true) # ¡Nace como ANTIELEMENTO del mismo Z!
				_updated[ri] = 1; placed += 1; break

	for _s in range(28 + level * 8):
		var sx: int = cx + randi_range(-4 - level, 4 + level)
		var sy: int = cy + randi_range(-4 - level, 4 + level)
		var sz: int = cz + randi_range(-4 - level, 4 + level)
		if _in_bounds(sx, sy, sz) and grid[_idx(sx, sy, sz)] == Elements.EMPTY:
			set_voxel(sx, sy, sz, Elements.SPARK, 165) # Chispas cian-violeta
			life[_idx(sx, sy, sz)] = randi_range(16, 28); _updated[_idx(sx, sy, sz)] = 1

	explosion_happened.emit(1.3)
	if _sfx != null: _sfx.play("boom")
	if placed > 0: record_codex("anti_bh_invert")
	_dirty = true


func _step_anti_void(x: int, y: int, z: int, i: int) -> void:
	var level: int = clampi(aux_data[i], 1, 5)
	aux_data[i] = level
	if life[i] == 0: life[i] = 180
	var horizon_r: int = 1 if level == 1 else (2 if level <= 3 else 3)
	var horizon_r_sq: int = horizon_r * horizon_r
	var ring_in: int = horizon_r + 1
	var ring_out: int = horizon_r + 2
	var eaten_this_tick: int = 0

	# Comprobar si está rodeado de bloques especiales
	var sp_dirs: int = 0; var val_dirs: int = 0
	for off in NEIGHBORS_6:
		var found: bool = false; var okd: bool = false
		for sd in range(1, horizon_r + 3):
			var tx: int = x + off.x * sd; var ty: int = y + off.y * sd; var tz: int = z + off.z * sd
			if not _in_bounds(tx, ty, tz): break
			okd = true
			if Elements.is_special_block(grid[_idx(tx, ty, tz)]): found = true; break
		if okd:
			val_dirs += 1
			if found: sp_dirs += 1
	var eat_specials: bool = (val_dirs > 0 and sp_dirs >= maxi(4, val_dirs - 1))

	# Horizonte blanco-azulado (EVENT_HORIZON aux=1) + anillo eléctrico (LIGHT_BLOCK aux=3)
	for dy in range(-horizon_r, horizon_r + 1):
		var py: int = y + dy
		if py < 0 or py >= size_y: continue
		for dz in range(-horizon_r, horizon_r + 1):
			var pz: int = z + dz
			if pz < 0 or pz >= size_z: continue
			for dx in range(-horizon_r, horizon_r + 1):
				var dsq: int = dx * dx + dy * dy + dz * dz
				if dsq == 0 or dsq > horizon_r_sq: continue
				var px: int = x + dx
				if px < 0 or px >= size_x: continue
				var ni: int = _idx(px, py, pz)
				var nm: int = grid[ni]
				if nm == Elements.ANTI_VOID or nm == Elements.VOID: continue
				if Elements.is_special_block(nm) and not eat_specials: continue
				if nm != Elements.EMPTY and not Elements.is_blackhole_part(nm):
					_record_bh_eaten(nm); eaten_this_tick += 1
				grid[ni] = Elements.EVENT_HORIZON; aux_data[ni] = 1; life[ni] = 6; matter_flags[ni] = 0
				_updated[ni] = 1; _mark_layer_near(py); _dirty = true

	for dz in range(-ring_out, ring_out + 1):
		var pz: int = z + dz
		if pz < 0 or pz >= size_z: continue
		for dx in range(-ring_out, ring_out + 1):
			var px: int = x + dx
			if px < 0 or px >= size_x: continue
			var d2: int = dx * dx + dz * dz
			if d2 >= ring_in * ring_in and d2 <= ring_out * ring_out:
				var li: int = _idx(px, y, pz)
				if grid[li] == Elements.EMPTY or grid[li] == Elements.LIGHT_BLOCK:
					grid[li] = Elements.LIGHT_BLOCK; aux_data[li] = 3; life[li] = 6; matter_flags[li] = 0
					color_seed[li] = ((dx * 19 + dz * 29 + _tick_counter * 15) & 0xFF)
					_updated[li] = 1; _mark_layer_near(y); _dirty = true

	# Succión cercana + pozo gravitacional
	var near_r: int = horizon_r + 3
	var near_r_sq: int = near_r * near_r
	for dy in range(-near_r, near_r + 1):
		var py: int = y + dy
		if py < 0 or py >= size_y: continue
		for dz in range(-near_r, near_r + 1):
			var pz: int = z + dz
			if pz < 0 or pz >= size_z: continue
			for dx in range(-near_r, near_r + 1):
				var dsq: int = dx * dx + dy * dy + dz * dz
				if dsq <= horizon_r_sq or dsq > near_r_sq: continue
				var px: int = x + dx
				if px < 0 or px >= size_x: continue
				var pi: int = _idx(px, py, pz)
				var pm: int = grid[pi]
				if pm == Elements.EMPTY or _updated[pi] != 0 or Elements.is_blackhole_part(pm): continue
				if Elements.is_special_block(pm) and not eat_specials: continue
				if _is_mobile_cell(pm, pi) or randf() < 0.25:
					if _pull_cell_step(pi, px, py, pz, -signi(dx), -signi(dy), -signi(dz), true):
						if grid[pi] == Elements.EMPTY: eaten_this_tick += 1

	if eaten_this_tick > 0:
		var nl: int = int(life[i]) + mini(26, eaten_this_tick * 4)
		if nl >= 250 and level < 5:
			aux_data[i] = level + 1; life[i] = 195; _dirty = true
			if _sfx != null: _sfx.play("pop")
		else:
			life[i] = mini(255, nl)
	elif reactions_enabled and (_tick_counter & 1) == 0:
		if life[i] <= 2:
			_explode_anti_blackhole(x, y, z, level)
			return
		life[i] -= 1


func _step_rotary_motor(x: int, y: int, z: int, i: int) -> void:
	# Gira 90° en 3D toda la estructura sólida conectada alrededor del eje (X/Y/Z) cuando recibe electricidad!
	if (_tick_counter % 6) != 0:
		return
	if not _has_powered_neighbor(x, y, z):
		return
	var mode: int = aux_data[i] % 6
	var axis: int = mode % 3 # 0=Y, 1=X, 2=Z
	var ccw: bool = mode >= 3
	var max_r: int = 6

	# BFS sobre bloques conectados alrededor del motor (excluyendo el propio motor y baterías/interruptores fijos)
	var visited: Dictionary = {i: true}
	var queue: Array[Vector3i] = [Vector3i(x, y, z)]
	var moving: Array[Dictionary] = []
	while not queue.is_empty() and moving.size() < 120:
		var cur: Vector3i = queue.pop_front()
		for off in NEIGHBORS_6:
			var nx: int = cur.x + off.x; var ny: int = cur.y + off.y; var nz: int = cur.z + off.z
			if not _in_bounds(nx, ny, nz): continue
			if abs(nx - x) > max_r or abs(ny - y) > max_r or abs(nz - z) > max_r: continue
			var ni: int = _idx(nx, ny, nz)
			if visited.has(ni): continue
			var nm: int = grid[ni]
			if nm == Elements.EMPTY or nm == Elements.BATTERY or nm == Elements.SWITCH or nm == Elements.ROTARY_MOTOR or Elements.is_blackhole_part(nm):
				continue
			visited[ni] = true
			queue.append(Vector3i(nx, ny, nz))
			moving.append({
				"pos": Vector3i(nx, ny, nz), "idx": ni, "mat": nm, "seed": color_seed[ni],
				"life": life[ni], "aux": aux_data[ni], "temp": temp[ni], "anti": matter_flags[ni],
			})
	if moving.is_empty():
		return

	# Verificar que todos los destinos rotados 90° estén dentro de límites y libres (o parte del mismo grupo)
	var dests: Array[Vector3i] = []
	for item in moving:
		var p: Vector3i = item["pos"]
		var dx: int = p.x - x; var dy: int = p.y - y; var dz: int = p.z - z
		var rx: int = dx; var ry: int = dy; var rz: int = dz
		if axis == 0: # Giro alrededor de Y
			rx = -dz if not ccw else dz
			rz = dx if not ccw else -dx
		elif axis == 1: # Giro alrededor de X
			ry = -dz if not ccw else dz
			rz = dy if not ccw else -dy
		else: # Giro alrededor de Z
			rx = -dy if not ccw else dy
			ry = dx if not ccw else -dx
		var dp := Vector3i(x + rx, y + ry, z + rz)
		if not _in_bounds(dp.x, dp.y, dp.z):
			return
		var di: int = _idx(dp.x, dp.y, dp.z)
		if grid[di] != Elements.EMPTY and not visited.has(di):
			return
		dests.append(dp)

	# Aplicar rotación atómica en 2 pasos
	for item in moving:
		var oi: int = item["idx"]
		grid[oi] = Elements.EMPTY; life[oi] = 0; aux_data[oi] = 0; matter_flags[oi] = 0; temp[oi] = Elements.AMBIENT_TEMP
	for k in range(moving.size()):
		var item: Dictionary = moving[k]
		var dp: Vector3i = dests[k]
		var di: int = _idx(dp.x, dp.y, dp.z)
		grid[di] = item["mat"]; color_seed[di] = item["seed"]; life[di] = item["life"]
		aux_data[di] = item["aux"]; temp[di] = item["temp"]; matter_flags[di] = item["anti"]
		_updated[di] = 1; _mark_layer_near(dp.y)
	record_codex("rotary_gear")
	_dirty = true


func _step_star_core(x: int, y: int, z: int, i: int) -> void:
	color_seed[i] = randi() & 0xFF
	temp[i] = 2800.0
	_dirty = true
	if life[i] == 0: life[i] = 220

	var fused_h: bool = false
	# Atrae Hidrógeno (H-1) cercano y lo fusiona en Helio (He-2) emitiendo luz/fotones!
	for dy in range(-3, 4):
		var py: int = y + dy
		if py < 0 or py >= size_y: continue
		for dz in range(-3, 4):
			var pz: int = z + dz
			if pz < 0 or pz >= size_z: continue
			for dx in range(-3, 4):
				var dsq: int = dx * dx + dy * dy + dz * dz
				if dsq == 0 or dsq > 9: continue
				var px: int = x + dx
				if px < 0 or px >= size_x: continue
				var pi: int = _idx(px, py, pz)
				var pm: int = grid[pi]
				if pm == PeriodicTable.z_to_id(1) and reactions_enabled:
					if dsq <= 2:
						# Fusión estelar H-1 -> He-2!
						grid[pi] = PeriodicTable.z_to_id(2)
						temp[pi] = 1800.0; _updated[pi] = 1; fused_h = true
						record_mission("star_architect", 1)
						record_codex("star_fusion")
					else:
						_pull_cell_step(pi, px, py, pz, -signi(dx), -signi(dy), -signi(dz), false)

	# Emite fotones brillantes ocasionalmente
	if randf() < 0.14:
		var d: int = randi() % 6
		var off: Vector3i = Elements.DIR_6[d]
		var nx: int = x + off.x; var ny: int = y + off.y; var nz: int = z + off.z
		if _in_bounds(nx, ny, nz) and grid[_idx(nx, ny, nz)] == Elements.EMPTY:
			set_voxel(nx, ny, nz, Elements.PHOTON, d); _updated[_idx(nx, ny, nz)] = 1

	if fused_h:
		life[i] = mini(255, int(life[i]) + 18)
	elif reactions_enabled and (_tick_counter & 1) == 0:
		if life[i] <= 2:
			# ¡SUPERNOVA -> NACE UN AGUJERO NEGRO GARGANTÚA!
			_queue_explosion(Vector3i(x, y, z), 5)
			set_voxel(x, y, z, Elements.VOID, 2)
			life[i] = 200
			record_mission("star_architect", 1)
			record_codex("supernova_birth")
			return
		life[i] -= 1


func _step_planet_core(x: int, y: int, z: int, _i: int) -> void:
	# Gravedad esférica 360° determinista (radio 7) + alcance lejano (radio 13)!
	var inner_r: int = 7
	var inner_sq: int = inner_r * inner_r
	var radius: int = 13
	var r_sq: int = radius * radius
	var pulled: bool = false
	for dy in range(-inner_r, inner_r + 1):
		var py: int = y + dy
		if py < 0 or py >= size_y or _layer_active[py] == 0: continue
		for dz in range(-inner_r, inner_r + 1):
			var pz: int = z + dz
			if pz < 0 or pz >= size_z: continue
			for dx in range(-inner_r, inner_r + 1):
				var dsq: int = dx * dx + dy * dy + dz * dz
				if dsq <= 1 or dsq > inner_sq: continue
				var px: int = x + dx
				if px < 0 or px >= size_x: continue
				var pi: int = _idx(px, py, pz)
				if grid[pi] == Elements.EMPTY or _updated[pi] != 0 or not _is_mobile_cell(grid[pi], pi): continue
				if _pull_cell_step(pi, px, py, pz, -signi(dx), -signi(dy), -signi(dz), false):
					pulled = true
	for _s in range(140):
		var dx: int = randi_range(-radius, radius); var dy: int = randi_range(-radius, radius); var dz: int = randi_range(-radius, radius)
		var dsq: int = dx * dx + dy * dy + dz * dz
		if dsq <= inner_sq or dsq > r_sq: continue
		var px: int = x + dx; var py: int = y + dy; var pz: int = z + dz
		if not _in_bounds(px, py, pz): continue
		var pi: int = _idx(px, py, pz)
		if grid[pi] == Elements.EMPTY or _updated[pi] != 0 or not _is_mobile_cell(grid[pi], pi): continue
		if _pull_cell_step(pi, px, py, pz, -signi(dx), -signi(dy), -signi(dz), false):
			pulled = true
	if pulled:
		record_codex("planet_gravity")


func _step_plasma(x: int, y: int, z: int, i: int) -> void:
	if life[i] <= 1:
		grid[i] = Elements.FIRE if randf() < 0.35 else Elements.EMPTY
		life[i] = 14 if grid[i] == Elements.FIRE else 0
		temp[i] = 900.0 if grid[i] == Elements.FIRE else Elements.AMBIENT_TEMP
		_dirty = true; return
	life[i] -= 1
	color_seed[i] = randi() & 0xFF
	_dirty = true
	# El Plasma energiza cables metálicos adyacentes (¡generador Tokamak!)
	for off in NEIGHBORS_6:
		var nx: int = x + off.x; var ny: int = y + off.y; var nz: int = z + off.z
		if not _in_bounds(nx, ny, nz): continue
		var ni: int = _idx(nx, ny, nz)
		var nm: int = grid[ni]
		if nm == Elements.METAL or (PeriodicTable.is_chem_id(nm) and PeriodicTable.is_conductive_metal(PeriodicTable.id_to_z(nm))):
			if aux_data[ni] == 0:
				aux_data[ni] = 5; _updated[ni] = 1
				record_mission("tokamak_engineer", 1)
				record_codex("plasma_tokamak")
	var dx: int = randi_range(-1, 1); var dy: int = randi_range(-1, 1); var dz: int = randi_range(-1, 1)
	if _in_bounds(x + dx, y + dy, z + dz):
		var ni: int = _idx(x + dx, y + dy, z + dz)
		if grid[ni] == Elements.EMPTY:
			_move_cell(i, ni, y + dy)


func _step_thruster(x: int, y: int, z: int, i: int) -> void:
	# Propulsor 3D: activo si tiene electricidad o fuego/combustible adyacente
	var powered: bool = _has_powered_neighbor(x, y, z)
	var fuel_idx: int = -1
	for off in NEIGHBORS_6:
		var nx: int = x + off.x; var ny: int = y + off.y; var nz: int = z + off.z
		if not _in_bounds(nx, ny, nz): continue
		var ni: int = _idx(nx, ny, nz)
		var nm: int = grid[ni]
		if nm == Elements.FIRE or nm == Elements.PLASMA:
			powered = true
		elif nm == PeriodicTable.z_to_id(1) or nm == PeriodicTable.z_to_id(8) or nm == Elements.OIL:
			fuel_idx = ni
	if not powered:
		return
	var d: int = aux_data[i] % 6
	var fwd: Vector3i = Elements.DIR_6[d]
	# Expulsar chorro de plasma/fuego hacia atrás (-fwd)
	for dist in range(1, 4):
		var ex: int = x - fwd.x * dist; var ey: int = y - fwd.y * dist; var ez: int = z - fwd.z * dist
		if _in_bounds(ex, ey, ez) and grid[_idx(ex, ey, ez)] == Elements.EMPTY:
			set_voxel(ex, ey, ez, Elements.PLASMA if (fuel_idx >= 0 and dist == 1) else Elements.FIRE)
			_updated[_idx(ex, ey, ez)] = 1
	if fuel_idx >= 0 and randf() < 0.25:
		grid[fuel_idx] = Elements.EMPTY; life[fuel_idx] = 0; _dirty = true
	record_codex("rocket_launch")
	# Impulsar el bloque (y pequeña columna delante de él) hacia adelante cada 2 ticks!
	if (_tick_counter & 1) == 0:
		var chain: Array[Vector3i] = [Vector3i(x, y, z)]
		for step_k in range(1, 6):
			var px: int = x + fwd.x * step_k; var py: int = y + fwd.y * step_k; var pz: int = z + fwd.z * step_k
			if not _in_bounds(px, py, pz): return
			var pm: int = grid[_idx(px, py, pz)]
			if pm == Elements.EMPTY:
				# Mover toda la cadena 1 paso hacia fwd (del frente hacia atrás)
				for c_i in range(chain.size() - 1, -1, -1):
					var cp: Vector3i = chain[c_i]
					var np: Vector3i = cp + fwd
					_move_cell(_idx(cp.x, cp.y, cp.z), _idx(np.x, np.y, np.z), np.y)
				return
			if Elements.is_blackhole_part(pm): return
			chain.append(Vector3i(px, py, pz))


func _step_void(x: int, y: int, z: int, i: int) -> void:
	# Inicializar compatibilidad si venía de un mapa antiguo con aux=0 o life=0
	var level: int = clampi(aux_data[i], 1, 5)
	if aux_data[i] != level:
		aux_data[i] = level
	if life[i] == 0:
		life[i] = 180

	var horizon_r: int = 1 if level == 1 else (2 if level <= 3 else 3)
	var horizon_r_sq: int = horizon_r * horizon_r
	var ring_in: int = horizon_r + 1
	var ring_out: int = horizon_r + (2 if level < 5 else 3)
	var ring_in_sq: int = ring_in * ring_in
	var ring_out_sq: int = ring_out * ring_out
	var eaten_this_tick: int = 0

	# 0. Comprobar si está RODEADO de bloques especiales (en cuyo caso rompe el cerco y SE LOS TRAGA!)
	var special_dirs: int = 0
	var valid_dirs: int = 0
	for off in NEIGHBORS_6:
		var found_sp: bool = false
		var dir_valid: bool = false
		for step_d in range(1, horizon_r + 3):
			var tx: int = x + off.x * step_d; var ty: int = y + off.y * step_d; var tz: int = z + off.z * step_d
			if not _in_bounds(tx, ty, tz): break
			dir_valid = true
			if Elements.is_special_block(grid[_idx(tx, ty, tz)]):
				found_sp = true
				break
		if dir_valid:
			valid_dirs += 1
			if found_sp:
				special_dirs += 1
	var eat_specials: bool = (valid_dirs > 0 and special_dirs >= maxi(4, valid_dirs - 1))

	# 1. Mantener capa exterior (Horizonte de sucesos) y absorber cualquier materia que entre
	for dy in range(-horizon_r, horizon_r + 1):
		var py: int = y + dy
		if py < 0 or py >= size_y: continue
		for dz in range(-horizon_r, horizon_r + 1):
			var pz: int = z + dz
			if pz < 0 or pz >= size_z: continue
			for dx in range(-horizon_r, horizon_r + 1):
				var dsq: int = dx * dx + dy * dy + dz * dz
				if dsq == 0 or dsq > horizon_r_sq: continue
				var px: int = x + dx
				if px < 0 or px >= size_x: continue
				var ni: int = _idx(px, py, pz)
				var nmat: int = grid[ni]
				if nmat == Elements.VOID:
					continue
				if Elements.is_special_block(nmat) and not eat_specials:
					continue
				if nmat != Elements.EMPTY and not Elements.is_blackhole_part(nmat):
					_record_bh_eaten(nmat)
					eaten_this_tick += 1
				if nmat != Elements.EVENT_HORIZON:
					grid[ni] = Elements.EVENT_HORIZON
					color_seed[ni] = randi() & 0xFF
					aux_data[ni] = 0
					temp[ni] = -260.0
					_dirty = true
				life[ni] = 6
				_updated[ni] = 1
				_mark_layer_near(py)

	# 2. Formar el Círculo de Einstein + Disco de Acreción Gargantúa (Bloque de Luz)
	for dz in range(-ring_out, ring_out + 1):
		var pz: int = z + dz
		if pz < 0 or pz >= size_z: continue
		for dx in range(-ring_out, ring_out + 1):
			var px: int = x + dx
			if px < 0 or px >= size_x: continue
			var d2_xz: int = dx * dx + dz * dz
			if d2_xz >= ring_in_sq and d2_xz <= ring_out_sq:
				var li: int = _idx(px, y, pz)
				var lmat: int = grid[li]
				if lmat == Elements.EMPTY:
					grid[li] = Elements.LIGHT_BLOCK; aux_data[li] = 1; life[li] = 6
					color_seed[li] = ((dx * 17 + dz * 31 + _tick_counter * 13) & 0xFF)
					temp[li] = 220.0; _updated[li] = 1; _mark_layer_near(y); _dirty = true
				elif lmat == Elements.LIGHT_BLOCK:
					aux_data[li] = 1; life[li] = 6
	# Halo vertical del Anillo de Einstein (curvatura de luz sobre y bajo el horizonte)
	for dy in range(-ring_in - 1, ring_in + 2):
		if dy == 0: continue
		var py: int = y + dy
		if py < 0 or py >= size_y: continue
		for dx in range(-ring_in - 1, ring_in + 2):
			var px: int = x + dx
			if px < 0 or px >= size_x: continue
			var d2_xy: int = dx * dx + dy * dy
			if d2_xy >= ring_in_sq and d2_xy <= (ring_in + 1) * (ring_in + 1):
				var hi: int = _idx(px, py, z)
				var hmat: int = grid[hi]
				if hmat == Elements.EMPTY:
					grid[hi] = Elements.LIGHT_BLOCK; aux_data[hi] = 2; life[hi] = 6
					color_seed[hi] = ((dx * 23 + dy * 19 + _tick_counter * 11) & 0xFF)
					temp[hi] = 260.0; _updated[hi] = 1; _mark_layer_near(py); _dirty = true
				elif hmat == Elements.LIGHT_BLOCK:
					aux_data[hi] = 2; life[hi] = 6

	# 3. Succión total cercana (chupa TODO: móviles Y sólidos, y especiales si está rodeado!)
	var near_r: int = horizon_r + 3
	var near_r_sq: int = near_r * near_r
	for dy in range(-near_r, near_r + 1):
		var py: int = y + dy
		if py < 0 or py >= size_y: continue
		for dz in range(-near_r, near_r + 1):
			var pz: int = z + dz
			if pz < 0 or pz >= size_z: continue
			for dx in range(-near_r, near_r + 1):
				var dsq: int = dx * dx + dy * dy + dz * dz
				if dsq <= horizon_r_sq or dsq > near_r_sq: continue
				var px: int = x + dx
				if px < 0 or px >= size_x: continue
				var pi: int = _idx(px, py, pz)
				var pmat: int = grid[pi]
				if pmat == Elements.EMPTY or _updated[pi] != 0 or Elements.is_blackhole_part(pmat):
					continue
				if Elements.is_special_block(pmat) and not eat_specials:
					continue
				if _is_mobile_cell(pmat, pi) or randf() < 0.28:
					var before_m: int = pmat
					if _pull_cell_step(pi, px, py, pz, -signi(dx), -signi(dy), -signi(dz), true):
						if grid[pi] == Elements.EMPTY and before_m != Elements.EMPTY:
							# Si fue absorbido directamente al horizonte, sumar energía
							eaten_this_tick += 1

	# 4. Pozo gravitacional 3D de largo alcance (escala con el nivel!)
	var radius: int = 8 + level * 2
	var r_sq: int = radius * radius
	var samples: int = 160 + level * 35
	for _s in range(samples):
		var dx: int = randi_range(-radius, radius)
		var dy: int = randi_range(-radius, radius)
		var dz: int = randi_range(-radius, radius)
		var dsq: int = dx * dx + dy * dy + dz * dz
		if dsq <= near_r_sq or dsq > r_sq: continue
		var px: int = x + dx; var py: int = y + dy; var pz: int = z + dz
		if not _in_bounds(px, py, pz): continue
		var pi: int = _idx(px, py, pz)
		var pmat: int = grid[pi]
		if pmat == Elements.EMPTY or _updated[pi] != 0 or Elements.is_blackhole_part(pmat):
			continue
		if Elements.is_special_block(pmat) and not eat_specials:
			continue
		if _is_mobile_cell(pmat, pi) or randf() < 0.14:
			_pull_cell_step(pi, px, py, pz, -signi(dx), -signi(dy), -signi(dz), true)

	# 5. Ciclo de vida: CRECE si le das materia, MUERE EXPLOTANDO si no!
	if eaten_this_tick > 0:
		var gain: int = mini(28, eaten_this_tick * 4)
		var new_life: int = int(life[i]) + gain
		if new_life >= 250 and level < 5:
			aux_data[i] = level + 1
			life[i] = 195
			_dirty = true
			if _sfx != null: _sfx.play("pop")
		else:
			life[i] = mini(255, new_life)
	elif reactions_enabled and (_tick_counter & 1) == 0:
		if life[i] <= 2:
			_explode_blackhole(x, y, z, level)
			return
		life[i] -= 1


func _step_spark(x: int, y: int, z: int, i: int) -> void:
	if life[i] <= 1:
		grid[i] = Elements.EMPTY; life[i] = 0; temp[i] = Elements.AMBIENT_TEMP; _dirty = true; return
	life[i] -= 1
	color_seed[i] = randi() & 0xFF
	_dirty = true
	if aux_data[i] == 0:
		# Chispa eléctrica normal (las de fuegos artificiales tienen aux > 0 y no explotan todo)
		_energize_neighbors(x, y, z, true)
		var dx: int = randi_range(-1, 1); var dy: int = randi_range(-1, 1); var dz: int = randi_range(-1, 1)
		if _in_bounds(x + dx, y + dy, z + dz):
			var ni: int = _idx(x + dx, y + dy, z + dz)
			if grid[ni] == Elements.EMPTY:
				_move_cell(i, ni, y + dy)
	else:
		# Chispa multicolor de fuegos artificiales: cae en cascada suave con la gravedad!
		var dx: int = randi_range(-1, 1) if randf() < 0.45 else 0
		var dz: int = randi_range(-1, 1) if randf() < 0.45 else 0
		var dy: int = gravity_dir if (gravity_dir != 0 and randf() < 0.65) else randi_range(-1, 1)
		if _in_bounds(x + dx, y + dy, z + dz):
			var ni: int = _idx(x + dx, y + dy, z + dz)
			if grid[ni] == Elements.EMPTY:
				_move_cell(i, ni, y + dy)


func _step_plant(x: int, y: int, z: int, _i: int) -> void:
	if not reactions_enabled or randf() > 0.18: return
	for offset in NEIGHBORS_6:
		var nx: int = x + offset.x; var ny: int = y + offset.y; var nz: int = z + offset.z
		if not _in_bounds(nx, ny, nz): continue
		var ni: int = _idx(nx, ny, nz)
		if grid[ni] == Elements.WATER:
			grid[ni] = Elements.EMPTY; temp[ni] = Elements.AMBIENT_TEMP; _updated[ni] = 1
			if y < size_y - 1 and grid[_idx(x, y + 1, z)] == Elements.EMPTY and randf() < 0.65:
				set_voxel(x, y + 1, z, Elements.PLANT); _updated[_idx(x, y + 1, z)] = 1
			elif y < size_y - 1 and randf() < 0.45:
				# Crecimiento ramificado orgánico en diagonal superior
				var bdir: Vector2i = HORIZONTAL_DIRS[randi() & 3]
				var bx: int = x + bdir.x; var bz: int = z + bdir.y
				if _in_bounds(bx, y + 1, bz) and grid[_idx(bx, y + 1, bz)] == Elements.EMPTY:
					set_voxel(bx, y + 1, bz, Elements.PLANT); _updated[_idx(bx, y + 1, bz)] = 1
				else:
					set_voxel(nx, ny, nz, Elements.PLANT); _updated[ni] = 1
			else:
				set_voxel(nx, ny, nz, Elements.PLANT); _updated[ni] = 1
			_dirty = true; return


func _step_fire(x: int, y: int, z: int, i: int) -> void:
	if life[i] <= 1:
		if randf() < 0.45: grid[i] = Elements.SMOKE; life[i] = randi_range(20, 48); temp[i] = 140.0
		else: grid[i] = Elements.EMPTY; life[i] = 0; temp[i] = Elements.AMBIENT_TEMP
		_dirty = true; return
	life[i] -= 1; color_seed[i] = randi() & 0xFF; _dirty = true
	if reactions_enabled:
		for offset in NEIGHBORS_6:
			var nx: int = x + offset.x; var ny: int = y + offset.y; var nz: int = z + offset.z
			if not _in_bounds(nx, ny, nz): continue
			var ni: int = _idx(nx, ny, nz)
			var nmat: int = grid[ni]
			if nmat == Elements.WATER:
				grid[i] = Elements.SMOKE; life[i] = randi_range(18, 36); temp[i] = 110.0
				temp[ni] = minf(temp[ni] + 35.0, 120.0)
				if randf() < 0.35:
					grid[ni] = Elements.EMPTY; life[ni] = 0; temp[ni] = Elements.AMBIENT_TEMP
				_updated[i] = 1; _updated[ni] = 1
				if _sfx != null: _sfx.play("sizzle")
				return
			elif (nmat == Elements.ICE or nmat == Elements.SNOW) and randf() < 0.35:
				grid[ni] = Elements.WATER; temp[ni] = 28.0; color_seed[ni] = randi() & 0xFF; _updated[ni] = 1
			elif Elements.is_explosive(nmat):
				grid[ni] = Elements.FIRE; life[ni] = 12; temp[ni] = 950.0
				var er: int = 4 if nmat == Elements.TNT else (3 if nmat == PeriodicTable.z_to_id(1) else 2)
				_queue_explosion(Vector3i(nx, ny, nz), er); _updated[ni] = 1
			elif Elements.is_flammable(nmat) and randf() < (0.48 if nmat == Elements.OIL else 0.12):
				grid[ni] = Elements.FIRE; life[ni] = randi_range(18, 40); temp[ni] = 850.0; color_seed[ni] = randi() & 0xFF; _updated[ni] = 1
	var ry: int = y + (randi_range(-1, 1) if gravity_dir == 0 else (1 if gravity_dir < 0 else -1))
	if ry >= 0 and ry < size_y and randf() < 0.65:
		var nx: int = x + randi_range(-1, 1); var nz: int = z + randi_range(-1, 1)
		if _in_bounds(nx, ry, nz) and grid[_idx(nx, ry, nz)] == Elements.EMPTY:
			_move_cell(i, _idx(nx, ry, nz), ry)


func _step_smoke(x: int, y: int, z: int, i: int) -> void:
	if life[i] <= 1:
		grid[i] = Elements.EMPTY; life[i] = 0; temp[i] = Elements.AMBIENT_TEMP; _dirty = true; return
	life[i] -= 1
	var ry: int = y + (randi_range(-1, 1) if gravity_dir == 0 else (1 if gravity_dir < 0 else -1))
	if ry >= 0 and ry < size_y:
		var nx: int = x + randi_range(-1, 1); var nz: int = z + randi_range(-1, 1)
		if _in_bounds(nx, ry, nz) and grid[_idx(nx, ry, nz)] == Elements.EMPTY:
			_move_cell(i, _idx(nx, ry, nz), ry); return
		if grid[_idx(x, ry, z)] == Elements.EMPTY:
			_move_cell(i, _idx(x, ry, z), ry); return
	var dir: Vector2i = HORIZONTAL_DIRS[randi() % HORIZONTAL_DIRS.size()]
	var sx: int = x + dir.x; var sz: int = z + dir.y
	if _in_bounds(sx, y, sz) and grid[_idx(sx, y, sz)] == Elements.EMPTY:
		_move_cell(i, _idx(sx, y, sz), y)


func _simulate_step_native() -> void:
	var flat_exps := PackedInt32Array()
	if not _pending_explosions.is_empty():
		flat_exps.resize(_pending_explosions.size() * 4)
		var k: int = 0
		for item in _pending_explosions:
			var p: Vector3i = item["pos"]
			flat_exps[k] = p.x
			flat_exps[k + 1] = p.y
			flat_exps[k + 2] = p.z
			flat_exps[k + 3] = int(item["radius"])
			k += 4
		_pending_explosions.clear()

	var ccache: Dictionary = _ensure_custom_native_cache()
	if _bh_stomach.size() != 256:
		_bh_stomach.resize(256)
		_bh_stomach.fill(0)

	var params := {
		"size_x": size_x,
		"size_y": size_y,
		"size_z": size_z,
		"tick_counter": _tick_counter,
		"gravity_dir": gravity_dir,
		"voxel_count": _voxel_count,
		"reactions_enabled": reactions_enabled,
		"thermal_view": thermal_view,
		"night_mode": night_mode,
		"grid": grid,
		"color_seed": color_seed,
		"life": life,
		"aux_data": aux_data,
		"temp": temp,
		"matter_flags": matter_flags,
		"layer_active": _layer_active,
		"pending_explosions": flat_exps,
		"bh_stomach": _bh_stomach,
		"custom_states": ccache["states"],
		"custom_flags": ccache["flags"],
		"custom_colors": ccache["colors"],
		"custom_melts": ccache["melts"],
	}
	var res: Dictionary = _native_accel.call("step_simulation", params)
	grid = res["grid"]
	color_seed = res["color_seed"]
	life = res["life"]
	aux_data = res["aux_data"]
	temp = res["temp"]
	if res.has("matter_flags"):
		matter_flags = res["matter_flags"]
	_layer_active = res["layer_active"]
	if res.has("bh_stomach"):
		_bh_stomach = res["bh_stomach"]
	if bool(res.get("dirty", false)):
		_dirty = true

	if res.has("discovered_z"):
		var dz_arr: PackedInt32Array = res["discovered_z"]
		if not dz_arr.is_empty():
			var dlist: Array[int] = []
			for z_val in dz_arr:
				dlist.append(int(z_val))
			_handle_bh_discoveries(dlist)

	var next_exps: PackedInt32Array = res["pending_explosions"]
	var en: int = next_exps.size()
	var ei: int = 0
	while ei + 3 < en:
		_pending_explosions.append({"pos": Vector3i(next_exps[ei], next_exps[ei + 1], next_exps[ei + 2]), "radius": next_exps[ei + 3]})
		ei += 4

	var exp_int: float = float(res.get("explosion_intensity", 0.0))
	if exp_int > 0.0:
		explosion_happened.emit(exp_int)

	if _sfx != null:
		var sfx_mask: int = int(res.get("sfx_mask", 0))
		if (sfx_mask & 1) != 0: _sfx.play("boom")
		if (sfx_mask & 2) != 0: _sfx.play("pop")
		if (sfx_mask & 4) != 0: _sfx.play("sizzle")
		var notes_mask: int = int(res.get("notes_mask", 0))
		if notes_mask != 0:
			for n in range(8):
				if (notes_mask & (1 << n)) != 0:
					_sfx.play_note(n)

	var mc: int = int(res.get("m_cryo", 0))
	if mc > 0: record_mission("cryo_master", mc)
	var mg: int = int(res.get("m_glass", 0))
	if mg > 0: record_mission("glass_alchemist", mg)
	var me: int = int(res.get("m_electric_boom", 0))
	if me > 0: record_mission("electric_boom", me)
	var ml: int = int(res.get("m_night_leds", 0))
	if ml > 0: record_mission("night_leds", ml)
	var mn: int = int(res.get("m_nuclear", 0))
	if mn > 0: record_mission("nuclear_fission", mn)
	var mr: int = int(res.get("m_laser", 0))
	if mr > 0: record_mission("laser_mirror", mr)
	var mv: int = int(res.get("m_gravity", 0))
	if mv > 0: record_mission("gravity_lift", mv)
	var mmg: int = int(res.get("m_magnet", 0))
	if mmg > 0: record_mission("magnet_lord", mmg)
	var m_am: int = int(res.get("m_antimatter", 0))
	if m_am > 0:
		record_mission("antimatter_lab", m_am)
		record_codex("antimatter_boom")
	var m_st: int = int(res.get("m_star", 0))
	if m_st > 0:
		record_mission("star_architect", m_st)
		record_codex("star_fusion")
	var m_tk: int = int(res.get("m_tokamak", 0))
	if m_tk > 0:
		record_mission("tokamak_engineer", m_tk)
		record_codex("plasma_tokamak")
	var codex_mask: int = int(res.get("codex_mask", 0))
	if codex_mask != 0:
		if (codex_mask & 1) != 0: record_codex("bh_fusion")
		if (codex_mask & 2) != 0: record_codex("anti_bh_invert")
		if (codex_mask & 4) != 0: record_codex("rotary_gear")
		if (codex_mask & 8) != 0: record_codex("supernova_birth")
		if (codex_mask & 16) != 0: record_codex("planet_gravity")
		if (codex_mask & 32) != 0: record_codex("rocket_launch")
		if (codex_mask & 64) != 0: record_codex("h2_o2_water")
		if (codex_mask & 128) != 0: record_codex("new_particle")
	if mc > 0: record_codex("water_freeze")
	if mg > 0: record_codex("sand_to_glass")
	if mn > 0: record_codex("uranium_fission")
	if mr > 0: record_codex("laser_bounce")


func _apply_mm_buffer(mm: MultiMesh, buf: PackedFloat32Array, count: int, cap: int) -> void:
	if count <= 0:
		mm.visible_instance_count = 0
		return
	if mm.instance_count != cap:
		mm.instance_count = cap
	mm.buffer = buf
	mm.visible_instance_count = count


func _rebuild_multimesh_native() -> void:
	var ccache: Dictionary = _ensure_custom_native_cache()
	var params := {
		"size_x": size_x,
		"size_y": size_y,
		"size_z": size_z,
		"slice_y": slice_y,
		"thermal_view": thermal_view,
		"cull_occluded": visual_style != STYLE_SPHERES,
		"opaque_cap": _opaque_mm.instance_count,
		"emissive_cap": _emissive_mm.instance_count,
		"glass_cap": _glass_mm.instance_count,
		"grid": grid,
		"color_seed": color_seed,
		"aux_data": aux_data,
		"temp": temp,
		"matter_flags": matter_flags,
		"custom_states": ccache["states"],
		"custom_flags": ccache["flags"],
		"custom_colors": ccache["colors"],
		"custom_melts": ccache["melts"],
	}
	var res: Dictionary = _native_accel.call("build_render_buffers", params)
	_layer_active = res["layer_active"]

	_apply_mm_buffer(_opaque_mm, res["opaque_buf"], int(res["opaque_count"]), int(res["opaque_cap"]))
	_apply_mm_buffer(_emissive_mm, res["emissive_buf"], int(res["emissive_count"]), int(res["emissive_cap"]))
	_apply_mm_buffer(_glass_mm, res["glass_buf"], int(res["glass_count"]), int(res["glass_cap"]))

	var glow_samples: int = int(res["glow_samples"])
	if _glow_light != null:
		if glow_samples > 0 and not thermal_view:
			var inv: float = 1.0 / float(glow_samples)
			var gpos: Vector3 = res["glow_pos_sum"]
			var gcol: Vector3 = res["glow_col_sum"]
			_glow_light.position = gpos * inv + Vector3(0.0, 2.0, 0.0)
			var avg_c: Vector3 = gcol * inv
			_glow_light.light_color = Color(clampf(avg_c.x, 0.1, 1.0), clampf(avg_c.y, 0.1, 1.0), clampf(avg_c.z, 0.1, 1.0))
			var base_energy: float = 3.2 if night_mode else 1.1
			_glow_light.light_energy = clampf(float(glow_samples) / 18.0, 0.35, 1.0) * base_energy
		else:
			_glow_light.light_energy = 0.0

	var total_voxels: int = int(res["total_voxels"])
	if total_voxels != _voxel_count:
		_voxel_count = total_voxels
		stats_changed.emit(_voxel_count)


func _rebuild_multimesh() -> void:
	if _native_accel != null:
		_rebuild_multimesh_native()
		return
	var opaque_count: int = 0
	var emissive_count: int = 0
	var glass_count: int = 0
	var total_voxels: int = 0
	var glow_pos_sum := Vector3.ZERO
	var glow_col_sum := Vector3.ZERO
	var glow_samples: int = 0

	var sx: int = size_x
	var sy: int = size_y
	var sz: int = size_z
	var stride_y: int = sx * sz
	var sx_m1: int = sx - 1
	var sz_m1: int = sz - 1
	var vis_y_m1: int = mini(slice_y, sy) - 1
	var do_cull: bool = (visual_style != STYLE_SPHERES)

	var idx: int = 0
	for y in range(sy):
		var py: float = float(y) + 0.5
		var visible_y: bool = y < slice_y
		var interior_y: bool = do_cull and y > 0 and y < vis_y_m1
		var layer_has_voxel: bool = false
		for z in range(sz):
			var pz: float = float(z) + 0.5
			var interior_yz: bool = interior_y and z > 0 and z < sz_m1
			for x in range(sx):
				var mat: int = grid[idx]
				if mat != Elements.EMPTY:
					layer_has_voxel = true
					total_voxels += 1
					if visible_y:
						# Ocultación por 6 vecinos opacos (ahorra 60-85% de instancias invisibles)
						if interior_yz and x > 0 and x < sx_m1 and mat != Elements.GLASS:
							var n1: int = grid[idx - 1]
							if n1 != Elements.EMPTY and n1 != Elements.GLASS:
								var n2: int = grid[idx + 1]
								if n2 != Elements.EMPTY and n2 != Elements.GLASS:
									var n3: int = grid[idx - sx]
									if n3 != Elements.EMPTY and n3 != Elements.GLASS:
										var n4: int = grid[idx + sx]
										if n4 != Elements.EMPTY and n4 != Elements.GLASS:
											var n5: int = grid[idx - stride_y]
											if n5 != Elements.EMPTY and n5 != Elements.GLASS:
												var n6: int = grid[idx + stride_y]
												if n6 != Elements.EMPTY and n6 != Elements.GLASS:
													idx += 1
													continue
						var xf := Transform3D(Basis.IDENTITY, Vector3(float(x) + 0.5, py, pz))
						if thermal_view:
							_emissive_mm.set_instance_transform(emissive_count, xf)
							_emissive_mm.set_instance_color(emissive_count, Elements.get_thermal_color(temp[idx]))
							emissive_count += 1
						else:
							var aux: int = aux_data[idx]
							var t: float = temp[idx]
							var is_a: bool = matter_flags[idx] != 0
							var col: Color = Elements.get_color(mat, color_seed[idx], aux, t, is_a)
							if Elements.is_translucent(mat):
								_glass_mm.set_instance_transform(glass_count, xf)
								_glass_mm.set_instance_color(glass_count, col)
								glass_count += 1
							elif Elements.is_emissive(mat, aux, t, is_a):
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
