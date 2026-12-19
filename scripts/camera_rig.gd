class_name CameraRig
extends Node3D

## Cámara orbital suave alrededor de la pecera 3D.

@export var world_path: NodePath = ^"../VoxelWorld"
@export var default_yaw: float = -0.65
@export var default_pitch: float = -0.52
@export var default_distance: float = 52.0
@export var min_distance: float = 16.0
@export var max_distance: float = 95.0
@export var mouse_sensitivity: float = 0.0065
@export var key_orbit_speed: float = 1.6

var _yaw: float = -0.65
var _pitch: float = -0.52
var _distance: float = 52.0
var _target: Vector3 = Vector3(16.0, 14.0, 16.0)
var _dragging: bool = false

@onready var _camera: Camera3D = $Camera3D


func _ready() -> void:
	var world: Node = get_node_or_null(world_path)
	if world != null and world.has_method("get_world_center"):
		_target = world.get_world_center()
	reset_camera()


func reset_camera() -> void:
	_yaw = default_yaw
	_pitch = default_pitch
	_distance = default_distance
	_apply_transform()


func _is_typing_in_ui() -> bool:
	var focused: Control = get_viewport().gui_get_focus_owner()
	return focused is LineEdit or focused is TextEdit


func _process(delta: float) -> void:
	if _is_typing_in_ui():
		return

	var yaw_input: float = 0.0
	var pitch_input: float = 0.0

	if Input.is_key_pressed(KEY_A) or Input.is_key_pressed(KEY_LEFT):
		yaw_input -= 1.0
	if Input.is_key_pressed(KEY_D) or Input.is_key_pressed(KEY_RIGHT):
		yaw_input += 1.0
	if Input.is_key_pressed(KEY_W) or Input.is_key_pressed(KEY_UP):
		pitch_input -= 1.0
	if Input.is_key_pressed(KEY_S) or Input.is_key_pressed(KEY_DOWN):
		pitch_input += 1.0

	if yaw_input != 0.0 or pitch_input != 0.0:
		_yaw += yaw_input * key_orbit_speed * delta
		_pitch = clampf(_pitch + pitch_input * key_orbit_speed * delta, -1.42, -0.08)
		_apply_transform()


func _unhandled_input(event: InputEvent) -> void:
	if event is InputEventMouseButton:
		var mb: InputEventMouseButton = event
		if mb.button_index == MOUSE_BUTTON_RIGHT or mb.button_index == MOUSE_BUTTON_MIDDLE:
			_dragging = mb.pressed
		elif mb.button_index == MOUSE_BUTTON_WHEEL_UP and mb.pressed:
			_distance = clampf(_distance * 0.9, min_distance, max_distance)
			_apply_transform()
		elif mb.button_index == MOUSE_BUTTON_WHEEL_DOWN and mb.pressed:
			_distance = clampf(_distance * 1.1, min_distance, max_distance)
			_apply_transform()
	elif event is InputEventMouseMotion and _dragging:
		var mm: InputEventMouseMotion = event
		_yaw -= mm.relative.x * mouse_sensitivity
		_pitch = clampf(_pitch - mm.relative.y * mouse_sensitivity, -1.42, -0.08)
		_apply_transform()
	elif event is InputEventKey and event.pressed and not event.echo:
		if not _is_typing_in_ui() and event.keycode == KEY_R:
			reset_camera()


func _apply_transform() -> void:
	position = _target
	rotation = Vector3(_pitch, _yaw, 0.0)
	if _camera != null:
		_camera.position = Vector3(0.0, 0.0, _distance)
		_camera.rotation = Vector3.ZERO
