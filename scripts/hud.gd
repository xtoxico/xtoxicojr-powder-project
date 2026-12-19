extends CanvasLayer

## Interfaz HUD amigable en español para "xtoxicojr powder project".

@export var world_path: NodePath = ^"../VoxelWorld"

var _world: VoxelWorld
var _element_buttons: Dictionary = {}
var _stats_label: Label
var _brush_label: Label
var _brush_slider: HSlider
var _mode_button: Button
var _height_label: Label
var _height_slider: HSlider
var _pause_button: Button
var _voxel_count: int = 0


func _ready() -> void:
	_world = get_node_or_null(world_path) as VoxelWorld
	_build_ui()

	if _world != null:
		_world.stats_changed.connect(_on_stats_changed)
		_world.element_changed.connect(_on_element_changed)
		_world.brush_size_changed.connect(_on_brush_size_changed)
		_world.paused_changed.connect(_on_paused_changed)
		_world.paint_mode_changed.connect(_on_paint_mode_changed)
		_world.drop_height_changed.connect(_on_drop_height_changed)

		_on_element_changed(_world.current_element)
		_on_brush_size_changed(_world.brush_radius)
		_on_paused_changed(_world.is_paused)
		_on_paint_mode_changed(_world.paint_mode)
		_on_drop_height_changed(_world.drop_height)


func _process(_delta: float) -> void:
	if _stats_label != null:
		_stats_label.text = "Vóxeles: %d  |  FPS: %d" % [_voxel_count, Engine.get_frames_per_second()]


func _make_panel_style(bg: Color = Color(0.09, 0.11, 0.16, 0.86), border: Color = Color(0.28, 0.36, 0.52, 0.55)) -> StyleBoxFlat:
	var sb := StyleBoxFlat.new()
	sb.bg_color = bg
	sb.border_color = border
	sb.set_border_width_all(1)
	sb.set_corner_radius_all(10)
	sb.content_margin_left = 12
	sb.content_margin_right = 12
	sb.content_margin_top = 10
	sb.content_margin_bottom = 10
	return sb


func _build_ui() -> void:
	var root := Control.new()
	root.name = "Root"
	root.set_anchors_preset(Control.PRESET_FULL_RECT)
	root.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(root)

	# --- Panel superior izquierdo: Título y paleta de elementos ---
	var left_panel := PanelContainer.new()
	left_panel.position = Vector2(16, 16)
	left_panel.add_theme_stylebox_override("panel", _make_panel_style())
	left_panel.mouse_filter = Control.MOUSE_FILTER_STOP
	root.add_child(left_panel)

	var left_vbox := VBoxContainer.new()
	left_vbox.add_theme_constant_override("separation", 8)
	left_panel.add_child(left_vbox)

	var title := Label.new()
	title.text = "xtoxicojr powder project"
	title.add_theme_font_size_override("font_size", 18)
	title.add_theme_color_override("font_color", Color(0.98, 0.84, 0.42, 1.0))
	left_vbox.add_child(title)

	_stats_label = Label.new()
	_stats_label.text = "Vóxeles: 0  |  FPS: 60"
	_stats_label.add_theme_font_size_override("font_size", 12)
	_stats_label.add_theme_color_override("font_color", Color(0.75, 0.82, 0.94, 1.0))
	left_vbox.add_child(_stats_label)

	var sep := HSeparator.new()
	left_vbox.add_child(sep)

	var palette_title := Label.new()
	palette_title.text = "Elementos"
	palette_title.add_theme_font_size_override("font_size", 13)
	palette_title.add_theme_color_override("font_color", Color(0.85, 0.89, 0.96, 1.0))
	left_vbox.add_child(palette_title)

	for elem_id in Elements.PALETTE_ORDER:
		var info: Dictionary = Elements.DATA[elem_id]
		var btn := Button.new()
		btn.custom_minimum_size = Vector2(175, 34)
		btn.alignment = HORIZONTAL_ALIGNMENT_LEFT
		btn.text = "    [%s] %s" % [info["key"], info["name"]]
		btn.focus_mode = Control.FOCUS_NONE
		btn.pressed.connect(func() -> void:
			if _world != null:
				_world.set_element(elem_id)
		)

		var swatch := ColorRect.new()
		swatch.color = info["color"]
		swatch.position = Vector2(8, 8)
		swatch.size = Vector2(18, 18)
		swatch.mouse_filter = Control.MOUSE_FILTER_IGNORE
		btn.add_child(swatch)

		left_vbox.add_child(btn)
		_element_buttons[elem_id] = btn

	# --- Panel superior derecho: Herramientas y simulación ---
	var right_panel := PanelContainer.new()
	right_panel.set_anchors_preset(Control.PRESET_TOP_RIGHT)
	right_panel.offset_left = -256
	right_panel.offset_top = 16
	right_panel.offset_right = -16
	right_panel.offset_bottom = 260
	right_panel.add_theme_stylebox_override("panel", _make_panel_style())
	right_panel.mouse_filter = Control.MOUSE_FILTER_STOP
	root.add_child(right_panel)

	var right_vbox := VBoxContainer.new()
	right_vbox.add_theme_constant_override("separation", 8)
	right_panel.add_child(right_vbox)

	var tools_title := Label.new()
	tools_title.text = "Herramientas"
	tools_title.add_theme_font_size_override("font_size", 14)
	tools_title.add_theme_color_override("font_color", Color(0.85, 0.89, 0.96, 1.0))
	right_vbox.add_child(tools_title)

	_brush_label = Label.new()
	_brush_label.text = "Pincel: 2 ([ / ])"
	_brush_label.add_theme_font_size_override("font_size", 12)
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
	_mode_button.focus_mode = Control.FOCUS_NONE
	_mode_button.pressed.connect(func() -> void:
		if _world != null:
			_world.toggle_paint_mode()
	)
	right_vbox.add_child(_mode_button)

	_height_label = Label.new()
	_height_label.text = "Altura grifo (Q/E): 24"
	_height_label.add_theme_font_size_override("font_size", 12)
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

	var sep2 := HSeparator.new()
	right_vbox.add_child(sep2)

	var btn_row := HBoxContainer.new()
	btn_row.add_theme_constant_override("separation", 8)
	right_vbox.add_child(btn_row)

	_pause_button = Button.new()
	_pause_button.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_pause_button.text = "Pausar [Esp]"
	_pause_button.focus_mode = Control.FOCUS_NONE
	_pause_button.pressed.connect(func() -> void:
		if _world != null:
			_world.toggle_pause()
	)
	btn_row.add_child(_pause_button)

	var clear_btn := Button.new()
	clear_btn.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	clear_btn.text = "Limpiar [C]"
	clear_btn.focus_mode = Control.FOCUS_NONE
	clear_btn.pressed.connect(func() -> void:
		if _world != null:
			_world.clear_world()
	)
	btn_row.add_child(clear_btn)

	# --- Barra inferior de controles ---
	var bottom_panel := PanelContainer.new()
	bottom_panel.set_anchors_preset(Control.PRESET_CENTER_BOTTOM)
	bottom_panel.offset_left = -390
	bottom_panel.offset_right = 390
	bottom_panel.offset_top = -46
	bottom_panel.offset_bottom = -12
	bottom_panel.add_theme_stylebox_override("panel", _make_panel_style(Color(0.08, 0.10, 0.14, 0.78)))
	bottom_panel.mouse_filter = Control.MOUSE_FILTER_IGNORE
	root.add_child(bottom_panel)

	var help_label := Label.new()
	help_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	help_label.text = "Clic Izq: Pintar  •  Clic Der / WASD: Girar cámara  •  Rueda: Zoom  •  1-6 / 0: Elementos  •  M: Grifo  •  R: Centrar"
	help_label.add_theme_font_size_override("font_size", 12)
	help_label.add_theme_color_override("font_color", Color(0.82, 0.87, 0.95, 0.92))
	help_label.mouse_filter = Control.MOUSE_FILTER_IGNORE
	bottom_panel.add_child(help_label)


func _on_stats_changed(count: int) -> void:
	_voxel_count = count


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


func _on_paused_changed(paused: bool) -> void:
	if _pause_button != null:
		_pause_button.text = "Seguir [Esp]" if paused else "Pausar [Esp]"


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
