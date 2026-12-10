# Objectives.gd
# Sistema de objetivos y victoria para Transformers Tactical Skirmish.
#
# Implementa las reglas reales de Gundam Assemble:
#   - Objetivos empiezan neutrales
#   - Una unidad disputa un objetivo al terminar su activación sobre él o adyacente
#   - Captura por mayoría: más unidades aliadas que enemigas en posiciones de disputa
#   - El control se mantiene aunque la unidad se aleje, hasta que el rival dispute con éxito
#   - VP al final de cada Phase por objetivos controlados
#   - VP por derrotar unidades (según valor VP de cada unidad)
#   - Victoria: más VP al final de las 2 Phases; empate gana quien actuó en último lugar
#
# Esta clase NO hereda de Node y no depende del render 3D.
#
# Estado: v0.1 — placeholder, sujeto a pruebas de fairness.

class_name Objectives
extends RefCounted

# ----------------------------------------------------------------
# Constantes
# ----------------------------------------------------------------

const VP_PER_CONTROLLED_OBJECTIVE_PER_PHASE: int = 1  # VP por objetivo controlado al final de una Phase

# ----------------------------------------------------------------
# Estado de objetivos
# ----------------------------------------------------------------

# Estructura de un objetivo:
# {
#   "id": String,
#   "position": Vector2i,
#   "controller": int,  # -1 = neutral, 0 = PLAYER_A, 1 = PLAYER_B
#   "vp_value": int,    # VP que concede al final de cada Phase si está controlado
#   "contested_by": Array[String]  # unit_ids disputando este turno
# }

var objectives: Array[Dictionary] = []
var objectives_scored_this_phase: Array[String] = []  # IDs ya puntuados esta phase (para evitar doble puntuación)

# ----------------------------------------------------------------
# Inicialización
# ----------------------------------------------------------------

func _init() -> void:
	reset()

func reset() -> void:
	objectives = []
	objectives_scored_this_phase = []

# Configura los objetivos de la misión (2 objetivos por partida estándar).
func setup_objectives(mission_objectives: Array[Dictionary]) -> void:
	objectives = []
	objectives_scored_this_phase = []

	for obj in mission_objectives:
		var o := {
			"id": obj["id"] if obj.has("id") else "",
			"position": obj["position"] if obj.has("position") else Vector2i(-1, -1),
			"controller": -1,  # Neutral al inicio
			"vp_value": obj["vp_value"] if obj.has("vp_value") else 1,
			"contested_by": []
		}
		objectives.append(o)

# ----------------------------------------------------------------
# Disputa de objetivos
# ----------------------------------------------------------------

# Registra que una unidad disputa un objetivo al terminar su activación.
# Una unidad disputa si termina su activación sobre el objetivo o adyacente a él.
func contest_objective(unit_id: String, unit_position: Vector2i, unit_player_id: int) -> void:
	var hex_grid := HexGrid.new()

	for obj in objectives:
		var obj_pos := obj["position"]
		var distance := hex_grid.hex_distance(unit_position, obj_pos)

		# Disputa si está sobre el objetivo (distancia 0) o adyacente (distancia 1)
		if distance <= 1:
			if not obj["contested_by"].has(unit_id):
				obj["contested_by"].append(unit_id)

# Resuelve todas las disputas de objetivos al final de una Phase.
# Aplica reglas de captura por mayoría.
func resolve_objectives_phase(game_state: GameState) -> void:
	for obj in objectives:
		var obj_pos := obj["position"]
		var count_a := 0
		var count_b := 0

		# Contar unidades desplegadas de cada jugador sobre o adyacentes al objetivo
		for unit_id in obj["contested_by"]:
			var u := game_state.get_unit(unit_id)
			if u == {}:
				continue
			if u["status"] != GameState.UnitStatus.DESPLEGADA:
				continue
			if u["position"] != obj_pos and hex_grid.hex_distance(u["position"], obj_pos) > 1:
				continue  # La unidad ya no está disputando (se movió)

			if u["player_id"] == GameState.PLAYER_A:
				count_a += 1
			elif u["player_id"] == GameState.PLAYER_B:
				count_b += 1

		# Aplicar reglas de captura
		if count_a > count_b:
			obj["controller"] = GameState.PLAYER_A
		elif count_b > count_a:
			obj["controller"] = GameState.PLAYER_B
		# Empate: se mantiene el controlador actual (o neutral si no había)

	# Limpiar disputas para el siguiente turno
	for obj in objectives:
		obj["contested_by"] = []

# ----------------------------------------------------------------
# Puntuación VP
# ----------------------------------------------------------------

# Calcula los VP que debe obtener cada jugador al final de una Phase
# por objetivos controlados.
# Retorna un diccionario { player_id: vp_ganado }
func calculate_phase_vp() -> Dictionary:
	var vp_gained := {
		GameState.PLAYER_A: 0,
		GameState.PLAYER_B: 0
	}

	for obj in objectives:
		var controller := obj["controller"]
		if controller == GameState.PLAYER_A:
			vp_gained[GameState.PLAYER_A] += obj["vp_value"]
		elif controller == GameState.PLAYER_B:
			vp_gained[GameState.PLAYER_B] += obj["vp_value"]
		# Neutral: no concede VP

	return vp_gained

# Aplica los VP de Phase a los jugadores en GameState.
func apply_phase_vp(game_state: GameState) -> void:
	var vp_gained := calculate_phase_vp()

	for player_id in [GameState.PLAYER_A, GameState.PLAYER_B]:
		var vp := vp_gained[player_id] if vp_gained.has(player_id) else 0
		if vp > 0:
			var p := game_state.get_player(player_id)
			if p != {}:
				p["vp_total"] = p["vp_total"] + vp

# Marca los objetivos ya puntuados esta phase (para evitar doble puntuación).
# Placeholder para futuro uso; en v0.1 la puntuación se aplica una sola vez por Phase.
func mark_phase_scored() -> void:
	# Reserved for future logic; currently unused.
	pass

# ----------------------------------------------------------------
# Victoria
# ----------------------------------------------------------------

# Determina si la partida ha terminado y quién ganó.
# Se llama al final de la Phase 2.
# Retorna: { "game_over": bool, "winner_id": int, "vp_a": int, "vp_b": int }
func check_victory(game_state: GameState) -> Dictionary:
	var result := {
		"game_over": false,
		"winner_id": -1,
		"vp_a": 0,
		"vp_b": 0
	}

	var p_a := game_state.get_player(GameState.PLAYER_A)
	var p_b := game_state.get_player(GameState.PLAYER_B)

	var vp_a := p_a["vp_total"] if p_a.has("vp_total") else 0
	var vp_b := p_b["vp_total"] if p_b.has("vp_total") else 0

	result["vp_a"] = vp_a
	result["vp_b"] = vp_b

	if game_state.current_phase > 2:  # Después de la Phase 2
		result["game_over"] = true

		if vp_a > vp_b:
			result["winner_id"] = GameState.PLAYER_A
		elif vp_b > vp_a:
			result["winner_id"] = GameState.PLAYER_B
		else:
			# Empate: gana quien actuó en último lugar (regla del reglamento)
			result["winner_id"] = game_state.active_player_id

	return result

# ----------------------------------------------------------------
# Consultas
# ----------------------------------------------------------------

# Devuelve el objetivo en una posición dada, si existe.
func get_objective_at(position: Vector2i) -> Dictionary:
	var hex_grid := HexGrid.new()
	for obj in objectives:
		if hex_grid.hex_distance(obj["position"], position) == 0:
			return obj
	return {}

# Devuelve el controlador de un objetivo por su ID.
func get_objective_controller(objective_id: String) -> int:
	for obj in objectives:
		if obj["id"] == objective_id:
			return obj["controller"]
	return -1

# Devuelve true si un jugador controla un objetivo dado.
func is_objective_controlled_by(objective_id: String, player_id: int) -> bool:
	return get_objective_controller(objective_id) == player_id

# Devuelve todos los objetivos controlados por un jugador.
func get_objectives_controlled_by(player_id: int) -> Array[Dictionary]:
	var result := []
	for obj in objectives:
		if obj["controller"] == player_id:
			result.append(obj)
	return result

# Devuelve un resumen legible de objetivos.
func get_summary() -> String:
	var summary := "Objetivos:\n"
	for obj in objectives:
		var controller_name := "Neutral" if obj["controller"] == -1 else ("Jugador A" if obj["controller"] == 0 else "Jugador B")
		summary += "  %s en %d,%d: controlado por %s (VP=%d)\n" % [
			obj["id"], obj["position"].x, obj["position"].y, controller_name, obj["vp_value"]
		]
	return summary