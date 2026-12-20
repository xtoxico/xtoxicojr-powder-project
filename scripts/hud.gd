extends CanvasLayer

## Interfaz HUD v0.6 ("Ultimate Edition") para "xtoxicojr powder project".
## Incluye: Paleta de 41 botones (6 filtros), Volar por Dentro [Tab], Clima y Desastres,
## Estilos Visuales + Estrellas, Autor familiar (xtoxicojr/Papá), Exportar/Importar .json,
## Estampas 3D, Retos, Miniaturas PNG y Modo Foto.

@export var world_path: NodePath = ^"../VoxelWorld"
@export var camera_rig_path: NodePath = ^"../CameraRig"

const BRUSH_PRESETS: Array[Dictionary] = [
	{"name": "Atómico", "radius": 0},
	{"name": "Fino", "radius": 1},
	{"name": "Medio", "radius": 2},
	{"name": "Grande", "radius": 3},
	{"name": "Enorme", "radius": 4},
	{"name": "Gigante", "radius": 6},
	{"name": "Macro", "radius": 8},
]

const SHAPE_NAMES: Dictionary = {
	VoxelWorld.BRUSH_SPHERE: "Esfera",
	VoxelWorld.BRUSH_CUBE: "Cubo",
	VoxelWorld.BRUSH_HOLLOW: "Hueco",
	VoxelWorld.BRUSH_CYLINDER: "Cilindro",
	VoxelWorld.BRUSH_SPRAY: "Spray",
}

var _world: VoxelWorld
var _cam_rig: CameraRig
var _hud_main_nodes: Array[Control] = []
var _photo_bar: PanelContainer
var _photo_mode: bool = false

var _element_buttons: Dictionary = {}
var _palette_tab_buttons: Dictionary = {}
var _active_palette_filter: String = "all"
var _elem_grid: GridContainer
var _search_input: LineEdit
var _search_chem_buttons: Array[Button] = []
var _active_elem_label: Label
var _active_elem_swatch: ColorRect

var _reactions_button: Button
var _ptable_overlay: ColorRect
var _ptable_search: LineEdit
var _ptable_info_label: Label
var _ptable_buttons: Dictionary = {}

var _brush_preset_buttons: Dictionary = {}
var _shape_buttons: Dictionary = {}
var _tool_buttons: Dictionary = {}
var _aux_buttons: Dictionary = {}
var _speed_buttons: Dictionary = {}
var _gravity_buttons: Dictionary = {}
var _weather_buttons: Dictionary = {}
var _style_buttons: Dictionary = {}
var _tab_buttons: Array[Button] = []
var _tab_pages: Array[Control] = []

var _project_label: Label
var _stats_label: Label
var _missions_btn: Button
var _fly_btn: Button
var _inspector_panel: PanelContainer
var _inspector_label: Label

var _brush_label: Label
var _brush_slider: HSlider
var _overwrite_check: CheckButton
var _cursor_lock_button: Button
var _mode_button: Button
var _height_label: Label
var _height_slider: HSlider
var _slice_label: Label
var _slice_slider: HSlider

var _thermal_button: Button
var _prop_temp_slider: HSlider
var _prop_temp_spin: SpinBox
var _prop_apply_temp_cb: CheckBox
var _prop_apply_aux_cb: CheckBox
var _prop_apply_life_cb: CheckBox
var _prop_life_slider: HSlider
var _prop_life_label: Label

var _keep_on_resize_cb: CheckBox
var _pause_button: Button
var _night_button: Button
var _sound_button: Button

# Modales
var _creations_overlay: ColorRect
var _save_name_input: LineEdit
var _author_input: LineEdit
var _saved_list_vbox: VBoxContainer
var _sync_status_label: Label

var _stamps_overlay: ColorRect
var _stamp_name_input: LineEdit
var _stamps_list_vbox: VBoxContainer

var _missions_overlay: ColorRect
var _missions_list_vbox: VBoxContainer

var _toast_panel: PanelContainer
var _toast_label: Label
var _toast_timer: float = 0.0

# Splash Screen, Acerca de y Auto-Actualizador GitHub
var _updater: AppUpdater
var _splash_overlay: ColorRect
var _splash_timer: float = 0.0
var _about_overlay: ColorRect
var _about_status_label: Label
var _about_auto_check: CheckButton
var _about_update_btn: Button
var _update_banner: PanelContainer
var _update_banner_label: Label
var _update_progress_bar: ProgressBar
var _update_now_btn: Button

# Modal «Nombra tu partícula» (#119..#155 privadas) + estante en Tabla Periódica
var _particle_overlay: ColorRect
var _particle_serial_label: Label
var _particle_name_input: LineEdit
var _particle_sym_input: LineEdit
var _particle_state_opt: OptionButton
var _particle_melt_spin: SpinBox
var _particle_color_preview: ColorRect
var _particle_color_val: Color = Color(0.45, 0.90, 1.0, 1.0)
var _particle_cbs: Dictionary = {}
var _pending_particle_z: int = 119
var _particle_queue: Array[int] = []
var _was_paused_before_naming: bool = false
var _custom_ptable_row: HFlowContainer

# Pantalla de Inicio / Menú Principal + v1.0 Modales (Ajustes, Códex, Ayuda, Confirmar, Timelapse)
var _main_menu_overlay: ColorRect
var _menu_continue_btn: Button
var _menu_new_box: VBoxContainer
var _menu_missions_btn: Button
var _menu_codex_btn: Button
var _menu_autosave_btn: Button
var _menu_profile_label: Label
var _menu_profile_row: HFlowContainer
var _menu_new_prof_input: LineEdit
var _has_started_session: bool = false
var _paused_before_menu: bool = false

var _anti_mode_btn: Button
var _ptable_anti_btn: Button
var _codex_btn_hud: Button
var _timelapse_btn: Button

var _codex_overlay: ColorRect
var _codex_list_vbox: VBoxContainer
var _codex_progress_lbl: Label

var _settings_overlay: ColorRect
var _set_vol_slider: HSlider
var _set_vol_lbl: Label
var _set_sound_cb: CheckButton
var _set_bloom_cb: CheckButton
var _set_bloom_slider: HSlider
var _set_cam_slider: HSlider
var _set_cam_lbl: Label
var _set_speed_opt: OptionButton
var _set_fs_cb: CheckButton
var _set_autoupd_cb: CheckButton
var _set_autosave_cb: CheckButton

var _help_overlay: ColorRect

var _confirm_overlay: ColorRect
var _confirm_label: Label
var _confirm_pending_action: Callable

var _timelapse_perm_overlay: ColorRect
var _timelapse_bar: PanelContainer
var _timelapse_bar_lbl: Label
var _timelapse_recording: bool = false
var _timelapse_timer: float = 0.0
var _timelapse_frames: int = 0
var _timelapse_dir: String = ""
var _timelapse_session_name: String = ""

var _api_origin: String = ""
var _http_list: HTTPRequest
var _http_action: HTTPRequest
var _http_stamps: HTTPRequest
var _http_action_kind: String = ""
var _server_items: Array[Dictionary] = []
var _server_stamps: Array[Dictionary] = []
var _waiting_web_import: bool = false

var _voxel_count: int = 0


func _ready() -> void:
	_world = get_node_or_null(world_path) as VoxelWorld
	_cam_rig = get_node_or_null(camera_rig_path) as CameraRig
	_api_origin = _detect_api_origin()
	_setup_http()
	_setup_updater()
	_build_ui()

	if _cam_rig != null:
		_cam_rig.camera_mode_changed.connect(_on_camera_mode_changed)
		_on_camera_mode_changed(_cam_rig.camera_mode)

	if _world != null:
		_world.stats_changed.connect(_on_stats_changed)
		_world.element_changed.connect(_on_element_changed)
		_world.brush_size_changed.connect(_on_brush_size_changed)
		_world.brush_shape_changed.connect(_on_brush_shape_changed)
		_world.brush_overwrite_changed.connect(_on_brush_overwrite_changed)
		_world.tool_mode_changed.connect(_on_tool_mode_changed)
		_world.paused_changed.connect(_on_paused_changed)
		_world.reactions_enabled_changed.connect(_on_reactions_enabled_changed)
		_world.sim_speed_changed.connect(_on_sim_speed_changed)
		_world.gravity_changed.connect(_on_gravity_changed)
		_world.weather_changed.connect(_on_weather_changed)
		_world.visual_style_changed.connect(_on_visual_style_changed)
		_world.paint_mode_changed.connect(_on_paint_mode_changed)
		_world.drop_height_changed.connect(_on_drop_height_changed)
		_world.slice_y_changed.connect(_on_slice_y_changed)
		_world.night_mode_changed.connect(_on_night_mode_changed)
		_world.thermal_view_changed.connect(_on_thermal_view_changed)
		_world.sound_enabled_changed.connect(_on_sound_enabled_changed)
		_world.cursor_lock_changed.connect(_on_cursor_lock_changed)
		_world.world_resized.connect(_on_world_resized)
		_world.hover_info_changed.connect(_on_hover_info_changed)
		_world.project_changed.connect(_on_project_changed)
		_world.mission_completed.connect(_on_mission_completed)
		_world.missions_updated.connect(_on_missions_updated)
		_world.new_particle_discovered.connect(_on_new_particle_discovered)
		_world.custom_elements_changed.connect(_refresh_custom_ptable_shelf)
		_world.anti_paint_mode_changed.connect(_on_anti_paint_mode_changed)
		_world.codex_updated.connect(_on_codex_updated)
		_world.reaction_discovered.connect(_on_reaction_discovered)

		_on_world_resized(_world.size_x, _world.size_y, _world.size_z)
		_on_element_changed(_world.current_element)
		_on_anti_paint_mode_changed(_world.anti_paint_mode)
		_on_tool_mode_changed(_world.tool_mode)
		_on_brush_size_changed(_world.brush_radius)
		_on_brush_shape_changed(_world.brush_shape)
		_on_brush_overwrite_changed(_world.brush_overwrite)
		_on_paused_changed(_world.is_paused)
		_on_reactions_enabled_changed(_world.reactions_enabled)
		_on_sim_speed_changed(_world.sim_speed)
		_on_gravity_changed(_world.gravity_dir)
		_on_weather_changed(_world.weather_mode)
		_on_visual_style_changed(_world.visual_style)
		_on_paint_mode_changed(_world.paint_mode)
		_on_drop_height_changed(_world.drop_height)
		_on_slice_y_changed(_world.slice_y)
		_on_night_mode_changed(_world.night_mode)
		_on_thermal_view_changed(_world.thermal_view)
		_on_sound_enabled_changed(_world.is_sound_enabled())
		_on_cursor_lock_changed(_world.cursor_locked)
		_on_missions_updated(_world.mission_progress)
		_on_codex_updated(_world.codex_discovered)
		_on_project_changed(_world.current_project_name, "")
		_update_aux_buttons(_world.prop_aux)
		_apply_all_settings()


func _detect_api_origin() -> String:
	if OS.has_feature("web"):
		var origin: Variant = JavaScriptBridge.eval("window.location.origin", true)
		if origin is String and not origin.is_empty():
			return origin
	return ""


func _setup_http() -> void:
	_http_list = HTTPRequest.new()
	_http_list.timeout = 8.0
	_http_list.request_completed.connect(_on_http_list_completed)
	add_child(_http_list)

	_http_action = HTTPRequest.new()
	_http_action.timeout = 10.0
	_http_action.request_completed.connect(_on_http_action_completed)
	add_child(_http_action)

	_http_stamps = HTTPRequest.new()
	_http_stamps.timeout = 8.0
	_http_stamps.request_completed.connect(_on_http_stamps_completed)
	add_child(_http_stamps)


func _process(delta: float) -> void:
	if _stats_label != null and _world != null:
		var accel_tag: String = ("⚡ C++ %dT  |  " % _world.get_native_threads()) if _world.is_native_accel_active() else ""
		_stats_label.text = "%s%d×%d×%d  |  Vóxeles: %d  |  FPS: %d" % [
			accel_tag, _world.size_x, _world.size_y, _world.size_z,
			_voxel_count, Engine.get_frames_per_second()
		]
	if _toast_timer > 0.0:
		_toast_timer -= delta
		if _toast_timer <= 0.0 and _toast_panel != null:
			_toast_panel.visible = false
	if _splash_overlay != null and _splash_overlay.visible:
		_splash_timer += delta
		if _splash_timer >= 2.2:
			var fade: float = 1.0 - (_splash_timer - 2.2) / 0.55
			if fade <= 0.0:
				_splash_overlay.visible = false
			else:
				_splash_overlay.modulate.a = fade
	if _waiting_web_import and OS.has_feature("web"):
		var imported: Variant = JavaScriptBridge.eval("window.__powderImportJson || ''", true)
		if imported is String and not imported.is_empty():
			JavaScriptBridge.eval("window.__powderImportJson = '';", true)
			_waiting_web_import = false
			_import_json_text(imported)
	if _timelapse_recording:
		_timelapse_timer += delta
		if _timelapse_timer >= 0.30:
			_timelapse_timer = 0.0
			_capture_timelapse_frame()


func _unhandled_input(event: InputEvent) -> void:
	if _splash_overlay != null and _splash_overlay.visible:
		if (event is InputEventKey and event.pressed) or (event is InputEventMouseButton and event.pressed):
			_splash_overlay.visible = false
			return
	if event is InputEventKey and event.pressed and not event.echo:
		if event.keycode == KEY_F9:
			_set_photo_mode(not _photo_mode)
		elif event.keycode == KEY_F11 and not OS.has_feature("web"):
			var fs_now: bool = not bool(SettingsManager.get_val("fullscreen", false))
			SettingsManager.set_val("fullscreen", fs_now)
			SettingsManager.apply_fullscreen(fs_now)
			if _set_fs_cb != null: _set_fs_cb.set_pressed_no_signal(fs_now)
		elif event.keycode == KEY_F4:
			var open_now: bool = _ptable_overlay != null and _ptable_overlay.visible
			_set_ptable_open(not open_now)
		elif event.keycode == KEY_ESCAPE:
			if _photo_mode: _set_photo_mode(false)
			elif _particle_overlay != null and _particle_overlay.visible: return
			elif _confirm_overlay != null and _confirm_overlay.visible: _confirm_overlay.visible = false
			elif _timelapse_perm_overlay != null and _timelapse_perm_overlay.visible: _timelapse_perm_overlay.visible = false
			elif _settings_overlay != null and _settings_overlay.visible: _set_settings_open(false)
			elif _codex_overlay != null and _codex_overlay.visible: _set_codex_open(false)
			elif _help_overlay != null and _help_overlay.visible: _set_help_open(false)
			elif _about_overlay != null and _about_overlay.visible: _set_about_open(false)
			elif _ptable_overlay != null and _ptable_overlay.visible: _set_ptable_open(false)
			elif _creations_overlay != null and _creations_overlay.visible: _set_creations_open(false)
			elif _stamps_overlay != null and _stamps_overlay.visible: _set_stamps_open(false)
			elif _missions_overlay != null and _missions_overlay.visible: _set_missions_open(false)
			elif _main_menu_overlay != null and _main_menu_overlay.visible:
				if _has_started_session:
					_close_main_menu()
			else:
				_open_main_menu()


func _make_panel_style(
	bg: Color = Color(0.09, 0.11, 0.16, 0.89),
	border: Color = Color(0.28, 0.36, 0.52, 0.60)
) -> StyleBoxFlat:
	var sb := StyleBoxFlat.new()
	sb.bg_color = bg
	sb.border_color = border
	sb.set_border_width_all(1)
	sb.set_corner_radius_all(10)
	sb.content_margin_left = 10
	sb.content_margin_right = 10
	sb.content_margin_top = 8
	sb.content_margin_bottom = 8
	return sb


func _make_accent_style(bg: Color, border: Color) -> StyleBoxFlat:
	var sb := StyleBoxFlat.new()
	sb.bg_color = bg
	sb.border_color = border
	sb.set_border_width_all(1)
	sb.set_corner_radius_all(6)
	sb.content_margin_left = 6
	sb.content_margin_right = 6
	sb.content_margin_top = 4
	sb.content_margin_bottom = 4
	return sb


func _style_active_btn(btn: Button, active: bool, active_border: Color = Color(0.98, 0.84, 0.42, 1.0)) -> void:
	if active:
		var st := _make_accent_style(Color(0.22, 0.36, 0.58, 0.96), active_border)
		st.set_border_width_all(2)
		btn.add_theme_stylebox_override("normal", st)
		btn.add_theme_stylebox_override("hover", st)
	else:
		btn.remove_theme_stylebox_override("normal")
		btn.remove_theme_stylebox_override("hover")


func _build_ui() -> void:
	var root := Control.new()
	root.name = "Root"
	root.set_anchors_preset(Control.PRESET_FULL_RECT)
	root.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(root)

	# ==========================================================================
	# Panel izquierdo: Título, 6 filtros de categoría y paleta de 41 elementos
	# ==========================================================================
	var left_panel := PanelContainer.new()
	left_panel.position = Vector2(12, 12)
	left_panel.custom_minimum_size = Vector2(278, 0)
	left_panel.size = Vector2(278, 595)
	left_panel.add_theme_stylebox_override("panel", _make_panel_style())
	left_panel.mouse_filter = Control.MOUSE_FILTER_STOP
	root.add_child(left_panel)
	_hud_main_nodes.append(left_panel)

	var left_vbox := VBoxContainer.new()
	left_vbox.add_theme_constant_override("separation", 5)
	left_panel.add_child(left_vbox)

	var title_row := HBoxContainer.new()
	title_row.add_theme_constant_override("separation", 4)
	left_vbox.add_child(title_row)

	var menu_btn := Button.new()
	menu_btn.text = "☰ Menú"
	menu_btn.add_theme_font_size_override("font_size", 10)
	menu_btn.focus_mode = Control.FOCUS_NONE
	menu_btn.add_theme_stylebox_override("normal", _make_accent_style(Color(0.24, 0.22, 0.42, 0.95), Color(0.62, 0.58, 0.96, 0.95)))
	menu_btn.pressed.connect(_open_main_menu)
	title_row.add_child(menu_btn)

	var title := Label.new()
	title.text = "powder 3D"
	title.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	title.add_theme_font_size_override("font_size", 14)
	title.add_theme_color_override("font_color", Color(0.98, 0.84, 0.42, 1.0))
	title_row.add_child(title)

	var about_btn := Button.new()
	about_btn.text = "v%s • Equipo" % AppUpdater.APP_VERSION
	about_btn.add_theme_font_size_override("font_size", 10)
	about_btn.focus_mode = Control.FOCUS_NONE
	about_btn.add_theme_stylebox_override("normal", _make_accent_style(Color(0.14, 0.24, 0.40, 0.92), Color(0.35, 0.72, 0.98, 0.90)))
	about_btn.pressed.connect(func() -> void: _set_about_open(true))
	title_row.add_child(about_btn)

	_project_label = Label.new()
	_project_label.text = "Escena: Bandeja de prueba"
	_project_label.add_theme_font_size_override("font_size", 11)
	_project_label.add_theme_color_override("font_color", Color(0.62, 0.88, 1.0, 1.0))
	left_vbox.add_child(_project_label)

	_stats_label = Label.new()
	_stats_label.text = "32×32×32  |  Vóxeles: 0  |  FPS: 60"
	_stats_label.add_theme_font_size_override("font_size", 10)
	_stats_label.add_theme_color_override("font_color", Color(0.72, 0.78, 0.90, 1.0))
	left_vbox.add_child(_stats_label)

	# Indicador de elemento seleccionado + botón Tabla Periódica [F4]
	var sel_row := HBoxContainer.new()
	sel_row.add_theme_constant_override("separation", 6)
	left_vbox.add_child(sel_row)

	_active_elem_swatch = ColorRect.new()
	_active_elem_swatch.custom_minimum_size = Vector2(18, 18)
	_active_elem_swatch.color = Color(0.92, 0.78, 0.42, 1.0)
	sel_row.add_child(_active_elem_swatch)

	_active_elem_label = Label.new()
	_active_elem_label.text = "Arena"
	_active_elem_label.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_active_elem_label.add_theme_font_size_override("font_size", 12)
	_active_elem_label.add_theme_color_override("font_color", Color(1.0, 0.96, 0.80, 1.0))
	sel_row.add_child(_active_elem_label)

	var ptable_btn := Button.new()
	ptable_btn.text = "Tabla Periódica [F4]"
	ptable_btn.add_theme_font_size_override("font_size", 11)
	ptable_btn.focus_mode = Control.FOCUS_NONE
	ptable_btn.add_theme_stylebox_override("normal", _make_accent_style(Color(0.24, 0.18, 0.54, 0.95), Color(0.65, 0.50, 1.0, 1.0)))
	ptable_btn.pressed.connect(func() -> void: _set_ptable_open(true))
	left_vbox.add_child(ptable_btn)

	_anti_mode_btn = Button.new()
	_anti_mode_btn.text = "⚛ Modo Anti- (Antimateria): OFF"
	_anti_mode_btn.add_theme_font_size_override("font_size", 11)
	_anti_mode_btn.focus_mode = Control.FOCUS_NONE
	_anti_mode_btn.pressed.connect(func() -> void:
		if _world != null: _world.toggle_anti_paint_mode()
	)
	left_vbox.add_child(_anti_mode_btn)

	# Buscador instantáneo (busca en los 40 materiales + los 118 elementos químicos!)
	_search_input = LineEdit.new()
	_search_input.placeholder_text = "Buscar elemento (ej: Uranio, Au, 92, TNT)..."
	_search_input.clear_button_enabled = true
	_search_input.add_theme_font_size_override("font_size", 11)
	_search_input.text_changed.connect(_on_search_changed)
	left_vbox.add_child(_search_input)

	var filter_grid := GridContainer.new()
	filter_grid.columns = 3
	filter_grid.add_theme_constant_override("h_separation", 3)
	filter_grid.add_theme_constant_override("v_separation", 3)
	left_vbox.add_child(filter_grid)
	for fitem in [
		{"id": "all", "name": "Todos"},
		{"id": "basic", "name": "Básicos"},
		{"id": "lab", "name": "Lab"},
		{"id": "tech", "name": "Tech / Música"},
		{"id": "nuclear", "name": "Nuclear"},
		{"id": "life", "name": "Vida / FX"},
	]:
		var fid: String = fitem["id"]
		var fb := Button.new()
		fb.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		fb.text = fitem["name"]
		fb.add_theme_font_size_override("font_size", 10)
		fb.focus_mode = Control.FOCUS_NONE
		fb.pressed.connect(func() -> void:
			if _search_input != null and not _search_input.text.is_empty():
				_search_input.text = ""
				_on_search_changed("")
			_apply_palette_filter(fid)
		)
		filter_grid.add_child(fb)
		_palette_tab_buttons[fid] = fb

	var pal_scroll := ScrollContainer.new()
	pal_scroll.size_flags_vertical = Control.SIZE_EXPAND_FILL
	pal_scroll.custom_minimum_size = Vector2(258, 350)
	left_vbox.add_child(pal_scroll)

	_elem_grid = GridContainer.new()
	_elem_grid.columns = 2
	_elem_grid.add_theme_constant_override("h_separation", 4)
	_elem_grid.add_theme_constant_override("v_separation", 4)
	pal_scroll.add_child(_elem_grid)

	for elem_id in Elements.PALETTE_ORDER:
		var info: Dictionary = Elements.DATA[elem_id]
		var btn := Button.new()
		btn.custom_minimum_size = Vector2(122, 26)
		btn.alignment = HORIZONTAL_ALIGNMENT_LEFT
		var kstr: String = str(info["key"])
		btn.text = ("   [%s] %s" % [kstr, info["name"]]) if not kstr.is_empty() else ("    %s" % info["name"])
		btn.add_theme_font_size_override("font_size", 11)
		btn.focus_mode = Control.FOCUS_NONE
		btn.pressed.connect(func() -> void:
			if _world != null: _world.set_element(elem_id)
		)

		var swatch := ColorRect.new()
		var sw_col: Color = info["color"]
		swatch.color = Color(sw_col.r, sw_col.g, sw_col.b, maxf(sw_col.a, 0.65))
		swatch.position = Vector2(5, 6)
		swatch.size = Vector2(11, 14)
		swatch.mouse_filter = Control.MOUSE_FILTER_IGNORE
		btn.add_child(swatch)

		_elem_grid.add_child(btn)
		_element_buttons[elem_id] = btn

	_apply_palette_filter("all")

	# ==========================================================================
	# Inspector térmico en vivo + Toast
	# ==========================================================================
	_inspector_panel = PanelContainer.new()
	_inspector_panel.set_anchors_preset(Control.PRESET_CENTER_TOP)
	_inspector_panel.offset_left = -240
	_inspector_panel.offset_right = 240
	_inspector_panel.offset_top = 12
	_inspector_panel.offset_bottom = 42
	_inspector_panel.add_theme_stylebox_override("panel", _make_panel_style(Color(0.08, 0.10, 0.16, 0.85), Color(0.35, 0.50, 0.72, 0.65)))
	_inspector_panel.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_inspector_panel.visible = false
	root.add_child(_inspector_panel)
	_hud_main_nodes.append(_inspector_panel)

	_inspector_label = Label.new()
	_inspector_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_inspector_label.add_theme_font_size_override("font_size", 12)
	_inspector_label.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_inspector_panel.add_child(_inspector_label)

	_toast_panel = PanelContainer.new()
	_toast_panel.set_anchors_preset(Control.PRESET_CENTER_TOP)
	_toast_panel.offset_left = -220
	_toast_panel.offset_right = 220
	_toast_panel.offset_top = 48
	_toast_panel.offset_bottom = 80
	_toast_panel.add_theme_stylebox_override("panel", _make_panel_style(Color(0.11, 0.24, 0.18, 0.94), Color(0.32, 0.82, 0.56, 0.90)))
	_toast_panel.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_toast_panel.visible = false
	root.add_child(_toast_panel)

	_toast_label = Label.new()
	_toast_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_toast_label.add_theme_font_size_override("font_size", 12)
	_toast_label.add_theme_color_override("font_color", Color(0.92, 1.0, 0.95, 1.0))
	_toast_label.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_toast_panel.add_child(_toast_label)

	# ==========================================================================
	# Panel derecho con Creaciones, Estampas, Retos, Volar, Foto y 4 pestañas
	# ==========================================================================
	var right_panel := PanelContainer.new()
	right_panel.set_anchors_preset(Control.PRESET_TOP_RIGHT)
	right_panel.offset_left = -316
	right_panel.offset_top = 12
	right_panel.offset_right = -12
	right_panel.offset_bottom = 615
	right_panel.add_theme_stylebox_override("panel", _make_panel_style())
	right_panel.mouse_filter = Control.MOUSE_FILTER_STOP
	root.add_child(right_panel)
	_hud_main_nodes.append(right_panel)

	var right_vbox := VBoxContainer.new()
	right_vbox.add_theme_constant_override("separation", 5)
	right_panel.add_child(right_vbox)

	# Fila 1: Creaciones | Estampas 3D
	var top_row1 := HBoxContainer.new()
	top_row1.add_theme_constant_override("separation", 4)
	right_vbox.add_child(top_row1)

	var creations_btn := Button.new()
	creations_btn.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	creations_btn.text = "Creaciones / Mapas"
	creations_btn.add_theme_font_size_override("font_size", 11)
	creations_btn.focus_mode = Control.FOCUS_NONE
	creations_btn.add_theme_stylebox_override("normal", _make_accent_style(Color(0.18, 0.42, 0.72, 0.95), Color(0.45, 0.72, 1.0, 1.0)))
	creations_btn.pressed.connect(func() -> void: _set_creations_open(true))
	top_row1.add_child(creations_btn)

	var stamps_btn := Button.new()
	stamps_btn.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	stamps_btn.text = "Estampas 3D"
	stamps_btn.add_theme_font_size_override("font_size", 11)
	stamps_btn.focus_mode = Control.FOCUS_NONE
	stamps_btn.add_theme_stylebox_override("normal", _make_accent_style(Color(0.16, 0.48, 0.40, 0.95), Color(0.36, 0.88, 0.72, 1.0)))
	stamps_btn.pressed.connect(func() -> void: _set_stamps_open(true))
	top_row1.add_child(stamps_btn)

	# Fila 2: Retos | Volar [Tab] | Foto [F9]
	var top_row2 := HBoxContainer.new()
	top_row2.add_theme_constant_override("separation", 4)
	right_vbox.add_child(top_row2)

	_missions_btn = Button.new()
	_missions_btn.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_missions_btn.text = "Retos (0/8)"
	_missions_btn.add_theme_font_size_override("font_size", 10)
	_missions_btn.focus_mode = Control.FOCUS_NONE
	_missions_btn.add_theme_stylebox_override("normal", _make_accent_style(Color(0.46, 0.34, 0.12, 0.95), Color(0.98, 0.80, 0.28, 1.0)))
	_missions_btn.pressed.connect(func() -> void: _set_missions_open(true))
	top_row2.add_child(_missions_btn)

	_fly_btn = Button.new()
	_fly_btn.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_fly_btn.text = "Volar [Tab]"
	_fly_btn.add_theme_font_size_override("font_size", 10)
	_fly_btn.focus_mode = Control.FOCUS_NONE
	_fly_btn.pressed.connect(func() -> void:
		if _cam_rig != null: _cam_rig.toggle_camera_mode()
	)
	top_row2.add_child(_fly_btn)

	var photo_btn := Button.new()
	photo_btn.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	photo_btn.text = "Foto [F9]"
	photo_btn.add_theme_font_size_override("font_size", 10)
	photo_btn.focus_mode = Control.FOCUS_NONE
	photo_btn.pressed.connect(func() -> void: _set_photo_mode(true))
	top_row2.add_child(photo_btn)

	# Fila 2b: Timelapse | Códex Reacciones | Ayuda ?
	var top_row2b := HBoxContainer.new()
	top_row2b.add_theme_constant_override("separation", 4)
	right_vbox.add_child(top_row2b)

	_timelapse_btn = Button.new()
	_timelapse_btn.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_timelapse_btn.text = "🎥 Timelapse"
	_timelapse_btn.add_theme_font_size_override("font_size", 10)
	_timelapse_btn.focus_mode = Control.FOCUS_NONE
	_timelapse_btn.pressed.connect(_on_timelapse_btn_pressed)
	top_row2b.add_child(_timelapse_btn)

	_codex_btn_hud = Button.new()
	_codex_btn_hud.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_codex_btn_hud.text = "📖 Códex (0/%d)" % ReactionsCodex.DEFINITIONS.size()
	_codex_btn_hud.add_theme_font_size_override("font_size", 10)
	_codex_btn_hud.focus_mode = Control.FOCUS_NONE
	_codex_btn_hud.add_theme_stylebox_override("normal", _make_accent_style(Color(0.20, 0.24, 0.48, 0.95), Color(0.55, 0.68, 1.0, 0.95)))
	_codex_btn_hud.pressed.connect(func() -> void: _set_codex_open(true))
	top_row2b.add_child(_codex_btn_hud)

	var help_btn := Button.new()
	help_btn.text = "❓"
	help_btn.tooltip_text = "Controles y Ayuda Rápida"
	help_btn.add_theme_font_size_override("font_size", 10)
	help_btn.focus_mode = Control.FOCUS_NONE
	help_btn.pressed.connect(func() -> void: _set_help_open(true))
	top_row2b.add_child(help_btn)

	# Fila 3: Reiniciar | Deshacer | Reacciones [F3]
	var quick_row := HBoxContainer.new()
	quick_row.add_theme_constant_override("separation", 4)
	right_vbox.add_child(quick_row)

	var reset_btn := Button.new()
	reset_btn.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	reset_btn.text = "Reiniciar [F2]"
	reset_btn.add_theme_font_size_override("font_size", 10)
	reset_btn.focus_mode = Control.FOCUS_NONE
	reset_btn.pressed.connect(func() -> void:
		if _world != null: _world.reset_to_snapshot()
	)
	quick_row.add_child(reset_btn)

	var undo_btn := Button.new()
	undo_btn.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	undo_btn.text = "Deshacer"
	undo_btn.add_theme_font_size_override("font_size", 10)
	undo_btn.focus_mode = Control.FOCUS_NONE
	undo_btn.pressed.connect(func() -> void:
		if _world != null: _world.undo()
	)
	quick_row.add_child(undo_btn)

	_reactions_button = Button.new()
	_reactions_button.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_reactions_button.text = "Reacc. [F3]: ON"
	_reactions_button.add_theme_font_size_override("font_size", 10)
	_reactions_button.focus_mode = Control.FOCUS_NONE
	_reactions_button.pressed.connect(func() -> void:
		if _world != null: _world.toggle_reactions()
	)
	quick_row.add_child(_reactions_button)

	# 4 Pestañas: Pinceles | Prop °C | Desastres | Mundo
	var tab_bar := HBoxContainer.new()
	tab_bar.add_theme_constant_override("separation", 3)
	right_vbox.add_child(tab_bar)

	var tab_names: Array[String] = ["Pinceles", "Prop °C", "Desastres", "Mundo"]
	for idx in range(tab_names.size()):
		var tb := Button.new()
		tb.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		tb.text = tab_names[idx]
		tb.add_theme_font_size_override("font_size", 10)
		tb.focus_mode = Control.FOCUS_NONE
		var tab_i: int = idx
		tb.pressed.connect(func() -> void: _select_tab(tab_i))
		tab_bar.add_child(tb)
		_tab_buttons.append(tb)

	right_vbox.add_child(HSeparator.new())

	_tab_pages.append(_build_tab_brushes())
	_tab_pages.append(_build_tab_properties())
	_tab_pages.append(_build_tab_disasters())
	_tab_pages.append(_build_tab_simulation())
	for page in _tab_pages:
		right_vbox.add_child(page)
	_select_tab(0)

	# ==========================================================================
	# Barra inferior + Barra flotante de Modo Foto
	# ==========================================================================
	var bottom_panel := PanelContainer.new()
	bottom_panel.set_anchors_preset(Control.PRESET_CENTER_BOTTOM)
	bottom_panel.offset_left = -485
	bottom_panel.offset_right = 485
	bottom_panel.offset_top = -36
	bottom_panel.offset_bottom = -6
	bottom_panel.add_theme_stylebox_override("panel", _make_panel_style(Color(0.08, 0.10, 0.14, 0.78)))
	bottom_panel.mouse_filter = Control.MOUSE_FILTER_IGNORE
	root.add_child(bottom_panel)
	_hud_main_nodes.append(bottom_panel)

	var help_label := Label.new()
	help_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	help_label.text = "F3: Reacciones ON/OFF  •  F4: Tabla Periódica (118)  •  Tab: Volar  •  Y: Fijar cursor  •  Shift+Clic: Interruptor/Girar  •  H: Térmica  •  F9: Foto"
	help_label.add_theme_font_size_override("font_size", 10)
	help_label.add_theme_color_override("font_color", Color(0.82, 0.87, 0.95, 0.92))
	help_label.mouse_filter = Control.MOUSE_FILTER_IGNORE
	bottom_panel.add_child(help_label)

	_photo_bar = PanelContainer.new()
	_photo_bar.set_anchors_preset(Control.PRESET_BOTTOM_RIGHT)
	_photo_bar.offset_left = -290
	_photo_bar.offset_right = -14
	_photo_bar.offset_top = -54
	_photo_bar.offset_bottom = -12
	_photo_bar.add_theme_stylebox_override("panel", _make_panel_style(Color(0.08, 0.10, 0.16, 0.88)))
	_photo_bar.mouse_filter = Control.MOUSE_FILTER_STOP
	_photo_bar.visible = false
	root.add_child(_photo_bar)

	var p_row := HBoxContainer.new()
	p_row.add_theme_constant_override("separation", 8)
	_photo_bar.add_child(p_row)

	var dl_btn := Button.new()
	dl_btn.text = "Descargar PNG"
	dl_btn.focus_mode = Control.FOCUS_NONE
	dl_btn.pressed.connect(_download_screenshot_png)
	p_row.add_child(dl_btn)

	var exit_photo_btn := Button.new()
	exit_photo_btn.text = "Volver [F9 / Esc]"
	exit_photo_btn.focus_mode = Control.FOCUS_NONE
	exit_photo_btn.pressed.connect(func() -> void: _set_photo_mode(false))
	p_row.add_child(exit_photo_btn)

	_build_main_menu_overlay(root)
	_build_creations_modal(root)
	_build_stamps_modal(root)
	_build_missions_modal(root)
	_build_ptable_modal(root)
	_build_codex_modal(root)
	_build_settings_modal(root)
	_build_help_modal(root)
	_build_confirm_modal(root)
	_build_timelapse_ui(root)
	_build_update_banner(root)
	_build_about_modal(root)
	_build_particle_modal(root)
	_build_splash_overlay(root)


func _normalize_search(s: String) -> String:
	var out: String = s.strip_edges().to_lower()
	out = out.replace("á", "a").replace("é", "e").replace("í", "i").replace("ó", "o").replace("ú", "u").replace("ñ", "n")
	return out


func _on_search_changed(query: String) -> void:
	for b in _search_chem_buttons:
		b.queue_free()
	_search_chem_buttons.clear()

	var q: String = _normalize_search(query)
	if q.is_empty():
		_apply_palette_filter(_active_palette_filter)
		return

	# Filtrar materiales clásicos del sandbox
	for elem_id in _element_buttons:
		var btn: Button = _element_buttons[elem_id]
		var ename: String = _normalize_search(str(Elements.DATA[elem_id]["name"]))
		var ekey: String = str(Elements.DATA[elem_id]["key"]).to_lower()
		btn.visible = ename.contains(q) or (not ekey.is_empty() and ekey == q)

	# Añadir coincidencias de los 118 elementos de la Tabla Periódica directamente al buscador!
	var shown: int = 0
	for z in range(1, PeriodicTable.MAX_Z + 1):
		var sym: String = PeriodicTable.get_symbol(z).to_lower()
		var cname: String = _normalize_search(PeriodicTable.get_name(z))
		var z_str: String = str(z)
		if cname.contains(q) or sym == q or sym.begins_with(q) or z_str == q:
			var chem_id: int = PeriodicTable.z_to_id(z)
			var btn := Button.new()
			btn.custom_minimum_size = Vector2(122, 26)
			btn.alignment = HORIZONTAL_ALIGNMENT_LEFT
			btn.text = "   %s-%d %s" % [PeriodicTable.get_symbol(z), z, PeriodicTable.get_name(z)]
			btn.add_theme_font_size_override("font_size", 10)
			btn.focus_mode = Control.FOCUS_NONE
			btn.pressed.connect(func() -> void:
				if _world != null: _world.set_element(chem_id)
			)

			var swatch := ColorRect.new()
			swatch.color = PeriodicTable.get_color(z, 0)
			swatch.position = Vector2(5, 6)
			swatch.size = Vector2(11, 14)
			swatch.mouse_filter = Control.MOUSE_FILTER_IGNORE
			btn.add_child(swatch)

			_elem_grid.add_child(btn)
			_search_chem_buttons.append(btn)
			shown += 1
			if shown >= 24:
				break
	# También buscar en las partículas nuevas privadas (#119..#155)!
	for ce in CustomElements.list_all():
		var cz: int = int(ce["z"])
		var csym: String = str(ce["symbol"]).to_lower()
		var cname: String = _normalize_search(str(ce["name"]))
		if cname.contains(q) or csym == q or csym.begins_with(q) or str(cz) == q:
			var cid: int = CustomElements.z_to_id(cz)
			var btn := Button.new()
			btn.custom_minimum_size = Vector2(122, 26)
			btn.alignment = HORIZONTAL_ALIGNMENT_LEFT
			btn.text = "   %s-#%d %s" % [str(ce["symbol"]), cz, str(ce["name"])]
			btn.add_theme_font_size_override("font_size", 10)
			btn.focus_mode = Control.FOCUS_NONE
			btn.pressed.connect(func() -> void:
				if _world != null: _world.set_element(cid)
			)
			var swatch := ColorRect.new()
			swatch.color = CustomElements.get_color(cz, 0)
			swatch.position = Vector2(5, 6)
			swatch.size = Vector2(11, 14)
			swatch.mouse_filter = Control.MOUSE_FILTER_IGNORE
			btn.add_child(swatch)
			_elem_grid.add_child(btn)
			_search_chem_buttons.append(btn)


func _apply_palette_filter(filter_id: String) -> void:
	_active_palette_filter = filter_id
	for k in _palette_tab_buttons:
		_style_active_btn(_palette_tab_buttons[k], k == filter_id, Color(0.45, 0.78, 1.0, 1.0))
	for elem_id in _element_buttons:
		var btn: Button = _element_buttons[elem_id]
		var tab: String = str(Elements.DATA[elem_id].get("tab", "basic"))
		btn.visible = (filter_id == "all" or tab == filter_id or elem_id == Elements.EMPTY)


func _select_tab(index: int) -> void:
	for i in range(_tab_pages.size()):
		_tab_pages[i].visible = (i == index)
		_style_active_btn(_tab_buttons[i], i == index, Color(0.45, 0.78, 1.0, 1.0))


func _build_tab_brushes() -> VBoxContainer:
	var box := VBoxContainer.new()
	box.add_theme_constant_override("separation", 5)

	var sz_title := Label.new()
	sz_title.text = "Tamaños Pro (Atómico a Macro)"
	sz_title.add_theme_font_size_override("font_size", 11)
	box.add_child(sz_title)

	var preset_grid := GridContainer.new()
	preset_grid.columns = 4
	preset_grid.add_theme_constant_override("h_separation", 4)
	preset_grid.add_theme_constant_override("v_separation", 4)
	box.add_child(preset_grid)

	for pr in BRUSH_PRESETS:
		var rad: int = int(pr["radius"])
		var pbtn := Button.new()
		pbtn.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		pbtn.text = "%s" % pr["name"]
		pbtn.add_theme_font_size_override("font_size", 10)
		pbtn.focus_mode = Control.FOCUS_NONE
		pbtn.pressed.connect(func() -> void:
			if _world != null: _world.set_brush_radius(rad)
		)
		preset_grid.add_child(pbtn)
		_brush_preset_buttons[rad] = pbtn

	_brush_label = Label.new()
	_brush_label.text = "Radio: 1 (3×3×3)"
	_brush_label.add_theme_font_size_override("font_size", 11)
	box.add_child(_brush_label)

	_brush_slider = HSlider.new()
	_brush_slider.min_value = 0; _brush_slider.max_value = 8; _brush_slider.step = 1; _brush_slider.value = 1
	_brush_slider.focus_mode = Control.FOCUS_NONE
	_brush_slider.value_changed.connect(func(v: float) -> void:
		if _world != null: _world.set_brush_radius(int(v))
	)
	box.add_child(_brush_slider)

	var sh_title := Label.new()
	sh_title.text = "Forma de pincel [F]"
	sh_title.add_theme_font_size_override("font_size", 11)
	box.add_child(sh_title)

	var sh_grid := GridContainer.new()
	sh_grid.columns = 3
	sh_grid.add_theme_constant_override("h_separation", 4)
	sh_grid.add_theme_constant_override("v_separation", 4)
	box.add_child(sh_grid)

	for sh_id in [VoxelWorld.BRUSH_SPHERE, VoxelWorld.BRUSH_CUBE, VoxelWorld.BRUSH_HOLLOW, VoxelWorld.BRUSH_CYLINDER, VoxelWorld.BRUSH_SPRAY]:
		var sbtn := Button.new()
		sbtn.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		sbtn.text = SHAPE_NAMES[sh_id]
		sbtn.add_theme_font_size_override("font_size", 11)
		sbtn.focus_mode = Control.FOCUS_NONE
		sbtn.pressed.connect(func() -> void:
			if _world != null: _world.set_brush_shape(sh_id)
		)
		sh_grid.add_child(sbtn)
		_shape_buttons[sh_id] = sbtn

	_overwrite_check = CheckButton.new()
	_overwrite_check.text = "Sobreescribir bloques"
	_overwrite_check.add_theme_font_size_override("font_size", 11)
	_overwrite_check.focus_mode = Control.FOCUS_NONE
	_overwrite_check.toggled.connect(func(on: bool) -> void:
		if _world != null: _world.set_brush_overwrite(on)
	)
	box.add_child(_overwrite_check)

	_cursor_lock_button = Button.new()
	_cursor_lock_button.text = "Bloquear cursor [Y]: OFF"
	_cursor_lock_button.add_theme_font_size_override("font_size", 11)
	_cursor_lock_button.focus_mode = Control.FOCUS_NONE
	_cursor_lock_button.pressed.connect(func() -> void:
		if _world != null: _world.toggle_cursor_lock()
	)
	box.add_child(_cursor_lock_button)

	box.add_child(HSeparator.new())

	_mode_button = Button.new()
	_mode_button.text = "Modo: Superficie [M]"
	_mode_button.add_theme_font_size_override("font_size", 11)
	_mode_button.focus_mode = Control.FOCUS_NONE
	_mode_button.pressed.connect(func() -> void:
		if _world != null: _world.toggle_paint_mode()
	)
	box.add_child(_mode_button)

	_height_label = Label.new()
	_height_label.text = "Altura grifo (Q/E): 24"
	_height_label.add_theme_font_size_override("font_size", 11)
	box.add_child(_height_label)

	_height_slider = HSlider.new()
	_height_slider.min_value = 0; _height_slider.max_value = 31; _height_slider.step = 1; _height_slider.value = 24
	_height_slider.focus_mode = Control.FOCUS_NONE
	_height_slider.value_changed.connect(func(v: float) -> void:
		if _world != null: _world.set_drop_height(int(v))
	)
	box.add_child(_height_slider)

	_slice_label = Label.new()
	_slice_label.text = "Corte Rayos X (altura): 32 / 32"
	_slice_label.add_theme_font_size_override("font_size", 11)
	box.add_child(_slice_label)

	_slice_slider = HSlider.new()
	_slice_slider.min_value = 1; _slice_slider.max_value = 32; _slice_slider.step = 1; _slice_slider.value = 32
	_slice_slider.focus_mode = Control.FOCUS_NONE
	_slice_slider.value_changed.connect(func(v: float) -> void:
		if _world != null: _world.set_slice_y(int(v))
	)
	box.add_child(_slice_slider)

	return box


func _build_tab_properties() -> VBoxContainer:
	var box := VBoxContainer.new()
	box.add_theme_constant_override("separation", 5)

	var t_lbl := Label.new()
	t_lbl.text = "Herramienta activa"
	t_lbl.add_theme_font_size_override("font_size", 11)
	box.add_child(t_lbl)

	var tool_grid := GridContainer.new()
	tool_grid.columns = 2
	tool_grid.add_theme_constant_override("h_separation", 4)
	tool_grid.add_theme_constant_override("v_separation", 4)
	box.add_child(tool_grid)

	for t in [
		{"id": VoxelWorld.TOOL_PAINT, "name": "Pintar Material"},
		{"id": VoxelWorld.TOOL_INTERACT, "name": "Activar / Girar"},
		{"id": VoxelWorld.TOOL_HEAT, "name": "Calentar (+°C)"},
		{"id": VoxelWorld.TOOL_COOL, "name": "Enfriar (-°C)"},
		{"id": VoxelWorld.TOOL_PROP, "name": "Aplicar PROP"},
	]:
		var tid: int = int(t["id"])
		var btn := Button.new()
		btn.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		btn.text = t["name"]
		btn.add_theme_font_size_override("font_size", 11)
		btn.focus_mode = Control.FOCUS_NONE
		btn.pressed.connect(func() -> void:
			if _world != null: _world.set_tool_mode(tid)
		)
		tool_grid.add_child(btn)
		_tool_buttons[tid] = btn

	_thermal_button = Button.new()
	_thermal_button.text = "Vista Térmica Infrarroja [H]: OFF"
	_thermal_button.add_theme_font_size_override("font_size", 11)
	_thermal_button.focus_mode = Control.FOCUS_NONE
	_thermal_button.pressed.connect(func() -> void:
		if _world != null: _world.toggle_thermal_view()
	)
	box.add_child(_thermal_button)

	box.add_child(HSeparator.new())

	var temp_row := HBoxContainer.new()
	box.add_child(temp_row)

	_prop_apply_temp_cb = CheckBox.new()
	_prop_apply_temp_cb.text = "Temp (°C):"
	_prop_apply_temp_cb.button_pressed = true
	_prop_apply_temp_cb.add_theme_font_size_override("font_size", 11)
	_prop_apply_temp_cb.focus_mode = Control.FOCUS_NONE
	_prop_apply_temp_cb.toggled.connect(func(on: bool) -> void:
		if _world != null: _world.prop_apply_temp = on
	)
	temp_row.add_child(_prop_apply_temp_cb)

	_prop_temp_spin = SpinBox.new()
	_prop_temp_spin.min_value = -270.0; _prop_temp_spin.max_value = 3000.0; _prop_temp_spin.step = 10.0; _prop_temp_spin.value = 500.0
	_prop_temp_spin.suffix = " °C"
	_prop_temp_spin.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_prop_temp_spin.value_changed.connect(func(v: float) -> void:
		if _world != null: _world.prop_temp = v
		if _prop_temp_slider != null and not is_equal_approx(_prop_temp_slider.value, v):
			_prop_temp_slider.set_value_no_signal(v)
	)
	temp_row.add_child(_prop_temp_spin)

	_prop_temp_slider = HSlider.new()
	_prop_temp_slider.min_value = -270.0; _prop_temp_slider.max_value = 3000.0; _prop_temp_slider.step = 10.0; _prop_temp_slider.value = 500.0
	_prop_temp_slider.focus_mode = Control.FOCUS_NONE
	_prop_temp_slider.value_changed.connect(func(v: float) -> void:
		if _world != null: _world.prop_temp = v
		if _prop_temp_spin != null and not is_equal_approx(_prop_temp_spin.value, v):
			_prop_temp_spin.set_value_no_signal(v)
	)
	box.add_child(_prop_temp_slider)

	var tpre_row := HBoxContainer.new()
	tpre_row.add_theme_constant_override("separation", 3)
	box.add_child(tpre_row)
	for preset_t in [-200.0, 0.0, 22.0, 500.0, 1600.0]:
		var tb := Button.new()
		tb.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		tb.text = "%d°" % int(preset_t)
		tb.add_theme_font_size_override("font_size", 10)
		tb.focus_mode = Control.FOCUS_NONE
		tb.pressed.connect(func() -> void: _set_prop_temp_ui(preset_t))
		tpre_row.add_child(tb)

	box.add_child(HSeparator.new())

	_prop_apply_aux_cb = CheckBox.new()
	_prop_apply_aux_cb.text = "Modo Bomba / Imán / Láser / Cañón (Aux)"
	_prop_apply_aux_cb.button_pressed = false
	_prop_apply_aux_cb.add_theme_font_size_override("font_size", 10)
	_prop_apply_aux_cb.focus_mode = Control.FOCUS_NONE
	_prop_apply_aux_cb.toggled.connect(func(on: bool) -> void:
		if _world != null: _world.prop_apply_aux = on
	)
	box.add_child(_prop_apply_aux_cb)

	var aux_grid := GridContainer.new()
	aux_grid.columns = 2
	aux_grid.add_theme_constant_override("h_separation", 4)
	aux_grid.add_theme_constant_override("v_separation", 4)
	box.add_child(aux_grid)

	for am in [
		{"v": 0, "name": "0: Atraer / +X"},
		{"v": 1, "name": "1: Subir / -X"},
		{"v": 2, "name": "2: Repeler / +Y"},
		{"v": 3, "name": "3: Eléctr. / -Y"},
	]:
		var av: int = int(am["v"])
		var ab := Button.new()
		ab.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		ab.text = am["name"]
		ab.add_theme_font_size_override("font_size", 10)
		ab.focus_mode = Control.FOCUS_NONE
		ab.pressed.connect(func() -> void:
			if _world != null: _world.prop_aux = av
			_update_aux_buttons(av)
		)
		aux_grid.add_child(ab)
		_aux_buttons[av] = ab

	_prop_apply_life_cb = CheckBox.new()
	_prop_apply_life_cb.text = "Cambiar Vida (Fuego/Humo/Cohete)"
	_prop_apply_life_cb.button_pressed = false
	_prop_apply_life_cb.add_theme_font_size_override("font_size", 10)
	_prop_apply_life_cb.focus_mode = Control.FOCUS_NONE
	_prop_apply_life_cb.toggled.connect(func(on: bool) -> void:
		if _world != null: _world.prop_apply_life = on
	)
	box.add_child(_prop_apply_life_cb)

	_prop_life_label = Label.new()
	_prop_life_label.text = "Vida: 40"
	_prop_life_label.add_theme_font_size_override("font_size", 10)
	box.add_child(_prop_life_label)

	_prop_life_slider = HSlider.new()
	_prop_life_slider.min_value = 5; _prop_life_slider.max_value = 250; _prop_life_slider.step = 5; _prop_life_slider.value = 40
	_prop_life_slider.focus_mode = Control.FOCUS_NONE
	_prop_life_slider.value_changed.connect(func(v: float) -> void:
		if _world != null: _world.prop_life = int(v)
		_prop_life_label.text = "Vida: %d" % int(v)
	)
	box.add_child(_prop_life_slider)

	return box


func _build_tab_disasters() -> VBoxContainer:
	var box := VBoxContainer.new()
	box.add_theme_constant_override("separation", 6)

	var w_lbl := Label.new()
	w_lbl.text = "Clima y Desastres Naturales"
	w_lbl.add_theme_font_size_override("font_size", 12)
	box.add_child(w_lbl)

	var w_grid := GridContainer.new()
	w_grid.columns = 2
	w_grid.add_theme_constant_override("h_separation", 5)
	w_grid.add_theme_constant_override("v_separation", 5)
	box.add_child(w_grid)

	for witem in [
		{"id": VoxelWorld.WEATHER_NONE, "name": "Despejado"},
		{"id": VoxelWorld.WEATHER_RAIN, "name": "Lluvia"},
		{"id": VoxelWorld.WEATHER_SNOW, "name": "Nevada"},
		{"id": VoxelWorld.WEATHER_STORM, "name": "Tormenta Rayos"},
		{"id": VoxelWorld.WEATHER_ACID, "name": "Lluvia Ácida"},
		{"id": VoxelWorld.WEATHER_METEOR, "name": "Meteoritos"},
	]:
		var wid: int = int(witem["id"])
		var wb := Button.new()
		wb.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		wb.text = witem["name"]
		wb.add_theme_font_size_override("font_size", 11)
		wb.focus_mode = Control.FOCUS_NONE
		wb.pressed.connect(func() -> void:
			if _world != null: _world.set_weather_mode(wid)
		)
		w_grid.add_child(wb)
		_weather_buttons[wid] = wb

	var boom_row := HBoxContainer.new()
	boom_row.add_theme_constant_override("separation", 5)
	box.add_child(boom_row)

	var meteor_now := Button.new()
	meteor_now.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	meteor_now.text = "¡Meteorito YA!"
	meteor_now.add_theme_font_size_override("font_size", 11)
	meteor_now.focus_mode = Control.FOCUS_NONE
	meteor_now.add_theme_stylebox_override("normal", _make_accent_style(Color(0.55, 0.20, 0.10, 0.95), Color(1.0, 0.45, 0.18, 1.0)))
	meteor_now.pressed.connect(func() -> void:
		if _world != null: _world.trigger_meteor()
	)
	boom_row.add_child(meteor_now)

	var bolt_now := Button.new()
	bolt_now.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	bolt_now.text = "¡Rayo YA!"
	bolt_now.add_theme_font_size_override("font_size", 11)
	bolt_now.focus_mode = Control.FOCUS_NONE
	bolt_now.add_theme_stylebox_override("normal", _make_accent_style(Color(0.45, 0.42, 0.10, 0.95), Color(1.0, 0.92, 0.25, 1.0)))
	bolt_now.pressed.connect(func() -> void:
		if _world != null: _world.trigger_lightning()
	)
	boom_row.add_child(bolt_now)

	box.add_child(HSeparator.new())

	var st_lbl := Label.new()
	st_lbl.text = "Estilo Visual 3D"
	st_lbl.add_theme_font_size_override("font_size", 12)
	box.add_child(st_lbl)

	var st_row := HBoxContainer.new()
	st_row.add_theme_constant_override("separation", 4)
	box.add_child(st_row)
	for sitem in [
		{"id": VoxelWorld.STYLE_CUBES, "name": "Cubos"},
		{"id": VoxelWorld.STYLE_BLOCKS, "name": "Bloques"},
		{"id": VoxelWorld.STYLE_SPHERES, "name": "Esferas"},
	]:
		var sid: int = int(sitem["id"])
		var sb := Button.new()
		sb.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		sb.text = sitem["name"]
		sb.add_theme_font_size_override("font_size", 11)
		sb.focus_mode = Control.FOCUS_NONE
		sb.pressed.connect(func() -> void:
			if _world != null: _world.set_visual_style(sid)
		)
		st_row.add_child(sb)
		_style_buttons[sid] = sb

	var tip := Label.new()
	tip.text = "Truco: Activa Modo Noche [L] para ver las estrellas espaciales, los Fuegos Artificiales y los LEDs RGB."
	tip.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	tip.add_theme_font_size_override("font_size", 11)
	tip.add_theme_color_override("font_color", Color(0.74, 0.84, 0.96, 0.9))
	box.add_child(tip)

	return box


func _build_tab_simulation() -> VBoxContainer:
	var box := VBoxContainer.new()
	box.add_theme_constant_override("separation", 6)

	var spd_lbl := Label.new()
	spd_lbl.text = "Velocidad de simulación"
	spd_lbl.add_theme_font_size_override("font_size", 11)
	box.add_child(spd_lbl)

	var speed_row := HBoxContainer.new()
	speed_row.add_theme_constant_override("separation", 4)
	box.add_child(speed_row)
	for spd in [0.25, 1.0, 2.0]:
		var sbtn := Button.new()
		sbtn.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		sbtn.text = "Lento 0.25×" if spd < 0.5 else ("Normal 1×" if spd == 1.0 else "Rápido 2×")
		sbtn.add_theme_font_size_override("font_size", 11)
		sbtn.focus_mode = Control.FOCUS_NONE
		sbtn.pressed.connect(func() -> void:
			if _world != null: _world.set_sim_speed(spd)
		)
		speed_row.add_child(sbtn)
		_speed_buttons[spd] = sbtn

	var g_lbl := Label.new()
	g_lbl.text = "Gravedad global"
	g_lbl.add_theme_font_size_override("font_size", 11)
	box.add_child(g_lbl)

	var grav_row := HBoxContainer.new()
	grav_row.add_theme_constant_override("separation", 4)
	box.add_child(grav_row)
	for gitem in [{"v": -1, "name": "Normal ↓"}, {"v": 0, "name": "Cero 0G"}, {"v": 1, "name": "Invertida ↑"}]:
		var gv: int = int(gitem["v"])
		var gb := Button.new()
		gb.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		gb.text = gitem["name"]
		gb.add_theme_font_size_override("font_size", 11)
		gb.focus_mode = Control.FOCUS_NONE
		gb.pressed.connect(func() -> void:
			if _world != null: _world.set_gravity_dir(gv)
		)
		grav_row.add_child(gb)
		_gravity_buttons[gv] = gb

	box.add_child(HSeparator.new())

	var map_lbl := Label.new()
	map_lbl.text = "Tamaño de mapa (Pecera 3D)"
	map_lbl.add_theme_font_size_override("font_size", 11)
	box.add_child(map_lbl)

	_keep_on_resize_cb = CheckBox.new()
	_keep_on_resize_cb.text = "Conservar bloques al cambiar tamaño"
	_keep_on_resize_cb.button_pressed = true
	_keep_on_resize_cb.add_theme_font_size_override("font_size", 10)
	_keep_on_resize_cb.focus_mode = Control.FOCUS_NONE
	box.add_child(_keep_on_resize_cb)

	var map_grid := GridContainer.new()
	map_grid.columns = 2
	map_grid.add_theme_constant_override("h_separation", 4)
	map_grid.add_theme_constant_override("v_separation", 4)
	box.add_child(map_grid)

	var presets_panel: Array[Dictionary] = _world.get_map_presets() if _world != null else VoxelWorld.MAP_PRESETS
	for mp in presets_panel:
		var sz: Vector3i = mp["size"]
		var mb := Button.new()
		mb.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		mb.text = mp["name"]
		mb.add_theme_font_size_override("font_size", 10)
		mb.focus_mode = Control.FOCUS_NONE
		mb.pressed.connect(func() -> void:
			if _world != null: _world.resize_world(sz.x, sz.y, sz.z, _keep_on_resize_cb.button_pressed)
		)
		map_grid.add_child(mb)

	box.add_child(HSeparator.new())

	var env_row := HBoxContainer.new()
	env_row.add_theme_constant_override("separation", 5)
	box.add_child(env_row)

	_night_button = Button.new()
	_night_button.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_night_button.text = "Día / Noche [L]"
	_night_button.add_theme_font_size_override("font_size", 11)
	_night_button.focus_mode = Control.FOCUS_NONE
	_night_button.pressed.connect(func() -> void:
		if _world != null: _world.toggle_night_mode()
	)
	env_row.add_child(_night_button)

	_sound_button = Button.new()
	_sound_button.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_sound_button.text = "Sonido: ON"
	_sound_button.add_theme_font_size_override("font_size", 11)
	_sound_button.focus_mode = Control.FOCUS_NONE
	_sound_button.pressed.connect(func() -> void:
		if _world != null: _world.toggle_sound()
	)
	env_row.add_child(_sound_button)

	var sim_row := HBoxContainer.new()
	sim_row.add_theme_constant_override("separation", 5)
	box.add_child(sim_row)

	_pause_button = Button.new()
	_pause_button.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_pause_button.text = "Pausar [Esp]"
	_pause_button.add_theme_font_size_override("font_size", 11)
	_pause_button.focus_mode = Control.FOCUS_NONE
	_pause_button.pressed.connect(func() -> void:
		if _world != null: _world.toggle_pause()
	)
	sim_row.add_child(_pause_button)

	var checkpoint_btn := Button.new()
	checkpoint_btn.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	checkpoint_btn.text = "Fijar inicio"
	checkpoint_btn.add_theme_font_size_override("font_size", 11)
	checkpoint_btn.focus_mode = Control.FOCUS_NONE
	checkpoint_btn.pressed.connect(func() -> void:
		if _world != null: _world.save_snapshot("Punto de reinicio actualizado")
	)
	sim_row.add_child(checkpoint_btn)

	var clear_btn := Button.new()
	clear_btn.text = "Limpiar toda la pecera [C]"
	clear_btn.add_theme_font_size_override("font_size", 11)
	clear_btn.focus_mode = Control.FOCUS_NONE
	clear_btn.pressed.connect(func() -> void:
		if _world != null: _world.clear_world(true)
	)
	box.add_child(clear_btn)

	return box


func _set_prop_temp_ui(val: float) -> void:
	if _world != null: _world.prop_temp = val
	if _prop_temp_spin != null: _prop_temp_spin.set_value_no_signal(val)
	if _prop_temp_slider != null: _prop_temp_slider.set_value_no_signal(val)


func _update_aux_buttons(val: int) -> void:
	for k in _aux_buttons:
		_style_active_btn(_aux_buttons[k], int(k) == val)


# ==============================================================================
# MODO FOTO, EXPORTAR/IMPORTAR JSON Y MINIATURAS
# ==============================================================================

func _set_photo_mode(enabled: bool) -> void:
	_photo_mode = enabled
	for n in _hud_main_nodes:
		if n != null: n.visible = not enabled
	if _photo_bar != null: _photo_bar.visible = enabled
	if enabled:
		_set_creations_open(false)
		_set_stamps_open(false)
		_set_missions_open(false)
		_set_ptable_open(false)


func _capture_thumbnail_b64() -> String:
	var tex: ViewportTexture = get_viewport().get_texture()
	if tex == null: return ""
	var img: Image = tex.get_image()
	if img == null or img.is_empty(): return ""
	img.resize(160, 90, Image.INTERPOLATE_BILINEAR)
	var png_bytes: PackedByteArray = img.save_png_to_buffer()
	return Marshalls.raw_to_base64(png_bytes) if not png_bytes.is_empty() else ""


func _download_screenshot_png() -> void:
	if _photo_bar != null: _photo_bar.visible = false
	await RenderingServer.frame_post_draw
	var tex: ViewportTexture = get_viewport().get_texture()
	var img: Image = tex.get_image() if tex != null else null
	if _photo_bar != null and _photo_mode: _photo_bar.visible = true
	if img == null or img.is_empty():
		_show_toast("No se pudo capturar la imagen")
		return
	var png_bytes: PackedByteArray = img.save_png_to_buffer()
	if OS.has_feature("web"):
		var b64: String = Marshalls.raw_to_base64(png_bytes)
		var fname: String = SaveManager.sanitize_id(_world.current_project_name if _world != null else "foto") + ".png"
		JavaScriptBridge.eval("""
			(function(){
				const a = document.createElement('a');
				a.href = 'data:image/png;base64,%s';
				a.download = '%s';
				document.body.appendChild(a);
				a.click();
				a.remove();
			})();
		""" % [b64, fname])
		_show_toast("Foto descargada: %s" % fname)
	else:
		DirAccess.make_dir_recursive_absolute("user://screenshots")
		img.save_png("user://screenshots/powder_%d.png" % Time.get_unix_time_from_system())
		_show_toast("Foto guardada en screenshots")


func _export_creation_json() -> void:
	if _world == null: return
	var cname: String = _save_name_input.text.strip_edges() if _save_name_input != null else _world.current_project_name
	var author: String = _author_input.text.strip_edges() if _author_input != null else _world.current_author
	var payload: Dictionary = SaveManager.build_payload(cname, _world, "", author)
	var json_str: String = JSON.stringify(payload)
	var fname: String = "%s.json" % payload["id"]
	if OS.has_feature("web"):
		var b64: String = Marshalls.utf8_to_base64(json_str)
		JavaScriptBridge.eval("""
			(function(){
				const a = document.createElement('a');
				a.href = 'data:application/json;base64,%s';
				a.download = '%s';
				document.body.appendChild(a);
				a.click();
				a.remove();
			})();
		""" % [b64, fname])
		_show_toast("Archivo exportado: %s" % fname)
	else:
		DirAccess.make_dir_recursive_absolute("user://exports")
		var f := FileAccess.open("user://exports/" + fname, FileAccess.WRITE)
		if f != null:
			f.store_string(json_str)
			f.close()
			_show_toast("Exportado a user://exports/%s" % fname)


func _trigger_import_json() -> void:
	if OS.has_feature("web"):
		_waiting_web_import = true
		JavaScriptBridge.eval("""
			(function(){
				window.__powderImportJson = '';
				const inp = document.createElement('input');
				inp.type = 'file';
				inp.accept = '.json,application/json';
				inp.onchange = function(e) {
					const file = e.target.files[0];
					if (!file) return;
					const reader = new FileReader();
					reader.onload = function() { window.__powderImportJson = reader.result || ''; };
					reader.readAsText(file);
				};
				inp.click();
			})();
		""")
		_show_toast("Selecciona un archivo .json para importar")
	else:
		_show_toast("En Desktop abre archivos desde user://creations/")


func _import_json_text(text: String) -> void:
	var parsed: Variant = JSON.parse_string(text)
	if not (parsed is Dictionary) or not parsed.has("rle"):
		_show_toast("Archivo .json no válido")
		return
	var decoded: Dictionary = SaveManager.parse_payload(parsed)
	if _world != null and _world.apply_loaded_payload(decoded):
		_set_creations_open(false)


# ==============================================================================
# MODALES: CREACIONES (CON AUTOR + EXPORT/IMPORT), ESTAMPAS Y RETOS
# ==============================================================================

func _build_creations_modal(root: Control) -> void:
	_creations_overlay = ColorRect.new()
	_creations_overlay.set_anchors_preset(Control.PRESET_FULL_RECT)
	_creations_overlay.color = Color(0.03, 0.04, 0.07, 0.75)
	_creations_overlay.mouse_filter = Control.MOUSE_FILTER_STOP
	_creations_overlay.visible = false
	root.add_child(_creations_overlay)

	var center := CenterContainer.new()
	center.set_anchors_preset(Control.PRESET_FULL_RECT)
	_creations_overlay.add_child(center)

	var modal := PanelContainer.new()
	modal.custom_minimum_size = Vector2(740, 620)
	modal.add_theme_stylebox_override("panel", _make_panel_style(Color(0.10, 0.12, 0.18, 0.98), Color(0.42, 0.62, 0.92, 0.85)))
	center.add_child(modal)

	var vbox := VBoxContainer.new()
	vbox.add_theme_constant_override("separation", 7)
	modal.add_child(vbox)

	var header := HBoxContainer.new()
	vbox.add_child(header)

	var mtitle := Label.new()
	mtitle.text = "Creaciones, Mapas y Galería Familiar"
	mtitle.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	mtitle.add_theme_font_size_override("font_size", 16)
	mtitle.add_theme_color_override("font_color", Color(0.98, 0.84, 0.42, 1.0))
	header.add_child(mtitle)

	var close_btn := Button.new()
	close_btn.text = "Cerrar [Esc]"
	close_btn.focus_mode = Control.FOCUS_NONE
	close_btn.pressed.connect(func() -> void: _set_creations_open(false))
	header.add_child(close_btn)

	vbox.add_child(HSeparator.new())

	# Guardar + Autor + Exportar/Importar
	var save_row := HBoxContainer.new()
	save_row.add_theme_constant_override("separation", 6)
	vbox.add_child(save_row)

	_save_name_input = LineEdit.new()
	_save_name_input.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_save_name_input.placeholder_text = "Nombre de tu creación"
	_save_name_input.text_submitted.connect(func(_t: String) -> void: _on_save_pressed())
	save_row.add_child(_save_name_input)

	var save_btn := Button.new()
	save_btn.text = "Guardar"
	save_btn.custom_minimum_size = Vector2(90, 0)
	save_btn.focus_mode = Control.FOCUS_NONE
	save_btn.add_theme_stylebox_override("normal", _make_accent_style(Color(0.15, 0.50, 0.30, 0.95), Color(0.35, 0.85, 0.55, 1.0)))
	save_btn.pressed.connect(_on_save_pressed)
	save_row.add_child(save_btn)

	var exp_btn := Button.new()
	exp_btn.text = "Exportar .json"
	exp_btn.focus_mode = Control.FOCUS_NONE
	exp_btn.pressed.connect(_export_creation_json)
	save_row.add_child(exp_btn)

	var imp_btn := Button.new()
	imp_btn.text = "Importar .json"
	imp_btn.focus_mode = Control.FOCUS_NONE
	imp_btn.pressed.connect(_trigger_import_json)
	save_row.add_child(imp_btn)

	var author_row := HBoxContainer.new()
	author_row.add_theme_constant_override("separation", 6)
	vbox.add_child(author_row)

	var albl := Label.new()
	albl.text = "Autor:"
	albl.add_theme_font_size_override("font_size", 12)
	author_row.add_child(albl)

	_author_input = LineEdit.new()
	_author_input.text = "xtoxicojr"
	_author_input.custom_minimum_size = Vector2(150, 0)
	author_row.add_child(_author_input)

	for quick_author in ["xtoxicojr", "Papá"]:
		var qab := Button.new()
		qab.text = quick_author
		qab.add_theme_font_size_override("font_size", 11)
		qab.focus_mode = Control.FOCUS_NONE
		qab.pressed.connect(func() -> void:
			_author_input.text = quick_author
			if _world != null: _world.current_author = quick_author
		)
		author_row.add_child(qab)

	vbox.add_child(HSeparator.new())

	var sz_row := GridContainer.new()
	sz_row.columns = 4
	sz_row.add_theme_constant_override("h_separation", 5)
	sz_row.add_theme_constant_override("v_separation", 5)
	vbox.add_child(sz_row)
	var presets_modal: Array[Dictionary] = _world.get_map_presets() if _world != null else VoxelWorld.MAP_PRESETS
	for mp in presets_modal:
		var sz: Vector3i = mp["size"]
		var mb := Button.new()
		mb.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		mb.text = mp["name"]
		mb.add_theme_font_size_override("font_size", 10)
		mb.focus_mode = Control.FOCUS_NONE
		mb.pressed.connect(func() -> void:
			if _world != null:
				_world.resize_world(sz.x, sz.y, sz.z, true)
				_set_creations_open(false)
		)
		sz_row.add_child(mb)

	var new_lbl := Label.new()
	new_lbl.text = "Plantillas listas para jugar (%d mundos)" % SaveManager.TEMPLATES.size()
	new_lbl.add_theme_font_size_override("font_size", 12)
	vbox.add_child(new_lbl)

	var tpl_grid := GridContainer.new()
	tpl_grid.columns = 4
	tpl_grid.add_theme_constant_override("h_separation", 5)
	tpl_grid.add_theme_constant_override("v_separation", 4)
	vbox.add_child(tpl_grid)

	for tpl in SaveManager.TEMPLATES:
		var tid: String = tpl["id"]
		var tbtn := Button.new()
		tbtn.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		tbtn.text = tpl["name"]
		tbtn.tooltip_text = tpl["description"]
		tbtn.add_theme_font_size_override("font_size", 10)
		tbtn.focus_mode = Control.FOCUS_NONE
		tbtn.pressed.connect(func() -> void:
			if _world != null:
				_world.load_template(tid)
				_set_creations_open(false)
		)
		tpl_grid.add_child(tbtn)

	vbox.add_child(HSeparator.new())

	var list_hdr := HBoxContainer.new()
	vbox.add_child(list_hdr)

	var list_lbl := Label.new()
	list_lbl.text = "Galería de Creaciones"
	list_lbl.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	list_lbl.add_theme_font_size_override("font_size", 13)
	list_hdr.add_child(list_lbl)

	_sync_status_label = Label.new()
	_sync_status_label.text = ""
	_sync_status_label.add_theme_font_size_override("font_size", 11)
	_sync_status_label.add_theme_color_override("font_color", Color(0.56, 0.86, 0.72, 1.0))
	list_hdr.add_child(_sync_status_label)

	var scroll := ScrollContainer.new()
	scroll.size_flags_vertical = Control.SIZE_EXPAND_FILL
	scroll.custom_minimum_size = Vector2(0, 190)
	vbox.add_child(scroll)

	_saved_list_vbox = VBoxContainer.new()
	_saved_list_vbox.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_saved_list_vbox.add_theme_constant_override("separation", 6)
	scroll.add_child(_saved_list_vbox)


func _build_stamps_modal(root: Control) -> void:
	_stamps_overlay = ColorRect.new()
	_stamps_overlay.set_anchors_preset(Control.PRESET_FULL_RECT)
	_stamps_overlay.color = Color(0.03, 0.04, 0.07, 0.75)
	_stamps_overlay.mouse_filter = Control.MOUSE_FILTER_STOP
	_stamps_overlay.visible = false
	root.add_child(_stamps_overlay)

	var center := CenterContainer.new()
	center.set_anchors_preset(Control.PRESET_FULL_RECT)
	_stamps_overlay.add_child(center)

	var modal := PanelContainer.new()
	modal.custom_minimum_size = Vector2(580, 480)
	modal.add_theme_stylebox_override("panel", _make_panel_style(Color(0.10, 0.13, 0.18, 0.98), Color(0.35, 0.85, 0.70, 0.85)))
	center.add_child(modal)

	var vbox := VBoxContainer.new()
	vbox.add_theme_constant_override("separation", 8)
	modal.add_child(vbox)

	var header := HBoxContainer.new()
	vbox.add_child(header)

	var mtitle := Label.new()
	mtitle.text = "Estampas 3D (Copiar y Pegar Construcciones)"
	mtitle.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	mtitle.add_theme_font_size_override("font_size", 16)
	mtitle.add_theme_color_override("font_color", Color(0.45, 0.96, 0.80, 1.0))
	header.add_child(mtitle)

	var close_btn := Button.new()
	close_btn.text = "Cerrar [Esc]"
	close_btn.focus_mode = Control.FOCUS_NONE
	close_btn.pressed.connect(func() -> void: _set_stamps_open(false))
	header.add_child(close_btn)

	vbox.add_child(HSeparator.new())

	var cap_row := HBoxContainer.new()
	cap_row.add_theme_constant_override("separation", 8)
	vbox.add_child(cap_row)

	_stamp_name_input = LineEdit.new()
	_stamp_name_input.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_stamp_name_input.placeholder_text = "Nombre de la estampa (recorta tu creación, máx 24³)"
	cap_row.add_child(_stamp_name_input)

	var cap_btn := Button.new()
	cap_btn.text = "Capturar"
	cap_btn.focus_mode = Control.FOCUS_NONE
	cap_btn.add_theme_stylebox_override("normal", _make_accent_style(Color(0.15, 0.50, 0.35, 0.95), Color(0.35, 0.90, 0.65, 1.0)))
	cap_btn.pressed.connect(_on_capture_stamp_pressed)
	cap_row.add_child(cap_btn)

	vbox.add_child(HSeparator.new())

	var scroll := ScrollContainer.new()
	scroll.size_flags_vertical = Control.SIZE_EXPAND_FILL
	vbox.add_child(scroll)

	_stamps_list_vbox = VBoxContainer.new()
	_stamps_list_vbox.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_stamps_list_vbox.add_theme_constant_override("separation", 6)
	scroll.add_child(_stamps_list_vbox)


func _build_missions_modal(root: Control) -> void:
	_missions_overlay = ColorRect.new()
	_missions_overlay.set_anchors_preset(Control.PRESET_FULL_RECT)
	_missions_overlay.color = Color(0.03, 0.04, 0.07, 0.75)
	_missions_overlay.mouse_filter = Control.MOUSE_FILTER_STOP
	_missions_overlay.visible = false
	root.add_child(_missions_overlay)

	var center := CenterContainer.new()
	center.set_anchors_preset(Control.PRESET_FULL_RECT)
	_missions_overlay.add_child(center)

	var modal := PanelContainer.new()
	modal.custom_minimum_size = Vector2(560, 490)
	modal.add_theme_stylebox_override("panel", _make_panel_style(Color(0.10, 0.12, 0.18, 0.98), Color(0.98, 0.80, 0.30, 0.85)))
	center.add_child(modal)

	var vbox := VBoxContainer.new()
	vbox.add_theme_constant_override("separation", 8)
	modal.add_child(vbox)

	var header := HBoxContainer.new()
	vbox.add_child(header)

	var mtitle := Label.new()
	mtitle.text = "Desafíos Científicos de xtoxicojr"
	mtitle.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	mtitle.add_theme_font_size_override("font_size", 16)
	mtitle.add_theme_color_override("font_color", Color(0.98, 0.84, 0.42, 1.0))
	header.add_child(mtitle)

	var reset_m_btn := Button.new()
	reset_m_btn.text = "Reiniciar retos"
	reset_m_btn.focus_mode = Control.FOCUS_NONE
	reset_m_btn.pressed.connect(func() -> void:
		if _world != null:
			_world.reset_missions()
			_refresh_missions_list()
	)
	header.add_child(reset_m_btn)

	var close_btn := Button.new()
	close_btn.text = "Cerrar [Esc]"
	close_btn.focus_mode = Control.FOCUS_NONE
	close_btn.pressed.connect(func() -> void: _set_missions_open(false))
	header.add_child(close_btn)

	vbox.add_child(HSeparator.new())

	var scroll := ScrollContainer.new()
	scroll.size_flags_vertical = Control.SIZE_EXPAND_FILL
	vbox.add_child(scroll)

	_missions_list_vbox = VBoxContainer.new()
	_missions_list_vbox.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_missions_list_vbox.add_theme_constant_override("separation", 6)
	scroll.add_child(_missions_list_vbox)


# ==============================================================================
# LÓGICA DE MODALES + SERVIDOR
# ==============================================================================

func _set_creations_open(open: bool) -> void:
	if _creations_overlay == null: return
	_creations_overlay.visible = open
	if open:
		_set_stamps_open(false)
		_set_missions_open(false)
		_set_ptable_open(false)
		if _world != null and _save_name_input != null:
			_save_name_input.text = _world.current_project_name
			if _author_input != null:
				_author_input.text = _world.current_author
		_refresh_saved_list()
		if not _api_origin.is_empty(): _fetch_server_list()


func _set_stamps_open(open: bool) -> void:
	if _stamps_overlay == null: return
	_stamps_overlay.visible = open
	if open:
		_set_creations_open(false)
		_set_missions_open(false)
		_set_ptable_open(false)
		_refresh_stamps_list()
		if not _api_origin.is_empty(): _fetch_server_stamps()


func _set_missions_open(open: bool) -> void:
	if _missions_overlay == null: return
	_missions_overlay.visible = open
	if open:
		_set_creations_open(false)
		_set_stamps_open(false)
		_set_ptable_open(false)
		_refresh_missions_list()


func _set_ptable_open(open: bool) -> void:
	if _ptable_overlay == null: return
	_ptable_overlay.visible = open
	if open:
		_set_creations_open(false)
		_set_stamps_open(false)
		_set_missions_open(false)
		if _ptable_search != null:
			_ptable_search.text = ""
			_on_ptable_search_changed("")


func _build_ptable_modal(root: Control) -> void:
	_ptable_overlay = ColorRect.new()
	_ptable_overlay.set_anchors_preset(Control.PRESET_FULL_RECT)
	_ptable_overlay.color = Color(0.02, 0.03, 0.06, 0.84)
	_ptable_overlay.mouse_filter = Control.MOUSE_FILTER_STOP
	_ptable_overlay.visible = false
	root.add_child(_ptable_overlay)

	var center := CenterContainer.new()
	center.set_anchors_preset(Control.PRESET_FULL_RECT)
	_ptable_overlay.add_child(center)

	var modal := PanelContainer.new()
	modal.custom_minimum_size = Vector2(1120, 620)
	modal.add_theme_stylebox_override("panel", _make_panel_style(Color(0.08, 0.10, 0.16, 0.98), Color(0.58, 0.48, 0.98, 0.90)))
	center.add_child(modal)

	var vbox := VBoxContainer.new()
	vbox.add_theme_constant_override("separation", 8)
	modal.add_child(vbox)

	var header := HBoxContainer.new()
	header.add_theme_constant_override("separation", 10)
	vbox.add_child(header)

	var mtitle := Label.new()
	mtitle.text = "Tabla Periódica Interactiva (118 Elementos Reales)"
	mtitle.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	mtitle.add_theme_font_size_override("font_size", 17)
	mtitle.add_theme_color_override("font_color", Color(0.84, 0.76, 1.0, 1.0))
	header.add_child(mtitle)

	_ptable_anti_btn = Button.new()
	_ptable_anti_btn.text = "⚛ Anti-: OFF"
	_ptable_anti_btn.focus_mode = Control.FOCUS_NONE
	_ptable_anti_btn.pressed.connect(func() -> void:
		if _world != null: _world.toggle_anti_paint_mode()
	)
	header.add_child(_ptable_anti_btn)

	_ptable_search = LineEdit.new()
	_ptable_search.custom_minimum_size = Vector2(260, 0)
	_ptable_search.placeholder_text = "Buscar (Uranio, Au, Na, 92...)"
	_ptable_search.clear_button_enabled = true
	_ptable_search.text_changed.connect(_on_ptable_search_changed)
	header.add_child(_ptable_search)

	var close_btn := Button.new()
	close_btn.text = "Cerrar [Esc / F4]"
	close_btn.focus_mode = Control.FOCUS_NONE
	close_btn.pressed.connect(func() -> void: _set_ptable_open(false))
	header.add_child(close_btn)

	# Panel de información en vivo del elemento bajo el cursor
	var info_panel := PanelContainer.new()
	info_panel.add_theme_stylebox_override("panel", _make_panel_style(Color(0.12, 0.14, 0.22, 0.95), Color(0.38, 0.50, 0.78, 0.65)))
	vbox.add_child(info_panel)

	_ptable_info_label = Label.new()
	_ptable_info_label.text = "Pasa el ratón por cualquier elemento para ver sus propiedades y haz clic para pintar con él en 3D."
	_ptable_info_label.add_theme_font_size_override("font_size", 12)
	_ptable_info_label.add_theme_color_override("font_color", Color(0.92, 0.95, 1.0, 1.0))
	info_panel.add_child(_ptable_info_label)

	# Cuadrícula 18 columnas × 9 filas (7 periodos + Lantánidos en fila 8 + Actínidos en fila 9)
	var grid_map: Dictionary = {}
	for z in range(1, PeriodicTable.MAX_Z + 1):
		var key: String = "%d_%d" % [PeriodicTable.get_row(z), PeriodicTable.get_col(z)]
		grid_map[key] = z

	var pgrid := GridContainer.new()
	pgrid.columns = 18
	pgrid.add_theme_constant_override("h_separation", 3)
	pgrid.add_theme_constant_override("v_separation", 3)
	vbox.add_child(pgrid)

	var state_names: Array[String] = ["Sólido", "Líquido", "Gas"]
	for row in range(1, 10):
		for col in range(1, 19):
			var key: String = "%d_%d" % [row, col]
			if grid_map.has(key):
				var z: int = int(grid_map[key])
				var sym: String = PeriodicTable.get_symbol(z)
				var fam: int = PeriodicTable.get_family(z)
				var fcol: Color = PeriodicTable.FAMILY_COLORS[fam]
				var btn := Button.new()
				btn.custom_minimum_size = Vector2(56, 44)
				btn.text = "%d\n%s" % [z, sym]
				btn.add_theme_font_size_override("font_size", 11)
				btn.focus_mode = Control.FOCUS_NONE
				var bg := Color(fcol.r * 0.34, fcol.g * 0.34, fcol.b * 0.34, 0.95)
				var bd := Color(fcol.r, fcol.g, fcol.b, 0.90)
				btn.add_theme_stylebox_override("normal", _make_accent_style(bg, bd))
				btn.add_theme_stylebox_override("hover", _make_accent_style(Color(fcol.r * 0.55, fcol.g * 0.55, fcol.b * 0.55, 1.0), Color.WHITE))
				var chem_id: int = PeriodicTable.z_to_id(z)
				btn.pressed.connect(func() -> void:
					if _world != null:
						_world.set_element(chem_id)
					_set_ptable_open(false)
					_show_toast("Elemento elegido: %s" % Elements.get_element_name(chem_id))
				)
				btn.mouse_entered.connect(func() -> void:
					if _ptable_info_label != null:
						_ptable_info_label.text = "[%d] %s (%s)  •  %s  •  %s  •  Fusión: %d °C  —  %s" % [
							z, PeriodicTable.get_name(z), sym,
							PeriodicTable.FAMILY_NAMES[fam],
							state_names[PeriodicTable.get_state(z)],
							int(PeriodicTable.get_melting_point(z)),
							PeriodicTable.get_behavior_hint(z),
						]
				)
				pgrid.add_child(btn)
				_ptable_buttons[z] = btn
			else:
				var spacer := Control.new()
				spacer.custom_minimum_size = Vector2(56, 44)
				if row == 8 and col == 3:
					var lbl := Label.new()
					lbl.text = "57-71"
					lbl.add_theme_font_size_override("font_size", 10)
					lbl.add_theme_color_override("font_color", Color(0.84, 0.50, 0.76, 0.9))
					spacer.add_child(lbl)
				elif row == 9 and col == 3:
					var lbl := Label.new()
					lbl.text = "89-103"
					lbl.add_theme_font_size_override("font_size", 10)
					lbl.add_theme_color_override("font_color", Color(0.32, 0.88, 0.38, 0.9))
					spacer.add_child(lbl)
				pgrid.add_child(spacer)

	# Leyenda de familias abajo
	var leg_row := HBoxContainer.new()
	leg_row.add_theme_constant_override("separation", 10)
	vbox.add_child(leg_row)
	for fam_i in range(PeriodicTable.FAMILY_NAMES.size()):
		var fl := Label.new()
		fl.text = "■ " + PeriodicTable.FAMILY_NAMES[fam_i]
		fl.add_theme_font_size_override("font_size", 10)
		fl.add_theme_color_override("font_color", PeriodicTable.FAMILY_COLORS[fam_i])
		leg_row.add_child(fl)

	# Estante privado de partículas nuevas descubiertas (#119..#155)
	vbox.add_child(HSeparator.new())
	var custom_lbl := Label.new()
	custom_lbl.text = "Mis Partículas Descubiertas — Privadas en tu equipo (#119–#155, fusiona Og-118 en un Agujero Negro):"
	custom_lbl.add_theme_font_size_override("font_size", 11)
	custom_lbl.add_theme_color_override("font_color", Color(0.98, 0.84, 0.36, 1.0))
	vbox.add_child(custom_lbl)

	_custom_ptable_row = HFlowContainer.new()
	_custom_ptable_row.add_theme_constant_override("h_separation", 4)
	_custom_ptable_row.add_theme_constant_override("v_separation", 4)
	vbox.add_child(_custom_ptable_row)
	_refresh_custom_ptable_shelf()


func _on_ptable_search_changed(query: String) -> void:
	var q: String = _normalize_search(query)
	for z in _ptable_buttons:
		var btn: Button = _ptable_buttons[z]
		if q.is_empty():
			btn.modulate = Color(1, 1, 1, 1)
		else:
			var sym: String = PeriodicTable.get_symbol(z).to_lower()
			var cname: String = _normalize_search(PeriodicTable.get_name(z))
			var matches: bool = cname.contains(q) or sym == q or sym.begins_with(q) or str(z) == q
			btn.modulate = Color(1.2, 1.2, 1.2, 1.0) if matches else Color(0.28, 0.28, 0.32, 0.45)


func _fetch_server_list() -> void:
	if _api_origin.is_empty() or _http_list == null: return
	_http_list.cancel_request()
	if _sync_status_label != null: _sync_status_label.text = "Sincronizando con servidor..."
	_http_list.request(_api_origin + "/api/creations")


func _fetch_server_stamps() -> void:
	if _api_origin.is_empty() or _http_stamps == null: return
	_http_stamps.cancel_request()
	_http_stamps.request(_api_origin + "/api/stamps")


func _on_http_list_completed(result: int, response_code: int, _headers: PackedStringArray, body: PackedByteArray) -> void:
	if result == HTTPRequest.RESULT_SUCCESS and response_code == 200:
		var parsed: Variant = JSON.parse_string(body.get_string_from_utf8())
		if parsed is Array:
			_server_items.clear()
			for entry in parsed:
				if entry is Dictionary:
					var d: Dictionary = entry.duplicate()
					d["source"] = "server"
					d["size_label"] = "%d×%d×%d" % [int(d.get("size_x", 32)), int(d.get("size_y", 32)), int(d.get("size_z", 32))]
					_server_items.append(d)
			if _sync_status_label != null: _sync_status_label.text = "Galería de casa conectada (%d)" % _server_items.size()
			_refresh_saved_list()
			return
	if _sync_status_label != null: _sync_status_label.text = "Modo local (sin servidor)"


func _on_http_stamps_completed(result: int, response_code: int, _headers: PackedStringArray, body: PackedByteArray) -> void:
	if result == HTTPRequest.RESULT_SUCCESS and response_code == 200:
		var parsed: Variant = JSON.parse_string(body.get_string_from_utf8())
		if parsed is Array:
			_server_stamps.clear()
			for entry in parsed:
				if entry is Dictionary and entry.has("cells"):
					var d: Dictionary = entry.duplicate()
					d["source"] = "server"
					_server_stamps.append(d)
			_refresh_stamps_list()


func _on_save_pressed() -> void:
	if _world == null or _save_name_input == null: return
	var name_str: String = _save_name_input.text.strip_edges()
	if name_str.is_empty(): name_str = "Mi creación"
	var author_str: String = _author_input.text.strip_edges() if _author_input != null else "xtoxicojr"

	_creations_overlay.visible = false
	await RenderingServer.frame_post_draw
	var thumb_b64: String = _capture_thumbnail_b64()
	_creations_overlay.visible = true

	var res: Dictionary = _world.save_creation_as(name_str, thumb_b64, author_str)
	_refresh_saved_list()

	if res.get("ok", false) and not _api_origin.is_empty() and _http_action != null:
		var payload: Dictionary = res["payload"]
		_http_action.cancel_request()
		_http_action_kind = "save"
		_http_action.request(_api_origin + "/api/creations", PackedStringArray(["Content-Type: application/json"]), HTTPClient.METHOD_POST, JSON.stringify(payload))


func _on_capture_stamp_pressed() -> void:
	if _world == null or _stamp_name_input == null: return
	var cap: Dictionary = StampManager.capture_from_world(_stamp_name_input.text.strip_edges(), _world)
	if not cap.get("ok", false):
		_show_toast(str(cap.get("error", "No se pudo capturar")))
		return
	StampManager.save_stamp(cap)
	_stamp_name_input.text = ""
	_show_toast("Estampa guardada: %s (%d×%d×%d)" % [cap["name"], cap["sx"], cap["sy"], cap["sz"]])
	_refresh_stamps_list()
	if not _api_origin.is_empty() and _http_action != null:
		_http_action.cancel_request()
		_http_action_kind = "save_stamp"
		_http_action.request(_api_origin + "/api/stamps", PackedStringArray(["Content-Type: application/json"]), HTTPClient.METHOD_POST, JSON.stringify(cap))


func _load_from_server(file_id: String) -> void:
	if _api_origin.is_empty() or _http_action == null: return
	_http_action.cancel_request()
	_http_action_kind = "load"
	_show_toast("Cargando desde servidor...")
	_http_action.request("%s/api/creations/%s" % [_api_origin, file_id])


func _delete_from_server(file_id: String) -> void:
	if _api_origin.is_empty() or _http_action == null: return
	_http_action.cancel_request()
	_http_action_kind = "delete"
	_http_action.request("%s/api/creations/%s" % [_api_origin, file_id], PackedStringArray(), HTTPClient.METHOD_DELETE)


func _delete_stamp_from_server(stamp_id: String) -> void:
	if _api_origin.is_empty() or _http_action == null: return
	_http_action.cancel_request()
	_http_action_kind = "delete_stamp"
	_http_action.request("%s/api/stamps/%s" % [_api_origin, stamp_id], PackedStringArray(), HTTPClient.METHOD_DELETE)


func _on_http_action_completed(result: int, response_code: int, _headers: PackedStringArray, body: PackedByteArray) -> void:
	var kind: String = _http_action_kind
	_http_action_kind = ""
	if result != HTTPRequest.RESULT_SUCCESS or response_code < 200 or response_code >= 300:
		if kind == "load": _show_toast("No se pudo cargar del servidor")
		return
	if kind == "save":
		_show_toast("Guardado en el servidor de casa")
		_fetch_server_list()
	elif kind == "delete":
		_show_toast("Borrado del servidor")
		_fetch_server_list()
	elif kind == "save_stamp" or kind == "delete_stamp":
		_fetch_server_stamps()
	elif kind == "load":
		var parsed: Variant = JSON.parse_string(body.get_string_from_utf8())
		if parsed is Dictionary and _world != null:
			if _world.apply_loaded_payload(SaveManager.parse_payload(parsed)):
				_set_creations_open(false)


func _refresh_saved_list() -> void:
	if _saved_list_vbox == null: return
	for child in _saved_list_vbox.get_children(): child.queue_free()

	var by_id: Dictionary = {}
	for item in SaveManager.list_creations(): by_id[item["id"]] = item
	for sitem in _server_items: by_id[sitem["id"]] = sitem

	var items: Array[Dictionary] = []
	for k in by_id.keys(): items.append(by_id[k])
	items.sort_custom(func(a: Dictionary, b: Dictionary) -> bool: return int(a.get("timestamp", 0)) > int(b.get("timestamp", 0)))

	if items.is_empty():
		var empty_lbl := Label.new()
		empty_lbl.text = "Todavía no hay creaciones guardadas. Escribe un nombre arriba y pulsa Guardar."
		empty_lbl.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
		empty_lbl.add_theme_color_override("font_color", Color(0.68, 0.74, 0.85, 0.9))
		_saved_list_vbox.add_child(empty_lbl)
		return

	for item in items:
		var fid: String = str(item["id"])
		var src: String = str(item.get("source", "local"))
		var row_panel := PanelContainer.new()
		row_panel.add_theme_stylebox_override("panel", _make_panel_style(Color(0.14, 0.17, 0.24, 0.95), Color(0.28, 0.36, 0.50, 0.50)))
		_saved_list_vbox.add_child(row_panel)

		var row := HBoxContainer.new()
		row.add_theme_constant_override("separation", 10)
		row_panel.add_child(row)

		var tex: ImageTexture = SaveManager.decode_thumbnail_texture(str(item.get("thumbnail", "")))
		if tex != null:
			var tr := TextureRect.new()
			tr.texture = tex
			tr.custom_minimum_size = Vector2(96, 54)
			tr.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
			tr.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_COVERED
			row.add_child(tr)

		var info_vbox := VBoxContainer.new()
		info_vbox.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		row.add_child(info_vbox)

		var badge: String = "  [Servidor]" if src == "server" else "  [Local]"
		var author_str: String = str(item.get("author", "xtoxicojr"))
		var name_lbl := Label.new()
		name_lbl.text = "%s  (por %s)%s" % [str(item["name"]), author_str, badge]
		name_lbl.add_theme_font_size_override("font_size", 13)
		info_vbox.add_child(name_lbl)

		var meta_lbl := Label.new()
		meta_lbl.text = "%s  •  %d vóxeles  •  %s" % [str(item.get("size_label", "32×32×32")), int(item.get("voxel_count", 0)), str(item.get("updated_at", ""))]
		meta_lbl.add_theme_font_size_override("font_size", 11)
		meta_lbl.add_theme_color_override("font_color", Color(0.66, 0.74, 0.86, 0.9))
		info_vbox.add_child(meta_lbl)

		var load_btn := Button.new()
		load_btn.text = "Cargar"
		load_btn.focus_mode = Control.FOCUS_NONE
		load_btn.pressed.connect(func() -> void:
			if src == "server": _load_from_server(fid)
			elif _world != null and _world.load_saved_creation(fid): _set_creations_open(false)
		)
		row.add_child(load_btn)

		var del_btn := Button.new()
		del_btn.text = "Borrar"
		del_btn.focus_mode = Control.FOCUS_NONE
		del_btn.add_theme_color_override("font_color", Color(1.0, 0.55, 0.55, 1.0))
		del_btn.pressed.connect(func() -> void:
			SaveManager.delete_creation(fid)
			if src == "server": _delete_from_server(fid)
			else:
				_refresh_saved_list()
				_show_toast("Creación borrada")
		)
		row.add_child(del_btn)


func _refresh_stamps_list() -> void:
	if _stamps_list_vbox == null: return
	for child in _stamps_list_vbox.get_children(): child.queue_free()

	var all_stamps: Array[Dictionary] = []
	for b in StampManager.builtin_stamps(): all_stamps.append(b)
	var custom_by_id: Dictionary = {}
	for l in StampManager.list_local_stamps(): custom_by_id[l["id"]] = l
	for s in _server_stamps: custom_by_id[s["id"]] = s
	for k in custom_by_id.keys(): all_stamps.append(custom_by_id[k])

	for st in all_stamps:
		var sid: String = str(st["id"])
		var src: String = str(st.get("source", "local"))
		var row_panel := PanelContainer.new()
		row_panel.add_theme_stylebox_override("panel", _make_panel_style(Color(0.14, 0.18, 0.24, 0.95), Color(0.28, 0.45, 0.48, 0.55)))
		_stamps_list_vbox.add_child(row_panel)

		var row := HBoxContainer.new()
		row.add_theme_constant_override("separation", 8)
		row_panel.add_child(row)

		var info_vbox := VBoxContainer.new()
		info_vbox.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		row.add_child(info_vbox)

		var tag: String = " [Fábrica]" if src == "builtin" else (" [Servidor]" if src == "server" else " [Local]")
		var nl := Label.new()
		nl.text = str(st["name"]) + tag
		nl.add_theme_font_size_override("font_size", 13)
		info_vbox.add_child(nl)

		var ml := Label.new()
		ml.text = "Tamaño: %d×%d×%d  •  %d bloques" % [int(st.get("sx", 1)), int(st.get("sy", 1)), int(st.get("sz", 1)), (st.get("cells", []) as Array).size()]
		ml.add_theme_font_size_override("font_size", 11)
		ml.add_theme_color_override("font_color", Color(0.68, 0.80, 0.88, 0.9))
		info_vbox.add_child(ml)

		var use_btn := Button.new()
		use_btn.text = "Pegar"
		use_btn.focus_mode = Control.FOCUS_NONE
		use_btn.pressed.connect(func() -> void:
			if _world != null:
				_world.select_stamp(st)
				_set_stamps_open(false)
		)
		row.add_child(use_btn)

		if src != "builtin":
			var del_btn := Button.new()
			del_btn.text = "Borrar"
			del_btn.focus_mode = Control.FOCUS_NONE
			del_btn.add_theme_color_override("font_color", Color(1.0, 0.55, 0.55, 1.0))
			del_btn.pressed.connect(func() -> void:
				StampManager.delete_stamp(sid)
				if src == "server": _delete_stamp_from_server(sid)
				else: _refresh_stamps_list()
			)
			row.add_child(del_btn)


func _refresh_missions_list() -> void:
	if _missions_list_vbox == null or _world == null: return
	for child in _missions_list_vbox.get_children(): child.queue_free()

	for def in Missions.DEFINITIONS:
		var mid: String = str(def["id"])
		var target: int = int(def["target"])
		var cur: int = int(_world.mission_progress.get(mid, 0))
		var done: bool = cur >= target

		var card := PanelContainer.new()
		var bg: Color = Color(0.14, 0.25, 0.18, 0.95) if done else Color(0.14, 0.16, 0.22, 0.95)
		var bd: Color = Color(0.35, 0.90, 0.55, 0.85) if done else Color(0.30, 0.36, 0.48, 0.55)
		card.add_theme_stylebox_override("panel", _make_panel_style(bg, bd))
		_missions_list_vbox.add_child(card)

		var row := HBoxContainer.new()
		row.add_theme_constant_override("separation", 10)
		card.add_child(row)

		var vb := VBoxContainer.new()
		vb.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		row.add_child(vb)

		var tl := Label.new()
		tl.text = ("[OK] " if done else "[  ] ") + str(def["title"])
		tl.add_theme_font_size_override("font_size", 13)
		tl.add_theme_color_override("font_color", Color(0.65, 1.0, 0.72, 1.0) if done else Color(0.95, 0.92, 0.80, 1.0))
		vb.add_child(tl)

		var dl := Label.new()
		dl.text = str(def["desc"])
		dl.add_theme_font_size_override("font_size", 11)
		dl.add_theme_color_override("font_color", Color(0.75, 0.82, 0.92, 0.95))
		vb.add_child(dl)

		var pl := Label.new()
		pl.text = "COMPLETADO" if done else ("%d / %d" % [cur, target])
		pl.add_theme_font_size_override("font_size", 12)
		pl.add_theme_color_override("font_color", Color(0.98, 0.84, 0.32, 1.0) if done else Color(0.68, 0.78, 0.92, 1.0))
		row.add_child(pl)


# ==============================================================================
# CALLBACKS DE ESTADO
# ==============================================================================

func _show_toast(msg: String) -> void:
	if msg.is_empty() or _toast_panel == null or _toast_label == null: return
	_toast_label.text = msg
	_toast_panel.visible = true
	_toast_timer = 3.2


func _on_camera_mode_changed(mode: int) -> void:
	if _fly_btn != null:
		var is_fly: bool = (mode == CameraRig.CAM_FLY)
		_fly_btn.text = "Volando [Tab]" if is_fly else "Volar [Tab]"
		_style_active_btn(_fly_btn, is_fly, Color(0.42, 0.96, 0.75, 1.0))
		if is_fly:
			_show_toast("Modo Volar: WASD + Q/E + Clic Der para mirar")


func _on_mission_completed(title: String, _desc: String) -> void:
	_show_toast("RETO COMPLETADO: %s!" % title)


func _on_missions_updated(progress: Dictionary) -> void:
	var txt: String = "Retos (%d/%d)" % [Missions.count_completed(progress), Missions.DEFINITIONS.size()]
	if _missions_btn != null:
		_missions_btn.text = txt
	if _menu_missions_btn != null:
		_menu_missions_btn.text = "🏆  " + txt + " Científicos"
	if _missions_overlay != null and _missions_overlay.visible:
		_refresh_missions_list()


func _on_hover_info_changed(info: Dictionary) -> void:
	if _inspector_panel == null or _inspector_label == null: return
	if _photo_mode or not info.get("valid", false):
		_inspector_panel.visible = false
		return
	var ename: String = str(info.get("name", "Aire"))
	var t: float = float(info.get("temp", 22.0))
	var aux: int = int(info.get("aux", 0))
	var pos: Vector3i = info.get("pos", Vector3i.ZERO)
	var is_anti: bool = bool(info.get("is_anti", false))
	var extra: String = ""
	var eid: int = int(info.get("element_id", 0))
	if eid == Elements.GPUMP: extra = "  •  Modo: %s" % (["Atraer", "Elevador ↑", "Repeler", "Eléctrico"][clampi(aux, 0, 3)])
	elif eid == Elements.VOID: extra = "  •  Nivel %d  •  Energía %d%%" % [clampi(aux, 1, 5), int(round(float(int(info.get("life", 180))) / 255.0 * 100.0))]
	elif eid == Elements.ANTI_VOID: extra = "  •  Anti-Nivel %d  •  Energía %d%%" % [clampi(aux, 1, 5), int(round(float(int(info.get("life", 180))) / 255.0 * 100.0))]
	elif eid == Elements.ROTARY_MOTOR: extra = "  •  %s" % (["Eje Y ↻", "Eje X ↻", "Eje Z ↻", "Eje Y ↺", "Eje X ↺", "Eje Z ↺"][aux % 6])
	elif eid == Elements.STAR_CORE: extra = "  •  Combustible H: %d%%" % int(round(float(int(info.get("life", 220))) / 255.0 * 100.0))
	elif eid == Elements.PLANET_CORE: extra = "  •  Gravedad 360°"
	elif eid == Elements.PLASMA: extra = "  •  Gas ionizado (Tokamak)"
	elif eid == Elements.THRUSTER: extra = "  •  Empuje %s" % (["+X", "-X", "+Y", "-Y", "+Z", "-Z"][aux % 6])
	elif eid == Elements.EVENT_HORIZON: extra = "  •  Horizonte de sucesos"
	elif eid == Elements.LIGHT_BLOCK: extra = "  •  %s" % ("Anillo de Einstein" if aux >= 1 else "Luz pura")
	elif eid == Elements.MAGNET: extra = "  •  Polo: %s" % ("Repeler" if aux == 1 else "Atraer")
	elif eid == Elements.SWITCH: extra = "  •  %s" % ("ON" if aux >= 1 else "OFF")
	elif eid == Elements.LASER or eid == Elements.CANNON: extra = "  •  Dir: %s" % (["+X", "-X", "+Y", "-Y", "+Z", "-Z"][aux % 6])
	elif eid == Elements.NOTE_BLOCK: extra = "  •  Nota: %s" % Elements.NOTE_NAMES[aux & 7]
	elif eid == Elements.MIRROR: extra = "  •  Reflejo: %d" % (aux % 3)
	elif eid == Elements.CLONE and aux != 0: extra = "  •  Copia: %s" % Elements.get_element_name(aux)
	var lock_prefix: String = "[CURSOR FIJO Y]  " if bool(info.get("locked", false)) else ""
	var anti_prefix: String = "[ANTIMATERIA]  " if is_anti else ""
	_inspector_label.text = "%s%s%s  •  %.0f °C%s  •  (%d, %d, %d)" % [lock_prefix, anti_prefix, ename, t, extra, pos.x, pos.y, pos.z]
	var col_i: Color = Color(0.95, 0.55, 1.0, 1.0) if is_anti else Elements.get_thermal_color(t).lerp(Color.WHITE, 0.35)
	_inspector_label.add_theme_color_override("font_color", col_i)
	_inspector_panel.visible = true


func _on_world_resized(_sx: int, sy: int, _sz: int) -> void:
	if _height_slider != null: _height_slider.max_value = sy - 1
	if _slice_slider != null: _slice_slider.max_value = sy; _slice_slider.set_value_no_signal(sy)
	if _slice_label != null: _slice_label.text = "Corte Rayos X (altura): %d / %d" % [sy, sy]


func _on_stats_changed(count: int) -> void: _voxel_count = count


func _on_project_changed(project_name: String, status_message: String) -> void:
	if _project_label != null: _project_label.text = "Escena: %s" % project_name
	if not status_message.is_empty(): _show_toast(status_message)
	# Si cargó/creó escena estando el menú principal abierto (ej. desde Galería/Plantillas), entra al juego!
	if _main_menu_overlay != null and _main_menu_overlay.visible and (
		status_message.begins_with("Cargada:") or status_message.begins_with("Plantilla:")
		or status_message.begins_with("Importada:") or status_message.begins_with("Nuevo mundo")
	):
		_has_started_session = true
		_close_main_menu()


func _on_element_changed(element_id: int) -> void:
	for id in _element_buttons: _style_active_btn(_element_buttons[id], id == element_id)
	var is_a: bool = _world != null and _world.anti_paint_mode and element_id != Elements.EMPTY and not Elements.is_blackhole_part(element_id)
	if _active_elem_label != null:
		_active_elem_label.text = ("Anti-" if is_a else "") + Elements.get_element_name(element_id)
	if _active_elem_swatch != null:
		_active_elem_swatch.color = Elements.get_color(element_id, 128, 0, Elements.AMBIENT_TEMP, is_a)


func _on_anti_paint_mode_changed(enabled: bool) -> void:
	if _anti_mode_btn != null:
		_anti_mode_btn.text = "⚛ Modo Anti- (Antimateria): ON" if enabled else "⚛ Modo Anti- (Antimateria): OFF"
		if enabled:
			_anti_mode_btn.add_theme_stylebox_override("normal", _make_accent_style(Color(0.46, 0.14, 0.62, 0.98), Color(0.95, 0.45, 1.0, 1.0)))
			_anti_mode_btn.add_theme_stylebox_override("hover", _make_accent_style(Color(0.56, 0.18, 0.72, 1.0), Color.WHITE))
		else:
			_anti_mode_btn.remove_theme_stylebox_override("normal")
			_anti_mode_btn.remove_theme_stylebox_override("hover")
	if _ptable_anti_btn != null:
		_ptable_anti_btn.text = "⚛ Anti-: ON" if enabled else "⚛ Anti-: OFF"
		_style_active_btn(_ptable_anti_btn, enabled, Color(0.95, 0.45, 1.0, 1.0))
	if _world != null:
		_on_element_changed(_world.current_element)


func _on_reactions_enabled_changed(enabled: bool) -> void:
	if _reactions_button != null:
		_reactions_button.text = "Reacc. [F3]: ON" if enabled else "Reacc. [F3]: OFF"
		if enabled:
			_reactions_button.add_theme_stylebox_override("normal", _make_accent_style(Color(0.14, 0.42, 0.24, 0.95), Color(0.32, 0.85, 0.48, 1.0)))
		else:
			_reactions_button.add_theme_stylebox_override("normal", _make_accent_style(Color(0.56, 0.16, 0.16, 0.96), Color(1.0, 0.42, 0.35, 1.0)))


func _on_tool_mode_changed(mode: int) -> void:
	for tid in _tool_buttons: _style_active_btn(_tool_buttons[tid], int(tid) == mode)


func _on_brush_size_changed(radius: int) -> void:
	if _brush_slider != null and int(_brush_slider.value) != radius: _brush_slider.set_value_no_signal(radius)
	var d: int = radius * 2 + 1
	if _brush_label != null: _brush_label.text = "Radio: %d  (%d×%d×%d)" % [radius, d, d, d]
	for rad in _brush_preset_buttons: _style_active_btn(_brush_preset_buttons[rad], int(rad) == radius)


func _on_brush_shape_changed(shape: int) -> void:
	for sh in _shape_buttons: _style_active_btn(_shape_buttons[sh], int(sh) == shape)


func _on_brush_overwrite_changed(overwrite: bool) -> void:
	if _overwrite_check != null and _overwrite_check.button_pressed != overwrite:
		_overwrite_check.set_pressed_no_signal(overwrite)


func _on_paused_changed(paused: bool) -> void:
	if _pause_button != null: _pause_button.text = "Seguir [Esp]" if paused else "Pausar [Esp]"


func _on_sim_speed_changed(speed: float) -> void:
	for spd in _speed_buttons: _style_active_btn(_speed_buttons[spd], is_equal_approx(float(spd), speed))


func _on_gravity_changed(grav_dir: int) -> void:
	for g in _gravity_buttons: _style_active_btn(_gravity_buttons[g], int(g) == grav_dir)


func _on_weather_changed(weather: int) -> void:
	for w in _weather_buttons: _style_active_btn(_weather_buttons[w], int(w) == weather, Color(0.38, 0.82, 1.0, 1.0))


func _on_visual_style_changed(style: int) -> void:
	for s in _style_buttons: _style_active_btn(_style_buttons[s], int(s) == style, Color(0.98, 0.84, 0.42, 1.0))


func _on_paint_mode_changed(mode: int) -> void:
	var is_faucet: bool = (mode == VoxelWorld.PAINT_MODE_FAUCET)
	if _mode_button != null: _mode_button.text = "Modo: Grifo aéreo [M]" if is_faucet else "Modo: Superficie [M]"
	if _height_slider != null: _height_slider.editable = is_faucet
	if _height_label != null: _height_label.modulate = Color(1, 1, 1, 1.0 if is_faucet else 0.45)


func _on_drop_height_changed(h: int) -> void:
	if _height_slider != null and int(_height_slider.value) != h: _height_slider.set_value_no_signal(h)
	if _height_label != null: _height_label.text = "Altura grifo (Q/E): %d" % h


func _on_slice_y_changed(slice: int) -> void:
	if _slice_slider != null and int(_slice_slider.value) != slice: _slice_slider.set_value_no_signal(slice)
	if _slice_label != null and _world != null: _slice_label.text = "Corte Rayos X (altura): %d / %d" % [slice, _world.size_y]


func _on_night_mode_changed(is_night: bool) -> void:
	if _night_button != null: _night_button.text = "Modo: Noche [L]" if is_night else "Modo: Día [L]"


func _on_thermal_view_changed(enabled: bool) -> void:
	if _thermal_button != null:
		_thermal_button.text = "Vista Térmica Infrarroja [H]: ON" if enabled else "Vista Térmica Infrarroja [H]: OFF"
		_style_active_btn(_thermal_button, enabled, Color(1.0, 0.45, 0.15, 1.0))


func _on_sound_enabled_changed(enabled: bool) -> void:
	if _sound_button != null: _sound_button.text = "Sonido: ON" if enabled else "Sonido: OFF"


func _on_cursor_lock_changed(locked: bool) -> void:
	if _cursor_lock_button != null:
		_cursor_lock_button.text = "Bloquear cursor [Y]: ON" if locked else "Bloquear cursor [Y]: OFF"
		_style_active_btn(_cursor_lock_button, locked, Color(1.0, 0.88, 0.18, 1.0))


# ==============================================================================
# SPLASH SCREEN (XtoxicoJr & Xtoxico Team Developer + Godot) Y AUTO-ACTUALIZADOR
# ==============================================================================

func _setup_updater() -> void:
	_updater = AppUpdater.new()
	_updater.name = "AppUpdater"
	_updater.update_available.connect(_on_update_available)
	_updater.update_progress.connect(_on_update_progress)
	_updater.update_error.connect(_on_update_error)
	_updater.up_to_date.connect(_on_up_to_date)
	add_child(_updater)


func _build_splash_overlay(root: Control) -> void:
	if DisplayServer.get_name() == "headless":
		return
	_splash_overlay = ColorRect.new()
	_splash_overlay.name = "StudioSplashOverlay"
	_splash_overlay.set_anchors_preset(Control.PRESET_FULL_RECT)
	_splash_overlay.color = Color(0.0784, 0.0902, 0.1373, 1.0)
	_splash_overlay.mouse_filter = Control.MOUSE_FILTER_STOP
	_splash_overlay.gui_input.connect(func(ev: InputEvent) -> void:
		if ev is InputEventMouseButton and ev.pressed:
			_splash_overlay.visible = false
	)
	root.add_child(_splash_overlay)

	var tex_rect := TextureRect.new()
	tex_rect.set_anchors_preset(Control.PRESET_FULL_RECT)
	tex_rect.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	tex_rect.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
	tex_rect.mouse_filter = Control.MOUSE_FILTER_IGNORE
	if ResourceLoader.exists("res://assets/boot_splash.png"):
		tex_rect.texture = load("res://assets/boot_splash.png")
	_splash_overlay.add_child(tex_rect)

	var skip_lbl := Label.new()
	skip_lbl.set_anchors_preset(Control.PRESET_CENTER_BOTTOM)
	skip_lbl.offset_left = -220
	skip_lbl.offset_right = 220
	skip_lbl.offset_top = -42
	skip_lbl.offset_bottom = -14
	skip_lbl.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	skip_lbl.text = "XtoxicoJr & Xtoxico Team Developer  •  Clic o cualquier tecla para empezar"
	skip_lbl.add_theme_font_size_override("font_size", 11)
	skip_lbl.add_theme_color_override("font_color", Color(0.68, 0.80, 0.94, 0.72))
	skip_lbl.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_splash_overlay.add_child(skip_lbl)


func _build_update_banner(root: Control) -> void:
	_update_banner = PanelContainer.new()
	_update_banner.set_anchors_preset(Control.PRESET_CENTER_TOP)
	_update_banner.offset_left = -270
	_update_banner.offset_right = 270
	_update_banner.offset_top = 86
	_update_banner.offset_bottom = 152
	_update_banner.add_theme_stylebox_override("panel", _make_panel_style(Color(0.09, 0.17, 0.30, 0.96), Color(0.32, 0.76, 1.0, 0.95)))
	_update_banner.mouse_filter = Control.MOUSE_FILTER_STOP
	_update_banner.visible = false
	root.add_child(_update_banner)

	var vb := VBoxContainer.new()
	vb.add_theme_constant_override("separation", 5)
	_update_banner.add_child(vb)

	var top := HBoxContainer.new()
	top.add_theme_constant_override("separation", 6)
	vb.add_child(top)

	_update_banner_label = Label.new()
	_update_banner_label.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_update_banner_label.add_theme_font_size_override("font_size", 12)
	_update_banner_label.add_theme_color_override("font_color", Color(0.92, 0.97, 1.0, 1.0))
	top.add_child(_update_banner_label)

	_update_now_btn = Button.new()
	_update_now_btn.text = "Actualizar ahora"
	_update_now_btn.add_theme_font_size_override("font_size", 11)
	_update_now_btn.focus_mode = Control.FOCUS_NONE
	_update_now_btn.add_theme_stylebox_override("normal", _make_accent_style(Color(0.14, 0.48, 0.30, 0.96), Color(0.35, 0.92, 0.56, 1.0)))
	_update_now_btn.pressed.connect(func() -> void:
		if _updater != null:
			_update_now_btn.disabled = true
			_updater.start_update_download()
	)
	top.add_child(_update_now_btn)

	var close_b := Button.new()
	close_b.text = "✕"
	close_b.add_theme_font_size_override("font_size", 11)
	close_b.focus_mode = Control.FOCUS_NONE
	close_b.pressed.connect(func() -> void: _update_banner.visible = false)
	top.add_child(close_b)

	_update_progress_bar = ProgressBar.new()
	_update_progress_bar.min_value = 0.0
	_update_progress_bar.max_value = 100.0
	_update_progress_bar.custom_minimum_size = Vector2(0, 14)
	_update_progress_bar.visible = false
	vb.add_child(_update_progress_bar)


func _build_about_modal(root: Control) -> void:
	_about_overlay = ColorRect.new()
	_about_overlay.set_anchors_preset(Control.PRESET_FULL_RECT)
	_about_overlay.color = Color(0.02, 0.03, 0.06, 0.78)
	_about_overlay.mouse_filter = Control.MOUSE_FILTER_STOP
	_about_overlay.visible = false
	root.add_child(_about_overlay)

	var panel := PanelContainer.new()
	panel.set_anchors_preset(Control.PRESET_CENTER)
	panel.offset_left = -310
	panel.offset_right = 310
	panel.offset_top = -235
	panel.offset_bottom = 235
	panel.add_theme_stylebox_override("panel", _make_panel_style(Color(0.08, 0.10, 0.15, 0.98), Color(0.32, 0.72, 0.98, 0.92)))
	_about_overlay.add_child(panel)

	var vb := VBoxContainer.new()
	vb.add_theme_constant_override("separation", 10)
	panel.add_child(vb)

	var hdr := HBoxContainer.new()
	vb.add_child(hdr)
	var htitle := Label.new()
	htitle.text = "XtoxicoJr & Xtoxico Team Developer"
	htitle.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	htitle.add_theme_font_size_override("font_size", 16)
	htitle.add_theme_color_override("font_color", Color(0.45, 0.88, 1.0, 1.0))
	hdr.add_child(htitle)

	var xbtn := Button.new()
	xbtn.text = "Cerrar [Esc]"
	xbtn.focus_mode = Control.FOCUS_NONE
	xbtn.pressed.connect(func() -> void: _set_about_open(false))
	hdr.add_child(xbtn)

	# Logos lado a lado: Equipo + Godot
	var logos := HBoxContainer.new()
	logos.alignment = BoxContainer.ALIGNMENT_CENTER
	logos.add_theme_constant_override("separation", 26)
	vb.add_child(logos)

	var team_tex := TextureRect.new()
	team_tex.custom_minimum_size = Vector2(200, 200)
	team_tex.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	team_tex.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
	if ResourceLoader.exists("res://assets/team_logo.png"):
		team_tex.texture = load("res://assets/team_logo.png")
	logos.add_child(team_tex)

	var godot_box := VBoxContainer.new()
	godot_box.alignment = BoxContainer.ALIGNMENT_CENTER
	godot_box.add_theme_constant_override("separation", 6)
	logos.add_child(godot_box)

	var godot_tex := TextureRect.new()
	godot_tex.custom_minimum_size = Vector2(115, 115)
	godot_tex.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	godot_tex.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
	if ResourceLoader.exists("res://assets/godot_logo.png"):
		godot_tex.texture = load("res://assets/godot_logo.png")
	godot_box.add_child(godot_tex)

	var godot_lbl := Label.new()
	godot_lbl.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	godot_lbl.text = "Powered by\nGodot Engine 4.3"
	godot_lbl.add_theme_font_size_override("font_size", 12)
	godot_lbl.add_theme_color_override("font_color", Color(0.76, 0.88, 1.0, 1.0))
	godot_box.add_child(godot_lbl)

	vb.add_child(HSeparator.new())

	var info_lbl := Label.new()
	info_lbl.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	var plat_str: String = "Web (HTML5)" if OS.has_feature("web") else ("Linux Nativo C++20" if (_world != null and _world.is_native_accel_active()) else "Desktop")
	info_lbl.text = "xtoxicojr powder project  •  v%s  •  %s\nGitHub: github.com/%s" % [AppUpdater.APP_VERSION, plat_str, AppUpdater.GITHUB_REPO]
	info_lbl.add_theme_font_size_override("font_size", 11)
	info_lbl.add_theme_color_override("font_color", Color(0.86, 0.90, 0.96, 1.0))
	vb.add_child(info_lbl)

	if not OS.has_feature("web"):
		_about_auto_check = CheckButton.new()
		_about_auto_check.text = "Auto-actualizar automáticamente al detectar nueva release en GitHub"
		_about_auto_check.focus_mode = Control.FOCUS_NONE
		_about_auto_check.button_pressed = _updater.auto_update_enabled if _updater != null else true
		_about_auto_check.toggled.connect(func(v: bool) -> void:
			if _updater != null: _updater.set_auto_update(v)
		)
		vb.add_child(_about_auto_check)

		var act_row := HBoxContainer.new()
		act_row.add_theme_constant_override("separation", 8)
		vb.add_child(act_row)

		var chk_btn := Button.new()
		chk_btn.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		chk_btn.text = "Buscar actualizaciones en GitHub"
		chk_btn.focus_mode = Control.FOCUS_NONE
		chk_btn.add_theme_stylebox_override("normal", _make_accent_style(Color(0.16, 0.38, 0.68, 0.95), Color(0.45, 0.78, 1.0, 1.0)))
		chk_btn.pressed.connect(func() -> void:
			if _updater != null:
				_about_status_label.text = "Comprobando releases en GitHub..."
				_updater.check_for_updates(true)
		)
		act_row.add_child(chk_btn)

		_about_update_btn = Button.new()
		_about_update_btn.text = "Descargar e instalar"
		_about_update_btn.focus_mode = Control.FOCUS_NONE
		_about_update_btn.visible = false
		_about_update_btn.add_theme_stylebox_override("normal", _make_accent_style(Color(0.14, 0.48, 0.30, 0.96), Color(0.35, 0.92, 0.56, 1.0)))
		_about_update_btn.pressed.connect(func() -> void:
			if _updater != null:
				_about_update_btn.disabled = true
				_updater.start_update_download()
		)
		act_row.add_child(_about_update_btn)

	_about_status_label = Label.new()
	_about_status_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_about_status_label.text = "Versión instalada: v%s" % AppUpdater.APP_VERSION
	_about_status_label.add_theme_font_size_override("font_size", 11)
	_about_status_label.add_theme_color_override("font_color", Color(0.62, 0.92, 0.76, 1.0))
	vb.add_child(_about_status_label)


func _set_about_open(open: bool) -> void:
	if _about_overlay != null:
		_about_overlay.visible = open


func _on_update_available(latest_ver: String, _notes: String, _dl_url: String, auto_starting: bool) -> void:
	var msg: String = "Nueva versión v%s disponible — actualizando automáticamente..." % latest_ver if auto_starting else "Nueva versión v%s disponible en GitHub (tienes v%s)" % [latest_ver, AppUpdater.APP_VERSION]
	if _update_banner != null:
		_update_banner_label.text = msg
		_update_now_btn.visible = not auto_starting
		_update_now_btn.disabled = auto_starting
		_update_progress_bar.visible = auto_starting
		_update_banner.visible = true
	if _about_status_label != null:
		_about_status_label.text = msg
	if _about_update_btn != null:
		_about_update_btn.visible = not auto_starting
		_about_update_btn.disabled = false
	_show_toast(msg)


func _on_update_progress(downloaded: int, total: int, status_text: String) -> void:
	if _update_banner != null:
		_update_banner.visible = true
		_update_banner_label.text = status_text
		_update_progress_bar.visible = true
		if total > 0:
			_update_progress_bar.value = clampf(float(downloaded) / float(total) * 100.0, 0.0, 100.0)
	if _about_status_label != null:
		_about_status_label.text = status_text


func _on_update_error(msg: String) -> void:
	if _about_status_label != null:
		_about_status_label.text = msg
	if _update_now_btn != null:
		_update_now_btn.disabled = false
	if _about_update_btn != null:
		_about_update_btn.disabled = false
	_show_toast(msg)


func _on_up_to_date(ver: String) -> void:
	var msg: String = "¡Ya tienes la última versión (v%s)!" % ver
	if _about_status_label != null:
		_about_status_label.text = msg
	_show_toast(msg)


# ==============================================================================
# MODAL «¡NOMBRA TU PARTÍCULA!» (#119..#155 PRIVADAS) + ESTANTE EN TABLA PERIÓDICA
# ==============================================================================

func _build_particle_modal(root: Control) -> void:
	_particle_overlay = ColorRect.new()
	_particle_overlay.set_anchors_preset(Control.PRESET_FULL_RECT)
	_particle_overlay.color = Color(0.02, 0.02, 0.05, 0.82)
	_particle_overlay.mouse_filter = Control.MOUSE_FILTER_STOP
	_particle_overlay.visible = false
	root.add_child(_particle_overlay)

	var panel := PanelContainer.new()
	panel.set_anchors_preset(Control.PRESET_CENTER)
	panel.offset_left = -280
	panel.offset_right = 280
	panel.offset_top = -245
	panel.offset_bottom = 245
	panel.add_theme_stylebox_override("panel", _make_panel_style(Color(0.09, 0.08, 0.16, 0.98), Color(0.98, 0.80, 0.28, 0.95)))
	_particle_overlay.add_child(panel)

	var vb := VBoxContainer.new()
	vb.add_theme_constant_override("separation", 8)
	panel.add_child(vb)

	var hdr := Label.new()
	hdr.text = "✨ ¡NOMBRA TU PARTÍCULA! (Master de Química)"
	hdr.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	hdr.add_theme_font_size_override("font_size", 16)
	hdr.add_theme_color_override("font_color", Color(1.0, 0.88, 0.38, 1.0))
	vb.add_child(hdr)

	_particle_serial_label = Label.new()
	_particle_serial_label.text = "Número de serie descubierto: #119  •  Guardado en privado en tu equipo"
	_particle_serial_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_particle_serial_label.add_theme_font_size_override("font_size", 12)
	_particle_serial_label.add_theme_color_override("font_color", Color(0.55, 0.92, 1.0, 1.0))
	vb.add_child(_particle_serial_label)

	vb.add_child(HSeparator.new())

	# Nombre + Símbolo
	var ns_row := HBoxContainer.new()
	ns_row.add_theme_constant_override("separation", 8)
	vb.add_child(ns_row)

	_particle_name_input = LineEdit.new()
	_particle_name_input.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_particle_name_input.placeholder_text = "Nombre (ej: Toxicón, Gargantuio...)"
	_particle_name_input.max_length = 26
	ns_row.add_child(_particle_name_input)

	_particle_sym_input = LineEdit.new()
	_particle_sym_input.custom_minimum_size = Vector2(96, 0)
	_particle_sym_input.placeholder_text = "Símb (Tx)"
	_particle_sym_input.max_length = 3
	ns_row.add_child(_particle_sym_input)

	# Estado físico + Punto de fusión °C
	var st_row := HBoxContainer.new()
	st_row.add_theme_constant_override("separation", 8)
	vb.add_child(st_row)

	var st_lbl := Label.new()
	st_lbl.text = "Estado:"
	st_row.add_child(st_lbl)

	_particle_state_opt = OptionButton.new()
	_particle_state_opt.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	for sname in CustomElements.STATE_NAMES:
		_particle_state_opt.add_item(sname)
	st_row.add_child(_particle_state_opt)

	var ml_lbl := Label.new()
	ml_lbl.text = "Fusión °C:"
	st_row.add_child(ml_lbl)

	_particle_melt_spin = SpinBox.new()
	_particle_melt_spin.min_value = -250
	_particle_melt_spin.max_value = 3000
	_particle_melt_spin.step = 10
	_particle_melt_spin.value = 950
	st_row.add_child(_particle_melt_spin)

	# Selector de color rápido
	var col_row := HBoxContainer.new()
	col_row.add_theme_constant_override("separation", 5)
	vb.add_child(col_row)

	var clbl := Label.new()
	clbl.text = "Color:"
	col_row.add_child(clbl)

	_particle_color_preview = ColorRect.new()
	_particle_color_preview.custom_minimum_size = Vector2(28, 22)
	_particle_color_preview.color = _particle_color_val
	col_row.add_child(_particle_color_preview)

	var preset_colors: Array[Color] = [
		Color(0.32, 0.92, 1.0), Color(1.0, 0.35, 0.72), Color(1.0, 0.82, 0.22),
		Color(0.36, 1.0, 0.45), Color(0.68, 0.36, 1.0), Color(1.0, 0.36, 0.16),
		Color(0.95, 0.97, 1.0), Color(0.24, 0.48, 1.0), Color(0.16, 0.96, 0.76),
		Color(0.96, 0.18, 0.28),
	]
	for pc in preset_colors:
		var cb := Button.new()
		cb.custom_minimum_size = Vector2(26, 22)
		cb.focus_mode = Control.FOCUS_NONE
		cb.add_theme_stylebox_override("normal", _make_accent_style(pc, Color.WHITE))
		cb.add_theme_stylebox_override("hover", _make_accent_style(pc.lightened(0.15), Color.WHITE))
		var chosen: Color = pc
		cb.pressed.connect(func() -> void:
			_particle_color_val = chosen
			if _particle_color_preview != null: _particle_color_preview.color = chosen
		)
		col_row.add_child(cb)

	# Propiedades / Poderes
	var p_lbl := Label.new()
	p_lbl.text = "Propiedades de tu partícula:"
	p_lbl.add_theme_font_size_override("font_size", 11)
	p_lbl.add_theme_color_override("font_color", Color(0.84, 0.88, 0.98, 1.0))
	vb.add_child(p_lbl)

	var pgrid := GridContainer.new()
	pgrid.columns = 2
	pgrid.add_theme_constant_override("h_separation", 8)
	pgrid.add_theme_constant_override("v_separation", 4)
	vb.add_child(pgrid)

	var props_def: Array[Array] = [
		["emissive", "Brilla en la oscuridad", true],
		["explosive", "Explosivo", false],
		["flammable", "Inflamable", false],
		["radioactive", "Radiactivo (neutrones)", false],
		["conductive", "Conductor eléctrico", false],
		["magnetic", "Magnético (Imanes)", false],
		["acid_proof", "Resistente al ácido", false],
		["corrosive", "Corrosivo (como ácido)", false],
	]
	for pd in props_def:
		var chk := CheckBox.new()
		chk.text = str(pd[1])
		chk.button_pressed = bool(pd[2])
		chk.focus_mode = Control.FOCUS_NONE
		pgrid.add_child(chk)
		_particle_cbs[str(pd[0])] = chk

	vb.add_child(HSeparator.new())

	var save_btn := Button.new()
	save_btn.text = "Crear y guardar partícula en privado"
	save_btn.custom_minimum_size = Vector2(0, 34)
	save_btn.focus_mode = Control.FOCUS_NONE
	save_btn.add_theme_stylebox_override("normal", _make_accent_style(Color(0.16, 0.52, 0.32, 0.96), Color(0.42, 0.96, 0.62, 1.0)))
	save_btn.pressed.connect(_save_named_particle)
	vb.add_child(save_btn)


func _on_new_particle_discovered(serial_z: int) -> void:
	if CustomElements.has_z(serial_z) or _particle_queue.has(serial_z):
		return
	if _particle_overlay != null and _particle_overlay.visible and _pending_particle_z == serial_z:
		return
	_particle_queue.append(serial_z)
	if _particle_overlay != null and not _particle_overlay.visible:
		_open_next_particle_modal()


func _open_next_particle_modal() -> void:
	if _particle_queue.is_empty() or _particle_overlay == null:
		return
	var z: int = _particle_queue.pop_front()
	if CustomElements.has_z(z):
		_open_next_particle_modal()
		return
	_pending_particle_z = z
	if _world != null and not _particle_overlay.visible:
		_was_paused_before_naming = _world.is_paused
		if not _world.is_paused:
			_world.toggle_pause()

	_particle_serial_label.text = "Número de serie descubierto: #%d  •  Guardado en privado en tu equipo" % z
	_particle_name_input.text = ""
	_particle_sym_input.text = "X%d" % (z - 118)
	_particle_state_opt.select(CustomElements.CSTATE_POWDER)
	_particle_melt_spin.value = 950
	_particle_color_val = Color.from_hsv(fmod(float(z - 118) * 0.19, 1.0), 0.78, 1.0)
	_particle_color_preview.color = _particle_color_val
	for k in _particle_cbs:
		(_particle_cbs[k] as CheckBox).button_pressed = (k == "emissive")
	_particle_overlay.visible = true
	_particle_name_input.grab_focus()


func _save_named_particle() -> void:
	var z: int = _pending_particle_z
	var nm: String = _particle_name_input.text.strip_edges()
	if nm.is_empty():
		nm = "Partícula-%d" % z
	var sym: String = _particle_sym_input.text.strip_edges()
	if sym.is_empty():
		sym = nm.substr(0, 2)
	var entry: Dictionary = {
		"z": z,
		"name": nm,
		"symbol": sym,
		"color": [_particle_color_val.r, _particle_color_val.g, _particle_color_val.b],
		"state": _particle_state_opt.selected,
		"melt_c": float(_particle_melt_spin.value),
		"emissive": (_particle_cbs["emissive"] as CheckBox).button_pressed,
		"explosive": (_particle_cbs["explosive"] as CheckBox).button_pressed,
		"flammable": (_particle_cbs["flammable"] as CheckBox).button_pressed,
		"radioactive": (_particle_cbs["radioactive"] as CheckBox).button_pressed,
		"conductive": (_particle_cbs["conductive"] as CheckBox).button_pressed,
		"magnetic": (_particle_cbs["magnetic"] as CheckBox).button_pressed,
		"acid_proof": (_particle_cbs["acid_proof"] as CheckBox).button_pressed,
		"corrosive": (_particle_cbs["corrosive"] as CheckBox).button_pressed,
	}
	CustomElements.register_or_update(z, entry, true)
	if _world != null:
		_world.notify_custom_elements_updated()
		_world.set_element(CustomElements.z_to_id(z))
	_particle_overlay.visible = false
	_show_toast("¡Partícula creada: %s (%s-#%d)!" % [nm, sym, z])

	if not _particle_queue.is_empty():
		_open_next_particle_modal()
	elif _world != null and not _was_paused_before_naming and _world.is_paused:
		_world.toggle_pause()


func _refresh_custom_ptable_shelf() -> void:
	if _custom_ptable_row == null:
		return
	for ch in _custom_ptable_row.get_children():
		ch.queue_free()
	var items: Array[Dictionary] = CustomElements.list_all()
	if items.is_empty():
		var empty_l := Label.new()
		empty_l.text = "(Todavía no has descubierto ninguna partícula nueva — ¡alimenta un Agujero Negro con Oganesón Og-118 y déjalo explotar!)"
		empty_l.add_theme_font_size_override("font_size", 11)
		empty_l.add_theme_color_override("font_color", Color(0.62, 0.68, 0.78, 0.9))
		_custom_ptable_row.add_child(empty_l)
		return
	for ce in items:
		var cz: int = int(ce["z"])
		var cid: int = CustomElements.z_to_id(cz)
		var col: Color = CustomElements.get_color(cz, 0)
		var btn := Button.new()
		btn.custom_minimum_size = Vector2(72, 42)
		btn.text = "#%d\n%s" % [cz, str(ce["symbol"])]
		btn.add_theme_font_size_override("font_size", 10)
		btn.focus_mode = Control.FOCUS_NONE
		btn.add_theme_stylebox_override("normal", _make_accent_style(col.darkened(0.55), col))
		btn.add_theme_stylebox_override("hover", _make_accent_style(col.darkened(0.32), Color.WHITE))
		btn.pressed.connect(func() -> void:
			if _world != null: _world.set_element(cid)
			_set_ptable_open(false)
			_show_toast("Partícula elegida: %s" % Elements.get_element_name(cid))
		)
		var cname_s: String = str(ce["name"])
		var csym_s: String = str(ce["symbol"])
		var cst_s: String = CustomElements.STATE_NAMES[clampi(int(ce["state"]), 0, 3)]
		var cmelt_i: int = int(ce["melt_c"])
		btn.mouse_entered.connect(func() -> void:
			if _ptable_info_label != null:
				_ptable_info_label.text = "[#%d PRIVADA] %s (%s)  •  %s  •  Fusión: %d °C" % [cz, cname_s, csym_s, cst_s, cmelt_i]
		)
		_custom_ptable_row.add_child(btn)


# ==============================================================================
# PANTALLA DE INICIO / MENÚ PRINCIPAL (CON PERFILES, AUTOGUARDADO Y AJUSTES)
# ==============================================================================

func _build_main_menu_overlay(root: Control) -> void:
	_main_menu_overlay = ColorRect.new()
	_main_menu_overlay.name = "MainMenuOverlay"
	_main_menu_overlay.set_anchors_preset(Control.PRESET_FULL_RECT)
	_main_menu_overlay.color = Color(0.05, 0.06, 0.10, 0.82)
	_main_menu_overlay.mouse_filter = Control.MOUSE_FILTER_STOP
	root.add_child(_main_menu_overlay)

	var card := PanelContainer.new()
	card.set_anchors_preset(Control.PRESET_CENTER)
	card.offset_left = -285
	card.offset_right = 285
	card.offset_top = -335
	card.offset_bottom = 335
	card.add_theme_stylebox_override("panel", _make_panel_style(Color(0.08, 0.10, 0.16, 0.96), Color(0.32, 0.72, 0.98, 0.88)))
	_main_menu_overlay.add_child(card)

	var scroll := ScrollContainer.new()
	scroll.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	card.add_child(scroll)

	var vb := VBoxContainer.new()
	vb.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	vb.add_theme_constant_override("separation", 7)
	scroll.add_child(vb)

	# Cabecera con logo del estudio + título
	var top_box := HBoxContainer.new()
	top_box.alignment = BoxContainer.ALIGNMENT_CENTER
	top_box.add_theme_constant_override("separation", 14)
	vb.add_child(top_box)

	var logo_tr := TextureRect.new()
	logo_tr.custom_minimum_size = Vector2(110, 110)
	logo_tr.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	logo_tr.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
	if ResourceLoader.exists("res://assets/team_logo.png"):
		logo_tr.texture = load("res://assets/team_logo.png")
	top_box.add_child(logo_tr)

	var title_col := VBoxContainer.new()
	title_col.alignment = BoxContainer.ALIGNMENT_CENTER
	title_col.add_theme_constant_override("separation", 2)
	top_box.add_child(title_col)

	var t1 := Label.new()
	t1.text = "xtoxicojr\npowder project"
	t1.add_theme_font_size_override("font_size", 21)
	t1.add_theme_color_override("font_color", Color(0.98, 0.84, 0.40, 1.0))
	title_col.add_child(t1)

	var t2 := Label.new()
	t2.text = "v%s  •  Edición Universo" % AppUpdater.APP_VERSION
	t2.add_theme_font_size_override("font_size", 11)
	t2.add_theme_color_override("font_color", Color(0.58, 0.88, 1.0, 1.0))
	title_col.add_child(t2)

	var t3 := Label.new()
	t3.text = "XtoxicoJr & Xtoxico Team Developer"
	t3.add_theme_font_size_override("font_size", 10)
	t3.add_theme_color_override("font_color", Color(0.75, 0.80, 0.90, 0.90))
	title_col.add_child(t3)

	# Selector de Perfiles Familiares
	var prof_panel := PanelContainer.new()
	prof_panel.add_theme_stylebox_override("panel", _make_panel_style(Color(0.11, 0.14, 0.22, 0.92), Color(0.32, 0.48, 0.72, 0.65)))
	vb.add_child(prof_panel)

	var pvb := VBoxContainer.new()
	pvb.add_theme_constant_override("separation", 4)
	prof_panel.add_child(pvb)

	var phdr := HBoxContainer.new()
	phdr.add_theme_constant_override("separation", 6)
	pvb.add_child(phdr)

	_menu_profile_label = Label.new()
	_menu_profile_label.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_menu_profile_label.text = "👤 Perfil: %s" % ProfileManager.get_active_name()
	_menu_profile_label.add_theme_font_size_override("font_size", 11)
	_menu_profile_label.add_theme_color_override("font_color", Color(0.66, 0.94, 0.84, 1.0))
	phdr.add_child(_menu_profile_label)

	_menu_new_prof_input = LineEdit.new()
	_menu_new_prof_input.custom_minimum_size = Vector2(120, 0)
	_menu_new_prof_input.placeholder_text = "Nuevo perfil..."
	_menu_new_prof_input.max_length = 16
	_menu_new_prof_input.add_theme_font_size_override("font_size", 10)
	phdr.add_child(_menu_new_prof_input)

	var add_prof_btn := Button.new()
	add_prof_btn.text = "+"
	add_prof_btn.focus_mode = Control.FOCUS_NONE
	add_prof_btn.add_theme_font_size_override("font_size", 11)
	add_prof_btn.pressed.connect(func() -> void:
		var nm: String = _menu_new_prof_input.text.strip_edges()
		if nm.is_empty(): return
		var entry: Dictionary = ProfileManager.create_profile(nm)
		_menu_new_prof_input.text = ""
		_switch_profile(str(entry["id"]))
	)
	phdr.add_child(add_prof_btn)

	_menu_profile_row = HFlowContainer.new()
	_menu_profile_row.add_theme_constant_override("h_separation", 4)
	_menu_profile_row.add_theme_constant_override("v_separation", 4)
	pvb.add_child(_menu_profile_row)
	_refresh_profile_buttons()

	# 1. Continuar partida (solo visible si ya entraste al juego)
	_menu_continue_btn = Button.new()
	_menu_continue_btn.text = "▶  Continuar partida"
	_menu_continue_btn.custom_minimum_size = Vector2(0, 36)
	_menu_continue_btn.add_theme_font_size_override("font_size", 13)
	_menu_continue_btn.focus_mode = Control.FOCUS_NONE
	_menu_continue_btn.add_theme_stylebox_override("normal", _make_accent_style(Color(0.14, 0.50, 0.30, 0.96), Color(0.38, 0.96, 0.58, 1.0)))
	_menu_continue_btn.visible = false
	_menu_continue_btn.pressed.connect(_close_main_menu)
	vb.add_child(_menu_continue_btn)

	# 1b. Recuperar autoguardado de seguridad (si existe)
	_menu_autosave_btn = Button.new()
	_menu_autosave_btn.text = "💾  Recuperar último autoguardado"
	_menu_autosave_btn.custom_minimum_size = Vector2(0, 34)
	_menu_autosave_btn.add_theme_font_size_override("font_size", 12)
	_menu_autosave_btn.focus_mode = Control.FOCUS_NONE
	_menu_autosave_btn.add_theme_stylebox_override("normal", _make_accent_style(Color(0.18, 0.42, 0.36, 0.96), Color(0.40, 0.92, 0.72, 1.0)))
	_menu_autosave_btn.visible = SaveManager.has_autosave()
	_menu_autosave_btn.pressed.connect(func() -> void:
		var payload: Dictionary = SaveManager.load_autosave()
		if not payload.is_empty() and _world != null:
			_world.apply_loaded_payload(payload)
			_has_started_session = true
			_close_main_menu()
			_show_toast("¡Autoguardado recuperado!")
	)
	vb.add_child(_menu_autosave_btn)

	# 2. Nueva partida (despliega selector de tamaño + confirmación si hay cambios)
	var new_btn := Button.new()
	new_btn.text = "✦  Nueva partida (elegir tamaño)"
	new_btn.custom_minimum_size = Vector2(0, 36)
	new_btn.add_theme_font_size_override("font_size", 13)
	new_btn.focus_mode = Control.FOCUS_NONE
	new_btn.add_theme_stylebox_override("normal", _make_accent_style(Color(0.16, 0.40, 0.72, 0.96), Color(0.45, 0.78, 1.0, 1.0)))
	new_btn.pressed.connect(func() -> void:
		if _menu_new_box != null:
			_menu_new_box.visible = not _menu_new_box.visible
	)
	vb.add_child(new_btn)

	_menu_new_box = VBoxContainer.new()
	_menu_new_box.add_theme_constant_override("separation", 4)
	_menu_new_box.visible = false
	vb.add_child(_menu_new_box)

	var sz_lbl := Label.new()
	sz_lbl.text = "Elige el tamaño del mundo 3D:"
	sz_lbl.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	sz_lbl.add_theme_font_size_override("font_size", 11)
	sz_lbl.add_theme_color_override("font_color", Color(0.76, 0.88, 1.0, 1.0))
	_menu_new_box.add_child(sz_lbl)

	var sz_grid := GridContainer.new()
	sz_grid.columns = 2
	sz_grid.add_theme_constant_override("h_separation", 6)
	sz_grid.add_theme_constant_override("v_separation", 4)
	_menu_new_box.add_child(sz_grid)

	var presets_menu: Array[Dictionary] = _world.get_map_presets() if _world != null else VoxelWorld.MAP_PRESETS
	for mp in presets_menu:
		var msz: Vector3i = mp["size"]
		var mb := Button.new()
		mb.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		mb.text = str(mp["name"])
		mb.add_theme_font_size_override("font_size", 11)
		mb.focus_mode = Control.FOCUS_NONE
		mb.pressed.connect(func() -> void:
			var do_new := func() -> void:
				if _world != null:
					_world.resize_world(msz.x, msz.y, msz.z, false)
					_world.new_empty_world()
				_has_started_session = true
				_menu_new_box.visible = false
				_close_main_menu()
			_confirm_if_unsaved("Crear un mundo nuevo borrará la escena actual si no la guardas.", do_new)
		)
		sz_grid.add_child(mb)

	# 3. Escena de muestra + Cargar creación / Plantillas
	var demo_btn := Button.new()
	demo_btn.text = "🧪  Entrar a la escena de muestra"
	demo_btn.custom_minimum_size = Vector2(0, 34)
	demo_btn.add_theme_font_size_override("font_size", 12)
	demo_btn.focus_mode = Control.FOCUS_NONE
	demo_btn.add_theme_stylebox_override("normal", _make_accent_style(Color(0.22, 0.28, 0.44, 0.95), Color(0.55, 0.72, 0.96, 0.90)))
	demo_btn.pressed.connect(func() -> void:
		_has_started_session = true
		_close_main_menu()
	)
	vb.add_child(demo_btn)

	var load_btn := Button.new()
	load_btn.text = "📂  Cargar creación guardada / %d Plantillas" % SaveManager.TEMPLATES.size()
	load_btn.custom_minimum_size = Vector2(0, 34)
	load_btn.add_theme_font_size_override("font_size", 12)
	load_btn.focus_mode = Control.FOCUS_NONE
	load_btn.add_theme_stylebox_override("normal", _make_accent_style(Color(0.18, 0.36, 0.46, 0.95), Color(0.36, 0.85, 0.92, 0.90)))
	load_btn.pressed.connect(func() -> void: _set_creations_open(true))
	vb.add_child(load_btn)

	# Fila: Retos | Enciclopedia de Reacciones
	var prog_row := HBoxContainer.new()
	prog_row.add_theme_constant_override("separation", 6)
	vb.add_child(prog_row)

	_menu_missions_btn = Button.new()
	_menu_missions_btn.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_menu_missions_btn.text = "🏆 Retos (0/%d)" % Missions.DEFINITIONS.size()
	_menu_missions_btn.custom_minimum_size = Vector2(0, 34)
	_menu_missions_btn.add_theme_font_size_override("font_size", 11)
	_menu_missions_btn.focus_mode = Control.FOCUS_NONE
	_menu_missions_btn.add_theme_stylebox_override("normal", _make_accent_style(Color(0.42, 0.30, 0.12, 0.95), Color(0.96, 0.78, 0.28, 0.95)))
	_menu_missions_btn.pressed.connect(func() -> void: _set_missions_open(true))
	prog_row.add_child(_menu_missions_btn)

	_menu_codex_btn = Button.new()
	_menu_codex_btn.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_menu_codex_btn.text = "📖 Reacciones (0/%d)" % ReactionsCodex.DEFINITIONS.size()
	_menu_codex_btn.custom_minimum_size = Vector2(0, 34)
	_menu_codex_btn.add_theme_font_size_override("font_size", 11)
	_menu_codex_btn.focus_mode = Control.FOCUS_NONE
	_menu_codex_btn.add_theme_stylebox_override("normal", _make_accent_style(Color(0.22, 0.24, 0.50, 0.95), Color(0.58, 0.68, 1.0, 0.95)))
	_menu_codex_btn.pressed.connect(func() -> void: _set_codex_open(true))
	prog_row.add_child(_menu_codex_btn)

	# Fila: Ajustes | Controles y Ayuda
	var util_row := HBoxContainer.new()
	util_row.add_theme_constant_override("separation", 6)
	vb.add_child(util_row)

	var settings_btn := Button.new()
	settings_btn.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	settings_btn.text = "⚙  Ajustes"
	settings_btn.custom_minimum_size = Vector2(0, 32)
	settings_btn.add_theme_font_size_override("font_size", 12)
	settings_btn.focus_mode = Control.FOCUS_NONE
	settings_btn.pressed.connect(func() -> void: _set_settings_open(true))
	util_row.add_child(settings_btn)

	var controls_btn := Button.new()
	controls_btn.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	controls_btn.text = "❓  Controles y Ayuda"
	controls_btn.custom_minimum_size = Vector2(0, 32)
	controls_btn.add_theme_font_size_override("font_size", 12)
	controls_btn.focus_mode = Control.FOCUS_NONE
	controls_btn.pressed.connect(func() -> void: _set_help_open(true))
	util_row.add_child(controls_btn)

	var team_btn := Button.new()
	team_btn.text = "🚀  Equipo, Créditos y Actualizaciones"
	team_btn.custom_minimum_size = Vector2(0, 32)
	team_btn.add_theme_font_size_override("font_size", 12)
	team_btn.focus_mode = Control.FOCUS_NONE
	team_btn.pressed.connect(func() -> void: _set_about_open(true))
	vb.add_child(team_btn)

	if not OS.has_feature("web"):
		var quit_btn := Button.new()
		quit_btn.text = "✖  Salir del juego"
		quit_btn.custom_minimum_size = Vector2(0, 34)
		quit_btn.add_theme_font_size_override("font_size", 12)
		quit_btn.focus_mode = Control.FOCUS_NONE
		quit_btn.add_theme_stylebox_override("normal", _make_accent_style(Color(0.48, 0.14, 0.18, 0.95), Color(1.0, 0.40, 0.42, 0.95)))
		quit_btn.pressed.connect(func() -> void:
			_confirm_if_unsaved("Tienes cambios sin guardar en tu escena antes de salir.", func() -> void: get_tree().quit(0))
		)
		vb.add_child(quit_btn)

	var foot := Label.new()
	foot.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	var accel_str: String = "Acelerador C++20 (%d hilos)" % _world.get_native_threads() if (_world != null and _world.is_native_accel_active()) else "Modo Web / GDScript"
	foot.text = "Powered by Godot Engine 4.3  •  %s" % accel_str
	foot.add_theme_font_size_override("font_size", 10)
	foot.add_theme_color_override("font_color", Color(0.62, 0.74, 0.88, 0.85))
	vb.add_child(foot)

	# Al arrancar (no headless), mostrar pantalla de inicio y ocultar paneles del HUD hasta entrar
	if DisplayServer.get_name() == "headless":
		_main_menu_overlay.visible = false
	else:
		_main_menu_overlay.visible = true
		for n in _hud_main_nodes:
			n.visible = false
		if _world != null and not _world.is_paused:
			_world.toggle_pause()


func _refresh_profile_buttons() -> void:
	if _menu_profile_row == null: return
	for ch in _menu_profile_row.get_children(): ch.queue_free()
	var active_id: String = ProfileManager.get_active_id()
	if _menu_profile_label != null:
		_menu_profile_label.text = "👤 Perfil: %s" % ProfileManager.get_active_name()
	for p in ProfileManager.list_profiles():
		var pid: String = str(p["id"])
		var b := Button.new()
		b.text = str(p["name"])
		b.add_theme_font_size_override("font_size", 10)
		b.focus_mode = Control.FOCUS_NONE
		_style_active_btn(b, pid == active_id, Color(0.45, 0.95, 0.75, 1.0))
		b.pressed.connect(func() -> void: _switch_profile(pid))
		_menu_profile_row.add_child(b)


func _switch_profile(pid: String) -> void:
	ProfileManager.set_active(pid)
	if _world != null:
		_world.reload_for_active_profile()
	if _author_input != null:
		_author_input.text = ProfileManager.get_active_name()
	_refresh_profile_buttons()
	_refresh_custom_ptable_shelf()
	if _menu_autosave_btn != null:
		_menu_autosave_btn.visible = SaveManager.has_autosave()
	_show_toast("Perfil cambiado a: %s" % ProfileManager.get_active_name())


func _open_main_menu() -> void:
	if _main_menu_overlay == null:
		return
	if _world != null:
		_paused_before_menu = _world.is_paused
		if not _world.is_paused:
			_world.toggle_pause()
	if _menu_continue_btn != null:
		_menu_continue_btn.visible = _has_started_session
	if _menu_autosave_btn != null:
		_menu_autosave_btn.visible = SaveManager.has_autosave()
	if _menu_new_box != null:
		_menu_new_box.visible = false
	_refresh_profile_buttons()
	for n in _hud_main_nodes:
		n.visible = false
	if _inspector_panel != null:
		_inspector_panel.visible = false
	_main_menu_overlay.visible = true


func _close_main_menu() -> void:
	if _main_menu_overlay == null:
		return
	_main_menu_overlay.visible = false
	for n in _hud_main_nodes:
		n.visible = true
	if _inspector_panel != null:
		_inspector_panel.visible = false
	if _world != null and _world.is_paused and not _paused_before_menu:
		_world.toggle_pause()
	_paused_before_menu = false


# ==============================================================================
# CONFIRMACIÓN DE CAMBIOS SIN GUARDAR
# ==============================================================================

func _build_confirm_modal(root: Control) -> void:
	_confirm_overlay = ColorRect.new()
	_confirm_overlay.set_anchors_preset(Control.PRESET_FULL_RECT)
	_confirm_overlay.color = Color(0.02, 0.02, 0.05, 0.80)
	_confirm_overlay.mouse_filter = Control.MOUSE_FILTER_STOP
	_confirm_overlay.visible = false
	root.add_child(_confirm_overlay)

	var panel := PanelContainer.new()
	panel.set_anchors_preset(Control.PRESET_CENTER)
	panel.offset_left = -230
	panel.offset_right = 230
	panel.offset_top = -105
	panel.offset_bottom = 105
	panel.add_theme_stylebox_override("panel", _make_panel_style(Color(0.11, 0.11, 0.18, 0.98), Color(1.0, 0.74, 0.30, 0.95)))
	_confirm_overlay.add_child(panel)

	var vb := VBoxContainer.new()
	vb.add_theme_constant_override("separation", 10)
	panel.add_child(vb)

	var title := Label.new()
	title.text = "⚠ Cambios sin guardar"
	title.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	title.add_theme_font_size_override("font_size", 15)
	title.add_theme_color_override("font_color", Color(1.0, 0.82, 0.35, 1.0))
	vb.add_child(title)

	_confirm_label = Label.new()
	_confirm_label.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	_confirm_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_confirm_label.add_theme_font_size_override("font_size", 12)
	vb.add_child(_confirm_label)

	var row := HBoxContainer.new()
	row.add_theme_constant_override("separation", 6)
	vb.add_child(row)

	var save_go := Button.new()
	save_go.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	save_go.text = "Guardar y seguir"
	save_go.focus_mode = Control.FOCUS_NONE
	save_go.add_theme_stylebox_override("normal", _make_accent_style(Color(0.14, 0.48, 0.30, 0.96), Color(0.35, 0.92, 0.56, 1.0)))
	save_go.pressed.connect(func() -> void:
		if _world != null:
			_world.save_current_creation(_world.current_project_name, "", _world.current_author)
			SaveManager.save_autosave(_world)
		_confirm_overlay.visible = false
		if _confirm_pending_action.is_valid(): _confirm_pending_action.call()
	)
	row.add_child(save_go)

	var no_save := Button.new()
	no_save.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	no_save.text = "Sin guardar"
	no_save.focus_mode = Control.FOCUS_NONE
	no_save.add_theme_stylebox_override("normal", _make_accent_style(Color(0.50, 0.18, 0.18, 0.95), Color(1.0, 0.44, 0.42, 0.95)))
	no_save.pressed.connect(func() -> void:
		_confirm_overlay.visible = false
		if _confirm_pending_action.is_valid(): _confirm_pending_action.call()
	)
	row.add_child(no_save)

	var cancel_b := Button.new()
	cancel_b.text = "Cancelar"
	cancel_b.focus_mode = Control.FOCUS_NONE
	cancel_b.pressed.connect(func() -> void: _confirm_overlay.visible = false)
	row.add_child(cancel_b)


func _confirm_if_unsaved(message: String, action: Callable) -> void:
	if _has_started_session and _world != null and _world.has_unsaved_changes:
		_confirm_label.text = message
		_confirm_pending_action = action
		_confirm_overlay.visible = true
	else:
		action.call()


# ==============================================================================
# ENCICLOPEDIA / CÓDEX DE REACCIONES CIENTÍFICAS (24 REACCIONES)
# ==============================================================================

func _build_codex_modal(root: Control) -> void:
	_codex_overlay = ColorRect.new()
	_codex_overlay.set_anchors_preset(Control.PRESET_FULL_RECT)
	_codex_overlay.color = Color(0.03, 0.04, 0.07, 0.78)
	_codex_overlay.mouse_filter = Control.MOUSE_FILTER_STOP
	_codex_overlay.visible = false
	root.add_child(_codex_overlay)

	var center := CenterContainer.new()
	center.set_anchors_preset(Control.PRESET_FULL_RECT)
	_codex_overlay.add_child(center)

	var modal := PanelContainer.new()
	modal.custom_minimum_size = Vector2(640, 540)
	modal.add_theme_stylebox_override("panel", _make_panel_style(Color(0.09, 0.11, 0.18, 0.98), Color(0.52, 0.66, 1.0, 0.88)))
	center.add_child(modal)

	var vb := VBoxContainer.new()
	vb.add_theme_constant_override("separation", 8)
	modal.add_child(vb)

	var hdr := HBoxContainer.new()
	vb.add_child(hdr)

	var title := Label.new()
	title.text = "📖 Enciclopedia de Reacciones Científicas"
	title.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	title.add_theme_font_size_override("font_size", 16)
	title.add_theme_color_override("font_color", Color(0.68, 0.84, 1.0, 1.0))
	hdr.add_child(title)

	_codex_progress_lbl = Label.new()
	_codex_progress_lbl.text = "0 / %d" % ReactionsCodex.DEFINITIONS.size()
	_codex_progress_lbl.add_theme_font_size_override("font_size", 13)
	_codex_progress_lbl.add_theme_color_override("font_color", Color(0.98, 0.84, 0.42, 1.0))
	hdr.add_child(_codex_progress_lbl)

	var close_b := Button.new()
	close_b.text = "Cerrar [Esc]"
	close_b.focus_mode = Control.FOCUS_NONE
	close_b.pressed.connect(func() -> void: _set_codex_open(false))
	hdr.add_child(close_b)

	vb.add_child(HSeparator.new())

	var scroll := ScrollContainer.new()
	scroll.size_flags_vertical = Control.SIZE_EXPAND_FILL
	vb.add_child(scroll)

	_codex_list_vbox = VBoxContainer.new()
	_codex_list_vbox.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_codex_list_vbox.add_theme_constant_override("separation", 6)
	scroll.add_child(_codex_list_vbox)


func _set_codex_open(open: bool) -> void:
	if _codex_overlay == null: return
	_codex_overlay.visible = open
	if open: _refresh_codex_list()


func _refresh_codex_list() -> void:
	if _codex_list_vbox == null or _world == null: return
	for ch in _codex_list_vbox.get_children(): ch.queue_free()
	var disc: Dictionary = _world.codex_discovered
	if _codex_progress_lbl != null:
		_codex_progress_lbl.text = "%d / %d descubiertas" % [ReactionsCodex.count_discovered(disc), ReactionsCodex.DEFINITIONS.size()]
	for def in ReactionsCodex.DEFINITIONS:
		var cid: String = str(def["id"])
		var found: bool = bool(disc.get(cid, false))
		var card := PanelContainer.new()
		var bg: Color = Color(0.12, 0.22, 0.20, 0.95) if found else Color(0.12, 0.13, 0.18, 0.92)
		var bd: Color = Color(0.35, 0.90, 0.65, 0.85) if found else Color(0.28, 0.32, 0.42, 0.55)
		card.add_theme_stylebox_override("panel", _make_panel_style(bg, bd))
		_codex_list_vbox.add_child(card)

		var cv := VBoxContainer.new()
		cv.add_theme_constant_override("separation", 2)
		card.add_child(cv)

		var t := Label.new()
		t.text = ("✅ " if found else "🔒 ") + str(def["title"])
		t.add_theme_font_size_override("font_size", 13)
		t.add_theme_color_override("font_color", Color(0.68, 1.0, 0.82, 1.0) if found else Color(0.84, 0.86, 0.92, 0.9))
		cv.add_child(t)

		var f := Label.new()
		f.text = ("Fórmula: %s" % str(def["formula"])) if found else ("Pista: %s" % str(def["hint"]))
		f.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
		f.add_theme_font_size_override("font_size", 11)
		f.add_theme_color_override("font_color", Color(0.96, 0.88, 0.55, 1.0) if found else Color(0.66, 0.72, 0.84, 0.9))
		cv.add_child(f)


func _on_codex_updated(discovered: Dictionary) -> void:
	var cnt: int = ReactionsCodex.count_discovered(discovered)
	var tot: int = ReactionsCodex.DEFINITIONS.size()
	if _codex_btn_hud != null: _codex_btn_hud.text = "📖 Códex (%d/%d)" % [cnt, tot]
	if _menu_codex_btn != null: _menu_codex_btn.text = "📖 Reacciones (%d/%d)" % [cnt, tot]
	if _codex_overlay != null and _codex_overlay.visible: _refresh_codex_list()


func _on_reaction_discovered(title: String, formula: String) -> void:
	_show_toast("📖 ¡Reacción descubierta: %s (%s)!" % [title, formula])


# ==============================================================================
# MENÚ DE AJUSTES COMPLETOS
# ==============================================================================

func _build_settings_modal(root: Control) -> void:
	_settings_overlay = ColorRect.new()
	_settings_overlay.set_anchors_preset(Control.PRESET_FULL_RECT)
	_settings_overlay.color = Color(0.03, 0.04, 0.07, 0.78)
	_settings_overlay.mouse_filter = Control.MOUSE_FILTER_STOP
	_settings_overlay.visible = false
	root.add_child(_settings_overlay)

	var center := CenterContainer.new()
	center.set_anchors_preset(Control.PRESET_FULL_RECT)
	_settings_overlay.add_child(center)

	var modal := PanelContainer.new()
	modal.custom_minimum_size = Vector2(520, 480)
	modal.add_theme_stylebox_override("panel", _make_panel_style(Color(0.09, 0.11, 0.17, 0.98), Color(0.36, 0.76, 0.98, 0.90)))
	center.add_child(modal)

	var vb := VBoxContainer.new()
	vb.add_theme_constant_override("separation", 8)
	modal.add_child(vb)

	var hdr := HBoxContainer.new()
	vb.add_child(hdr)
	var title := Label.new()
	title.text = "⚙ Ajustes del Juego"
	title.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	title.add_theme_font_size_override("font_size", 16)
	title.add_theme_color_override("font_color", Color(0.55, 0.88, 1.0, 1.0))
	hdr.add_child(title)
	var close_b := Button.new()
	close_b.text = "Cerrar [Esc]"
	close_b.focus_mode = Control.FOCUS_NONE
	close_b.pressed.connect(func() -> void: _set_settings_open(false))
	hdr.add_child(close_b)

	vb.add_child(HSeparator.new())

	_set_sound_cb = CheckButton.new()
	_set_sound_cb.text = "Sonido y efectos de audio"
	_set_sound_cb.focus_mode = Control.FOCUS_NONE
	_set_sound_cb.button_pressed = bool(SettingsManager.get_val("sound_enabled", true))
	_set_sound_cb.toggled.connect(func(v: bool) -> void:
		SettingsManager.set_val("sound_enabled", v)
		_apply_all_settings()
	)
	vb.add_child(_set_sound_cb)

	_set_vol_lbl = Label.new()
	_set_vol_lbl.text = "Volumen general: %d%%" % int(round(float(SettingsManager.get_val("master_volume", 0.85)) * 100.0))
	vb.add_child(_set_vol_lbl)

	_set_vol_slider = HSlider.new()
	_set_vol_slider.min_value = 0.0; _set_vol_slider.max_value = 1.0; _set_vol_slider.step = 0.05
	_set_vol_slider.value = float(SettingsManager.get_val("master_volume", 0.85))
	_set_vol_slider.focus_mode = Control.FOCUS_NONE
	_set_vol_slider.value_changed.connect(func(v: float) -> void:
		SettingsManager.set_val("master_volume", v)
		_set_vol_lbl.text = "Volumen general: %d%%" % int(round(v * 100.0))
		_apply_all_settings()
	)
	vb.add_child(_set_vol_slider)

	_set_bloom_cb = CheckButton.new()
	_set_bloom_cb.text = "Brillo / Bloom cinematográfico (neón, estrellas y plasma)"
	_set_bloom_cb.focus_mode = Control.FOCUS_NONE
	_set_bloom_cb.button_pressed = bool(SettingsManager.get_val("bloom_enabled", true))
	_set_bloom_cb.toggled.connect(func(v: bool) -> void:
		SettingsManager.set_val("bloom_enabled", v)
		_apply_all_settings()
	)
	vb.add_child(_set_bloom_cb)

	var bl_lbl := Label.new()
	bl_lbl.text = "Intensidad de Bloom:"
	vb.add_child(bl_lbl)
	_set_bloom_slider = HSlider.new()
	_set_bloom_slider.min_value = 0.15; _set_bloom_slider.max_value = 1.2; _set_bloom_slider.step = 0.05
	_set_bloom_slider.value = float(SettingsManager.get_val("bloom_intensity", 0.55))
	_set_bloom_slider.focus_mode = Control.FOCUS_NONE
	_set_bloom_slider.value_changed.connect(func(v: float) -> void:
		SettingsManager.set_val("bloom_intensity", v)
		_apply_all_settings()
	)
	vb.add_child(_set_bloom_slider)

	_set_cam_lbl = Label.new()
	_set_cam_lbl.text = "Sensibilidad de cámara: %.1fx" % float(SettingsManager.get_val("camera_sensitivity", 1.0))
	vb.add_child(_set_cam_lbl)
	_set_cam_slider = HSlider.new()
	_set_cam_slider.min_value = 0.4; _set_cam_slider.max_value = 2.0; _set_cam_slider.step = 0.1
	_set_cam_slider.value = float(SettingsManager.get_val("camera_sensitivity", 1.0))
	_set_cam_slider.focus_mode = Control.FOCUS_NONE
	_set_cam_slider.value_changed.connect(func(v: float) -> void:
		SettingsManager.set_val("camera_sensitivity", v)
		_set_cam_lbl.text = "Sensibilidad de cámara: %.1fx" % v
		_apply_all_settings()
	)
	vb.add_child(_set_cam_slider)

	var spd_row := HBoxContainer.new()
	spd_row.add_theme_constant_override("separation", 8)
	vb.add_child(spd_row)
	var slbl := Label.new()
	slbl.text = "Velocidad inicial:"
	spd_row.add_child(slbl)
	_set_speed_opt = OptionButton.new()
	_set_speed_opt.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_set_speed_opt.add_item("Lenta (0.25x)")
	_set_speed_opt.add_item("Normal (1x)")
	_set_speed_opt.add_item("Turbo (2x)")
	var cur_s: float = float(SettingsManager.get_val("default_sim_speed", 1.0))
	_set_speed_opt.select(0 if cur_s < 0.5 else (2 if cur_s > 1.5 else 1))
	_set_speed_opt.item_selected.connect(func(idx: int) -> void:
		var vals: Array[float] = [0.25, 1.0, 2.0]
		SettingsManager.set_val("default_sim_speed", vals[idx])
		if _world != null: _world.set_sim_speed(vals[idx])
	)
	spd_row.add_child(_set_speed_opt)

	if not OS.has_feature("web"):
		_set_fs_cb = CheckButton.new()
		_set_fs_cb.text = "Pantalla completa [F11]"
		_set_fs_cb.focus_mode = Control.FOCUS_NONE
		_set_fs_cb.button_pressed = bool(SettingsManager.get_val("fullscreen", false))
		_set_fs_cb.toggled.connect(func(v: bool) -> void:
			SettingsManager.set_val("fullscreen", v)
			SettingsManager.apply_fullscreen(v)
		)
		vb.add_child(_set_fs_cb)

		_set_autoupd_cb = CheckButton.new()
		_set_autoupd_cb.text = "Auto-actualizar al detectar nueva release en GitHub"
		_set_autoupd_cb.focus_mode = Control.FOCUS_NONE
		_set_autoupd_cb.button_pressed = _updater.auto_update_enabled if _updater != null else true
		_set_autoupd_cb.toggled.connect(func(v: bool) -> void:
			if _updater != null: _updater.set_auto_update(v)
			if _about_auto_check != null: _about_auto_check.set_pressed_no_signal(v)
		)
		vb.add_child(_set_autoupd_cb)

	_set_autosave_cb = CheckButton.new()
	_set_autosave_cb.text = "Autoguardado de seguridad cada 90 segundos"
	_set_autosave_cb.focus_mode = Control.FOCUS_NONE
	_set_autosave_cb.button_pressed = bool(SettingsManager.get_val("autosave_enabled", true))
	_set_autosave_cb.toggled.connect(func(v: bool) -> void:
		SettingsManager.set_val("autosave_enabled", v)
	)
	vb.add_child(_set_autosave_cb)


func _set_settings_open(open: bool) -> void:
	if _settings_overlay != null: _settings_overlay.visible = open


func _apply_all_settings() -> void:
	if _world != null:
		_world.apply_settings()
	if _cam_rig != null:
		_cam_rig.set_sensitivity_scale(float(SettingsManager.get_val("camera_sensitivity", 1.0)))
	if not OS.has_feature("web") and DisplayServer.get_name() != "headless":
		SettingsManager.apply_fullscreen(bool(SettingsManager.get_val("fullscreen", false)))


# ==============================================================================
# GUÍA VISUAL DE CONTROLES Y AYUDA RÁPIDA
# ==============================================================================

func _build_help_modal(root: Control) -> void:
	_help_overlay = ColorRect.new()
	_help_overlay.set_anchors_preset(Control.PRESET_FULL_RECT)
	_help_overlay.color = Color(0.03, 0.04, 0.07, 0.78)
	_help_overlay.mouse_filter = Control.MOUSE_FILTER_STOP
	_help_overlay.visible = false
	root.add_child(_help_overlay)

	var center := CenterContainer.new()
	center.set_anchors_preset(Control.PRESET_FULL_RECT)
	_help_overlay.add_child(center)

	var modal := PanelContainer.new()
	modal.custom_minimum_size = Vector2(620, 520)
	modal.add_theme_stylebox_override("panel", _make_panel_style(Color(0.09, 0.11, 0.17, 0.98), Color(0.45, 0.90, 0.75, 0.88)))
	center.add_child(modal)

	var vb := VBoxContainer.new()
	vb.add_theme_constant_override("separation", 8)
	modal.add_child(vb)

	var hdr := HBoxContainer.new()
	vb.add_child(hdr)
	var title := Label.new()
	title.text = "❓ Controles y Guía Rápida (Edición Universo v1.0)"
	title.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	title.add_theme_font_size_override("font_size", 15)
	title.add_theme_color_override("font_color", Color(0.48, 0.96, 0.80, 1.0))
	hdr.add_child(title)
	var close_b := Button.new()
	close_b.text = "Cerrar [Esc]"
	close_b.focus_mode = Control.FOCUS_NONE
	close_b.pressed.connect(func() -> void: _set_help_open(false))
	hdr.add_child(close_b)

	vb.add_child(HSeparator.new())

	var scroll := ScrollContainer.new()
	scroll.size_flags_vertical = Control.SIZE_EXPAND_FILL
	vb.add_child(scroll)

	var txt := Label.new()
	txt.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	txt.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	txt.add_theme_font_size_override("font_size", 12)
	txt.text = """🖱️ RATÓN Y CÁMARA:
• Clic Izquierdo: Pintar elemento / activar herramienta.
• Clic Derecho + Arrastrar: Girar cámara orbital (o mirar en Modo Volar).
• Rueda del ratón: Acercar / alejar zoom.
• Tab: Alternar Modo Volar por Dentro (WASD + Q/E).

⌨️ ATAJOS PRINCIPALES:
• Espacio: Pausar / Reanudar simulación.
• F2: Reiniciar escena al punto inicial  •  Ctrl+Z: Deshacer.
• F3: Activar / Desactivar reacciones químicas y térmicas.
• F4: Abrir Tabla Periódica completa (118 elementos + partículas privadas).
• F9: Modo Foto limpio  •  F11: Pantalla completa  •  Esc: Menú principal.
• M: Cambiar modo Superficie / Grifo aéreo (Q/E ajusta altura).
• F: Cambiar forma de pincel  •  Y: Bloquear cursor en plano Y.
• L: Modo Día / Noche  •  H: Vista Térmica Infrarroja.

🔧 INTERACCIÓN ESPECIAL (Shift + Clic Izquierdo):
• Interruptor: Encender / Apagar.
• Motor Rotatorio: Cambiar eje de giro (X/Y/Z ↻ o ↺). ¡Conéctalo a una Batería!
• Propulsor 3D: Cambiar dirección del empuje (+X/-X/+Y/-Y/+Z/-Z).
• Láser / Cañón / Espejo / Bomba Gravedad / Imán / Nota Musical: Girar o cambiar modo.
• Agujero Negro / Anti-Agujero Negro: Subir nivel manualmente.

⚛️ SECRETOS DE LA EDICIÓN UNIVERSO v1.0:
• Modo Anti-: Actívalo en la paleta o en F4 para pintar ANTIMATERIA de cualquier elemento. Al tocar materia normal → ¡aniquilación E = mc²!
• Anti-Agujero Negro: Se come elementos y al explotar escupe su ANTIELEMENTO del mismo Z (ej. H-1 → Anti-H-1).
• Estrella + Supernova: Alimenta un Núcleo Estelar con Hidrógeno (H-1) para fusionarlo en Helio (He-2). ¡Cuando se quede sin combustible colapsará en Supernova y nacerá un Agujero Negro!
• Tokamak de Plasma: Calienta gases por encima de 2000 °C para crear Plasma, atrápalo con Imanes y genera electricidad en Metal cercano.
• Planeta 360°: Pon un Núcleo Planeta en Gravedad 0G y rodea de arena/agua para crear un planeta flotante."""
	scroll.add_child(txt)


func _set_help_open(open: bool) -> void:
	if _help_overlay != null: _help_overlay.visible = open


# ==============================================================================
# GRABADOR TIMELAPSE 3D (SIEMPRE CON PERMISO EXPLÍCITO DEL JUGADOR)
# ==============================================================================

func _build_timelapse_ui(root: Control) -> void:
	# 1. Diálogo de permiso explícito antes de grabar
	_timelapse_perm_overlay = ColorRect.new()
	_timelapse_perm_overlay.set_anchors_preset(Control.PRESET_FULL_RECT)
	_timelapse_perm_overlay.color = Color(0.02, 0.02, 0.05, 0.80)
	_timelapse_perm_overlay.mouse_filter = Control.MOUSE_FILTER_STOP
	_timelapse_perm_overlay.visible = false
	root.add_child(_timelapse_perm_overlay)

	var panel := PanelContainer.new()
	panel.set_anchors_preset(Control.PRESET_CENTER)
	panel.offset_left = -255
	panel.offset_right = 255
	panel.offset_top = -125
	panel.offset_bottom = 125
	panel.add_theme_stylebox_override("panel", _make_panel_style(Color(0.10, 0.11, 0.18, 0.98), Color(1.0, 0.36, 0.48, 0.95)))
	_timelapse_perm_overlay.add_child(panel)

	var vb := VBoxContainer.new()
	vb.add_theme_constant_override("separation", 10)
	panel.add_child(vb)

	var hdr := Label.new()
	hdr.text = "🎥 Permiso para grabar Timelapse 3D"
	hdr.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	hdr.add_theme_font_size_override("font_size", 15)
	hdr.add_theme_color_override("font_color", Color(1.0, 0.56, 0.62, 1.0))
	vb.add_child(hdr)

	var body := Label.new()
	body.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	body.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	body.add_theme_font_size_override("font_size", 12)
	var dest_info: String = "las carpetas locales user://timelapses/ de este ordenador (máx. 180 fotos PNG y GIF si Python/PIL está disponible)." if not OS.has_feature("web") else "tu navegador para descargar la secuencia de capturas."
	body.text = "¿Das permiso para capturar fotos de la pantalla del juego cada 0.3 segundos?\nLas capturas son privadas y se guardarán únicamente en %s\nPodrás detener la grabación en cualquier momento." % dest_info
	vb.add_child(body)

	var row := HBoxContainer.new()
	row.add_theme_constant_override("separation", 10)
	vb.add_child(row)

	var ok_b := Button.new()
	ok_b.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	ok_b.text = "✅ Sí, doy permiso y empezar a grabar"
	ok_b.focus_mode = Control.FOCUS_NONE
	ok_b.add_theme_stylebox_override("normal", _make_accent_style(Color(0.56, 0.14, 0.22, 0.96), Color(1.0, 0.42, 0.52, 1.0)))
	ok_b.pressed.connect(func() -> void:
		_timelapse_perm_overlay.visible = false
		_start_timelapse_recording()
	)
	row.add_child(ok_b)

	var no_b := Button.new()
	no_b.text = "Cancelar"
	no_b.focus_mode = Control.FOCUS_NONE
	no_b.pressed.connect(func() -> void: _timelapse_perm_overlay.visible = false)
	row.add_child(no_b)

	# 2. Barra flotante REC mientras está grabando
	_timelapse_bar = PanelContainer.new()
	_timelapse_bar.set_anchors_preset(Control.PRESET_CENTER_TOP)
	_timelapse_bar.offset_left = -165
	_timelapse_bar.offset_right = 165
	_timelapse_bar.offset_top = 84
	_timelapse_bar.offset_bottom = 118
	_timelapse_bar.add_theme_stylebox_override("panel", _make_panel_style(Color(0.36, 0.08, 0.12, 0.94), Color(1.0, 0.35, 0.42, 0.95)))
	_timelapse_bar.mouse_filter = Control.MOUSE_FILTER_STOP
	_timelapse_bar.visible = false
	root.add_child(_timelapse_bar)

	var hb := HBoxContainer.new()
	hb.add_theme_constant_override("separation", 8)
	_timelapse_bar.add_child(hb)

	_timelapse_bar_lbl = Label.new()
	_timelapse_bar_lbl.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_timelapse_bar_lbl.text = "● REC Timelapse: 0 fotos"
	_timelapse_bar_lbl.add_theme_font_size_override("font_size", 11)
	_timelapse_bar_lbl.add_theme_color_override("font_color", Color(1.0, 0.85, 0.88, 1.0))
	hb.add_child(_timelapse_bar_lbl)

	var stop_b := Button.new()
	stop_b.text = "⏹ Detener"
	stop_b.add_theme_font_size_override("font_size", 10)
	stop_b.focus_mode = Control.FOCUS_NONE
	stop_b.pressed.connect(_stop_timelapse_recording)
	hb.add_child(stop_b)


func _on_timelapse_btn_pressed() -> void:
	if _timelapse_recording:
		_stop_timelapse_recording()
	elif _timelapse_perm_overlay != null:
		_timelapse_perm_overlay.visible = true


func _start_timelapse_recording() -> void:
	_timelapse_frames = 0
	_timelapse_timer = 0.0
	_timelapse_session_name = "tl_%d" % Time.get_unix_time_from_system()
	if not OS.has_feature("web"):
		_timelapse_dir = "user://timelapses/" + _timelapse_session_name
		DirAccess.make_dir_recursive_absolute(_timelapse_dir)
	_timelapse_recording = true
	if _timelapse_bar != null: _timelapse_bar.visible = true
	if _timelapse_bar_lbl != null: _timelapse_bar_lbl.text = "● REC Timelapse: 0 fotos"
	if _timelapse_btn != null:
		_timelapse_btn.text = "⏹ Parar REC"
		_style_active_btn(_timelapse_btn, true, Color(1.0, 0.35, 0.42, 1.0))
	_show_toast("🎥 Grabando Timelapse 3D...")


func _capture_timelapse_frame() -> void:
	if _timelapse_frames >= 180:
		_stop_timelapse_recording()
		return
	var tex: Texture2D = get_viewport().get_texture()
	if tex == null: return
	var img: Image = tex.get_image()
	if img == null or img.is_empty(): return
	if img.get_width() > 960:
		var nh: int = maxi(1, int(round(float(img.get_height()) * 960.0 / float(img.get_width()))))
		img.resize(960, nh, Image.INTERPOLATE_BILINEAR)
	_timelapse_frames += 1
	if not OS.has_feature("web"):
		img.save_png("%s/frame_%04d.png" % [_timelapse_dir, _timelapse_frames])
	if _timelapse_bar_lbl != null:
		_timelapse_bar_lbl.text = "● REC Timelapse: %d fotos" % _timelapse_frames


func _stop_timelapse_recording() -> void:
	_timelapse_recording = false
	if _timelapse_bar != null: _timelapse_bar.visible = false
	if _timelapse_btn != null:
		_timelapse_btn.text = "🎥 Timelapse"
		_style_active_btn(_timelapse_btn, false)
	if OS.has_feature("web"):
		_download_screenshot_png()
		_show_toast("Timelapse web finalizado (%d fotogramas)" % _timelapse_frames)
	else:
		var abs_dir: String = ProjectSettings.globalize_path(_timelapse_dir)
		if _timelapse_frames >= 2 and OS.get_name() == "Linux":
			# Intento opcional de compilar GIF animado en segundo plano si PIL existe
			var py_cmd: String = "import glob, sys; from PIL import Image; fs=sorted(glob.glob(sys.argv[1]+'/*.png')); imgs=[Image.open(f) for f in fs]; imgs[0].save(sys.argv[1]+'/timelapse.gif', save_all=True, append_images=imgs[1:], duration=120, loop=0)"
			OS.create_process("python3", PackedStringArray(["-c", py_cmd, abs_dir]))
		_show_toast("🎥 Timelapse guardado (%d fotos) en %s" % [_timelapse_frames, _timelapse_dir])
