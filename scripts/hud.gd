extends CanvasLayer

## Interfaz HUD v0.3 para "xtoxicojr powder project".
## Paleta completa de 19 elementos + borrador, Modo Noche, Cámara lenta,
## Pincel Esfera/Cubo, Corte Rayos X, Deshacer, Sonido y Galería compartida en servidor.

@export var world_path: NodePath = ^"../VoxelWorld"

var _world: VoxelWorld
var _element_buttons: Dictionary = {}
var _speed_buttons: Dictionary = {}
var _project_label: Label
var _stats_label: Label
var _brush_label: Label
var _brush_slider: HSlider
var _shape_button: Button
var _mode_button: Button
var _height_label: Label
var _height_slider: HSlider
var _slice_label: Label
var _slice_slider: HSlider
var _pause_button: Button
var _night_button: Button
var _sound_button: Button

# Gestor de creaciones (modal) + sincronización HTTP con servidor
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
		_world.paused_changed.connect(_on_paused_changed)
		_world.sim_speed_changed.connect(_on_sim_speed_changed)
		_world.paint_mode_changed.connect(_on_paint_mode_changed)
		_world.drop_height_changed.connect(_on_drop_height_changed)
		_world.slice_y_changed.connect(_on_slice_y_changed)
		_world.night_mode_changed.connect(_on_night_mode_changed)
		_world.sound_enabled_changed.connect(_on_sound_enabled_changed)
		_world.project_changed.connect(_on_project_changed)

		_on_element_changed(_world.current_element)
		_on_brush_size_changed(_world.brush_radius)
		_on_brush_shape_changed(_world.brush_shape)
		_on_paused_changed(_world.is_paused)
		_on_sim_speed_changed(_world.sim_speed)
		_on_paint_mode_changed(_world.paint_mode)
		_on_drop_height_changed(_world.drop_height)
		_on_slice_y_changed(_world.slice_y)
		_on_night_mode_changed(_world.night_mode)
		_on_sound_enabled_changed(_world.is_sound_enabled())
		_on_project_changed(_world.current_project_name, "")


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
	if _stats_label != null:
		_stats_label.text = "Vóxeles: %d  |  FPS: %d" % [_voxel_count, Engine.get_frames_per_second()]
	if _toast_timer > 0.0:
		_toast_timer -= delta
		if _toast_timer <= 0.0 and _toast_panel != null:
			_toast_panel.visible = false


func _unhandled_input(event: InputEvent) -> void:
	if event is InputEventKey and event.pressed and not event.echo:
		if event.keycode == KEY_ESCAPE and _creations_overlay != null and _creations_overlay.visible:
			_set_creations_open(false)


func _make_panel_style(
	bg: Color = Color(0.09, 0.11, 0.16, 0.88),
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


func _make_accent_button_style(bg: Color, border: Color) -> StyleBoxFlat:
	var sb := StyleBoxFlat.new()
	sb.bg_color = bg
	sb.border_color = border
	sb.set_border_width_all(1)
	sb.set_corner_radius_all(6)
	sb.content_margin_left = 8
	sb.content_margin_right = 8
	sb.content_margin_top = 5
	sb.content_margin_bottom = 5
	return sb


func _build_ui() -> void:
	var root := Control.new()
	root.name = "Root"
	root.set_anchors_preset(Control.PRESET_FULL_RECT)
	root.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(root)

	# ==========================================================================
	# Panel izquierdo: Título, escena actual y paleta completa (20 botones)
	# ==========================================================================
	var left_panel := PanelContainer.new()
	left_panel.position = Vector2(14, 14)
	left_panel.custom_minimum_size = Vector2(266, 0)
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
	_stats_label.text = "Vóxeles: 0  |  FPS: 60"
	_stats_label.add_theme_font_size_override("font_size", 11)
	_stats_label.add_theme_color_override("font_color", Color(0.72, 0.78, 0.90, 1.0))
	left_vbox.add_child(_stats_label)

	left_vbox.add_child(HSeparator.new())

	var elem_grid := GridContainer.new()
	elem_grid.columns = 2
	elem_grid.add_theme_constant_override("h_separation", 5)
	elem_grid.add_theme_constant_override("v_separation", 4)
	left_vbox.add_child(elem_grid)

	for elem_id in Elements.PALETTE_ORDER:
		var info: Dictionary = Elements.DATA[elem_id]
		var btn := Button.new()
		btn.custom_minimum_size = Vector2(120, 28)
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
		swatch.position = Vector2(6, 6)
		swatch.size = Vector2(13, 16)
		swatch.mouse_filter = Control.MOUSE_FILTER_IGNORE
		btn.add_child(swatch)

		elem_grid.add_child(btn)
		_element_buttons[elem_id] = btn

	# ==========================================================================
	# Panel superior derecho: Creaciones, Herramientas 3D, Rayos X y Velocidad
	# ==========================================================================
	var right_panel := PanelContainer.new()
	right_panel.set_anchors_preset(Control.PRESET_TOP_RIGHT)
	right_panel.offset_left = -282
	right_panel.offset_top = 14
	right_panel.offset_right = -14
	right_panel.offset_bottom = 472
	right_panel.add_theme_stylebox_override("panel", _make_panel_style())
	right_panel.mouse_filter = Control.MOUSE_FILTER_STOP
	root.add_child(right_panel)

	var right_vbox := VBoxContainer.new()
	right_vbox.add_theme_constant_override("separation", 6)
	right_panel.add_child(right_vbox)

	var creations_btn := Button.new()
	creations_btn.text = "Creaciones (Nuevo / Guardar / Cargar)"
	creations_btn.add_theme_font_size_override("font_size", 12)
	creations_btn.focus_mode = Control.FOCUS_NONE
	creations_btn.add_theme_stylebox_override(
		"normal",
		_make_accent_button_style(Color(0.18, 0.42, 0.72, 0.95), Color(0.45, 0.72, 1.0, 1.0))
	)
	creations_btn.add_theme_stylebox_override(
		"hover",
		_make_accent_button_style(Color(0.24, 0.50, 0.84, 0.98), Color(0.65, 0.85, 1.0, 1.0))
	)
	creations_btn.pressed.connect(func() -> void:
		_set_creations_open(true)
	)
	right_vbox.add_child(creations_btn)

	# Fila: Reiniciar | Deshacer
	var row1 := HBoxContainer.new()
	row1.add_theme_constant_override("separation", 5)
	right_vbox.add_child(row1)

	var reset_btn := Button.new()
	reset_btn.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	reset_btn.text = "Reiniciar [F2]"
	reset_btn.add_theme_font_size_override("font_size", 11)
	reset_btn.focus_mode = Control.FOCUS_NONE
	reset_btn.pressed.connect(func() -> void:
		if _world != null:
			_world.reset_to_snapshot()
	)
	row1.add_child(reset_btn)

	var undo_btn := Button.new()
	undo_btn.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	undo_btn.text = "Deshacer [Ctrl+Z]"
	undo_btn.add_theme_font_size_override("font_size", 11)
	undo_btn.focus_mode = Control.FOCUS_NONE
	undo_btn.pressed.connect(func() -> void:
		if _world != null:
			_world.undo()
	)
	row1.add_child(undo_btn)

	# Fila: Fijar inicio | Modo Noche
	var row2 := HBoxContainer.new()
	row2.add_theme_constant_override("separation", 5)
	right_vbox.add_child(row2)

	var checkpoint_btn := Button.new()
	checkpoint_btn.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	checkpoint_btn.text = "Fijar inicio"
	checkpoint_btn.add_theme_font_size_override("font_size", 11)
	checkpoint_btn.focus_mode = Control.FOCUS_NONE
	checkpoint_btn.pressed.connect(func() -> void:
		if _world != null:
			_world.save_snapshot("Punto de reinicio actualizado")
	)
	row2.add_child(checkpoint_btn)

	_night_button = Button.new()
	_night_button.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_night_button.text = "Día / Noche [L]"
	_night_button.add_theme_font_size_override("font_size", 11)
	_night_button.focus_mode = Control.FOCUS_NONE
	_night_button.pressed.connect(func() -> void:
		if _world != null:
			_world.toggle_night_mode()
	)
	row2.add_child(_night_button)

	# Fila: Forma pincel | Sonido
	var row3 := HBoxContainer.new()
	row3.add_theme_constant_override("separation", 5)
	right_vbox.add_child(row3)

	_shape_button = Button.new()
	_shape_button.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_shape_button.text = "Pincel: Esfera [F]"
	_shape_button.add_theme_font_size_override("font_size", 11)
	_shape_button.focus_mode = Control.FOCUS_NONE
	_shape_button.pressed.connect(func() -> void:
		if _world != null:
			_world.toggle_brush_shape()
	)
	row3.add_child(_shape_button)

	_sound_button = Button.new()
	_sound_button.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_sound_button.text = "Sonido: ON"
	_sound_button.add_theme_font_size_override("font_size", 11)
	_sound_button.focus_mode = Control.FOCUS_NONE
	_sound_button.pressed.connect(func() -> void:
		if _world != null:
			_world.toggle_sound()
	)
	row3.add_child(_sound_button)

	right_vbox.add_child(HSeparator.new())

	_brush_label = Label.new()
	_brush_label.text = "Tamaño pincel: 2 ([ / ])"
	_brush_label.add_theme_font_size_override("font_size", 11)
	right_vbox.add_child(_brush_label)

	_brush_slider = HSlider.new()
	_brush_slider.min_value = 0
	_brush_slider.max_value = 4
	_brush_slider.step = 1
	_brush_slider.value = 1
	_brush_slider.focus_mode = Control.FOCUS_NONE
	_brush_slider.value_changed.connect(func(v: float) -> void:
		if _world != null:
			_world.set_brush_radius(int(v))
	)
	right_vbox.add_child(_brush_slider)

	_mode_button = Button.new()
	_mode_button.text = "Modo: Superficie [M]"
	_mode_button.add_theme_font_size_override("font_size", 11)
	_mode_button.focus_mode = Control.FOCUS_NONE
	_mode_button.pressed.connect(func() -> void:
		if _world != null:
			_world.toggle_paint_mode()
	)
	right_vbox.add_child(_mode_button)

	_height_label = Label.new()
	_height_label.text = "Altura grifo (Q/E): 24"
	_height_label.add_theme_font_size_override("font_size", 11)
	right_vbox.add_child(_height_label)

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
	right_vbox.add_child(_height_slider)

	# Corte Rayos X (Y) para pintar dentro de edificios/volcanes
	_slice_label = Label.new()
	_slice_label.text = "Corte Rayos X (altura): 32 / 32"
	_slice_label.add_theme_font_size_override("font_size", 11)
	right_vbox.add_child(_slice_label)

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
	right_vbox.add_child(_slice_slider)

	right_vbox.add_child(HSeparator.new())

	# Velocidad (Cámara lenta 0.25x / 1x / 2x)
	var speed_row := HBoxContainer.new()
	speed_row.add_theme_constant_override("separation", 4)
	right_vbox.add_child(speed_row)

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

	var sim_row := HBoxContainer.new()
	sim_row.add_theme_constant_override("separation", 5)
	right_vbox.add_child(sim_row)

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

	var clear_btn := Button.new()
	clear_btn.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	clear_btn.text = "Limpiar [C]"
	clear_btn.add_theme_font_size_override("font_size", 11)
	clear_btn.focus_mode = Control.FOCUS_NONE
	clear_btn.pressed.connect(func() -> void:
		if _world != null:
			_world.clear_world(true)
	)
	sim_row.add_child(clear_btn)

	# ==========================================================================
	# Toast superior central
	# ==========================================================================
	_toast_panel = PanelContainer.new()
	_toast_panel.set_anchors_preset(Control.PRESET_CENTER_TOP)
	_toast_panel.offset_left = -190
	_toast_panel.offset_right = 190
	_toast_panel.offset_top = 16
	_toast_panel.offset_bottom = 48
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
	# Barra inferior de controles
	# ==========================================================================
	var bottom_panel := PanelContainer.new()
	bottom_panel.set_anchors_preset(Control.PRESET_CENTER_BOTTOM)
	bottom_panel.offset_left = -450
	bottom_panel.offset_right = 450
	bottom_panel.offset_top = -40
	bottom_panel.offset_bottom = -8
	bottom_panel.add_theme_stylebox_override("panel", _make_panel_style(Color(0.08, 0.10, 0.14, 0.78)))
	bottom_panel.mouse_filter = Control.MOUSE_FILTER_IGNORE
	root.add_child(bottom_panel)

	var help_label := Label.new()
	help_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	help_label.text = "Clic Izq: Pintar  •  Clic Der/WASD: Girar  •  Rueda: Zoom  •  F: Esfera/Cubo  •  L: Noche  •  F2: Reiniciar  •  Ctrl+Z: Deshacer  •  M: Grifo"
	help_label.add_theme_font_size_override("font_size", 11)
	help_label.add_theme_color_override("font_color", Color(0.82, 0.87, 0.95, 0.92))
	help_label.mouse_filter = Control.MOUSE_FILTER_IGNORE
	bottom_panel.add_child(help_label)

	_build_creations_modal(root)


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
	modal.custom_minimum_size = Vector2(650, 560)
	modal.add_theme_stylebox_override(
		"panel",
		_make_panel_style(Color(0.10, 0.12, 0.18, 0.98), Color(0.42, 0.62, 0.92, 0.85))
	)
	center.add_child(modal)

	var vbox := VBoxContainer.new()
	vbox.add_theme_constant_override("separation", 9)
	modal.add_child(vbox)

	var header := HBoxContainer.new()
	vbox.add_child(header)

	var mtitle := Label.new()
	mtitle.text = "Gestor de Creaciones — xtoxicojr powder project"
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
	_save_name_input.placeholder_text = "Nombre de tu creación (ej: Mi volcán gigante)"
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
		_make_accent_button_style(Color(0.15, 0.50, 0.30, 0.95), Color(0.35, 0.85, 0.55, 1.0))
	)
	save_btn.pressed.connect(_on_save_pressed)
	save_row.add_child(save_btn)

	vbox.add_child(HSeparator.new())

	# Plantillas
	var new_lbl := Label.new()
	new_lbl.text = "Crear nuevo (Plantillas listas para jugar)"
	new_lbl.add_theme_font_size_override("font_size", 13)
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

	# Cabecera de galería guardada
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
	scroll.custom_minimum_size = Vector2(0, 220)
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

	# Combinar servidor + local (sin duplicar por id; prioridad servidor)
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
		meta_lbl.text = "%d vóxeles  •  %s" % [int(item.get("voxel_count", 0)), str(item.get("updated_at", ""))]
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


func _on_stats_changed(count: int) -> void:
	_voxel_count = count


func _on_project_changed(project_name: String, status_message: String) -> void:
	if _project_label != null:
		_project_label.text = "Escena: %s" % project_name
	if not status_message.is_empty():
		_show_toast(status_message)


func _on_element_changed(element_id: int) -> void:
	for id in _element_buttons:
		var btn: Button = _element_buttons[id]
		if id == element_id:
			var active_style := StyleBoxFlat.new()
			active_style.bg_color = Color(0.22, 0.34, 0.54, 0.95)
			active_style.border_color = Color(0.98, 0.84, 0.42, 1.0)
			active_style.set_border_width_all(2)
			active_style.set_corner_radius_all(6)
			btn.add_theme_stylebox_override("normal", active_style)
			btn.add_theme_stylebox_override("hover", active_style)
		else:
			btn.remove_theme_stylebox_override("normal")
			btn.remove_theme_stylebox_override("hover")


func _on_brush_size_changed(radius: int) -> void:
	if _brush_slider != null and int(_brush_slider.value) != radius:
		_brush_slider.set_value_no_signal(radius)
	if _brush_label != null:
		_brush_label.text = "Tamaño pincel: %d ([ / ])" % (radius + 1)


func _on_brush_shape_changed(shape: int) -> void:
	if _shape_button != null:
		_shape_button.text = "Pincel: Cubo [F]" if shape == VoxelWorld.BRUSH_CUBE else "Pincel: Esfera [F]"


func _on_paused_changed(paused: bool) -> void:
	if _pause_button != null:
		_pause_button.text = "Seguir [Esp]" if paused else "Pausar [Esp]"


func _on_sim_speed_changed(speed: float) -> void:
	for spd in _speed_buttons:
		var btn: Button = _speed_buttons[spd]
		if is_equal_approx(float(spd), speed):
			btn.add_theme_stylebox_override(
				"normal",
				_make_accent_button_style(Color(0.22, 0.38, 0.62, 0.95), Color(0.98, 0.84, 0.42, 1.0))
			)
		else:
			btn.remove_theme_stylebox_override("normal")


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
	if _slice_label != null:
		_slice_label.text = "Corte Rayos X (altura): %d / 32" % slice


func _on_night_mode_changed(is_night: bool) -> void:
	if _night_button != null:
		_night_button.text = "Modo: Noche [L]" if is_night else "Modo: Día [L]"


func _on_sound_enabled_changed(enabled: bool) -> void:
	if _sound_button != null:
		_sound_button.text = "Sonido: ON" if enabled else "Sonido: OFF"
