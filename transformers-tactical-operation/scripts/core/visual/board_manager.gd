# BoardManager.gd
# Genera y gestiona el tablero hexagonal 3D visual con suelo base unificado.
#
# Estado: v0.3 - mapa hexagonal unificado con suelo base.

class_name BoardManager
extends Node3D

# Tamaño del hexagono en unidades mundiales
@export var hex_size: float = 1.0

# Carga de respaldo para hex_tile_scene
const HEX_TILE_SCENE: PackedScene = preload("res://scenes/hex_tile.tscn")

# Mapa de tiles por coordenada axial: {"q,r": HexTile node}
var tiles: Dictionary = {}

# Constantes del hex grid
const MAP_RADIUS: int = 4

# Las 6 direcciones de vecindad en coordenadas axiales (q, r).
const NEIGHBORS: Array[Vector2i] = [
	Vector2i(1, 0),
	Vector2i(1, -1),
	Vector2i(0, -1),
	Vector2i(-1, 0),
	Vector2i(-1, 1),
	Vector2i(0, 1),
]

# Tile actualmente bajo el cursor del mouse
var _hovered_tile: HexTile = null

# Nodo del suelo base (plano grande que une todo el tablero)
var base_plane: MeshInstance3D

# ----------------------------------------------------------------
# Funciones de hex grid (logica pura integrada)
# ----------------------------------------------------------------

func hex_distance(a: Vector2i, b: Vector2i) -> int:
	var dq: int = a.x - b.x
	var dr: int = a.y - b.y
	return int((abs(dq) + abs(dr) + abs(dq + dr)) / 2)

func is_valid_hex(q: int, r: int, map_radius: int = MAP_RADIUS) -> bool:
	return max(abs(q), abs(r), abs(q + r)) <= map_radius

func axial_to_world(q: int, r: int, p_hex_size: float = 1.0) -> Vector3:
	var x: float = p_hex_size * 1.5 * q
	var z: float = p_hex_size * sqrt(3.0) * (r + q / 2.0)
	return Vector3(x, 0.0, z)

func get_map_hexes(map_radius: int = MAP_RADIUS) -> Array[Vector2i]:
	var result: Array[Vector2i] = []
	for q in range(-map_radius, map_radius + 1):
		var r_min: int = max(-map_radius, -q - map_radius)
		var r_max: int = min(map_radius, -q + map_radius)
		for r in range(r_min, r_max + 1):
			result.append(Vector2i(q, r))
	return result

# ----------------------------------------------------------------
# Construccion del tablero
# ----------------------------------------------------------------

func _ready() -> void:
	_create_base_plane()
	_build_board()

func _create_base_plane() -> void:
	# Crear un plano grande que sirve como suelo base del tablero
	base_plane = MeshInstance3D.new()
	base_plane.name = "BasePlane"
	
	var plane_mesh: PlaneMesh = PlaneMesh.new()
	# El plano cubre todo el tablero hexagonal (radio 4, aprox 9 hexes de ancho)
	var board_width: float = hex_size * 1.5 * (MAP_RADIUS * 2 + 2)
	var board_depth: float = hex_size * sqrt(3.0) * (MAP_RADIUS * 2 + 2)
	plane_mesh.size = Vector2(board_width, board_depth)
	
	var base_mat: StandardMaterial3D = StandardMaterial3D.new()
	base_mat.albedo_color = Color(0.3, 0.3, 0.35, 1.0)  # Gris oscuro para el suelo
	plane_mesh.material = base_mat
	
	base_plane.mesh = plane_mesh
	base_plane.rotation = Vector3(PI / 2, 0, 0)  # Acostar en plano XZ
	base_plane.position = Vector3(0, -0.05, 0)  # Ligeramente por debajo de los hexes
	add_child(base_plane)

func _build_board() -> void:
	var hexes: Array[Vector2i] = get_map_hexes()
	for h in hexes:
		var tile: HexTile = HEX_TILE_SCENE.instantiate() as HexTile
		tile.name = "Hex_%d,%d" % [h.x, h.y]
		tile.axial_q = h.x
		tile.axial_r = h.y
		tile.terrain_type = 0
		tile.elevation = 0
		tile.position = axial_to_world(h.x, h.y, hex_size)
		tile.clicked.connect(_on_hex_clicked)
		tile.hovered.connect(_on_hex_hovered)
		add_child(tile)
		tiles["%d,%d" % [h.x, h.y]] = tile

# ----------------------------------------------------------------
# Consultas y utilidades
# ----------------------------------------------------------------

func get_tile_at(q: int, r: int) -> HexTile:
	return tiles["%d,%d" % [q, r]] if tiles.has("%d,%d" % [q, r]) else null

func get_all_tiles() -> Array[HexTile]:
	return tiles.values()

func highlight_tile(q: int, r: int, enabled: bool, color: Color = Color(1, 1, 1, 1)) -> void:
	var tile: HexTile = get_tile_at(q, r)
	if tile:
		tile.set_highlight(enabled, color)

func clear_highlights() -> void:
	for tile in tiles.values():
		tile.set_highlight(false)

# ----------------------------------------------------------------
# Senales de interaccion con hexagonos
# ----------------------------------------------------------------

func _on_hex_clicked(_q: int, _r: int) -> void:
	pass

func _on_hex_hovered(q: int, r: int) -> void:
	var tile: HexTile = get_tile_at(q, r)
	if tile and tile != _hovered_tile:
		if _hovered_tile:
			_hovered_tile.set_highlight(false)
		_hovered_tile = tile
		tile.set_highlight(true, Color(1, 1, 0, 0.2))

func _on_hex_unhovered(q: int, r: int) -> void:
	var tile: HexTile = get_tile_at(q, r)
	if tile and tile == _hovered_tile:
		tile.set_highlight(false)
		_hovered_tile = null
