# Movement.gd
# Reglas de movimiento para Transformers Tactical Skirmish.
#
# Implementa las reglas reales de Gundam Assemble:
#   - Advance: hasta 3 hexes base (modificable por Speed)
#   - Dash: 2 TL, hasta 2 hexes (Speed NO afecta Dash)
#   - Engagement: -1 hex de movimiento si está adyacente a enemigo en misma elevación;
#                 unidad Engaged debe atacar al menos a un enemigo Engaged
#   - Elevación: +1 coste al ascender por nivel; descender sin coste
#   - No puede atravesar hexes ocupados por enemigos
#   - No puede terminar en un hex ocupado
#
# Esta clase NO hereda de Node y no depende del render 3D.
#
# Estado: v0.1 — placeholder, sujeto a pruebas de fairness.

class_name Movement
extends RefCounted

# Coste base de Advance
const ADVANCE_BASE_HEXES: int = 3
# Coste base de Dash (en TL)
const DASH_TL_COST: int = 2
# Distancia de Dash (en hexes)
const DASH_HEXES: int = 2
# Penalidad de Engagement en movimiento
const ENGAGED_MOVEMENT_PENALTY: int = 1

# Tipos de terreno (debe coincidir con HexTile.TerrainType)
const TERRAIN_PLAIN: int = 0
const TERRAIN_WATER: int = 1
const TERRAIN_IMPASSABLE: int = 2
const TERRAIN_ELEVATION_1: int = 3
const TERRAIN_ELEVATION_2: int = 4
const TERRAIN_DEBRIS: int = 5

# ----------------------------------------------------------------
# Estructura de resultado de movimiento
# ----------------------------------------------------------------

# Resultado de validación de movimiento
# path: lista de coordenadas axiales desde origen hasta destino
# cost_hexes: coste total en hexes (incluye penalidades)
# valid: true si el movimiento es válido
var movement_result_template: Dictionary = {
	"valid": false,
	"path": [],
	"cost_hexes": 0,
	"reason": ""
}

# ----------------------------------------------------------------
# Validación de Advance
# ----------------------------------------------------------------

# Valida si una unidad puede moverse de origin a target mediante Advance.
# Parámetros:
#   origin: coordenada axial actual (q, r)
#   target: coordenada axial destino (q, r)
#   unit_movement: distancia de Advance de la unidad (base 3, +Speed bonuses)
#   occupied_hexes: Array de coordenadas ocupadas por otras unidades (no puede pasar ni terminar ahí)
#   enemy_hexes: Array de coordenadas de enemigos (para Engagement)
#   elevation_map: Diccionario { "q,r": nivel_elevacion } para calcular coste de ascenso
#   terrain_map: Diccionario { "q,r": tipo_terreno } para penalidades de terreno (agua, escombros, impasable)
#   unit_elevation: nivel de elevación actual de la unidad
#
# Retorna un diccionario con valid, path, cost_hexes, reason.
func validate_advance(
	origin: Vector2i,
	target: Vector2i,
	unit_movement: int,
	occupied_hexes: Array[Vector2i],
	enemy_hexes: Array[Vector2i],
	elevation_map: Dictionary,
	terrain_map: Dictionary,
	unit_elevation: int
) -> Dictionary:
	var result := movement_result_template.duplicate()

	# 1. Target debe ser un hex válido del mapa
	var hex_grid := HexGrid.new()
	if not hex_grid.is_valid_hex(target.x, target.y):
		result["reason"] = "Target fuera del mapa"
		return result

	# 2. No puede terminar en un hex ocupado (por aliado o enemigo)
	if occupied_hexes.has(target):
		result["reason"] = "Hex destino ocupado"
		return result

	# 3. No puede terminar en terreno impasable
	var target_terrain := terrain_map.has(_hash(target)) ? terrain_map[_hash(target)] : TERRAIN_PLAIN
	if target_terrain == TERRAIN_IMPASSABLE:
		result["reason"] = "No se puede terminar en terreno impasable"
		return result

	# 4. Calcular distancia hexagonal
	var distance := hex_grid.hex_distance(origin, target)

	# 5. Distancia no puede exceder el movimiento disponible
	if distance > unit_movement:
		result["reason"] = "Distancia excede movimiento disponible (%d > %d)" % [distance, unit_movement]
		return result

	# 6. Calcular path hexágono a hexágono y verificar costo con elevación y Engagement
	var path := _calculate_path(origin, target, hex_grid)
	if path.is_empty():
		result["reason"] = "No se pudo calcular ruta"
		return result

	# Verificar que ningún hex intermedio sea impasable
	for i in range(1, path.size() - 1):
		var mid_pos := path[i]
		var mid_terrain := terrain_map.has(_hash(mid_pos)) ? terrain_map[_hash(mid_pos)] : TERRAIN_PLAIN
		if mid_terrain == TERRAIN_IMPASSABLE:
			result["reason"] = "No se puede atravesar terreno impasable en %d,%d" % [mid_pos.x, mid_pos.y]
			return result

	# Verificar Engagement en el hex de origen (afecta al movimiento iniciado)
	var is_engaged := _is_engaged(origin, enemy_hexes, elevation_map, unit_elevation)
	var movement_penalty := 0
	if is_engaged:
		movement_penalty = ENGAGED_MOVEMENT_PENALTY

	# Calcular coste total en hexes considerando elevación, Engagement y terreno
	var total_cost := 0
	var current_pos := origin
	var current_elevation := unit_elevation

	# Penalidad por iniciar movimiento en agua o escombros (-1 hex de movimiento)
	var origin_terrain := terrain_map.has(_hash(origin)) ? terrain_map[_hash(origin)] : TERRAIN_PLAIN
	if origin_terrain == TERRAIN_WATER or origin_terrain == TERRAIN_DEBRIS:
		total_cost += 1  # pierde un hexágono de movimiento

	for i in range(1, path.size()):
		var next_pos := path[i]
		# Verificar que el hex intermedio no esté ocupado por enemigo (no se puede atravesar)
		if occupied_hexes.has(next_pos):
			result["reason"] = "Ruta bloqueada por unidad en %d,%d" % [next_pos.x, next_pos.y]
			return result

		# Calcular coste de elevación para este paso
		var step_cost := 1  # coste base de 1 hex
		var next_elevation := elevation_map.has(_hash(next_pos)) ? elevation_map[_hash(next_pos)] : 0
		if next_elevation > current_elevation:
			step_cost += (next_elevation - current_elevation)  # +1 por nivel ascendido

		# Aplicar penalidad de Engagement si el origen está Engaged (solo en el primer paso)
		if is_engaged and i == 1:
			step_cost += movement_penalty

		total_cost += step_cost
		current_pos = next_pos
		current_elevation = next_elevation

	# 7. Verificar que el coste total no exceda el movimiento disponible
	if total_cost > unit_movement:
		result["reason"] = "Coste total (%d) excede movimiento (%d)" % [total_cost, unit_movement]
		return result

	result["valid"] = true
	result["path"] = path
	result["cost_hexes"] = total_cost
	result["reason"] = ""
	return result

# ----------------------------------------------------------------
# Validación de Dash
# ----------------------------------------------------------------

# Valida si una unidad puede hacer Dash (2 TL, hasta 2 hexes).
# Speed NO afecta Dash.
func validate_dash(
	origin: Vector2i,
	target: Vector2i,
	occupied_hexes: Array[Vector2i],
	enemy_hexes: Array[Vector2i],
	elevation_map: Dictionary,
	terrain_map: Dictionary,
	unit_elevation: int
) -> Dictionary:
	var result := movement_result_template.duplicate()

	var hex_grid := HexGrid.new()
	if not hex_grid.is_valid_hex(target.x, target.y):
		result["reason"] = "Target fuera del mapa"
		return result

	if occupied_hexes.has(target):
		result["reason"] = "Hex destino ocupado"
		return result

	# No puede terminar en terreno impasable
	var target_terrain := terrain_map.has(_hash(target)) ? terrain_map[_hash(target)] : TERRAIN_PLAIN
	if target_terrain == TERRAIN_IMPASSABLE:
		result["reason"] = "No se puede terminar en terreno impasable"
		return result

	var distance := hex_grid.hex_distance(origin, target)
	if distance > DASH_HEXES:
		result["reason"] = "Dash excede %d hexes (%d > %d)" % [DASH_HEXES, distance, DASH_HEXES]
		return result

	var path := _calculate_path(origin, target, hex_grid)
	if path.is_empty():
		result["reason"] = "No se pudo calcular ruta"
		return result

	# Verificar que ningún hex intermedio sea impasable
	for i in range(1, path.size() - 1):
		var mid_pos := path[i]
		var mid_terrain := terrain_map.has(_hash(mid_pos)) ? terrain_map[_hash(mid_pos)] : TERRAIN_PLAIN
		if mid_terrain == TERRAIN_IMPASSABLE:
			result["reason"] = "No se puede atravesar terreno impasable en %d,%d" % [mid_pos.x, mid_pos.y]
			return result

	# Calcular coste con elevación
	var total_cost := 0
	var current_pos := origin
	var current_elevation := unit_elevation

	# Penalidad por iniciar Dash en agua o escombros (-1 hex de movimiento)
	var origin_terrain := terrain_map.has(_hash(origin)) ? terrain_map[_hash(origin)] : TERRAIN_PLAIN
	if origin_terrain == TERRAIN_WATER or origin_terrain == TERRAIN_DEBRIS:
		total_cost += 1

	for i in range(1, path.size()):
		var next_pos := path[i]
		if occupied_hexes.has(next_pos):
			result["reason"] = "Ruta bloqueada en %d,%d" % [next_pos.x, next_pos.y]
			return result

		var step_cost := 1
		var next_elevation := elevation_map.has(_hash(next_pos)) ? elevation_map[_hash(next_pos)] : 0
		if next_elevation > current_elevation:
			step_cost += (next_elevation - current_elevation)

		total_cost += step_cost
		current_pos = next_pos
		current_elevation = next_elevation

	if total_cost > DASH_HEXES:
		result["reason"] = "Coste Dash excede %d hexes" % [DASH_HEXES]
		return result

	result["valid"] = true
	result["path"] = path
	result["cost_hexes"] = total_cost
	result["reason"] = ""
	return result

# ----------------------------------------------------------------
# Engagement
# ----------------------------------------------------------------

# Devuelve true si la unidad en `position` está Engaged (adyacente a enemigo en misma elevación).
func _is_engaged(
	position: Vector2i,
	enemy_hexes: Array[Vector2i],
	elevation_map: Dictionary,
	unit_elevation: int
) -> bool:
	var hex_grid := HexGrid.new()
	var neighbors := hex_grid.get_neighbors(position.x, position.y)

	for neighbor in neighbors:
		if not enemy_hexes.has(neighbor):
			continue
		# Engagement solo si están en la misma elevación
		var neighbor_elevation := elevation_map.has(_hash(neighbor)) ? elevation_map[_hash(neighbor)] : 0
		if neighbor_elevation == unit_elevation:
			return true

	return false

# Devuelve los enemigos con los que la unidad está Engaged.
func get_engaged_enemies(
	position: Vector2i,
	enemy_units: Array[Dictionary],  # cada una con "position" y "elevation"
	elevation_map: Dictionary,
	unit_elevation: int
) -> Array[Dictionary]:
	var engaged := []
	var hex_grid := HexGrid.new()
	var neighbors := hex_grid.get_neighbors(position.x, position.y)

	for enemy in enemy_units:
		var enemy_pos := enemy.has("position") ? enemy["position"] : Vector2i(-1, -1)
		if not neighbors.has(enemy_pos):
			continue
		var enemy_elev := enemy.has("elevation") ? enemy["elevation"] : (elevation_map.has(_hash(enemy_pos)) ? elevation_map[_hash(enemy_pos)] : 0)
		if enemy_elev == unit_elevation:
			engaged.append(enemy)

	return engaged

# ----------------------------------------------------------------
# Elevación y Accuracy
# ----------------------------------------------------------------

# Calcula el modificador de Accuracy por elevación relativa.
# Atacar hacia abajo (objetivo más bajo): +1 Accuracy
# Atacar hacia arriba (objetivo más alto): -1 Accuracy
# Misma elevación: 0
func get_elevation_accuracy_modifier(attacker_elevation: int, target_elevation: int) -> int:
	if target_elevation < attacker_elevation:
		return 1  # +1 Accuracy al atacar hacia abajo
	elif target_elevation > attacker_elevation:
		return -1  # -1 Accuracy al atacar hacia arriba
	return 0

# ----------------------------------------------------------------
# Helpers internos
# ----------------------------------------------------------------

# Calcula la ruta hexágono a hexágono desde origin hasta target (camino más corto).
func _calculate_path(origin: Vector2i, target: Vector2i, hex_grid: HexGrid) -> Array[Vector2i]:
	if origin == target:
		return [origin]

	var path := [origin]
	var current := origin

	while current != target:
		var neighbors := hex_grid.get_neighbors(current.x, current.y)
		var best_neighbor := Vector2i(-1, -1)
		var best_distance := 999

		for n in neighbors:
			if not hex_grid.is_valid_hex(n.x, n.y):
				continue
			var d := hex_grid.hex_distance(n, target)
			if d < best_distance:
				best_distance = d
				best_neighbor = n

		if best_neighbor == Vector2i(-1, -1):
			return []  # no hay ruta válida

		path.append(best_neighbor)
		current = best_neighbor

		if path.size() > 50:  # seguridad contra bucles infinitos
			return []

	return path

# Convierte una coordenada Vector2i a string para usar como clave en diccionarios.
func _hash(pos: Vector2i) -> String:
	return "%d,%d" % [pos.x, pos.y]

# Devuelve hexes adyacentes a una posición (para verificar Engagement).
func get_adjacent_hexes(position: Vector2i) -> Array[Vector2i]:
	var hex_grid := HexGrid.new()
	return hex_grid.get_neighbors(position.x, position.y)
