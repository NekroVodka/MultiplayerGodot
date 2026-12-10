extends Node3D

class_name BoardManager

@export var hex_tile_scene: PackedScene
@export var unit_token_scene: PackedScene
@export var base_scene: PackedScene
@export var objective_marker_scene: PackedScene
@export var timeline_track_scene: PackedScene
@export var victory_screen_scene: PackedScene
@export var game_state: GameState
@export var hex_size: float = 1.0
@export var highlight_color: Color = Color(0.0, 1.0, 0.0, 0.4)
@export var selected_color: Color = Color(0.0, 0.0, 1.0, 0.4)
@export var enemy_color: Color = Color(1.0, 0.0, 0.0, 0.4)

var hex_grid: HexGrid
var tiles: Dictionary = {}
var unit_tokens: Dictionary = {}
var unit_positions: Dictionary = {}  # {"q,r": unit_id} para búsqueda rápida de ocupación
var bases: Dictionary = {}  # {player_id: BaseToken}
var objective_markers: Dictionary = {}  # {objective_id: ObjectiveMarker node}
var objectives: Array[Dictionary] = []
var selected_unit_id: String = ""
var selected_unit_pos: Vector2i = Vector2i(-1, -1)
var valid_move_hexes: Array[Vector2i] = []
var movement: Movement
var hex_grid_logic: HexGrid
var timeline_track: TimelineTrack
var combat_manager: CombatManager
var tactics_manager: TacticsManager
var tactics_deck: TacticsDeck
var garrison_system: GarrisonSystem
var status_effects: StatusEffects
var ability_system: AbilitySystem
var victory_screen: VictoryScreen
var terrain_map: Dictionary = {}  # {"q,r": tipo_terreno} para penalidades de movimiento

var _hovered_tile: HexTile = null

var reserve_units: Dictionary = {}  # {player_id: [unit_id, ...]} unidades en reserva sin token en tablero
var phase_1_cards_drawn: bool = false  # ¿Ya se robaron las 3 cartas al final de Phase 1?

func _ready() -> void:
	hex_grid_logic = HexGrid.new()
	movement = Movement.new()
	_build_board()
	_place_bases()
	# El timeline_track se asigna desde main.gd, no se instancia aquí
	# (un nodo Control no puede ser hijo de un Node3D)

func _build_board() -> void:
	var hexes := hex_grid_logic.get_map_hexes()
	for h in hexes:
		var tile := hex_tile_scene.instantiate()
		tile.name = "Hex_%d,%d" % [h.x, h.y]
		tile.axial_q = h.x
		tile.axial_r = h.y
		tile.terrain_type = HexTile.TerrainType.PLAIN
		tile.elevation = 0
		tile.position = hex_grid_logic.axial_to_world(h.x, h.y, hex_size)
		tile.clicked.connect(_on_hex_clicked)
		tile.hovered.connect(_on_hex_hovered)
		tile.unhovered.connect(_on_hex_unhovered)
		add_child(tile)
		tiles["%d,%d" % [h.x, h.y]] = tile
		terrain_map["%d,%d" % [h.x, h.y]] = tile.terrain_type

func _place_bases() -> void:
	var base_a_pos := Vector2i(-4, 0)
	var base_b_pos := Vector2i(4, 0)

	if base_scene:
		var base_a := base_scene.instantiate()
		base_a.name = "Base_A"
		base_a.position = hex_grid_logic.axial_to_world(base_a_pos.x, base_a_pos.y, hex_size)
		add_child(base_a)
		bases[GameState.PLAYER_A] = base_a

		var base_b := base_scene.instantiate()
		base_b.name = "Base_B"
		base_b.position = hex_grid_logic.axial_to_world(base_b_pos.x, base_b_pos.y, hex_size)
		add_child(base_b)
		bases[GameState.PLAYER_B] = base_b

func initialize_reserve(player_a_unit_ids: Array[String], player_b_unit_ids: Array[String]) -> void:
	reserve_units = {
		GameState.PLAYER_A: player_a_unit_ids.duplicate(),
		GameState.PLAYER_B: player_b_unit_ids.duplicate(),
	}

func get_base_position(player_id: int) -> Vector2i:
	if player_id == GameState.PLAYER_A:
		return Vector2i(-4, 0)
	elif player_id == GameState.PLAYER_B:
		return Vector2i(4, 0)
	return Vector2i(0, 0)

func deploy_unit_from_reserve(unit_id: String) -> bool:
	if not game_state:
		return false

	var player_id := _get_unit_player_id(unit_id)
	if not reserve_units.has(player_id):
		return false
	var reserve_list := reserve_units[player_id]
	if not reserve_list.has(unit_id):
		return false  # Ya no está en reserva

	var base_pos := get_base_position(player_id)
	var base_key := "%d,%d" % [base_pos.x, base_pos.y]

	# Verificar que el hex de la Base no esté ocupado
	if unit_positions.has(base_key):
		return false  # Base bloqueada, no se puede desplegar

	# Colocar token en el hex de la Base
	place_unit(unit_id, base_pos.x, base_pos.y, player_id)

	# Remover de reserva
	reserve_list.erase(unit_id)

	# Marcar como desplegada en GameState
	var u := game_state.get_unit(unit_id)
	if u != {}:
		u["status"] = GameState.UnitStatus.DESPLEGADA
		u["position"] = Vector2i(base_pos.x, base_pos.y)
		game_state.all_units[unit_id] = u

	return true

func is_in_reserve(unit_id: String) -> bool:
	for player_id in reserve_units.keys():
		if reserve_units[player_id].has(unit_id):
			return true
	return false

func get_reserve_units_for_player(player_id: int) -> Array[String]:
	if reserve_units.has(player_id):
		return reserve_units[player_id].duplicate()
	return []

func initialize_timeline_from_game_state(gs: GameState) -> void:
	if not timeline_track:
		return

	game_state = gs

	# Colocar tokens iniciales en el TimelineTrack según tl_initial de cada unidad
	for p in gs.players:
		var player_id := p["id"]
		var tokens := p["timeline_tokens"]
		for unit_id in tokens.keys():
			var space_index := tokens[unit_id]
			timeline_track.place_token(player_id, unit_id, space_index)

	timeline_track.set_game_state(gs)
	timeline_track.set_current_player(GameState.PLAYER_A)
	timeline_track.set_current_space(0)

	# Instanciar VictoryScreen si no existe
	if victory_screen_scene and not victory_screen:
		victory_screen = victory_screen_scene.instantiate()
		get_tree().get_root().add_child(victory_screen)
		victory_screen.restart_requested.connect(_on_restart_requested)

	# Instanciar objetivos si existen en game_state
	if gs.objectives.size() > 0 and objective_marker_scene:
		setup_objective_markers(gs.objectives)

func advance_timeline_for_unit(unit_id: String, tl_cost: int) -> void:
	if not game_state or not timeline_track:
		return

	var player_id := _get_unit_player_id(unit_id)
	var current_tl := game_state.get_unit_tl(unit_id)

	# Siempre avanzar al menos 1 espacio en el Timeline (incluso si el coste es 0)
	# Esto evita que una unidad quede "varada" sin activarse nunca
	var effective_tl_cost := max(1, tl_cost)
	var new_tl := (current_tl + effective_tl_cost) % GameState.TIMELINE_SPACES

	# Marcar unidad como usada en este espacio de Timeline
	game_state.mark_unit_used_this_space(unit_id)

	# Mover token visual en el TimelineTrack
	timeline_track.move_token(player_id, unit_id, current_tl, new_tl)

	# Actualizar GameState con el coste real
	game_state.advance_unit_tl(unit_id, tl_cost)

	# Alternar jugador solo si hubo coste TL > 0 (Advance gratis no cambia de jugador)
	var phase_before := game_state.current_phase
	var next_player := player_id
	if tl_cost > 0:
		next_player := 1 - player_id
		game_state.active_player_id = next_player
		timeline_track.set_current_player(next_player)

	# Limpiar efectos de activación (Disarm, Slow, etc. duran una activación)
	if status_effects:
		status_effects.clear_activation_effects()

	# Si no hay unidades activables en el espacio actual, avanzar espacio automáticamente
	var next_unit := game_state.get_next_activatable_unit()
	if next_unit == "":
		if game_state.advance_space_if_no_units():
			timeline_track.set_current_space(game_state.current_timeline_space)

			# Si cambió de phase, puntuar objetivos
			if game_state.current_phase > phase_before:
				score_phase_end()
				timeline_track.unit_ready_to_activate.emit(game_state.active_player_id, "")
			else:
				# Volver a intentar obtener unidad activable
				var next_unit_2 := game_state.get_next_activatable_unit()
				if next_unit_2 != "":
					timeline_track.unit_ready_to_activate.emit(game_state.active_player_id, next_unit_2)

# Configurar marcadores visuales de objetivos en el tablero
func setup_objective_markers(mission_objectives: Array[Dictionary]) -> void:
	objectives = mission_objectives.duplicate()

	for obj in objectives:
		var pos := obj["position"]
		var tile := tiles["%d,%d" % [pos.x, pos.y]]
		if not tile:
			continue

		# Crear marcador visual de objetivo
		if objective_marker_scene:
			var marker := objective_marker_scene.instantiate()
			marker.name = "Objective_%s" % [obj["id"]]
			marker.position = hex_grid_logic.axial_to_world(pos.x, pos.y, hex_size)
			marker.modulate = Color(1, 1, 0, 0.6)  # Amarillo = neutral
			add_child(marker)
			objective_markers[obj["id"]] = marker

		# Resaltar el tile del objetivo
		tile.set_highlight(true, Color(1, 1, 0, 0.3))

# Actualizar control de objetivos después de que una unidad termina su activación
func update_objectives_after_activation(unit_id: String) -> void:
	if not game_state or objectives.is_empty():
		return

	var unit := game_state.get_unit(unit_id)
	if unit == {}:
		return

	var unit_pos := unit["position"]
	var unit_player := unit["player_id"]

	# Notificar a Objectives que esta unidad disputa objetivos adyacentes
	# Usamos la lógica de game_state.resolve_objectives si existe, o hacemos nuestra propia validación
	# Por ahora, actualizamos los marcadores visuales según vp_total actual
	_refresh_objective_visuals()

# Refrescar visuales de objetivos según control actual
func _refresh_objective_visuals() -> void:
	if not game_state:
		return

	for obj in objectives:
		var obj_id := obj["id"]
		var marker := objective_markers[obj_id] if objective_markers.has(obj_id) else null
		if not marker:
			continue

		# Determinar controlador basado en vp_total o lógica de game_state
		# Por simplicidad, usamos el controller almacenado en el objetivo si existe
		var controller := obj["controller"] if obj.has("controller") else -1

		if controller == GameState.PLAYER_A:
			marker.modulate = Color(0.4, 0.4, 1, 0.8)  # Azul = Jugador A
		elif controller == GameState.PLAYER_B:
			marker.modulate = Color(1, 0.4, 0.4, 0.8)  # Rojo = Jugador B
		else:
			marker.modulate = Color(1, 1, 0, 0.6)  # Amarillo = Neutral

# Puntuación al final de Phase
func score_phase_end() -> void:
	if not game_state:
		return

	# Resolver objetivos y aplicar VP en GameState
	game_state.resolve_objectives()

	# Sincronizar controladores de objetivos desde GameState a BoardManager
	for gs_obj in game_state.objectives:
		var gs_id := gs_obj["id"] if gs_obj.has("id") else ""
		var gs_controller := gs_obj["controller"] if gs_obj.has("controller") else -1
		for bm_obj in objectives:
			if bm_obj.has("id") and bm_obj["id"] == gs_id:
				bm_obj["controller"] = gs_controller
				break

	var p_a := game_state.get_player(GameState.PLAYER_A)
	var p_b := game_state.get_player(GameState.PLAYER_B)
	var vp_a := p_a["vp_total"] if p_a.has("vp_total") else 0
	var vp_b := p_b["vp_total"] if p_b.has("vp_total") else 0

	# Robar 3 cartas al final de Phase 1 (regla de Gundam Assemble)
	if game_state.current_phase == 2 and not phase_1_cards_drawn:
		if tactics_manager:
			var drawn := tactics_manager.draw_phase_1_cards_for_both_players()
			print("board_manager: Fase 1 terminada. Robadas %d cartas para Jugador A, %d para Jugador B" % [drawn.player_a, drawn.player_b])
		phase_1_cards_drawn = true

	# Actualizar marcadores visuales
	_refresh_objective_visuals()

	# Verificar si terminó la partida (después de Phase 2)
	if game_state.current_phase > GameState.NUM_PHASES:
		_show_victory_screen(vp_a, vp_b)
	else:
		# Actualizar TimelineTrack visual con el espacio actual de la nueva phase
		timeline_track.set_current_space(game_state.current_timeline_space)

# Mostrar pantalla de victoria
func _show_victory_screen(vp_a: int, vp_b: int) -> void:
	if not victory_screen:
		return

	var winner_id := -1
	if vp_a > vp_b:
		winner_id = GameState.PLAYER_A
	elif vp_b > vp_a:
		winner_id = GameState.PLAYER_B
	else:
		# Empate: gana quien actuó en último lugar
		winner_id = game_state.active_player_id

	victory_screen.show_victory(winner_id, vp_a, vp_b)

func _on_restart_requested() -> void:
	# Reiniciar partida completa
	get_tree().reload_current_scene()

# Remover unidad derrotada del tablero visual y de unit_positions
func remove_defeated_unit(unit_id: String) -> void:
	if not unit_tokens.has(unit_id):
		return

	var token := unit_tokens[unit_id]
	var key := "%d,%d" % [token.axial_q, token.axial_r]
	unit_positions.erase(key)

	token.queue_free()
	unit_tokens.erase(unit_id)

func _find_unit_id_at_position(pos: Vector2i) -> String:
	if board_manager:
		return board_manager.unit_positions["%d,%d" % [pos.x, pos.y]] if board_manager.unit_positions.has("%d,%d" % [pos.x, pos.y]) else ""
	return ""

func on_unit_activated(unit_id: String) -> void:
	if not game_state:
		return

	# Cuando se activa una unidad en reserva, desplegarla desde Base automáticamente
	if is_in_reserve(unit_id):
		var success := deploy_unit_from_reserve(unit_id)
		if success:
			# Después del despliegue, la unidad debe moverse al menos 1 hex (regla del reglamento)
			var token := unit_tokens[unit_id]
			if token:
				selected_unit_id = unit_id
				selected_unit_pos = Vector2i(token.axial_q, token.axial_r)
				# Forzar movimiento: resaltar hexes adyacentes válidos
				valid_move_hexes = []
				var neighbors := hex_grid_logic.get_neighbors(token.axial_q, token.axial_r)
				var occupied_hexes := _get_occupied_hexes(exclude_unit_id: unit_id)
				var enemy_hexes := _get_enemy_hexes(unit_id)
				var unit_elevation := _get_elevation_at(token.axial_q, token.axial_r)
				var unit_info := _get_unit_info(unit_id)
				var base_movement := unit_info["movement"] if unit_info else 3

				# Aplicar bonus de Speed de mejoras/cartas tácticas
				var speed_bonus := 0
				if game_state:
					var u := game_state.get_unit(unit_id)
					if u != {}:
						speed_bonus = u["speed_upgrade"] if u.has("speed_upgrade") else 0

				# Aplicar estado Slow: Advance = 0
				var is_slowed := false
				if status_effects and status_effects.has_effect(unit_id, StatusEffects.EffectType.SLOW):
					is_slowed = true
					status_effects.clear_unit_effects(unit_id)

				var total_movement := base_movement + speed_bonus
				if is_slowed:
					total_movement = 0

				for n in neighbors:
					if not _is_hex_passable(n):
						continue
					if unit_positions.has("%d,%d" % [n.x, n.y]):
						continue
					var validation := movement.validate_advance(
						Vector2i(token.axial_q, token.axial_r), n, total_movement,
						occupied_hexes, enemy_hexes, _elevation_map(), _terrain_map(), unit_elevation
					)
					if validation["valid"]:
						valid_move_hexes.append(n)
						var tile := tiles["%d,%d" % [n.x, n.y]]
						if tile:
							tile.set_highlight(true, highlight_color)

				var base_tile := tiles["%d,%d" % [token.axial_q, token.axial_r]]
				if base_tile:
					base_tile.set_highlight(true, selected_color)

func _on_hex_clicked(q: int, r: int) -> void:
	if not game_state:
		return

	var target := Vector2i(q, r)

	# 1. Si hay un ataque en curso (combat_manager), verificar si el hex es un objetivo válido
	if combat_manager and combat_manager.selected_attacker_id != "":
		var target_unit_id := _find_unit_id_at_position(target)
		if target_unit_id != "":
			# Verificar si es un objetivo de ataque válido (unidad)
			for t in combat_manager.valid_targets:
				if t["position"] == target:
					combat_manager.execute_attack(target_unit_id)
					return
		# Verificar si hay un Garrison enemigo en esta posición
		if garrison_system:
			var garrison := garrison_system.get_garrison_at(target)
			if garrison != {} and garrison["owner_player_id"] != attacker["player_id"]:
				# Verificar que sea un objetivo válido (en rango y línea de visión)
				# Para simplificar, verificamos si está en los valid_targets del combat_manager
				for t in combat_manager.valid_targets:
					if t["position"] == target:
						combat_manager.execute_attack(garrison["id"])
						return

	# 2. Movimiento normal de unidad seleccionada
	if selected_unit_id != "":
		if valid_move_hexes.has(target):
			_attempt_move_selected_unit(q, r)
			_clear_selection()
		else:
			_clear_selection()
			_check_select_unit(q, r)
	else:
		_check_select_unit(q, r)

func _on_hex_hovered(q: int, r: int) -> void:
	var tile := tiles["%d,%d" % [q, r]]
	if tile and tile != _hovered_tile:
		if _hovered_tile:
			_hovered_tile.set_highlight(false)
		_hovered_tile = tile
		_hovered_tile.set_highlight(true, Color(1, 1, 0, 0.2))

func _on_hex_unhovered(q: int, r: int) -> void:
	var tile := tiles["%d,%d" % [q, r]]
	if tile and tile == _hovered_tile:
		tile.set_highlight(false)
		_hovered_tile = null

func _check_select_unit(q: int, r: int) -> void:
	if not game_state or not timeline_track:
		return

	var unit_id := unit_positions["%d,%d" % [q, r]]
	if unit_id != "":
		var token := unit_tokens[unit_id]
		# Solo permitir seleccionar unidades del jugador actual Y en el espacio de Timeline actual
		if _get_unit_player_id(unit_id) == game_state.active_player_id:
			var unit_tl := game_state.get_unit_tl(unit_id)
			if unit_tl >= 0 and unit_tl == game_state.current_timeline_space:
				_select_unit(unit_id, q, r)

func _select_unit(unit_id: String, q: int, r: int) -> void:
	selected_unit_id = unit_id
	selected_unit_pos = Vector2i(q, r)

	var unit_info := _get_unit_info(unit_id)
	var base_movement := unit_info["movement"] if unit_info else 3

	# Aplicar bonus de Speed de mejoras/cartas tácticas
	var speed_bonus := 0
	if game_state:
		var u := game_state.get_unit(unit_id)
		if u != {}:
			speed_bonus = u["speed_upgrade"] if u.has("speed_upgrade") else 0

	# Aplicar estado Slow: Advance = 0
	var is_slowed := false
	if status_effects and status_effects.has_effect(unit_id, StatusEffects.EffectType.SLOW):
		is_slowed = true
		status_effects.clear_unit_effects(unit_id)  # Slow se consume al usarse

	var total_movement := base_movement + speed_bonus
	if is_slowed:
		total_movement = 0

	# Calcular hexes válidos usando Movement.validate_advance()
	var occupied_hexes := _get_occupied_hexes(exclude_unit_id: unit_id)
	var enemy_hexes := _get_enemy_hexes(unit_id)
	var unit_elevation := _get_elevation_at(q, r)

	valid_move_hexes = []
	var all_in_range := hex_grid_logic.get_hexes_in_range(Vector2i(q, r), total_movement)

	for target in all_in_range:
		if target == Vector2i(q, r):
			continue
		if not _is_hex_passable(target):
			continue
		if unit_positions.has("%d,%d" % [target.x, target.y]):
			continue  # No se puede terminar en hex ocupado

		var validation := movement.validate_advance(
			Vector2i(q, r), target, total_movement,
			occupied_hexes, enemy_hexes,
			_elevation_map(), _terrain_map(), unit_elevation
		)

	for target in all_in_range:
		if target == Vector2i(q, r):
			continue
		if not _is_hex_passable(target):
			continue
		if unit_positions.has("%d,%d" % [target.x, target.y]):
			continue  # No se puede terminar en hex ocupado

		var validation := movement.validate_advance(
			Vector2i(q, r), target, base_movement,
			occupied_hexes, enemy_hexes,
			_elevation_map(), _terrain_map(), unit_elevation
		)

		if validation["valid"]:
			valid_move_hexes.append(target)
			var tile := tiles["%d,%d" % [target.x, target.y]]
			if tile:
				tile.set_highlight(true, highlight_color)

	var current_tile := tiles["%d,%d" % [q, r]]
	if current_tile:
		current_tile.set_highlight(true, selected_color)

	# Iniciar modo ataque si la unidad tiene armas y combat_manager está disponible
	if combat_manager:
		var unit := game_state.get_unit(unit_id) if game_state else {}
		if unit != {} and unit.has("weapons") and unit["weapons"].size() > 0:
			combat_manager.start_attack(unit_id)

	# Permitir jugar cartas Command durante la activación (máximo 1 por activación)
	if tactics_manager and tactics_manager.can_play_command_this_activation(game_state.active_player_id):
		var unit := game_state.get_unit(unit_id) if game_state else {}
		if unit != {}:
			# Verificar si la unidad tiene cartas Command disponibles en su mazo
			var deck := tactics_deck
			if deck:
				# Por ahora, permitir jugar cualquier carta Command de la mano
				# En una implementación completa, se mostraría una UI para seleccionar la carta
				pass

func _attempt_move_selected_unit(q: int, r: int) -> void:
	if unit_tokens.has(selected_unit_id):
		var token := unit_tokens[selected_unit_id]
		var old_key := "%d,%d" % [token.axial_q, token.axial_r]
		unit_positions.erase(old_key)

		token.axial_q = q
		token.axial_r = r
		token.position = hex_grid_logic.axial_to_world(q, r, hex_size)

		var new_key := "%d,%d" % [q, r]
		unit_positions[new_key] = selected_unit_id
		selected_unit_pos = Vector2i(q, r)

		# Resolver disputa de objetivos después del movimiento
		update_objectives_after_activation(selected_unit_id)

		# Advance no cuesta TL en v0.1 simplificado, pero se consume el turno
		# Avanzar Timeline y alternar jugador
		var tl_cost := 0  # Advance no tiene coste TL en v0.1
		advance_timeline_for_unit(selected_unit_id, tl_cost)

func _clear_selection() -> void:
	selected_unit_id = ""
	selected_unit_pos = Vector2i(-1, -1)
	valid_move_hexes.clear()
	for tile in tiles.values():
		tile.set_highlight(false)

func place_unit(unit_id: String, q: int, r: int, player_id: int = GameState.PLAYER_A) -> void:
	if unit_tokens.has(unit_id):
		unit_tokens[unit_id].queue_free()
		unit_tokens.erase(unit_id)

	var token := unit_token_scene.instantiate()
	token.name = "Unit_%s" % [unit_id]
	token.unit_id = unit_id
	token.axial_q = q
	token.axial_r = r
	token.position = hex_grid_logic.axial_to_world(q, r, hex_size)

	# Color por jugador para distinción visual
	var mesh := token
	if mesh is MeshInstance3D:
		mesh.modulate = Color(0.4, 0.4, 1, 1) if player_id == GameState.PLAYER_A else Color(1, 0.4, 0.4, 1)

	add_child(token)
	unit_tokens[unit_id] = token
	unit_positions["%d,%d" % [q, r]] = unit_id

func _get_occupied_hexes(exclude_unit_id: String = "") -> Array[Vector2i]:
	var result := []
	for uid in unit_tokens.keys():
		if uid == exclude_unit_id:
			continue
		var token := unit_tokens[uid]
		if token.axial_q != -1 and token.axial_r != -1:
			result.append(Vector2i(token.axial_q, token.axial_r))
	# Agregar posiciones de Garrisons (bloquean movimiento)
	if garrison_system:
		for g in garrison_system.garrisons:
			if not g["is_defeated"] and not g["is_rescued"]:
				result.append(g["position"])
	return result

func _get_enemy_hexes(unit_id: String) -> Array[Vector2i]:
	var result := []
	var unit_player := _get_unit_player_id(unit_id)
	for uid in unit_tokens.keys():
		if uid == unit_id:
			continue
		var token := unit_tokens[uid]
		if _get_unit_player_id(uid) != unit_player and token.axial_q != -1 and token.axial_r != -1:
			result.append(Vector2i(token.axial_q, token.axial_r))
	# Agregar posiciones de Garrisons enemigos (causan Engagement y bloquean)
	if garrison_system:
		for g in garrison_system.garrisons:
			if not g["is_defeated"] and not g["is_rescued"] and g["owner_player_id"] != unit_player:
				result.append(g["position"])
	return result

func _get_unit_player_id(unit_id: String) -> int:
	if unit_id.begins_with("unit_a"):
		return GameState.PLAYER_A
	elif unit_id.begins_with("unit_b"):
		return GameState.PLAYER_B
	return GameState.PLAYER_A

func _is_hex_passable(pos: Vector2i) -> bool:
	var tile := tiles["%d,%d" % [pos.x, pos.y]]
	if tile:
		return tile.is_passable()
	return true

func _get_elevation_at(q: int, r: int) -> int:
	var tile := tiles["%d,%d" % [q, r]]
	if tile:
		return tile.elevation
	return 0

func _elevation_map() -> Dictionary:
	var elev_map := Dictionary()
	for key in tiles.keys():
		var tile := tiles[key]
		if tile:
			elev_map[key] = tile.elevation
	return elev_map

func _terrain_map() -> Dictionary:
	return terrain_map.duplicate()

func _get_unit_info(unit_id: String) -> Dictionary:
	var unit_data := UnitData.new()
	var all_units := unit_data.get_all_placeholders()
	for u in all_units:
		if u.unit_id == unit_id:
			return {
				"unit_id": u.unit_id,
				"unit_name": u.unit_name,
				"movement": u.movement,
				"max_hp": u.max_hp,
				"faction": u.faction
			}
	return {
		"unit_id": unit_id,
		"unit_name": "Unknown",
		"movement": 3,
		"max_hp": 5,
		"faction": "Unknown"
	}

func set_terrain(q: int, r: int, terrain_type: int, elevation: int = 0) -> void:
	var tile := tiles["%d,%d" % [q, r]]
	if tile:
		tile.terrain_type = terrain_type
		tile.elevation = elevation
		tile._apply_terrain_color()

func setup_scenario_objectives(mission_objectives: Array[Dictionary]) -> void:
	objectives = mission_objectives
	for obj in objectives:
		var pos := obj["position"]
		var tile := tiles["%d,%d" % [pos.x, pos.y]]
		if tile:
			tile.set_highlight(true, Color(1, 1, 0, 0.3))  # Amarillo para objetivos

func get_selected_unit() -> String:
	return selected_unit_id

func get_current_player() -> int:
	if game_state:
		return game_state.active_player_id
	return GameState.PLAYER_A

func set_current_player(player_id: int) -> void:
	if game_state:
		game_state.active_player_id = player_id
	_clear_selection()
