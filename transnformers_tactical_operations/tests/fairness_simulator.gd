# FairnessSimulator.gd
# Simulador headless para testing de fairness en Transformers Tactical Skirmish.
#
# Ejecuta miles de partidas máquina contra máquina sin ventana gráfica,
# recolectando estadísticas para validar el equilibrio de los valores placeholders.
#
# Usa exclusivamente las clases del núcleo (core/logic y core/data), sin depender
# del render 3D ni de escenas .tscn.
#
# Estado: v0.1 — placeholder, sujeto a pruebas de fairness.

class_name FairnessSimulator
extends Node

# ----------------------------------------------------------------
# Estadísticas de la simulación
# ----------------------------------------------------------------

var simulation_stats: Dictionary = {
	"total_games": 0,
	"player_a_wins": 0,     # Facción A (humano en single player)
	"player_b_wins": 0,     # Facción B (IA en single player)
	"draws": 0,
	"avg_turns_per_game": 0.0,
	"avg_damage_dealt_per_game": 0.0,
	"player_a_objective_control_rate": 0.0,
	"player_b_objective_control_rate": 0.0,
	"player_a_avg_vp": 0.0,
	"player_b_avg_vp": 0.0
}

# ----------------------------------------------------------------
# Ejecución de simulación
# ----------------------------------------------------------------

# Ejecuta num_games partidas completas máquina contra máquina.
# Ambos jugadores usan SimpleAI para tomar decisiones.
# Parámetros:
#   num_games: número de partidas a simular
#   seed: semilla opcional para pruebas deterministas (fairness repetible)
# Retorna un diccionario con las estadísticas agregadas.
func run_simulation(num_games: int, seed: int = 0) -> Dictionary:
	# Configurar generador aleatorio determinista si se provee semilla
	var rng := RandomNumberGenerator.new()
	if seed > 0:
		rng.randomize(seed)
	else:
		rng.randomize()

	# Resetear estadísticas
	simulation_stats["total_games"] = num_games
	simulation_stats["player_a_wins"] = 0
	simulation_stats["player_b_wins"] = 0
	simulation_stats["draws"] = 0
	simulation_stats["avg_turns_per_game"] = 0.0
	simulation_stats["avg_damage_dealt_per_game"] = 0.0
	simulation_stats["player_a_objective_control_rate"] = 0.0
	simulation_stats["player_b_objective_control_rate"] = 0.0
	simulation_stats["player_a_avg_vp"] = 0.0
	simulation_stats["player_b_avg_vp"] = 0.0

	var total_turns := 0
	var total_damage := 0
	var total_objectives_a := 0
	var total_objectives_b := 0
	var total_vp_a := 0
	var total_vp_b := 0

	# Cargar squads disponibles
	var squad_data := SquadData.new()
	var all_squads := squad_data.get_all_squads()
	var squad_a_list := all_squads.filter(func(s: SquadData): return s.faction == "Faccion A")
	var squad_b_list := all_squads.filter(func(s: SquadData): return s.faction == "Faccion B")

	# Cargar unidades disponibles para crear instancias de juego
	var unit_data := UnitData.new()
	var all_units := unit_data.get_all_placeholders()

	for game_idx in range(num_games):
		# Seleccionar squad aleatorio para cada jugador
		var squad_a := squad_a_list[rng.randi_range(0, squad_a_list.size() - 1)]
		var squad_b := squad_b_list[rng.randi_range(0, squad_b_list.size() - 1)]

		# Obtener UnitData de cada unidad del squad
		var units_a := _get_units_for_squad(squad_a, all_units)
		var units_b := _get_units_for_squad(squad_b, all_units)

		# Crear objetivos de la misión (2 objetivos, posiciones aleatorias válidas)
		var mission_objectives := _generate_random_objectives(rng)

		# Ejecutar una partida
		var game_result := _run_single_game(units_a, units_b, mission_objectives, rng)

		# Acumular estadísticas
		if game_result["winner_id"] == GameState.PLAYER_A:
			simulation_stats["player_a_wins"] += 1
		elif game_result["winner_id"] == GameState.PLAYER_B:
			simulation_stats["player_b_wins"] += 1
		else:
			simulation_stats["draws"] += 1

		total_turns += game_result["turns"]
		total_damage += game_result["total_damage"]
		total_objectives_a += game_result["objectives_controlled_a"]
		total_objectives_b += game_result["objectives_controlled_b"]
		total_vp_a += game_result["vp_a"]
		total_vp_b += game_result["vp_b"]

	# Calcular promedios
	var num := float(num_games)
	if num > 0:
		simulation_stats["avg_turns_per_game"] = total_turns / num
		simulation_stats["avg_damage_dealt_per_game"] = total_damage / num
		simulation_stats["player_a_objective_control_rate"] = total_objectives_a / (num * 2.0)  # 2 objetivos max
		simulation_stats["player_b_objective_control_rate"] = total_objectives_b / (num * 2.0)
		simulation_stats["player_a_avg_vp"] = total_vp_a / num
		simulation_stats["player_b_avg_vp"] = total_vp_b / num

	return simulation_stats.duplicate()

# ----------------------------------------------------------------
# Ejecución de una partida individual
# ----------------------------------------------------------------

# Ejecuta una partida completa entre dos IA's simples.
# Retorna un diccionario con el resultado de la partida.
# Parámetros:
#   rng: RandomNumberGenerator opcional para pruebas deterministas.
func _run_single_game(units_a: Array[Dictionary], units_b: Array[Dictionary], mission_objectives: Array[Dictionary], rng: RandomNumberGenerator = null) -> Dictionary:
	var game_state := GameState.new()
	var movement := Movement.new()
	var combat_validation := CombatValidation.new()
	var combat_resolver := CombatResolver.new()
	var objectives := Objectives.new()
	var hex_grid := HexGrid.new()

	# Setup inicial
	game_state.setup_game(units_a, units_b, mission_objectives)

	# Setup de objetivos
	objectives.setup_objectives(mission_objectives)

	# Mapa de elevación (placeholder: todo en elevación 0 para v0.1)
	var elevation_map := Dictionary()
	for h in hex_grid.get_map_hexes():
		elevation_map[_hash(h)] = 0

	# Bucle principal de la partida
	var turns := 0
	var total_damage := 0
	var max_turns := 200  # Límite de seguridad para evitar bucles infinitos

	while not game_state.game_over and turns < max_turns:
		turns += 1

		# Obtener siguiente unidad activable (del Timeline de GameState)
		var next_unit_id := game_state.get_next_activatable_unit()
		if next_unit_id == "":
			# No hay más unidades activables en este espacio, avanzar Timeline
			game_state.advance_timeline_space()
			continue

		var unit := game_state.get_unit(next_unit_id)
		var player_id := unit["player_id"]

		# Decidir acción de la unidad (IA simple para ambos jugadores)
		var action_result := _decide_ai_action(
			game_state, movement, combat_validation, combat_resolver,
			objectives, hex_grid, elevation_map, unit, rng
		)

		total_damage += action_result["damage_dealt"]

		# Avanzar Timeline después de la acción (una sola fuente de verdad: GameState)
		var tl_cost := action_result["tl_cost"]
		if tl_cost > 0:
			game_state.advance_unit_tl(next_unit_id, tl_cost)

		# Registrar activación en Timeline (para desempates)
		game_state.record_activation(next_unit_id)

		# Avanzar espacio de Timeline
		var new_phase := game_state.advance_timeline_space()
		if new_phase:
			# Final de Phase: resolver objetivos y puntuación
			objectives.resolve_objectives_phase(game_state)
			objectives.apply_phase_vp(game_state)

	# Fin de partida: resolver objetivos finales y victoria
	objectives.resolve_objectives_phase(game_state)
	objectives.apply_phase_vp(game_state)

	var victory := objectives.check_victory(game_state)

	# Contar objetivos controlados por cada jugador
	var obj_a := objectives.get_objectives_controlled_by(GameState.PLAYER_A).size()
	var obj_b := objectives.get_objectives_controlled_by(GameState.PLAYER_B).size()

	return {
		"winner_id": victory["winner_id"],
		"turns": turns,
		"total_damage": total_damage,
		"objectives_controlled_a": obj_a,
		"objectives_controlled_b": obj_b,
		"vp_a": victory["vp_a"],
		"vp_b": victory["vp_b"]
	}

# ----------------------------------------------------------------
# Decisión de IA simple (para jugador B y pruebas automáticas)
# ----------------------------------------------------------------

# Decide la acción de una unidad usando una IA simple heurística.
# Retorna un diccionario con: tl_cost, damage_dealt, action_type
# Parámetros:
#   rng: RandomNumberGenerator opcional para decisiones aleatorias deterministas.
func _decide_ai_action(
	game_state: GameState,
	movement: Movement,
	combat_validation: CombatValidation,
	combat_resolver: CombatResolver,
	objectives: Objectives,
	hex_grid: HexGrid,
	elevation_map: Dictionary,
	unit: Dictionary,
	rng: RandomNumberGenerator
) -> Dictionary:
	var result := {
		"tl_cost": 0,
		"damage_dealt": 0,
		"action_type": "none"
	}

	var unit_id := unit["id"]
	var unit_pos := unit["position"]
	var unit_player := unit["player_id"]
	var unit_movement := unit["movement"]
	var unit_elevation := elevation_map.has(_hash(unit_pos)) ? elevation_map[_hash(unit_pos)] : 0

	# Obtener unidades enemigas desplegadas
	var enemy_player := 1 - unit_player
	var enemy_units := game_state.get_deployed_units(enemy_player)
	var deployed_own := game_state.get_deployed_units(unit_player)
	var occupied_hexes := []
	for u in deployed_own + enemy_units:
		if u["position"] != Vector2i(-1, -1):
			occupied_hexes.append(u["position"])
	var enemy_hexes := []
	for u in enemy_units:
		if u["position"] != Vector2i(-1, -1):
			enemy_hexes.append(u["position"])

	# Si la unidad está en reserva, desplegarla
	if unit["status"] == GameState.UnitStatus.RESERVA:
		var valid_deploy_hexes := _get_valid_deploy_hexes(unit_player, hex_grid, occupied_hexes)
		if valid_deploy_hexes.size() > 0:
			var deploy_idx := rng != null ? rng.randi_range(0, valid_deploy_hexes.size() - 1) : randi_range(0, valid_deploy_hexes.size() - 1)
			var deploy_pos := valid_deploy_hexes[deploy_idx]
			game_state.deploy_unit(unit_id, deploy_pos.x, deploy_pos.y)
			result["action_type"] = "deploy"
			result["tl_cost"] = 0  # Despliegue no cuesta TL en v0.1 simplificado
			return result
		else:
			# No hay hexes válidos para desplegar, pasar turno
			result["tl_cost"] = 1
			return result

	# La unidad está desplegada: decidir acción
	# 1. Intentar atacar si hay enemigo en rango
	var attack_result := _try_ai_attack(
		game_state, combat_validation, combat_resolver, hex_grid, elevation_map,
		unit, enemy_units, occupied_hexes
	)
	if attack_result["can_attack"]:
		result["tl_cost"] = attack_result["tl_cost"]
		result["damage_dealt"] = attack_result["damage_dealt"]
		result["action_type"] = "attack"
		return result

	# 2. Moverse hacia el enemigo más cercano o hacia un objetivo
	var move_result := _try_ai_move(
		movement, hex_grid, elevation_map, unit_pos, unit_movement,
		enemy_hexes, occupied_hexes, unit_elevation, objectives
	)
	if move_result["can_move"]:
		game_state.move_unit(unit_id, move_result["target_pos"].x, move_result["target_pos"].y)
		result["tl_cost"] = 0  # Advance no cuesta TL en v0.1 simplificado
		result["action_type"] = "move"
		return result

	# 3. Pasar turno (coste mínimo de TL)
	result["tl_cost"] = 1
	result["action_type"] = "pass"
	return result

# ----------------------------------------------------------------
# Helpers de IA
# ----------------------------------------------------------------

# Intenta atacar con la unidad. Retorna si puede atacar y el coste TL.
func _try_ai_attack(
	game_state: GameState,
	combat_validation: CombatValidation,
	combat_resolver: CombatResolver,
	hex_grid: HexGrid,
	elevation_map: Dictionary,
	unit: Dictionary,
	enemy_units: Array[Dictionary],
	occupied_hexes: Array[Vector2i]
) -> Dictionary:
	var result := {
		"can_attack": false,
		"tl_cost": 0,
		"damage_dealt": 0
	}

	var unit_pos := unit["position"]
	var unit_elev := elevation_map.has(_hash(unit_pos)) ? elevation_map[_hash(unit_pos)] : 0
	var unit_player := unit["player_id"]

	# Armas disponibles
	var weapons := unit.has("weapons") ? unit["weapons"] : []
	if weapons.is_empty():
		return result

	# Buscar objetivos válidos
	var targets := []
	for enemy in enemy_units:
		var enemy_pos := enemy["position"]
		if enemy_pos == Vector2i(-1, -1):
			continue
		targets.append({
			"position": enemy_pos,
			"elevation": elevation_map.has(_hash(enemy_pos)) ? elevation_map[_hash(enemy_pos)] : 0,
			"player_id": enemy["player_id"]
		})

	for weapon in weapons:
		var weapon_range := weapon.has("range") ? weapon["range"] : 1
		var valid_targets := combat_validation.get_valid_targets(
			unit_pos, unit_elev, weapon_range, targets, unit_player, occupied_hexes, elevation_map
		)

		if valid_targets.size() > 0:
			# Elegir el primer objetivo válido (o el más cercano)
			var target := valid_targets[0]
			var target_id := _find_unit_id_by_position(game_state, target["position"])

			if target_id != "":
				var accuracy_mod := target.has("accuracy_modifier") ? target["accuracy_modifier"] : 0
				var attack_result := combat_resolver.resolve_attack(
					unit["id"], target_id, weapon, accuracy_mod, game_state
				)

				result["can_attack"] = true
				result["tl_cost"] = weapon.has("tl_cost") ? weapon["tl_cost"] : 1
				result["damage_dealt"] = attack_result["damage_dealt"]
				return result

	return result

# Intenta mover la unidad hacia un objetivo o enemigo.
func _try_ai_move(
	movement: Movement,
	hex_grid: HexGrid,
	elevation_map: Dictionary,
	unit_pos: Vector2i,
	unit_movement: int,
	enemy_hexes: Array[Vector2i],
	occupied_hexes: Array[Vector2i],
	unit_elevation: int,
	objectives: Objectives
) -> Dictionary:
	var result := {
		"can_move": false,
		"target_pos": Vector2i(-1, -1)
	}

	# Obtener hexes en rango de movimiento
	var hexes_in_range := hex_grid.get_hexes_in_range(unit_pos, unit_movement)
	var best_pos := Vector2i(-1, -1)
	var best_score := -999

	for pos in hexes_in_range:
		if pos == unit_pos:
			continue
		if occupied_hexes.has(pos):
			continue

		var score := 0

		# Priorizar acercarse a enemigos
		for enemy_pos in enemy_hexes:
			var dist := hex_grid.hex_distance(pos, enemy_pos)
			score += (10 - dist)  # Cuanto más cerca, más puntuación

		# Priorizar estar sobre o adyacente a objetivos
		for obj in objectives.objectives:
			var dist := hex_grid.hex_distance(pos, obj["position"])
			if dist <= 1:
				score += 20  # Bonus por disputar objetivo

		if score > best_score:
			best_score = score
			best_pos = pos

	if best_pos != Vector2i(-1, -1):
		# Validar el movimiento con movement.validate_advance
		var validation := movement.validate_advance(
			unit_pos, best_pos, unit_movement, occupied_hexes, enemy_hexes,
			elevation_map, unit_elevation
		)
		if validation["valid"]:
			result["can_move"] = true
			result["target_pos"] = best_pos

	return result

# Devuelve hexes válidos para desplegar (zona de despliegue simplificada: bordes del mapa).
func _get_valid_deploy_hexes(player_id: int, hex_grid: HexGrid, occupied_hexes: Array[Vector2i]) -> Array[Vector2i]:
	var valid := []
	var all_hexes := hex_grid.get_map_hexes()

	for h in all_hexes:
		if occupied_hexes.has(h):
			continue
		# Zona de despliegue simplificada: jugador A en bordes negativos de q, jugador B en positivos
		if player_id == GameState.PLAYER_A and h.x <= 0:
			valid.append(h)
		elif player_id == GameState.PLAYER_B and h.x >= 0:
			valid.append(h)

	return valid

# Genera 2 objetivos en posiciones aleatorias válidas del mapa.
# Parámetros:
#   rng: RandomNumberGenerator opcional para pruebas deterministas.
func _generate_random_objectives(rng: RandomNumberGenerator = null) -> Array[Dictionary]:
	var hex_grid := HexGrid.new()
	var all_hexes := hex_grid.get_map_hexes()

	var rand_index := func(max_val: int) -> int:
		return rng != null ? rng.randi_range(0, max_val - 1) : randi_range(0, max_val - 1)

	# Elegir 2 hexes distintos
	var obj1 := all_hexes[rand_index(all_hexes.size())]
	var obj2 := Vector2i(-1, -1)
	var attempts := 0
	while attempts < 50:
		var candidate := all_hexes[rand_index(all_hexes.size())]
		if candidate != obj1 and hex_grid.hex_distance(obj1, candidate) >= 3:
			obj2 = candidate
			break
		attempts += 1

	if obj2 == Vector2i(-1, -1):
		obj2 = all_hexes[(all_hexes.size() - 1)]

	return [
		{"id": "objective_1", "position": obj1, "vp_value": 2},
		{"id": "objective_2", "position": obj2, "vp_value": 2}
	]

# Obtiene los UnitData de un squad desde la lista de todas las unidades.
func _get_units_for_squad(squad: SquadData, all_units: Array[UnitData]) -> Array[Dictionary]:
	var result := []
	for unit_id in squad.unit_ids:
		var u := unit_data_lookup(all_units, unit_id)
		if u != null:
			result.append({
				"id": u.unit_id,
				"name": u.unit_name,
				"player_id": -1,  # Se asignará en setup_game según el jugador
				"faction": u.faction,
				"hp": u.max_hp,
				"max_hp": u.max_hp,
				"vp": u.vp,
				"tl_initial": u.tl_initial,
				"tl_current": u.tl_initial,
				"movement": u.movement,
				"shield": u.shield,
				"status": GameState.UnitStatus.RESERVA,
				"position": Vector2i(-1, -1),
				"energy": u.energy,
				"weapons": [
					{
						"name": w.weapon_name,
						"type": w.weapon_type,
						"tl_cost": w.tl_cost,
						"range": w.range,
						"strength": w.strength,
						"effect_normal": w.effect_normal,
						"effect_critical": w.effect_critical
					} for w in u.weapons
				],
				"abilities": [u.ability_id],
				"defeated_this_activation": false
			})
	return result

# Busca UnitData por ID en la lista.
func unit_data_lookup(all_units: Array[UnitData], unit_id: String) -> UnitData:
	for u in all_units:
		if u.unit_id == unit_id:
			return u
	return null

# Encuentra el ID de unidad en una posición dada.
func _find_unit_id_by_position(game_state: GameState, pos: Vector2i) -> String:
	for p in game_state.players:
		for u in p["units"]:
			if u["position"] == pos and u["status"] == GameState.UnitStatus.DESPLEGADA:
				return u["id"]
	return ""

# Convierte coordenada Vector2i a string para diccionarios.
func _hash(pos: Vector2i) -> String:
	return "%d,%d" % [pos.x, pos.y]

# ----------------------------------------------------------------
# IA simple (clase auxiliar para decisiones)
# ----------------------------------------------------------------

class_name SimpleAI
extends RefCounted

func _init() -> void:
	pass

# Placeholder para futura IA más sofisticada.
# En v0.1 la lógica de decisión está en FairnessSimulator._decide_ai_action.
func decide_action() -> String:
	return "pass"
