extends CanvasLayer

## Interfaz HUD v0.4 ("Pro Lab") para "xtoxicojr powder project".
## Incluye: Paleta de 22 elementos + Borrar, Inspector térmico en vivo,
## Pinceles Pro (Atómico a Macro, 5 formas), Editor de Propiedades (°C / Aux / Vida),
## Vista Térmica, Tamaños de Mapa variables, Gravedad Global y Galería compartida.

@export var world_path: NodePath = ^"../VoxelWorld"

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
var _element_buttons: Dictionary = {}
var _brush_preset_buttons: Dictionary = {}
var _shape_buttons: Dictionary = {}
var _tool_buttons: Dictionary = {}
var _aux_buttons: Dictionary = {}
var _speed_buttons: Dictionary = {}
var _gravity_buttons: Dictionary = {}
var _tab_buttons: Array[Button] = []
var _tab_pages: Array[Control] = []

var _project_label: Label
var _stats_label: Label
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

# Modal de Creaciones + sincronización HTTP
var _creations_overlay: ColorRect
var _save_name_input: LineEdit
var _saved_list_vbox: VBoxContainer
var _sync_status_label: Label
var _toast_panel: PanelContainer
var _toast_label: Label
var _toast_timer: float = 0.0

var _api_base: String = ""
var _http_list: HTTPRequest
var _http_action: HTTPRequest
var _http_action_kind: String = ""
var _server_items: Array[Dictionary] = []

var _voxel_count: int = 0


func _ready() -> void:
	_world = get_node_or_null(world_path) as VoxelWorld
	_api_base = _detect_api_base()
	_setup_http()
	_build_ui()

	if _world != null:
		_world.stats_changed.connect(_on_stats_changed)
		_world.element_changed.connect(_on_element_changed)
		_world.brush_size_changed.connect(_on_brush_size_changed)
		_world.brush_shape_changed.connect(_on_brush_shape_changed)
		_world.brush_overwrite_changed.connect(_on_brush_overwrite_changed)
		_world.tool_mode_changed.connect(_on_tool_mode_changed)
		_world.paused_changed.connect(_on_paused_changed)
		_world.sim_speed_changed.connect(_on_sim_speed_changed)
		_world.gravity_changed.connect(_on_gravity_changed)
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

		_on_world_resized(_world.size_x, _world.size_y, _world.size_z)
		_on_element_changed(_world.current_element)
		_on_tool_mode_changed(_world.tool_mode)
		_on_brush_size_changed(_world.brush_radius)
		_on_brush_shape_changed(_world.brush_shape)
		_on_brush_overwrite_changed(_world.brush_overwrite)
		_on_paused_changed(_world.is_paused)
		_on_sim_speed_changed(_world.sim_speed)
		_on_gravity_changed(_world.gravity_dir)
		_on_paint_mode_changed(_world.paint_mode)
		_on_drop_height_changed(_world.drop_height)
		_on_slice_y_changed(_world.slice_y)
		_on_night_mode_changed(_world.night_mode)
		_on_thermal_view_changed(_world.thermal_view)
		_on_sound_enabled_changed(_world.is_sound_enabled())
		_on_cursor_lock_changed(_world.cursor_locked)
		_on_project_changed(_world.current_project_name, "")
		_update_aux_buttons(_world.prop_aux)


func _detect_api_base() -> String:
	if OS.has_feature("web"):
		var origin: Variant = JavaScriptBridge.eval("window.location.origin", true)
		if origin is String and not origin.is_empty():
			return origin + "/api/creations"
	return ""


func _setup_http() -> void:
	_http_list = HTTPRequest.new()
	_http_list.name = "HttpList"
	_http_list.timeout = 8.0
	_http_list.request_completed.connect(_on_http_list_completed)
	add_child(_http_list)

	_http_action = HTTPRequest.new()
	_http_action.name = "HttpAction"
	_http_action.timeout = 10.0
	_http_action.request_completed.connect(_on_http_action_completed)
	add_child(_http_action)


func _process(delta: float) -> void:
	if _stats_label != null and _world != null:
		_stats_label.text = "%d×%d×%d  |  Vóxeles: %d  |  FPS: %d" % [
			_world.size_x, _world.size_y, _world.size_z,
			_voxel_count, Engine.get_frames_per_second()
		]
	if _toast_timer > 0.0:
		_toast_timer -= delta
		if _toast_timer <= 0.0 and _toast_panel != null:
			_toast_panel.visible = false


func _unhandled_input(event: InputEvent) -> void:
	if event is InputEventKey and event.pressed and not event.echo:
		if event.keycode == KEY_ESCAPE and _creations_overlay != null and _creations_overlay.visible:
			_set_creations_open(false)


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
	sb.content_margin_left = 7
	sb.content_margin_right = 7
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
	# Panel izquierdo: Título, stats y paleta desplazable de 23 elementos
	# ==========================================================================
	var left_panel := PanelContainer.new()
	left_panel.position = Vector2(12, 12)
	left_panel.custom_minimum_size = Vector2(272, 0)
	left_panel.size = Vector2(272, 540)
	left_panel.add_theme_stylebox_override("panel", _make_panel_style())
	left_panel.mouse_filter = Control.MOUSE_FILTER_STOP
	root.add_child(left_panel)

	var left_vbox := VBoxContainer.new()
	left_vbox.add_theme_constant_override("separation", 5)
	left_panel.add_child(left_vbox)

	var title := Label.new()
	title.text = "xtoxicojr powder project"
	title.add_theme_font_size_override("font_size", 16)
	title.add_theme_color_override("font_color", Color(0.98, 0.84, 0.42, 1.0))
	left_vbox.add_child(title)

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

	left_vbox.add_child(HSeparator.new())

	var pal_scroll := ScrollContainer.new()
	pal_scroll.size_flags_vertical = Control.SIZE_EXPAND_FILL
	pal_scroll.custom_minimum_size = Vector2(252, 420)
	left_vbox.add_child(pal_scroll)

	var elem_grid := GridContainer.new()
	elem_grid.columns = 2
	elem_grid.add_theme_constant_override("h_separation", 4)
	elem_grid.add_theme_constant_override("v_separation", 4)
	pal_scroll.add_child(elem_grid)

	for elem_id in Elements.PALETTE_ORDER:
		var info: Dictionary = Elements.DATA[elem_id]
		var btn := Button.new()
		btn.custom_minimum_size = Vector2(120, 27)
		btn.alignment = HORIZONTAL_ALIGNMENT_LEFT
		btn.text = "   [%s] %s" % [info["key"], info["name"]]
		btn.add_theme_font_size_override("font_size", 11)
		btn.focus_mode = Control.FOCUS_NONE
		btn.pressed.connect(func() -> void:
			if _world != null:
				_world.set_element(elem_id)
		)

		var swatch := ColorRect.new()
		var sw_col: Color = info["color"]
		swatch.color = Color(sw_col.r, sw_col.g, sw_col.b, maxf(sw_col.a, 0.65))
		swatch.position = Vector2(5, 6)
		swatch.size = Vector2(12, 15)
		swatch.mouse_filter = Control.MOUSE_FILTER_IGNORE
		btn.add_child(swatch)

		elem_grid.add_child(btn)
		_element_buttons[elem_id] = btn

	# ==========================================================================
	# Inspector térmico en vivo (superior centro) + Toast
	# ==========================================================================
	_inspector_panel = PanelContainer.new()
	_inspector_panel.set_anchors_preset(Control.PRESET_CENTER_TOP)
	_inspector_panel.offset_left = -220
	_inspector_panel.offset_right = 220
	_inspector_panel.offset_top = 12
	_inspector_panel.offset_bottom = 42
	_inspector_panel.add_theme_stylebox_override(
		"panel",
		_make_panel_style(Color(0.08, 0.10, 0.16, 0.85), Color(0.35, 0.50, 0.72, 0.65))
	)
	_inspector_panel.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_inspector_panel.visible = false
	root.add_child(_inspector_panel)

	_inspector_label = Label.new()
	_inspector_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_inspector_label.add_theme_font_size_override("font_size", 12)
	_inspector_label.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_inspector_panel.add_child(_inspector_label)

	_toast_panel = PanelContainer.new()
	_toast_panel.set_anchors_preset(Control.PRESET_CENTER_TOP)
	_toast_panel.offset_left = -190
	_toast_panel.offset_right = 190
	_toast_panel.offset_top = 48
	_toast_panel.offset_bottom = 78
	_toast_panel.add_theme_stylebox_override(
		"panel",
		_make_panel_style(Color(0.11, 0.24, 0.18, 0.92), Color(0.32, 0.82, 0.56, 0.90))
	)
	_toast_panel.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_toast_panel.visible = false
	root.add_child(_toast_panel)

	_toast_label = Label.new()
	_toast_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_toast_label.add_theme_font_size_override("font_size", 12)
	_toast_label.add_theme_color_override("font_color", Color(0.88, 1.0, 0.93, 1.0))
	_toast_label.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_toast_panel.add_child(_toast_label)

	# ==========================================================================
	# Panel derecho con 3 pestañas: Pinceles Pro | Propiedades °C | Simulación
	# ==========================================================================
	var right_panel := PanelContainer.new()
	right_panel.set_anchors_preset(Control.PRESET_TOP_RIGHT)
	right_panel.offset_left = -302
	right_panel.offset_top = 12
	right_panel.offset_right = -12
	right_panel.offset_bottom = 568
	right_panel.add_theme_stylebox_override("panel", _make_panel_style())
	right_panel.mouse_filter = Control.MOUSE_FILTER_STOP
	root.add_child(right_panel)

	var right_vbox := VBoxContainer.new()
	right_vbox.add_theme_constant_override("separation", 6)
	right_panel.add_child(right_vbox)

	var creations_btn := Button.new()
	creations_btn.text = "Creaciones y Mapas (Nuevo / Guardar / Cargar)"
	creations_btn.add_theme_font_size_override("font_size", 11)
	creations_btn.focus_mode = Control.FOCUS_NONE
	creations_btn.add_theme_stylebox_override(
		"normal",
		_make_accent_style(Color(0.18, 0.42, 0.72, 0.95), Color(0.45, 0.72, 1.0, 1.0))
	)
	creations_btn.add_theme_stylebox_override(
		"hover",
		_make_accent_style(Color(0.24, 0.50, 0.84, 0.98), Color(0.65, 0.85, 1.0, 1.0))
	)
	creations_btn.pressed.connect(func() -> void:
		_set_creations_open(true)
	)
	right_vbox.add_child(creations_btn)

	# Fila rápida siempre visible: Reiniciar | Deshacer
	var quick_row := HBoxContainer.new()
	quick_row.add_theme_constant_override("separation", 5)
	right_vbox.add_child(quick_row)

	var reset_btn := Button.new()
	reset_btn.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	reset_btn.text = "Reiniciar [F2]"
	reset_btn.add_theme_font_size_override("font_size", 11)
	reset_btn.focus_mode = Control.FOCUS_NONE
	reset_btn.pressed.connect(func() -> void:
		if _world != null:
			_world.reset_to_snapshot()
	)
	quick_row.add_child(reset_btn)

	var undo_btn := Button.new()
	undo_btn.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	undo_btn.text = "Deshacer [Ctrl+Z]"
	undo_btn.add_theme_font_size_override("font_size", 11)
	undo_btn.focus_mode = Control.FOCUS_NONE
	undo_btn.pressed.connect(func() -> void:
		if _world != null:
			_world.undo()
	)
	quick_row.add_child(undo_btn)

	# Selector de pestañas
	var tab_bar := HBoxContainer.new()
	tab_bar.add_theme_constant_override("separation", 4)
	right_vbox.add_child(tab_bar)

	var tab_names: Array[String] = ["Pinceles Pro", "Propiedades °C", "Simulación"]
	for idx in range(tab_names.size()):
		var tb := Button.new()
		tb.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		tb.text = tab_names[idx]
		tb.add_theme_font_size_override("font_size", 11)
		tb.focus_mode = Control.FOCUS_NONE
		var tab_i: int = idx
		tb.pressed.connect(func() -> void:
			_select_tab(tab_i)
		)
		tab_bar.add_child(tb)
		_tab_buttons.append(tb)

	right_vbox.add_child(HSeparator.new())

	# Construir las 3 páginas
	_tab_pages.append(_build_tab_brushes())
	_tab_pages.append(_build_tab_properties())
	_tab_pages.append(_build_tab_simulation())
	for page in _tab_pages:
		right_vbox.add_child(page)
	_select_tab(0)

	# ==========================================================================
	# Barra inferior de controles
	# ==========================================================================
	var bottom_panel := PanelContainer.new()
	bottom_panel.set_anchors_preset(Control.PRESET_CENTER_BOTTOM)
	bottom_panel.offset_left = -465
	bottom_panel.offset_right = 465
	bottom_panel.offset_top = -38
	bottom_panel.offset_bottom = -8
	bottom_panel.add_theme_stylebox_override("panel", _make_panel_style(Color(0.08, 0.10, 0.14, 0.78)))
	bottom_panel.mouse_filter = Control.MOUSE_FILTER_IGNORE
	root.add_child(bottom_panel)

	var help_label := Label.new()
	help_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	help_label.text = "Clic Izq: Pintar  •  Clic Der/WASD: Girar  •  Rueda: Zoom  •  Y: Bloquear cursor  •  F: Forma  •  H: Térmica  •  L: Noche  •  F2: Reiniciar"
	help_label.add_theme_font_size_override("font_size", 11)
	help_label.add_theme_color_override("font_color", Color(0.82, 0.87, 0.95, 0.92))
	help_label.mouse_filter = Control.MOUSE_FILTER_IGNORE
	bottom_panel.add_child(help_label)

	_build_creations_modal(root)


func _select_tab(index: int) -> void:
	for i in range(_tab_pages.size()):
		_tab_pages[i].visible = (i == index)
		_style_active_btn(_tab_buttons[i], i == index, Color(0.45, 0.78, 1.0, 1.0))


func _build_tab_brushes() -> VBoxContainer:
	var box := VBoxContainer.new()
	box.add_theme_constant_override("separation", 6)

	var sz_title := Label.new()
	sz_title.text = "Tamaños Pro (Atómico a Macro)"
	sz_title.add_theme_font_size_override("font_size", 12)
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
			if _world != null:
				_world.set_brush_radius(rad)
		)
		preset_grid.add_child(pbtn)
		_brush_preset_buttons[rad] = pbtn

	_brush_label = Label.new()
	_brush_label.text = "Radio exacto: 1 (3×3×3)"
	_brush_label.add_theme_font_size_override("font_size", 11)
	box.add_child(_brush_label)

	_brush_slider = HSlider.new()
	_brush_slider.min_value = 0
	_brush_slider.max_value = 8
	_brush_slider.step = 1
	_brush_slider.value = 1
	_brush_slider.focus_mode = Control.FOCUS_NONE
	_brush_slider.value_changed.connect(func(v: float) -> void:
		if _world != null:
			_world.set_brush_radius(int(v))
	)
	box.add_child(_brush_slider)

	var sh_title := Label.new()
	sh_title.text = "Forma de pincel [F]"
	sh_title.add_theme_font_size_override("font_size", 12)
	box.add_child(sh_title)

	var sh_grid := GridContainer.new()
	sh_grid.columns = 3
	sh_grid.add_theme_constant_override("h_separation", 4)
	sh_grid.add_theme_constant_override("v_separation", 4)
	box.add_child(sh_grid)

	for sh_id in [
		VoxelWorld.BRUSH_SPHERE,
		VoxelWorld.BRUSH_CUBE,
		VoxelWorld.BRUSH_HOLLOW,
		VoxelWorld.BRUSH_CYLINDER,
		VoxelWorld.BRUSH_SPRAY,
	]:
		var sbtn := Button.new()
		sbtn.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		sbtn.text = SHAPE_NAMES[sh_id]
		sbtn.add_theme_font_size_override("font_size", 11)
		sbtn.focus_mode = Control.FOCUS_NONE
		sbtn.pressed.connect(func() -> void:
			if _world != null:
				_world.set_brush_shape(sh_id)
		)
		sh_grid.add_child(sbtn)
		_shape_buttons[sh_id] = sbtn

	_overwrite_check = CheckButton.new()
	_overwrite_check.text = "Sobreescribir bloques"
	_overwrite_check.add_theme_font_size_override("font_size", 11)
	_overwrite_check.focus_mode = Control.FOCUS_NONE
	_overwrite_check.toggled.connect(func(on: bool) -> void:
		if _world != null:
			_world.set_brush_overwrite(on)
	)
	box.add_child(_overwrite_check)

	_cursor_lock_button = Button.new()
	_cursor_lock_button.text = "Bloquear cursor [Y]: OFF"
	_cursor_lock_button.add_theme_font_size_override("font_size", 11)
	_cursor_lock_button.focus_mode = Control.FOCUS_NONE
	_cursor_lock_button.pressed.connect(func() -> void:
		if _world != null:
			_world.toggle_cursor_lock()
	)
	box.add_child(_cursor_lock_button)

	box.add_child(HSeparator.new())

	_mode_button = Button.new()
	_mode_button.text = "Modo: Superficie [M]"
	_mode_button.add_theme_font_size_override("font_size", 11)
	_mode_button.focus_mode = Control.FOCUS_NONE
	_mode_button.pressed.connect(func() -> void:
		if _world != null:
			_world.toggle_paint_mode()
	)
	box.add_child(_mode_button)

	_height_label = Label.new()
	_height_label.text = "Altura grifo (Q/E): 24"
	_height_label.add_theme_font_size_override("font_size", 11)
	box.add_child(_height_label)

	_height_slider = HSlider.new()
	_height_slider.min_value = 0
	_height_slider.max_value = 31
	_height_slider.step = 1
	_height_slider.value = 24
	_height_slider.focus_mode = Control.FOCUS_NONE
	_height_slider.value_changed.connect(func(v: float) -> void:
		if _world != null:
			_world.set_drop_height(int(v))
	)
	box.add_child(_height_slider)

	_slice_label = Label.new()
	_slice_label.text = "Corte Rayos X (altura): 32 / 32"
	_slice_label.add_theme_font_size_override("font_size", 11)
	box.add_child(_slice_label)

	_slice_slider = HSlider.new()
	_slice_slider.min_value = 1
	_slice_slider.max_value = 32
	_slice_slider.step = 1
	_slice_slider.value = 32
	_slice_slider.focus_mode = Control.FOCUS_NONE
	_slice_slider.value_changed.connect(func(v: float) -> void:
		if _world != null:
			_world.set_slice_y(int(v))
	)
	box.add_child(_slice_slider)

	return box


func _build_tab_properties() -> VBoxContainer:
	var box := VBoxContainer.new()
	box.add_theme_constant_override("separation", 6)

	var t_lbl := Label.new()
	t_lbl.text = "Herramienta activa"
	t_lbl.add_theme_font_size_override("font_size", 12)
	box.add_child(t_lbl)

	var tool_grid := GridContainer.new()
	tool_grid.columns = 2
	tool_grid.add_theme_constant_override("h_separation", 5)
	tool_grid.add_theme_constant_override("v_separation", 5)
	box.add_child(tool_grid)

	var tools: Array[Dictionary] = [
		{"id": VoxelWorld.TOOL_PAINT, "name": "Pintar Material"},
		{"id": VoxelWorld.TOOL_HEAT, "name": "Calentar (+°C)"},
		{"id": VoxelWorld.TOOL_COOL, "name": "Enfriar (-°C)"},
		{"id": VoxelWorld.TOOL_PROP, "name": "Aplicar PROP"},
	]
	for t in tools:
		var tid: int = int(t["id"])
		var btn := Button.new()
		btn.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		btn.text = t["name"]
		btn.add_theme_font_size_override("font_size", 11)
		btn.focus_mode = Control.FOCUS_NONE
		btn.pressed.connect(func() -> void:
			if _world != null:
				_world.set_tool_mode(tid)
		)
		tool_grid.add_child(btn)
		_tool_buttons[tid] = btn

	_thermal_button = Button.new()
	_thermal_button.text = "Vista Térmica Infrarroja [H]: OFF"
	_thermal_button.add_theme_font_size_override("font_size", 11)
	_thermal_button.focus_mode = Control.FOCUS_NONE
	_thermal_button.pressed.connect(func() -> void:
		if _world != null:
			_world.toggle_thermal_view()
	)
	box.add_child(_thermal_button)

	box.add_child(HSeparator.new())

	# Editor de Temperatura (°C)
	var temp_row := HBoxContainer.new()
	box.add_child(temp_row)

	_prop_apply_temp_cb = CheckBox.new()
	_prop_apply_temp_cb.text = "Temp (°C):"
	_prop_apply_temp_cb.button_pressed = true
	_prop_apply_temp_cb.add_theme_font_size_override("font_size", 11)
	_prop_apply_temp_cb.focus_mode = Control.FOCUS_NONE
	_prop_apply_temp_cb.toggled.connect(func(on: bool) -> void:
		if _world != null:
			_world.prop_apply_temp = on
	)
	temp_row.add_child(_prop_apply_temp_cb)

	_prop_temp_spin = SpinBox.new()
	_prop_temp_spin.min_value = -270.0
	_prop_temp_spin.max_value = 3000.0
	_prop_temp_spin.step = 10.0
	_prop_temp_spin.value = 500.0
	_prop_temp_spin.suffix = " °C"
	_prop_temp_spin.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_prop_temp_spin.value_changed.connect(func(v: float) -> void:
		if _world != null:
			_world.prop_temp = v
		if _prop_temp_slider != null and not is_equal_approx(_prop_temp_slider.value, v):
			_prop_temp_slider.set_value_no_signal(v)
	)
	temp_row.add_child(_prop_temp_spin)

	_prop_temp_slider = HSlider.new()
	_prop_temp_slider.min_value = -270.0
	_prop_temp_slider.max_value = 3000.0
	_prop_temp_slider.step = 10.0
	_prop_temp_slider.value = 500.0
	_prop_temp_slider.focus_mode = Control.FOCUS_NONE
	_prop_temp_slider.value_changed.connect(func(v: float) -> void:
		if _world != null:
			_world.prop_temp = v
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
		tb.pressed.connect(func() -> void:
			_set_prop_temp_ui(preset_t)
		)
		tpre_row.add_child(tb)

	box.add_child(HSeparator.new())

	# Modo Aux (Bombas de Gravedad e Imanes)
	_prop_apply_aux_cb = CheckBox.new()
	_prop_apply_aux_cb.text = "Modo Bomba Grav. / Imán (Aux)"
	_prop_apply_aux_cb.button_pressed = false
	_prop_apply_aux_cb.add_theme_font_size_override("font_size", 11)
	_prop_apply_aux_cb.focus_mode = Control.FOCUS_NONE
	_prop_apply_aux_cb.toggled.connect(func(on: bool) -> void:
		if _world != null:
			_world.prop_apply_aux = on
	)
	box.add_child(_prop_apply_aux_cb)

	var aux_row := HBoxContainer.new()
	aux_row.add_theme_constant_override("separation", 4)
	box.add_child(aux_row)

	var aux_modes: Array[Dictionary] = [
		{"v": 0, "name": "0: Atraer"},
		{"v": 1, "name": "1: Subir/Rep"},
		{"v": 2, "name": "2: Repeler"},
	]
	for am in aux_modes:
		var av: int = int(am["v"])
		var ab := Button.new()
		ab.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		ab.text = am["name"]
		ab.add_theme_font_size_override("font_size", 10)
		ab.focus_mode = Control.FOCUS_NONE
		ab.pressed.connect(func() -> void:
			if _world != null:
				_world.prop_aux = av
			_update_aux_buttons(av)
		)
		aux_row.add_child(ab)
		_aux_buttons[av] = ab

	# Vida (Life)
	_prop_apply_life_cb = CheckBox.new()
	_prop_apply_life_cb.text = "Cambiar Vida (Fuego/Humo/LN2)"
	_prop_apply_life_cb.button_pressed = false
	_prop_apply_life_cb.add_theme_font_size_override("font_size", 11)
	_prop_apply_life_cb.focus_mode = Control.FOCUS_NONE
	_prop_apply_life_cb.toggled.connect(func(on: bool) -> void:
		if _world != null:
			_world.prop_apply_life = on
	)
	box.add_child(_prop_apply_life_cb)

	_prop_life_label = Label.new()
	_prop_life_label.text = "Vida: 40"
	_prop_life_label.add_theme_font_size_override("font_size", 10)
	box.add_child(_prop_life_label)

	_prop_life_slider = HSlider.new()
	_prop_life_slider.min_value = 5
	_prop_life_slider.max_value = 250
	_prop_life_slider.step = 5
	_prop_life_slider.value = 40
	_prop_life_slider.focus_mode = Control.FOCUS_NONE
	_prop_life_slider.value_changed.connect(func(v: float) -> void:
		if _world != null:
			_world.prop_life = int(v)
		_prop_life_label.text = "Vida: %d" % int(v)
	)
	box.add_child(_prop_life_slider)

	return box


func _build_tab_simulation() -> VBoxContainer:
	var box := VBoxContainer.new()
	box.add_theme_constant_override("separation", 6)

	var spd_lbl := Label.new()
	spd_lbl.text = "Velocidad de simulación"
	spd_lbl.add_theme_font_size_override("font_size", 12)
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
			if _world != null:
				_world.set_sim_speed(spd)
		)
		speed_row.add_child(sbtn)
		_speed_buttons[spd] = sbtn

	var g_lbl := Label.new()
	g_lbl.text = "Gravedad global"
	g_lbl.add_theme_font_size_override("font_size", 12)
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
			if _world != null:
				_world.set_gravity_dir(gv)
		)
		grav_row.add_child(gb)
		_gravity_buttons[gv] = gb

	box.add_child(HSeparator.new())

	# Tamaños de mapa
	var map_lbl := Label.new()
	map_lbl.text = "Tamaño de mapa (Pecera 3D)"
	map_lbl.add_theme_font_size_override("font_size", 12)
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

	for mp in VoxelWorld.MAP_PRESETS:
		var sz: Vector3i = mp["size"]
		var mb := Button.new()
		mb.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		mb.text = mp["name"]
		mb.add_theme_font_size_override("font_size", 10)
		mb.focus_mode = Control.FOCUS_NONE
		mb.pressed.connect(func() -> void:
			if _world != null:
				_world.resize_world(sz.x, sz.y, sz.z, _keep_on_resize_cb.button_pressed)
		)
		map_grid.add_child(mb)

	box.add_child(HSeparator.new())

	var env_row := HBoxContainer.new()
	env_row.add_theme_constant_override("separation", 5)
	box.add_child(env_row)

	_night_button = Button.new()
	_night_button.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_night_button.text = "Modo: Día [L]"
	_night_button.add_theme_font_size_override("font_size", 11)
	_night_button.focus_mode = Control.FOCUS_NONE
	_night_button.pressed.connect(func() -> void:
		if _world != null:
			_world.toggle_night_mode()
	)
	env_row.add_child(_night_button)

	_sound_button = Button.new()
	_sound_button.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_sound_button.text = "Sonido: ON"
	_sound_button.add_theme_font_size_override("font_size", 11)
	_sound_button.focus_mode = Control.FOCUS_NONE
	_sound_button.pressed.connect(func() -> void:
		if _world != null:
			_world.toggle_sound()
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
		if _world != null:
			_world.toggle_pause()
	)
	sim_row.add_child(_pause_button)

	var checkpoint_btn := Button.new()
	checkpoint_btn.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	checkpoint_btn.text = "Fijar inicio"
	checkpoint_btn.add_theme_font_size_override("font_size", 11)
	checkpoint_btn.focus_mode = Control.FOCUS_NONE
	checkpoint_btn.pressed.connect(func() -> void:
		if _world != null:
			_world.save_snapshot("Punto de reinicio actualizado")
	)
	sim_row.add_child(checkpoint_btn)

	var clear_btn := Button.new()
	clear_btn.text = "Limpiar toda la pecera [C]"
	clear_btn.add_theme_font_size_override("font_size", 11)
	clear_btn.focus_mode = Control.FOCUS_NONE
	clear_btn.pressed.connect(func() -> void:
		if _world != null:
			_world.clear_world(true)
	)
	box.add_child(clear_btn)

	return box


func _set_prop_temp_ui(val: float) -> void:
	if _world != null:
		_world.prop_temp = val
	if _prop_temp_spin != null:
		_prop_temp_spin.set_value_no_signal(val)
	if _prop_temp_slider != null:
		_prop_temp_slider.set_value_no_signal(val)


func _update_aux_buttons(val: int) -> void:
	for k in _aux_buttons:
		_style_active_btn(_aux_buttons[k], int(k) == val)


func _build_creations_modal(root: Control) -> void:
	_creations_overlay = ColorRect.new()
	_creations_overlay.name = "CreationsOverlay"
	_creations_overlay.set_anchors_preset(Control.PRESET_FULL_RECT)
	_creations_overlay.color = Color(0.03, 0.04, 0.07, 0.75)
	_creations_overlay.mouse_filter = Control.MOUSE_FILTER_STOP
	_creations_overlay.visible = false
	root.add_child(_creations_overlay)

	var center := CenterContainer.new()
	center.set_anchors_preset(Control.PRESET_FULL_RECT)
	_creations_overlay.add_child(center)

	var modal := PanelContainer.new()
	modal.custom_minimum_size = Vector2(680, 580)
	modal.add_theme_stylebox_override(
		"panel",
		_make_panel_style(Color(0.10, 0.12, 0.18, 0.98), Color(0.42, 0.62, 0.92, 0.85))
	)
	center.add_child(modal)

	var vbox := VBoxContainer.new()
	vbox.add_theme_constant_override("separation", 8)
	modal.add_child(vbox)

	var header := HBoxContainer.new()
	vbox.add_child(header)

	var mtitle := Label.new()
	mtitle.text = "Creaciones y Mapas — xtoxicojr powder project"
	mtitle.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	mtitle.add_theme_font_size_override("font_size", 16)
	mtitle.add_theme_color_override("font_color", Color(0.98, 0.84, 0.42, 1.0))
	header.add_child(mtitle)

	var close_btn := Button.new()
	close_btn.text = "Cerrar [Esc]"
	close_btn.focus_mode = Control.FOCUS_NONE
	close_btn.pressed.connect(func() -> void:
		_set_creations_open(false)
	)
	header.add_child(close_btn)

	vbox.add_child(HSeparator.new())

	# Guardar creación actual
	var save_lbl := Label.new()
	save_lbl.text = "Guardar creación actual (sincronizada en casa)" if not _api_base.is_empty() else "Guardar creación actual"
	save_lbl.add_theme_font_size_override("font_size", 13)
	vbox.add_child(save_lbl)

	var save_row := HBoxContainer.new()
	save_row.add_theme_constant_override("separation", 8)
	vbox.add_child(save_row)

	_save_name_input = LineEdit.new()
	_save_name_input.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_save_name_input.placeholder_text = "Nombre de tu creación (ej: Mi reactor magnético)"
	_save_name_input.text_submitted.connect(func(_t: String) -> void:
		_on_save_pressed()
	)
	save_row.add_child(_save_name_input)

	var save_btn := Button.new()
	save_btn.text = "Guardar"
	save_btn.custom_minimum_size = Vector2(110, 0)
	save_btn.focus_mode = Control.FOCUS_NONE
	save_btn.add_theme_stylebox_override(
		"normal",
		_make_accent_style(Color(0.15, 0.50, 0.30, 0.95), Color(0.35, 0.85, 0.55, 1.0))
	)
	save_btn.pressed.connect(_on_save_pressed)
	save_row.add_child(save_btn)

	vbox.add_child(HSeparator.new())

	# Tamaño de mapa rápido
	var sz_lbl := Label.new()
	sz_lbl.text = "Cambiar tamaño de mapa (ampliar / reducir pecera)"
	sz_lbl.add_theme_font_size_override("font_size", 12)
	vbox.add_child(sz_lbl)

	var sz_row := HBoxContainer.new()
	sz_row.add_theme_constant_override("separation", 6)
	vbox.add_child(sz_row)
	for mp in VoxelWorld.MAP_PRESETS:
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

	# Plantillas
	var new_lbl := Label.new()
	new_lbl.text = "Crear nuevo (Plantillas listas para jugar)"
	new_lbl.add_theme_font_size_override("font_size", 12)
	vbox.add_child(new_lbl)

	var tpl_grid := GridContainer.new()
	tpl_grid.columns = 4
	tpl_grid.add_theme_constant_override("h_separation", 6)
	tpl_grid.add_theme_constant_override("v_separation", 6)
	vbox.add_child(tpl_grid)

	for tpl in SaveManager.TEMPLATES:
		var tid: String = tpl["id"]
		var tbtn := Button.new()
		tbtn.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		tbtn.text = tpl["name"]
		tbtn.tooltip_text = tpl["description"]
		tbtn.add_theme_font_size_override("font_size", 11)
		tbtn.focus_mode = Control.FOCUS_NONE
		tbtn.pressed.connect(func() -> void:
			if _world != null:
				_world.load_template(tid)
				_set_creations_open(false)
		)
		tpl_grid.add_child(tbtn)

	vbox.add_child(HSeparator.new())

	# Lista de guardadas
	var list_hdr := HBoxContainer.new()
	vbox.add_child(list_hdr)

	var list_lbl := Label.new()
	list_lbl.text = "Mis creaciones guardadas"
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


# ==============================================================================
# GALERÍA COMPARTIDA (Servidor + Local)
# ==============================================================================

func _set_creations_open(open: bool) -> void:
	if _creations_overlay == null:
		return
	_creations_overlay.visible = open
	if open:
		if _world != null and _save_name_input != null:
			_save_name_input.text = _world.current_project_name
		_refresh_saved_list()
		if not _api_base.is_empty():
			_fetch_server_list()


func _fetch_server_list() -> void:
	if _api_base.is_empty() or _http_list == null:
		return
	_http_list.cancel_request()
	if _sync_status_label != null:
		_sync_status_label.text = "Sincronizando con servidor..."
	_http_list.request(_api_base)


func _on_http_list_completed(result: int, response_code: int, _headers: PackedStringArray, body: PackedByteArray) -> void:
	if result == HTTPRequest.RESULT_SUCCESS and response_code == 200:
		var parsed: Variant = JSON.parse_string(body.get_string_from_utf8())
		if parsed is Array:
			_server_items.clear()
			for entry in parsed:
				if entry is Dictionary:
					var d: Dictionary = entry.duplicate()
					d["source"] = "server"
					d["size_label"] = "%d×%d×%d" % [
						int(d.get("size_x", 32)), int(d.get("size_y", 32)), int(d.get("size_z", 32))
					]
					_server_items.append(d)
			if _sync_status_label != null:
				_sync_status_label.text = "Galería de casa conectada (%d)" % _server_items.size()
			_refresh_saved_list()
			return
	if _sync_status_label != null:
		_sync_status_label.text = "Modo local (sin servidor)"


func _on_save_pressed() -> void:
	if _world == null or _save_name_input == null:
		return
	var name_str: String = _save_name_input.text.strip_edges()
	if name_str.is_empty():
		name_str = "Mi creación"
	var res: Dictionary = _world.save_creation_as(name_str)
	_refresh_saved_list()

	if res.get("ok", false) and not _api_base.is_empty() and _http_action != null:
		var payload: Dictionary = res["payload"]
		_http_action.cancel_request()
		_http_action_kind = "save"
		var headers := PackedStringArray(["Content-Type: application/json"])
		_http_action.request(_api_base, headers, HTTPClient.METHOD_POST, JSON.stringify(payload))


func _load_from_server(file_id: String) -> void:
	if _api_base.is_empty() or _http_action == null:
		return
	_http_action.cancel_request()
	_http_action_kind = "load"
	_show_toast("Cargando desde servidor...")
	_http_action.request("%s/%s" % [_api_base, file_id])


func _delete_from_server(file_id: String) -> void:
	if _api_base.is_empty() or _http_action == null:
		return
	_http_action.cancel_request()
	_http_action_kind = "delete"
	_http_action.request("%s/%s" % [_api_base, file_id], PackedStringArray(), HTTPClient.METHOD_DELETE)


func _on_http_action_completed(result: int, response_code: int, _headers: PackedStringArray, body: PackedByteArray) -> void:
	var kind: String = _http_action_kind
	_http_action_kind = ""
	if result != HTTPRequest.RESULT_SUCCESS or response_code < 200 or response_code >= 300:
		if kind == "load":
			_show_toast("No se pudo cargar del servidor")
		return

	if kind == "save":
		_show_toast("Guardado en el servidor de casa")
		_fetch_server_list()
	elif kind == "delete":
		_show_toast("Borrado del servidor")
		_fetch_server_list()
	elif kind == "load":
		var parsed: Variant = JSON.parse_string(body.get_string_from_utf8())
		if parsed is Dictionary and _world != null:
			var decoded: Dictionary = SaveManager.parse_payload(parsed)
			if _world.apply_loaded_payload(decoded):
				_set_creations_open(false)


func _refresh_saved_list() -> void:
	if _saved_list_vbox == null:
		return
	for child in _saved_list_vbox.get_children():
		child.queue_free()

	var by_id: Dictionary = {}
	for item in SaveManager.list_creations():
		by_id[item["id"]] = item
	for sitem in _server_items:
		by_id[sitem["id"]] = sitem

	var items: Array[Dictionary] = []
	for k in by_id.keys():
		items.append(by_id[k])
	items.sort_custom(func(a: Dictionary, b: Dictionary) -> bool:
		return int(a.get("timestamp", 0)) > int(b.get("timestamp", 0))
	)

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
		row_panel.add_theme_stylebox_override(
			"panel",
			_make_panel_style(Color(0.14, 0.17, 0.24, 0.95), Color(0.28, 0.36, 0.50, 0.50))
		)
		_saved_list_vbox.add_child(row_panel)

		var row := HBoxContainer.new()
		row.add_theme_constant_override("separation", 8)
		row_panel.add_child(row)

		var info_vbox := VBoxContainer.new()
		info_vbox.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		row.add_child(info_vbox)

		var name_lbl := Label.new()
		var badge: String = "  [Servidor]" if src == "server" else "  [Local]"
		name_lbl.text = str(item["name"]) + badge
		name_lbl.add_theme_font_size_override("font_size", 13)
		info_vbox.add_child(name_lbl)

		var meta_lbl := Label.new()
		meta_lbl.text = "%s  •  %d vóxeles  •  %s" % [
			str(item.get("size_label", "32×32×32")),
			int(item.get("voxel_count", 0)),
			str(item.get("updated_at", "")),
		]
		meta_lbl.add_theme_font_size_override("font_size", 11)
		meta_lbl.add_theme_color_override("font_color", Color(0.66, 0.74, 0.86, 0.9))
		info_vbox.add_child(meta_lbl)

		var load_btn := Button.new()
		load_btn.text = "Cargar"
		load_btn.focus_mode = Control.FOCUS_NONE
		load_btn.pressed.connect(func() -> void:
			if src == "server":
				_load_from_server(fid)
			elif _world != null and _world.load_saved_creation(fid):
				_set_creations_open(false)
		)
		row.add_child(load_btn)

		var del_btn := Button.new()
		del_btn.text = "Borrar"
		del_btn.focus_mode = Control.FOCUS_NONE
		del_btn.add_theme_color_override("font_color", Color(1.0, 0.55, 0.55, 1.0))
		del_btn.pressed.connect(func() -> void:
			SaveManager.delete_creation(fid)
			if src == "server":
				_delete_from_server(fid)
			else:
				_refresh_saved_list()
				_show_toast("Creación borrada")
		)
		row.add_child(del_btn)


# ==============================================================================
# CALLBACKS DE ESTADO
# ==============================================================================

func _show_toast(msg: String) -> void:
	if msg.is_empty() or _toast_panel == null or _toast_label == null:
		return
	_toast_label.text = msg
	_toast_panel.visible = true
	_toast_timer = 2.6


func _on_hover_info_changed(info: Dictionary) -> void:
	if _inspector_panel == null or _inspector_label == null:
		return
	if not info.get("valid", false):
		_inspector_panel.visible = false
		return
	var ename: String = str(info.get("name", "Aire"))
	var t: float = float(info.get("temp", 22.0))
	var aux: int = int(info.get("aux", 0))
	var pos: Vector3i = info.get("pos", Vector3i.ZERO)
	var extra: String = ""
	var eid: int = int(info.get("element_id", 0))
	if eid == Elements.GPUMP:
		extra = "  •  Modo: %s" % (["Atraer", "Elevador ↑", "Repeler"][clampi(aux, 0, 2)])
	elif eid == Elements.MAGNET:
		extra = "  •  Polo: %s" % ("Repeler" if aux == 1 else "Atraer")
	elif eid == Elements.CLONE and aux != 0:
		extra = "  •  Copia: %s" % Elements.get_element_name(aux)
	var lock_prefix: String = "[CURSOR FIJO Y]  " if bool(info.get("locked", false)) else ""
	_inspector_label.text = "%s%s  •  %.0f °C%s  •  (%d, %d, %d)" % [lock_prefix, ename, t, extra, pos.x, pos.y, pos.z]
	_inspector_label.add_theme_color_override("font_color", Elements.get_thermal_color(t).lerp(Color.WHITE, 0.35))
	_inspector_panel.visible = true


func _on_world_resized(_sx: int, sy: int, _sz: int) -> void:
	if _height_slider != null:
		_height_slider.max_value = sy - 1
	if _slice_slider != null:
		_slice_slider.max_value = sy
		_slice_slider.set_value_no_signal(sy)
	if _slice_label != null:
		_slice_label.text = "Corte Rayos X (altura): %d / %d" % [sy, sy]


func _on_stats_changed(count: int) -> void:
	_voxel_count = count


func _on_project_changed(project_name: String, status_message: String) -> void:
	if _project_label != null:
		_project_label.text = "Escena: %s" % project_name
	if not status_message.is_empty():
		_show_toast(status_message)


func _on_element_changed(element_id: int) -> void:
	for id in _element_buttons:
		_style_active_btn(_element_buttons[id], id == element_id)


func _on_tool_mode_changed(mode: int) -> void:
	for tid in _tool_buttons:
		_style_active_btn(_tool_buttons[tid], int(tid) == mode)


func _on_brush_size_changed(radius: int) -> void:
	if _brush_slider != null and int(_brush_slider.value) != radius:
		_brush_slider.set_value_no_signal(radius)
	var d: int = radius * 2 + 1
	if _brush_label != null:
		_brush_label.text = "Radio: %d  (%d×%d×%d)" % [radius, d, d, d]
	for rad in _brush_preset_buttons:
		_style_active_btn(_brush_preset_buttons[rad], int(rad) == radius)


func _on_brush_shape_changed(shape: int) -> void:
	for sh in _shape_buttons:
		_style_active_btn(_shape_buttons[sh], int(sh) == shape)


func _on_brush_overwrite_changed(overwrite: bool) -> void:
	if _overwrite_check != null and _overwrite_check.button_pressed != overwrite:
		_overwrite_check.set_pressed_no_signal(overwrite)


func _on_paused_changed(paused: bool) -> void:
	if _pause_button != null:
		_pause_button.text = "Seguir [Esp]" if paused else "Pausar [Esp]"


func _on_sim_speed_changed(speed: float) -> void:
	for spd in _speed_buttons:
		_style_active_btn(_speed_buttons[spd], is_equal_approx(float(spd), speed))


func _on_gravity_changed(grav_dir: int) -> void:
	for g in _gravity_buttons:
		_style_active_btn(_gravity_buttons[g], int(g) == grav_dir)


func _on_paint_mode_changed(mode: int) -> void:
	var is_faucet: bool = (mode == VoxelWorld.PAINT_MODE_FAUCET)
	if _mode_button != null:
		_mode_button.text = "Modo: Grifo aéreo [M]" if is_faucet else "Modo: Superficie [M]"
	if _height_slider != null:
		_height_slider.editable = is_faucet
	if _height_label != null:
		_height_label.modulate = Color(1, 1, 1, 1.0 if is_faucet else 0.45)


func _on_drop_height_changed(h: int) -> void:
	if _height_slider != null and int(_height_slider.value) != h:
		_height_slider.set_value_no_signal(h)
	if _height_label != null:
		_height_label.text = "Altura grifo (Q/E): %d" % h


func _on_slice_y_changed(slice: int) -> void:
	if _slice_slider != null and int(_slice_slider.value) != slice:
		_slice_slider.set_value_no_signal(slice)
	if _slice_label != null and _world != null:
		_slice_label.text = "Corte Rayos X (altura): %d / %d" % [slice, _world.size_y]


func _on_night_mode_changed(is_night: bool) -> void:
	if _night_button != null:
		_night_button.text = "Modo: Noche [L]" if is_night else "Modo: Día [L]"


func _on_thermal_view_changed(enabled: bool) -> void:
	if _thermal_button != null:
		_thermal_button.text = "Vista Térmica Infrarroja [H]: ON" if enabled else "Vista Térmica Infrarroja [H]: OFF"
		_style_active_btn(_thermal_button, enabled, Color(1.0, 0.45, 0.15, 1.0))


func _on_sound_enabled_changed(enabled: bool) -> void:
	if _sound_button != null:
		_sound_button.text = "Sonido: ON" if enabled else "Sonido: OFF"


func _on_cursor_lock_changed(locked: bool) -> void:
	if _cursor_lock_button != null:
		_cursor_lock_button.text = "Bloquear cursor [Y]: ON" if locked else "Bloquear cursor [Y]: OFF"
		_style_active_btn(_cursor_lock_button, locked, Color(1.0, 0.88, 0.18, 1.0))
