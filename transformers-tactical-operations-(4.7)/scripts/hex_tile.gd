class_name HexTile
extends Area3D

signal clicked(axial_q: int, axial_r: int)
signal hovered(axial_q: int, axial_r: int)
signal unhovered(axial_q: int, axial_r: int)

# Tipos de terreno (debe coincidir con Movement.TerrainType)
enum TerrainType { PLAIN, WATER, IMPASSABLE, ELEVATION_1, ELEVATION_2 }

@export var axial_q: int = 0
@export var axial_r: int = 0
@export var terrain_type: TerrainType = TerrainType.PLAIN
@export var elevation: int = 0

# Colores por tipo de terreno (modulable del mesh)
var terrain_colors: Dictionary = {
	TerrainType.PLAIN: Color(0.85, 0.85, 0.85, 1.0),
	TerrainType.WATER: Color(0.3, 0.6, 0.9, 1.0),
	TerrainType.IMPASSABLE: Color(0.4, 0.4, 0.4, 1.0),
	TerrainType.ELEVATION_1: Color(0.6, 0.5, 0.3, 1.0),
	TerrainType.ELEVATION_2: Color(0.4, 0.35, 0.2, 1.0)
}

func _ready() -> void:
	input_event.connect(_on_input_event)
	input_event.connect(_on_input_event_hover)
	_apply_terrain_color()

func _on_input_event(camera: Camera3D, event: InputEvent, position: Vector3, normal: Vector3, shape_idx: int) -> void:
	if event is InputEventMouseButton and event.button_index == MOUSE_BUTTON_LEFT and event.pressed:
		clicked.emit(axial_q, axial_r)

func _on_input_event_hover(camera: Camera3D, event: InputEvent, position: Vector3, normal: Vector3, shape_idx: int) -> void:
	if event is InputEventMouseMotion:
		hovered.emit(axial_q, axial_r)

func _apply_terrain_color() -> void:
	var mesh := get_node("MeshInstance3D")
	if mesh:
		mesh.modulate = terrain_colors[terrain_type] if terrain_colors.has(terrain_type) else Color(1, 1, 1, 1)

func set_highlight(enabled: bool, color: Color = Color(1, 1, 1, 1)) -> void:
	var mesh := get_node("MeshInstance3D")
	if mesh:
		var base_color: Color = terrain_colors[terrain_type] if terrain_colors.has(terrain_type) else Color(1, 1, 1, 1)
		mesh.modulate = color if enabled else base_color

func is_passable() -> bool:
	return terrain_type != TerrainType.IMPASSABLE

func get_movement_penalty() -> int:
	# Penalidad por terreno según reglas (Q&A A.127)
	match terrain_type:
		TerrainType.WATER:
			return 1  # -1 hex de movimiento iniciado en agua
		TerrainType.ELEVATION_1:
			return 1  # +1 coste al ascender un nivel
		TerrainType.ELEVATION_2:
			return 2  # +2 coste al ascender dos niveles
		_:
			return 0