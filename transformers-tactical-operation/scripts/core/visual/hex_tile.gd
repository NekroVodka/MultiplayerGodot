# HexTile.gd
# Representa un hexagono individual del tablero 3D.
#
# Estado: v0.2 - placeholder para pruebas visuales con mapa unificado.

class_name HexTile
extends Area3D

signal clicked(axial_q: int, axial_r: int)
signal hovered(axial_q: int, axial_r: int)

@export var axial_q: int = 0
@export var axial_r: int = 0
@export var terrain_type: int = 0
@export var elevation: int = 0

var terrain_colors: Dictionary = {
	0: Color(0.85, 0.85, 0.85, 1.0),  # PLAIN - gris claro
	1: Color(0.30, 0.60, 0.90, 1.0),  # WATER - azul
	2: Color(0.40, 0.40, 0.40, 1.0),  # IMPASSABLE - gris oscuro
	3: Color(0.60, 0.50, 0.30, 1.0),  # ELEVATION_1 - tierra
	4: Color(0.40, 0.35, 0.20, 1.0),  # ELEVATION_2 - roca
}

var highlight_node: MeshInstance3D
var base_color: Color = Color(1, 1, 1, 1)

func _ready() -> void:
	var mesh_instance: MeshInstance3D = get_node_or_null("MeshInstance3D")
	if not mesh_instance:
		mesh_instance = MeshInstance3D.new()
		mesh_instance.name = "MeshInstance3D"
		add_child(mesh_instance)

	var plane_mesh: PlaneMesh = PlaneMesh.new()
	plane_mesh.size = Vector2(0.866, 1.0)

	var mat: StandardMaterial3D = StandardMaterial3D.new()
	mat.albedo_color = terrain_colors[terrain_type] if terrain_colors.has(terrain_type) else Color(1, 1, 1, 1)
	plane_mesh.material = mat

	base_color = mat.albedo_color

	mesh_instance.mesh = plane_mesh
	mesh_instance.rotation = Vector3(PI / 2, 0, 0)

	var collision: CollisionShape3D = get_node_or_null("CollisionShape3D")
	if not collision:
		collision = CollisionShape3D.new()
		collision.name = "CollisionShape3D"
		add_child(collision)
	var shape: BoxShape3D = BoxShape3D.new()
	shape.size = Vector3(0.866, 0.1, 1.0)
	collision.shape = shape

	highlight_node = get_node_or_null("Highlight")

	input_event.connect(_on_input_event)
	input_event.connect(_on_input_event_hover)

func _on_input_event(_camera: Camera3D, event: InputEvent, _position: Vector3, _normal: Vector3, _shape_idx: int) -> void:
	if event is InputEventMouseButton and event.button_index == MOUSE_BUTTON_LEFT and event.pressed:
		clicked.emit(axial_q, axial_r)

func _on_input_event_hover(_camera: Camera3D, event: InputEvent, _position: Vector3, _normal: Vector3, _shape_idx: int) -> void:
	if event is InputEventMouseMotion:
		hovered.emit(axial_q, axial_r)

func set_highlight(enabled: bool, color: Color = Color(1, 1, 1, 1)) -> void:
	if not highlight_node:
		return
	if enabled:
		var highlight_mesh: Mesh = highlight_node.get_mesh()
		if not highlight_mesh:
			highlight_mesh = PlaneMesh.new()
			highlight_mesh.size = Vector2(0.866, 1.0)
			highlight_node.mesh = highlight_mesh
		var highlight_mat: StandardMaterial3D = StandardMaterial3D.new()
		highlight_mat.albedo_color = color
		highlight_mat.flags_unshaded = true
		highlight_mesh.material = highlight_mat
		highlight_node.visible = true
	else:
		highlight_node.visible = false

func is_passable() -> bool:
	return terrain_type != 2

func get_movement_penalty() -> int:
	match terrain_type:
		1:
			return 1
		3:
			return 1
		4:
			return 2
		_:
			return 0
