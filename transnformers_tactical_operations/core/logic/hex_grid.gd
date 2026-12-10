# HexGrid.gd
# Lógica pura de cuadrícula hexagonal para Transformers Tactical Skirmish.
#
# Esta clase NO hereda de Node y no depende del render 3D ni de ninguna escena.
# Puede usarse en modo headless para pruebas de fairness (máquina vs máquina).
#
# Coordenadas axiales: Vector2i(x=q, y=r).
# Reglas de Gundam Assemble (adaptación):
#   - Tablero hexagonal 9×9 (radio 4 desde el centro).
#   - Movimiento hexágono a hexágono.
#   - Distancia hexagonal para alcance y línea de visión.
#
# Estado: v0.1 — placeholder, sujeto a pruebas de fairness.

class_name HexGrid
extends RefCounted

# Radio del mapa hexagonal (un radio de 4 da un tablero de 9×9 hexágonos).
const MAP_RADIUS: int = 4

# Tamaño de un hexágono en unidades mundiales (para conversión a 3D posterior).
const HEX_SIZE: float = 1.0

# Las 6 direcciones de vecindad en coordenadas axiales (q, r).
# Orden: Este, Noreste, Noroeste, Oeste, Suroeste, Sureste.
const NEIGHBORS: Array[Vector2i] = [
	Vector2i(1, 0),   # Este
	Vector2i(1, -1),  # Noreste
	Vector2i(0, -1),  # Noroeste
	Vector2i(-1, 0),  # Oeste
	Vector2i(-1, 1),  # Suroeste
	Vector2i(0, 1)    # Sureste
]

# Devuelve las 6 coordenadas vecinas de un hexágono dado.
func get_neighbors(q: int, r: int) -> Array[Vector2i]:
	var result := []
	for dir in NEIGHBORS:
		result.append(Vector2i(q + dir.x, r + dir.y))
	return result

# Calcula la distancia hexagonal entre dos coordenadas axiales.
# Esta distancia se usa para alcance de armas y movimiento.
func hex_distance(a: Vector2i, b: Vector2i) -> int:
	var dq := a.x - b.x
	var dr := a.y - b.y
	return int((abs(dq) + abs(dr) + abs(dq + dr)) / 2)

# Devuelve true si la coordenada (q, r) está dentro del mapa hexagonal
# de radio MAP_RADIUS (por defecto 4, es decir, 9×9 hexágonos).
func is_valid_hex(q: int, r: int, map_radius: int = MAP_RADIUS) -> bool:
	return max(abs(q), abs(r), abs(q + r)) <= map_radius

# Convierte coordenadas axiales (q, r) a una posición mundial 3D (Vector3 en plano XZ).
# Usado por el cliente visual para colocar modelos en el tablero.
func axial_to_world(q: int, r: int, hex_size: float = HEX_SIZE) -> Vector3:
	var x := hex_size * 1.5 * q
	var z := hex_size * sqrt(3.0) * (r + q / 2.0)
	return Vector3(x, 0.0, z)

# Convierte una posición mundial 3D a coordenadas axiales (q, r).
# Usado para detectar en qué hexágono hizo clic el jugador.
func world_to_axial(position: Vector3, hex_size: float = HEX_SIZE) -> Vector2i:
	var q := position.x / (hex_size * 1.5)
	var r := position.z / (hex_size * sqrt(3.0)) - (q / 2.0)
	return _axial_round(Vector2(q, r))

# Redondea coordenadas fraccionales axiales a la coordenada entera más cercana.
# Algoritmo estándar de redondeo de coordenadas axiales.
func _axial_round(v: Vector2) -> Vector2i:
	var q: int = round(v.x)
	var r: int = round(v.y)
	var s: int = round(-v.x - v.y)

	var q_diff: float = abs(q - v.x)
	var r_diff: float = abs(r - v.y)
	var s_diff: float = abs(s - (-v.x - v.y))

	if q_diff > r_diff and q_diff > s_diff:
		q = -r - s
	elif r_diff > s_diff:
		r = -q - s
	else:
		s = -q - r

	return Vector2i(q, r)

# Devuelve todas las coordenadas hexagonales válidas dentro del mapa.
# Útil para inicializar el tablero y para simulaciones headless.
func get_map_hexes(map_radius: int = MAP_RADIUS) -> Array[Vector2i]:
	var result := []
	for q in range(-map_radius, map_radius + 1):
		var r_min: int = max(-map_radius, -q - map_radius)
		var r_max: int = min(map_radius, -q + map_radius)
		for r in range(r_min, r_max + 1):
			result.append(Vector2i(q, r))
	return result

# Devuelve true si dos hexágonos son adyacentes (distancia = 1).
func are_adjacent(a: Vector2i, b: Vector2i) -> bool:
	return hex_distance(a, b) == 1

# Devuelve todos los hexágonos dentro de un rango dado desde un origen.
# Útil para calcular áreas de ataque y movimiento disponible.
func get_hexes_in_range(origin: Vector2i, range: int, map_radius: int = MAP_RADIUS) -> Array[Vector2i]:
	var result := []
	for q in range(-map_radius, map_radius + 1):
		for r in range(-map_radius, map_radius + 1):
			var pos := Vector2i(q, r)
			if is_valid_hex(q, r, map_radius) and hex_distance(origin, pos) <= range:
				result.append(pos)
	return result