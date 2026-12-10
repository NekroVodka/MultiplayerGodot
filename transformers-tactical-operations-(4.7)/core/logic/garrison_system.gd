# GarrisonSystem.gd
# Sistema de Garrisons (Guarniciones) para Transformers Tactical Skirmish.
#
# Las Garrisons son elementos auxiliares del escenario con 1 HP.
# - Garrisons enemigos: pueden atacarse, derrotarlas otorga 2 VP
# - Garrisons aliados: pueden rescatarse (2 TL, adyacente), otorga 2 VP
# - Bloquean movimiento y línea de visión
# - Causan Engagement como una unidad enemiga
#
# Estado: v0.1 — placeholder, sujeto a pruebas de fairness.

class_name GarrisonSystem
extends RefCounted

# ----------------------------------------------------------------
# Estado de Garrisons
# ----------------------------------------------------------------

# Estructura de un Garrison:
# {
#   "id": String,
#   "position": Vector2i,
#   "owner_player_id": int,  # -1 = neutral, 0 = PLAYER_A, 1 = PLAYER_B
#   "hp": int,               # normalmente 1
#   "is_defeated": bool,
#   "is_rescued": bool
# }

var garrisons: Array[Dictionary] = []

# ----------------------------------------------------------------
# Inicialización
# ----------------------------------------------------------------

func _init() -> void:
	reset()

func reset() -> void:
	garrisons = []

# Configurar Garrisons en el tablero
func setup_garrisons(garrisons_data: Array[Dictionary]) -> void:
	garrisons = []
	for g in garrisons_data:
		var g_data := {
			"id": g["id"] if g.has("id") else "",
			"position": g["position"] if g.has("position") else Vector2i(-1, -1),
			"owner_player_id": g["owner_player_id"] if g.has("owner_player_id") else -1,
			"hp": g["hp"] if g.has("hp") else 1,
			"is_defeated": false,
			"is_rescued": false
		}
		garrisons.append(g_data)

# ----------------------------------------------------------------
# Consultas
# ----------------------------------------------------------------

# Devuelve true si la posición tiene un Garrison
func has_garrison_at(pos: Vector2i) -> bool:
	for g in garrisons:
		if g["position"] == pos and not g["is_defeated"] and not g["is_rescued"]:
			return true
	return false

# Devuelve el Garrison en una posición, si existe
func get_garrison_at(pos: Vector2i) -> Dictionary:
	for g in garrisons:
		if g["position"] == pos and not g["is_defeated"] and not g["is_rescued"]:
			return g
	return {}

# Devuelve el Garrison por su ID, si existe
func get_garrison_by_id(garrison_id: String) -> Dictionary:
	for g in garrisons:
		if g["id"] == garrison_id and not g["is_defeated"] and not g["is_rescued"]:
			return g
	return {}

# Devuelve true si la posición bloquea movimiento (Garrison no derrotado)
func blocks_movement(pos: Vector2i) -> bool:
	var g := get_garrison_at(pos)
	return g != {}

# Devuelve true si la posición bloquea línea de visión (Garrison no derrotado)
func blocks_los(pos: Vector2i) -> bool:
	var g := get_garrison_at(pos)
	return g != {}

# Devuelve true si la posición causa Engagement (Garrison enemigo a misma elevación)
func causes_engagement(pos: Vector2i, unit_player_id: int, elevation_map: Dictionary, unit_elevation: int) -> bool:
	var g := get_garrison_at(pos)
	if g == {}:
		return false
	var g_player: int = int(g["owner_player_id"])
	if g_player == unit_player_id:
		return false  # mismo jugador, no causa Engagement
	var g_elev: int = int(elevation_map[_hash(pos)]) if elevation_map.has(_hash(pos)) else 0
	return g_elev == unit_elevation

# ----------------------------------------------------------------
# Acciones
# ----------------------------------------------------------------

# Rescatar un Garrison aliado (cuesta 2 TL, unidad debe estar adyacente)
# Retorna true si se rescató exitosamente
func rescue_garrison(garrison_id: String, rescuer_player_id: int) -> bool:
	for g in garrisons:
		if g["id"] == garrison_id and not g["is_defeated"] and not g["is_rescued"]:
			if g["owner_player_id"] == rescuer_player_id:
				g["is_rescued"] = true
				return true
	return false

# Derrotar un Garrison enemigo (ataque con 1 HP)
# Retorna true si se derrotó exitosamente
func defeat_garrison(garrison_id: String) -> bool:
	for g in garrisons:
		if g["id"] == garrison_id and not g["is_defeated"] and not g["is_rescued"]:
			g["is_defeated"] = true
			g["hp"] = 0
			return true
	return false

# Obtener todos los Garrisons de un jugador
func get_garrisons_for_player(player_id: int) -> Array[Dictionary]:
	var result := []
	for g in garrisons:
		if g["owner_player_id"] == player_id and not g["is_defeated"] and not g["is_rescued"]:
			result.append(g)
	return result

# Obtener todos los Garrisons enemigos de un jugador
func get_enemy_garrisons_for_player(player_id: int) -> Array[Dictionary]:
	var result := []
	for g in garrisons:
		if g["owner_player_id"] != player_id and not g["is_defeated"] and not g["is_rescued"]:
			result.append(g)
	return result

# ----------------------------------------------------------------
# Helpers internos
# ----------------------------------------------------------------

func _hash(pos: Vector2i) -> String:
	return "%d,%d" % [pos.x, pos.y]