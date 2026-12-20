class_name CameraRig
extends Node3D

## Cámara orbital + Modo Volar por Dentro (Primera Persona [Tab]) con sacudida y gestos táctiles.

signal camera_mode_changed(mode: int)

const CAM_ORBIT: int = 0
const CAM_FLY: int = 1

@export var world_path: NodePath = ^"../VoxelWorld"
@export var default_yaw: float = -0.65
@export var default_pitch: float = -0.52
@export var default_distance: float = 52.0
@export var min_distance: float = 16.0
@export var max_distance: float = 150.0
@export var mouse_sensitivity: float = 0.0065
@export var key_orbit_speed: float = 1.6
@export var fly_speed: float = 18.0


func set_sensitivity_scale(scale: float) -> void:
	var s: float = clampf(scale, 0.3, 2.5)
	mouse_sensitivity = 0.0065 * s
	key_orbit_speed = 1.6 * s

var camera_mode: int = CAM_ORBIT
var _yaw: float = -0.65
var _pitch: float = -0.52
var _distance: float = 52.0
var _target: Vector3 = Vector3(16.0, 14.0, 16.0)
var _fly_pos: Vector3 = Vector3(16.0, 10.0, 26.0)
var _dragging: bool = false
var _shake_amount: float = 0.0

var _touches: Dictionary = {}
var _prev_pinch_dist: float = 0.0
var _prev_mid: Vector2 = Vector2.ZERO

@onready var _camera: Camera3D = $Camera3D


func _ready() -> void:
	var world: Node = get_node_or_null(world_path)
	if world != null:
		if world.has_method("get_world_center"):
			_target = world.get_world_center()
		if world.has_signal("explosion_happened"):
			world.explosion_happened.connect(_on_explosion_happened)
		if world.has_signal("world_resized"):
			world.world_resized.connect(_on_world_resized)
	reset_camera()


func toggle_camera_mode() -> void:
	set_camera_mode(CAM_FLY if camera_mode == CAM_ORBIT else CAM_ORBIT)


func set_camera_mode(mode: int) -> void:
	if mode == camera_mode:
		return
	if mode == CAM_FLY and _camera != null:
		# Empieza volando desde la posición actual de la cámara, acercándose suavemente a la caja
		var world: Node = get_node_or_null(world_path)
		var center: Vector3 = world.get_world_center() if (world != null and world.has_method("get_world_center")) else _target
		_fly_pos = center + Vector3(0.0, 4.0, _distance * 0.42)
		_yaw = 0.0
		_pitch = -0.18
	camera_mode = mode
	_apply_transform()
	camera_mode_changed.emit(camera_mode)


func _on_world_resized(_sx: int, _sy: int, _sz: int) -> void:
	var world: Node = get_node_or_null(world_path)
	if world != null:
		if world.has_method("get_world_center"):
			_target = world.get_world_center()
		if world.has_method("get_recommended_camera_distance"):
			default_distance = world.get_recommended_camera_distance()
			max_distance = maxf(150.0, default_distance * 2.2)
			_distance = default_distance
		_apply_transform()


func _on_explosion_happened(intensity: float) -> void:
	_shake_amount = minf(_shake_amount + intensity * 0.9, 1.8)


func reset_camera() -> void:
	camera_mode = CAM_ORBIT
	_yaw = default_yaw
	_pitch = default_pitch
	_distance = default_distance
	_apply_transform()
	camera_mode_changed.emit(camera_mode)


func _is_typing_in_ui() -> bool:
	var focused: Control = get_viewport().gui_get_focus_owner()
	return focused is LineEdit or focused is TextEdit


func _sync_touch_block() -> void:
	var world: VoxelWorld = get_node_or_null(world_path) as VoxelWorld
	if world != null:
		world.touch_block_paint = _touches.size() >= 2


func _process(delta: float) -> void:
	var changed: bool = false

	if not _is_typing_in_ui():
		if camera_mode == CAM_FLY:
			var move := Vector3.ZERO
			if Input.is_key_pressed(KEY_W) or Input.is_key_pressed(KEY_UP): move.z -= 1.0
			if Input.is_key_pressed(KEY_S) or Input.is_key_pressed(KEY_DOWN): move.z += 1.0
			if Input.is_key_pressed(KEY_A) or Input.is_key_pressed(KEY_LEFT): move.x -= 1.0
			if Input.is_key_pressed(KEY_D) or Input.is_key_pressed(KEY_RIGHT): move.x += 1.0
			if Input.is_key_pressed(KEY_E): move.y += 1.0
			if Input.is_key_pressed(KEY_Q): move.y -= 1.0
			if move.length_squared() > 0.0:
				var basis := Basis.from_euler(Vector3(_pitch, _yaw, 0.0))
				var world_dir: Vector3 = (basis * Vector3(move.x, 0.0, move.z)) + Vector3(0.0, move.y, 0.0)
				_fly_pos += world_dir.normalized() * fly_speed * delta
				changed = true
		else:
			var yaw_input: float = 0.0
			var pitch_input: float = 0.0
			if Input.is_key_pressed(KEY_A) or Input.is_key_pressed(KEY_LEFT): yaw_input -= 1.0
			if Input.is_key_pressed(KEY_D) or Input.is_key_pressed(KEY_RIGHT): yaw_input += 1.0
			if Input.is_key_pressed(KEY_W) or Input.is_key_pressed(KEY_UP): pitch_input -= 1.0
			if Input.is_key_pressed(KEY_S) or Input.is_key_pressed(KEY_DOWN): pitch_input += 1.0
			if yaw_input != 0.0 or pitch_input != 0.0:
				_yaw += yaw_input * key_orbit_speed * delta
				_pitch = clampf(_pitch + pitch_input * key_orbit_speed * delta, -1.42, -0.08)
				changed = true

	if _shake_amount > 0.01:
		_shake_amount = maxf(0.0, _shake_amount - delta * 4.5)
		changed = true

	if changed:
		_apply_transform()


func _unhandled_input(event: InputEvent) -> void:
	if event is InputEventScreenTouch:
		var st: InputEventScreenTouch = event
		if st.pressed: _touches[st.index] = st.position
		else: _touches.erase(st.index)
		_sync_touch_block()
		if _touches.size() == 2:
			var pts: Array = _touches.values()
			_prev_pinch_dist = (pts[0] as Vector2).distance_to(pts[1] as Vector2)
			_prev_mid = ((pts[0] as Vector2) + (pts[1] as Vector2)) * 0.5
		return

	if event is InputEventScreenDrag:
		var sd: InputEventScreenDrag = event
		_touches[sd.index] = sd.position
		if _touches.size() == 2:
			var pts: Array = _touches.values()
			var p0: Vector2 = pts[0]; var p1: Vector2 = pts[1]
			var cur_dist: float = p0.distance_to(p1)
			var cur_mid: Vector2 = (p0 + p1) * 0.5
			if camera_mode == CAM_ORBIT and _prev_pinch_dist > 10.0 and cur_dist > 10.0:
				_distance = clampf(_distance * (_prev_pinch_dist / cur_dist), min_distance, max_distance)
			var delta_mid: Vector2 = cur_mid - _prev_mid
			_yaw -= delta_mid.x * mouse_sensitivity * 1.1
			_pitch = clampf(_pitch - delta_mid.y * mouse_sensitivity * 1.1, -1.42, 1.35 if camera_mode == CAM_FLY else -0.08)
			_prev_pinch_dist = cur_dist
			_prev_mid = cur_mid
			_apply_transform()
		return

	if event is InputEventMouseButton:
		var mb: InputEventMouseButton = event
		if mb.button_index == MOUSE_BUTTON_RIGHT or mb.button_index == MOUSE_BUTTON_MIDDLE:
			_dragging = mb.pressed
		elif mb.button_index == MOUSE_BUTTON_WHEEL_UP and mb.pressed:
			if get_viewport().gui_get_hovered_control() == null:
				if camera_mode == CAM_FLY:
					var fwd: Vector3 = Basis.from_euler(Vector3(_pitch, _yaw, 0.0)) * Vector3(0.0, 0.0, -3.5)
					_fly_pos += fwd
				else:
					_distance = clampf(_distance * 0.9, min_distance, max_distance)
				_apply_transform()
		elif mb.button_index == MOUSE_BUTTON_WHEEL_DOWN and mb.pressed:
			if get_viewport().gui_get_hovered_control() == null:
				if camera_mode == CAM_FLY:
					var back: Vector3 = Basis.from_euler(Vector3(_pitch, _yaw, 0.0)) * Vector3(0.0, 0.0, 3.5)
					_fly_pos += back
				else:
					_distance = clampf(_distance * 1.1, min_distance, max_distance)
				_apply_transform()
	elif event is InputEventMouseMotion and _dragging:
		var mm: InputEventMouseMotion = event
		_yaw -= mm.relative.x * mouse_sensitivity
		var max_p: float = 1.35 if camera_mode == CAM_FLY else -0.08
		_pitch = clampf(_pitch - mm.relative.y * mouse_sensitivity, -1.42, max_p)
		_apply_transform()
	elif event is InputEventKey and event.pressed and not event.echo:
		if not _is_typing_in_ui():
			if event.keycode == KEY_R:
				reset_camera()
			elif event.keycode == KEY_TAB:
				toggle_camera_mode()


func _apply_transform() -> void:
	var shake_offset := Vector3.ZERO
	if _shake_amount > 0.01:
		shake_offset = Vector3(
			randf_range(-_shake_amount, _shake_amount),
			randf_range(-_shake_amount, _shake_amount),
			randf_range(-_shake_amount, _shake_amount)
		)
	if camera_mode == CAM_FLY:
		position = _fly_pos + shake_offset
		rotation = Vector3(_pitch, _yaw, 0.0)
		if _camera != null:
			_camera.position = Vector3.ZERO
			_camera.rotation = Vector3.ZERO
	else:
		position = _target + shake_offset
		rotation = Vector3(_pitch, _yaw, 0.0)
		if _camera != null:
			_camera.position = Vector3(0.0, 0.0, _distance)
			_camera.rotation = Vector3.ZERO
