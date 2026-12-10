class_name CombatManager
extends Node

@export var combat_result_scene: PackedScene
@export var hex_tile_scene: PackedScene
@export var hex_size: float = 1.0

var board_manager: BoardManager
var game_state: GameState
var combat_result: CombatResult
var hex_grid_logic: HexGrid
var combat_validation: CombatValidation
var combat_resolver: CombatResolver
var garrison_system: GarrisonSystem

var selected_attacker_id: String = ""
var selected_weapon_index: int = 0
var valid_targets: Array[Dictionary] = []
var highlight_tiles: Array[Node3D] = []

func _ready() -> void:
	hex_grid_logic = HexGrid.new()
	combat_validation = CombatValidation.new()
	combat_resolver = CombatResolver.new()

	# Instanciar CombatResult
	if combat_result_scene:
		combat_result = combat_result_scene.instantiate()
		get_tree().get_root().add_child(combat_result)
		combat_result.combat_ended.connect(_on_combat_ended)
		combat_result.hide()

func set_board_manager(bm: BoardManager) -> void:
	board_manager = bm

func set_game_state(gs: GameState) -> void:
	game_state = gs

# Iniciar un ataque desde una unidad
func start_attack(attacker_id: String, weapon_index: int = 0) -> void:
	if not game_state or not board_manager:
		return

	selected_attacker_id = attacker_id
	var unit := game_state.get_unit(attacker_id)
	if unit == {}:
		return

	var weapons := unit.has("weapons") ? unit["weapons"] : []
	if weapons.is_empty():
		return

	# Validar que el índice de arma esté en rango
	if weapon_index < 0 or weapon_index >= weapons.size():
		weapon_index = 0

	selected_weapon_index = weapon_index
	_show_attack_targets(attacker_id, weapons[selected_weapon_index])

# Obtener la lista de armas de una unidad para selección externa
func get_attacker_weapons(attacker_id: String) -> Array[Dictionary]:
	if not game_state:
		return []
	var unit := game_state.get_unit(attacker_id)
	if unit == {}:
		return []
	return unit.has("weapons") ? unit["weapons"] : []

func _show_attack_targets(attacker_id: String, weapon: Dictionary) -> void:
	if not game_state or not board_manager:
		return

	var attacker := game_state.get_unit(attacker_id)
	if attacker == {}:
		return

	var attacker_pos := attacker["position"]
	var attacker_elev := _get_elevation_at(attacker_pos.x, attacker_pos.y)
	var weapon_range := weapon.has("range") ? weapon["range"] : 1
	var weapon_type := weapon.has("type") ? weapon["type"] : "ranged"

	# Obtener unidades enemigas desplegadas
	var enemy_player := 1 - attacker["player_id"]
	var enemy_units := game_state.get_deployed_units(enemy_player)

	# Construir lista de objetivos para validación
	var targets := []
	for enemy in enemy_units:
		var enemy_pos := enemy["position"]
		if enemy_pos == Vector2i(-1, -1):
			continue
		var enemy_elev := _get_elevation_at(enemy_pos.x, enemy_pos.y)
		targets.append({
			"position": enemy_pos,
			"elevation": enemy_elev,
			"player_id": enemy["player_id"],
			"unit_id": enemy["id"]
		})

	# Agregar Garrisons enemigos como objetivos válidos
	if garrison_system:
		for g in garrison_system.garrisons:
			if not g["is_defeated"] and not g["is_rescued"] and g["owner_player_id"] != attacker["player_id"]:
				var g_pos := g["position"]
				var g_elev := _get_elevation_at(g_pos.x, g_pos.y)
				targets.append({
					"position": g_pos,
					"elevation": g_elev,
					"player_id": g["owner_player_id"],
					"unit_id": g["id"],  # Usar el ID del Garrison como unit_id
					"is_garrison": true
				})

	# Obtener hexes ocupados (para LOS)
	var occupied_hexes := board_manager._get_occupied_hexes(exclude_unit_id: attacker_id)

	# Validar objetivos
	valid_targets = combat_validation.get_valid_targets(
		attacker_pos,
		attacker_elev,
		weapon_range,
		targets,
		attacker["player_id"],
		occupied_hexes,
		_elevation_map()
	)

	# Resaltar objetivos válidos en el tablero
	_clear_highlights()
	for target in valid_targets:
		var pos := target["position"]
		var tile := board_manager.tiles["%d,%d" % [pos.x, pos.y]]
		if tile:
			tile.set_highlight(true, Color(1, 0, 0, 0.5))  # Rojo para enemigos
			highlight_tiles.append(tile)

	# Resaltar al atacante
	var attacker_tile := board_manager.tiles["%d,%d" % [attacker_pos.x, attacker_pos.y]]
	if attacker_tile:
		attacker_tile.set_highlight(true, Color(0, 1, 0, 0.5))  # Verde para atacante
		highlight_tiles.append(attacker_tile)

func _get_elevation_at(q: int, r: int) -> int:
	if board_manager:
		return board_manager._get_elevation_at(q, r)
	return 0

func _elevation_map() -> Dictionary:
	if board_manager:
		return board_manager._elevation_map()
	return {}

func _clear_highlights() -> void:
	for tile in highlight_tiles:
		if tile:
			tile.set_highlight(false)
	highlight_tiles.clear()

# Ejecutar ataque contra un objetivo específico
# Sigue la secuencia oficial de Gundam Assemble:
# 1. Declarar ataque → 2. Elegir arma y objetivo → 3. Pagar TL →
# 4. Respuestas Before Attack Roll → 5. Tirar dados →
# 6. Respuestas After Attack Roll → 7. Efectos críticos →
# 8. Aplicar daño → 9. Respuestas After Combat Damage
func execute_attack(target_unit_id: String) -> void:
	if not game_state or not board_manager or not combat_result:
		return

	var attacker := game_state.get_unit(selected_attacker_id)
	if attacker == {}:
		return

	# Verificar si el objetivo es un Garrison (1 HP, derrotar otorga 2 VP)
	var garrison := garrison_system.get_garrison_by_id(target_unit_id) if garrison_system else {}
	if garrison != {}:
		# Ataque a Garrison: 1 HP, derrotar otorga 2 VP
		var attacker_player := attacker["player_id"]
		var garrison_owner := garrison["owner_player_id"]
		
		# Solo se puede atacar a Garrisons enemigos
		if garrison_owner == attacker_player:
			return  # No se puede atacar a Garrison propio

		# Pagar coste TL
		var tl_cost := weapon.has("tl_cost") ? weapon["tl_cost"] : 0
		board_manager.advance_timeline_for_unit(selected_attacker_id, tl_cost)

		# Derrotar el Garrison (1 HP, siempre se derrota con cualquier ataque)
		garrison_system.defeat_garrison(target_unit_id)

		# Otorgar 2 VP al jugador que lo derrotó
		if game_state:
			var attacker_player_data := game_state.get_player(attacker_player)
			if attacker_player_data != {}:
				var current_vp := attacker_player_data.has("vp_total") ? attacker_player_data["vp_total"] : 0
				attacker_player_data["vp_total"] = current_vp + 2

		# Remover del tablero visual
		if board_manager:
			board_manager.remove_defeated_unit(target_unit_id)

		# Mostrar resultado
		if combat_result:
			combat_result.show_result({
				"attacker_id": selected_attacker_id,
				"target_id": target_unit_id,
				"target_type": "garrison",
				"damage_dealt": 1,
				"target_defeated": true,
				"victory_points_gained": 2,
				"reason": "Garrison derrotado"
			})

		# Limpiar
		_clear_highlights()
		if board_manager:
			board_manager._clear_selection()
		selected_attacker_id = ""
		valid_targets.clear()
		return

	# El objetivo es una unidad normal
	var target := game_state.get_unit(target_unit_id)
	if target == {}:
		return

	var weapons := attacker.has("weapons") ? attacker["weapons"] : []
	if selected_weapon_index >= weapons.size():
		return

	var weapon := weapons[selected_weapon_index]

	# Encontrar el objetivo validado con su accuracy_modifier
	var accuracy_mod := 0
	for t in valid_targets:
		var t_unit_id := _find_unit_id_at_position(t["position"])
		if t_unit_id == target_unit_id:
			accuracy_mod := t.has("accuracy_modifier") ? t["accuracy_modifier"] : 0
			break

	# Contexto de ataque para cartas de respuesta
	var attack_context := {
		"attacker_id": selected_attacker_id,
		"target_id": target_unit_id,
		"weapon": weapon,
		"accuracy_modifier": accuracy_mod,
		"damage_bonus": 0,
		"damage_reduction": 0,
		"strength_bonus": 0,
		"destroy_upgrade_attacker": false,
		"destroy_upgrades_targets": false,
		"prevent_defeat": false,
		"hp_after_defeat": 0,
		"sacrificial_overload": false
	}

	# Paso 3: Pagar coste TL y avanzar Timeline (usa board_manager para mantener consistencia)
	var tl_cost := weapon.has("tl_cost") ? weapon["tl_cost"] : 0
	board_manager.advance_timeline_for_unit(selected_attacker_id, tl_cost)

	# Paso 4: Respuestas Before Attack Roll (cartas y habilidades)
	if tactics_manager:
		tactics_manager.play_response_card(attacker["player_id"], "limiter_release", TacticsCard.TriggerTiming.BEFORE_ATTACK_ROLL, attack_context)
		tactics_manager.play_response_card(attacker["player_id"], "breaking_blow", TacticsCard.TriggerTiming.BEFORE_ATTACK_ROLL, attack_context)
		tactics_manager.play_response_card(attacker["player_id"], "neutralize", TacticsCard.TriggerTiming.BEFORE_ATTACK_ROLL, attack_context)

	# Aplicar modificadores de fuerza y daño del contexto
	var strength_bonus := attack_context.has("strength_bonus") ? attack_context["strength_bonus"] : 0
	var damage_bonus := attack_context.has("damage_bonus") ? attack_context["damage_bonus"] : 0

	# Paso 5: Resolver ataque con dados
	var result := combat_resolver.resolve_attack(
		selected_attacker_id,
		target_unit_id,
		weapon,
		accuracy_mod,
		game_state,
		null,  # rng (no determinista en juego normal)
		strength_bonus,
		damage_bonus
	)

	# Paso 6: Respuestas After Attack Roll (cartas y habilidades)
	if tactics_manager:
		tactics_manager.play_response_card(attacker["player_id"], "strikethrough", TacticsCard.TriggerTiming.AFTER_ATTACK_ROLL, attack_context)
		tactics_manager.play_response_card(attacker["player_id"], "quick_block", TacticsCard.TriggerTiming.AFTER_ATTACK_ROLL, attack_context)

	# Aplicar efectos críticos una sola vez por ataque
	if result.has("criticals") and result["criticals"] > 0:
		var critical_effect := weapon.has("effect_critical") ? weapon["effect_critical"] : ""
		if critical_effect != "":
			result["critical_effect"] = critical_effect
			# Aplicar daño adicional del crítico (una sola vez)
			var crit_damage_bonus := _extract_damage_bonus(critical_effect)
			if crit_damage_bonus > 0:
				result["damage_dealt"] = result.has("damage_dealt") ? result["damage_dealt"] : 0 + crit_damage_bonus

	# Paso 8: Aplicar daño (ya se aplicó en resolve_attack, pero aquí se incluyen modificadores de cartas)
	var damage_reduction := attack_context.has("damage_reduction") ? attack_context["damage_reduction"] : 0
	if damage_reduction > 0:
		result["damage_dealt"] = max(0, result.has("damage_dealt") ? result["damage_dealt"] : 0 - damage_reduction)

	# Paso 9: Respuestas After Combat Damage
	if tactics_manager:
		tactics_manager.play_response_card(attacker["player_id"], "iron_blooded_tenacity", TacticsCard.TriggerTiming.AFTER_COMBAT_DAMAGE, attack_context)
		tactics_manager.play_response_card(attacker["player_id"], "sacrificial_overload", TacticsCard.TriggerTiming.AFTER_COMBAT_DAMAGE, attack_context)

	# Si el objetivo fue derrotado y no se evitó con Iron-Blooded Tenacity
	if result.has("target_defeated") and result["target_defeated"] and not attack_context.has("prevent_defeat"):
		if board_manager:
			board_manager.remove_defeated_unit(target_unit_id)

	# Mostrar resultado de combate
	if combat_result:
		combat_result.show_result(result)

	# Limpiar highlights y selección en board_manager
	_clear_highlights()
	if board_manager:
		board_manager._clear_selection()
	selected_attacker_id = ""
	valid_targets.clear()

func _find_unit_id_at_position(pos: Vector2i) -> String:
	if board_manager:
		return board_manager.unit_positions.has("%d,%d" % [pos.x, pos.y]) ? board_manager.unit_positions["%d,%d" % [pos.x, pos.y]] : ""
	return ""

func _on_combat_ended() -> void:
	# El combate terminó, limpiar estado
	selected_attacker_id = ""
	valid_targets.clear()
	_clear_highlights()
