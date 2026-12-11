# HexGrid.gd
# Pure hexagonal grid logic for Transformers Tactical Skirmish.
#
# This class does NOT inherit from Node and does not depend on 3D rendering
# or any scene. It can be used in headless mode for fairness testing
# (machine vs machine).
#
# Axial coordinates: Vector2i(x=q, y=r).
# Gundam Assemble rules (adaptation):
#   - Hexagonal board 9x9 (radius 4 from center).
#   - Movement hexagon to hexagon.
#   - Hexagonal distance for weapon range and line of sight.
#
# Status: v0.1 - placeholder, subject to fairness testing.

extends RefCounted

const MAP_RADIUS: int = 4
const HEX_SIZE: float = 1.0

const NEIGHBORS: Array[Vector2i] = [
	Vector2i(1, 0),
	Vector2i(1, -1),
	Vector2i(0, -1),
	Vector2i(-1, 0),
	Vector2i(-1, 1),
	Vector2i(0, 1),
]

func get_neighbors(q: int, r: int) -> Array[Vector2i]:
	var result := []
	for dir in NEIGHBORS:
		result.append(Vector2i(q + dir.x, r + dir.y))
	return result

func hex_distance(a: Vector2i, b: Vector2i) -> int:
	var dq := a.x - b.x
	var dr := a.y - b.y
	return int((abs(dq) + abs(dr) + abs(dq + dr)) / 2)

func is_valid_hex(q: int, r: int, map_radius: int = MAP_RADIUS) -> bool:
	return max(abs(q), abs(r), abs(q + r)) <= map_radius

func axial_to_world(q: int, r: int, hex_size: float = HEX_SIZE) -> Vector3:
	var x := hex_size * 1.5 * q
	var z := hex_size * sqrt(3.0) * (r + q / 2.0)
	return Vector3(x, 0.0, z)

func world_to_axial(position: Vector3, hex_size: float = HEX_SIZE) -> Vector2i:
	var q := position.x / (hex_size * 1.5)
	var r := position.z / (hex_size * sqrt(3.0)) - (q / 2.0)
	return _axial_round(Vector2(q, r))

func _axial_round(v: Vector2) -> Vector2i:
	var q := round(v.x)
	var r := round(v.y)
	var s := round(-v.x - v.y)

	var q_diff := abs(q - v.x)
	var r_diff := abs(r - v.y)
	var s_diff := abs(s - (-v.x - v.y))

	if q_diff > r_diff and q_diff > s_diff:
		q := -r - s
	elif r_diff > s_diff:
		r := -q - s
	else:
		s := -q - r

	return Vector2i(q, r)

func get_map_hexes(map_radius: int = MAP_RADIUS) -> Array[Vector2i]:
	var result := []
	for q in range(-map_radius, map_radius + 1):
		var r_min := max(-map_radius, -q - map_radius)
		var r_max := min(map_radius, -q + map_radius)
		for r in range(r_min, r_max + 1):
			result.append(Vector2i(q, r))
	return result

func are_adjacent(a: Vector2i, b: Vector2i) -> bool:
	return hex_distance(a, b) == 1

func get_hexes_in_range(origin: Vector2i, range: int, map_radius: int = MAP_RADIUS) -> Array[Vector2i]:
	var result := []
	for q in range(-map_radius, map_radius + 1):
		for r in range(-map_radius, map_radius + 1):
			var pos := Vector2i(q, r)
			if is_valid_hex(q, r, map_radius) and hex_distance(origin, pos) <= range:
				result.append(pos)
	return result
