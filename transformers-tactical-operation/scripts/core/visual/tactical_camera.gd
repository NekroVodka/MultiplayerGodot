# TacticalCamera.gd
# Cámara táctica al estilo XCOM: vista general con rotación y zoom.
#
# Estado: v0.1 — placeholder para pruebas visuales.

class_name TacticalCamera
extends Camera3D

@export var zoom_speed: float = 2.0
@export var rotation_speed: float = 1.5
@export var min_distance: float = 5.0
@export var max_distance: float = 25.0
@export var min_angle: float = 15.0
@export var max_angle: float = 80.0

var distance: float = 14.0
var angle_h: float = 0.0  # Rotación horizontal (yaw)
var angle_v: float = 40.0  # Rotación vertical (pitch)

func _ready() -> void:
	distance = position.distance_to(Vector3.ZERO)
	angle_v = rotation_degrees.x
	angle_h = rotation_degrees.y
	_update_camera()

func _input(event: InputEvent) -> void:
	# Clic derecho para rotar la cámara
	if event is InputEventMouseButton:
		if event.button_index == MOUSE_BUTTON_RIGHT and event.pressed:
			Input.set_mouse_mode(Input.MOUSE_MODE_CAPTURED)
		elif event.button_index == MOUSE_BUTTON_RIGHT and not event.pressed:
			Input.set_mouse_mode(Input.MOUSE_MODE_VISIBLE)

	# Rotación con el mouse mientras se arrastra con clic derecho
	if event is InputEventMouseMotion and Input.get_mouse_mode() == Input.MOUSE_MODE_CAPTURED:
		angle_h -= event.relative.x * rotation_speed * 0.1
		angle_v -= event.relative.y * rotation_speed * 0.1
		angle_v = clamp(angle_v, min_angle, max_angle)
		_update_camera()

	# Zoom con la rueda del mouse
	if event is InputEventMouseButton:
		if event.button_index == MOUSE_BUTTON_WHEEL_UP:
			distance -= zoom_speed
		elif event.button_index == MOUSE_BUTTON_WHEEL_DOWN:
			distance += zoom_speed
		distance = clamp(distance, min_distance, max_distance)
		_update_camera()

func _update_camera() -> void:
	var rad_h := deg_to_rad(angle_h)
	var rad_v := deg_to_rad(angle_v)

	var x := distance * sin(rad_h) * sin(rad_v)
	var y := distance * cos(rad_v)
	var z := distance * cos(rad_h) * sin(rad_v)

	position = Vector3(x, y, z)
	look_at(Vector3.ZERO, Vector3(0, 1, 0))
