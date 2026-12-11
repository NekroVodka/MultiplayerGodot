# CombatValidation.gd
# Validaci├│n de alcance y l├¡nea de visi├│n para ataques en Transformers Tactical Skirmish.
#
# Implementa las reglas reales de Gundam Assemble:
#   - Range 1 = objetivo adyacente, no requiere l├¡nea de visi├│n
#   - Range >= 2 = requiere l├¡nea de visi├│n entre centros de hexes
#   - La l├¡nea de visi├│n puede bloquearse por elevaci├│n y unidades/estructuras enemigas
#   - Las unidades aliadas NO bloquean la l├¡nea de visi├│n
#   - Modificadores de Accuracy por elevaci├│n: +1 atacando hacia abajo, -1 hacia arriba
#
# Esta clase NO hereda de Node y no depende del render 3D.
#
# Estado: v0.1 ÔÇö placeholder, sujeto a pruebas de fairness.

class_name CombatValidation
extends RefCounted

# ----------------------------------------------------------------
# Resultado de validaci├│n de ataque
# ----------------------------------------------------------------

var attack_validation_template: Dictionary = {
	"valid": false,
	"range_ok": false,
	"los_ok": false,
	"accuracy_modifier": 0,
	"reason": ""
}

# ----------------------------------------------------------------
# Validaci├│n completa de ataque
# ----------------------------------------------------------------

# Valida si un atacante puede atacar a un objetivo con un arma dada.
# Par├ímetros:
#   attacker_pos: coordenada axial del atacante (q, r)
#   attacker_elevation: nivel de elevaci├│n del atacante
#   target_pos: coordenada axial del objetivo (q, r)
#   target_elevation: nivel de elevaci├│n del objetivo
#   weapon_range: alcance del arma (1 = adyacente, 2+ = a distancia)
#   occupied_hexes: Array de coordenadas ocupadas por unidades enemigas (bloquean LOS)
#   elevation_map: Diccionario { "q,r": nivel_elevacion }
#
# Retorna un diccionario con valid, range_ok, los_ok, accuracy_modifier, reason.
func validate_attack(
	attacker_pos: Vector2i,
	attacker_elevation: int,
	target_pos: Vector2i,
	target_elevation: int,
	weapon_range: int,
	occupied_hexes: Array[Vector2i],
	elevation_map: Dictionary
) -> Dictionary:
	var result := attack_validation_template.duplicate()

	var hex_grid := HexGrid.new()

	# 1. Verificar alcance
	var distance := hex_grid.hex_distance(attacker_pos, target_pos)
	if distance > weapon_range:
		result["reason"] = "Fuera de alcance (%d > %d)" % [distance, weapon_range]
		return result
	result["range_ok"] = true

	# 2. Range 1 (adyacente) no requiere l├¡nea de visi├│n
	if distance <= 1:
		result["los_ok"] = true
		result["accuracy_modifier"] = _get_accuracy_modifier(attacker_elevation, target_elevation)
		result["valid"] = true
		result["reason"] = ""
		return result

	# 3. Range >= 2 requiere l├¡nea de visi├│n
	var los_ok := _check_line_of_sight(attacker_pos, target_pos, occupied_hexes, elevation_map, hex_grid)
	if not los_ok:
		result["reason"] = "Sin l├¡nea de visi├│n"
		return result
	result["los_ok"] = true

	# 4. Calcular modificador de Accuracy por elevaci├│n
	result["accuracy_modifier"] = _get_accuracy_modifier(attacker_elevation, target_elevation)

	result["valid"] = true
	result["reason"] = ""
	return result

# ----------------------------------------------------------------
# L├¡nea de visi├│n
# ----------------------------------------------------------------

# Comprueba si existe l├¡nea de visi├│n entre dos hexes.
# Traz├│ una l├¡nea entre los centros y verifica si alg├║n hex intermedio bloquea.
func _check_line_of_sight(
	origin: Vector2i,
	target: Vector2i,
	occupied_hexes: Array[Vector2i],
	elevation_map: Dictionary,
	hex_grid: HexGrid
) -> bool:
	# Obtener los hexes intermedios en la l├¡nea recta entre origin y target
	var line_hexes := _get_line_hexes(origin, target, hex_grid)

	# El primer y ├║ltimo hex son origen y destino, no se verifican para bloqueo
	for i in range(1, line_hexes.size() - 1):
		var mid := line_hexes[i]

		# Si hay una unidad enemiga en este hex, bloquea LOS
		if occupied_hexes.has(mid):
			return false

		# Verificar bloqueo por elevaci├│n: si el hex intermedio est├í m├ís alto
		# que ambos extremos, bloquea la l├¡nea de visi├│n
		var mid_elev := elevation_map.has(_hash(mid)) ? elevation_map[_hash(mid)] : 0
		var origin_elev := elevation_map.has(_hash(origin)) ? elevation_map[_hash(origin)] : 0
		var target_elev := elevation_map.has(_hash(target)) ? elevation_map[_hash(target)] : 0

		var max_end_elev := max(origin_elev, target_elev)
		if mid_elev > max_end_elev:
			return false

	return true

# Devuelve los hexes que forman la l├¡nea recta entre dos coordenadas axiales.
# Usa interpolaci├│n lineal en coordenadas axiales y redondeo.
func _get_line_hexes(origin: Vector2i, target: Vector2i, hex_grid: HexGrid) -> Array[Vector2i]:
	var result := []

	var steps := max(abs(target.x - origin.x), abs(target.y - origin.y), abs((target.x + target.y) - (origin.x + origin.y)))
	if steps == 0:
		return [origin]

	for i in range(steps + 1):
		var t := i / steps
		# Interpolaci├│n lineal en coordenadas axiales
		var q := origin.x + (target.x - origin.x) * t
		var r := origin.y + (target.y - origin.y) * t
		var rounded := _axial_round(Vector2(q, r))
		if not result.has(rounded):
			result.append(rounded)

	return result

# Redondea coordenadas fraccionales axiales a la coordenada entera m├ís cercana.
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

# ----------------------------------------------------------------
# Modificador de Accuracy por elevaci├│n
# ----------------------------------------------------------------

# Devuelve el modificador de Accuracy basado en elevaci├│n relativa.
# Atacar hacia abajo (objetivo m├ís bajo): +1 Accuracy
# Atacar hacia arriba (objetivo m├ís alto): -1 Accuracy
# Misma elevaci├│n: 0
func _get_accuracy_modifier(attacker_elevation: int, target_elevation: int) -> int:
	if target_elevation < attacker_elevation:
		return 1
	elif target_elevation > attacker_elevation:
		return -1
	return 0

# ----------------------------------------------------------------
# Helpers
# ----------------------------------------------------------------

func _hash(pos: Vector2i) -> String:
	return "%d,%d" % [pos.x, pos.y]

# Devuelve todos los objetivos v├ílidos para un atacante dado un rango de armas.
# targets: Array de diccionarios con "position", "elevation", "player_id"
# attacker_player_id: ID del jugador atacante (para excluir unidades propias)
func get_valid_targets(
	attacker_pos: Vector2i,
	attacker_elevation: int,
	weapon_range: int,
	targets: Array[Dictionary],
	attacker_player_id: int,
	occupied_hexes: Array[Vector2i],
	elevation_map: Dictionary
) -> Array[Dictionary]:
	var valid := []
	var hex_grid := HexGrid.new()

	for target in targets:
		var target_pos := target.has("position") ? target["position"] : Vector2i(-1, -1)
		var target_player := target.has("player_id") ? target["player_id"] : -1

		# No atacar unidades propias
		if target_player == attacker_player_id:
			continue

		# Verificar que el objetivo est├® en el mapa
		if not hex_grid.is_valid_hex(target_pos.x, target_pos.y):
			continue

		var target_elev := target.has("elevation") ? target["elevation"] : (elevation_map.has(_hash(target_pos)) ? elevation_map[_hash(target_pos)] : 0)

		var validation := validate_attack(
			attacker_pos,
			attacker_elevation,
			target_pos,
			target_elev,
			weapon_range,
			occupied_hexes,
			elevation_map
		)

		if validation["valid"]:
			var target_copy := target.duplicate()
			target_copy["accuracy_modifier"] = validation["accuracy_modifier"]
			target_copy["distance"] = hex_grid.hex_distance(attacker_pos, target_pos)
			valid.append(target_copy)

	return valid
