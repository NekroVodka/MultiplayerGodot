class_name CombatManager
extends Node

# ----------------------------------------------------------------
# Referencias
# ----------------------------------------------------------------

@export var combat_result_scene: PackedScene

var board_manager: BoardManager
var game_state: GameState
var combat_result: CombatResult
var hex_grid_logic: HexGrid
var combat_validation: CombatValidation
var combat_resolver: CombatResolver
var garrison_system: GarrisonSystem
var status_effects: StatusEffects
var ability_system: AbilitySystem
var rng: RandomNumberGenerator
var combat_manager: CombatManager
var tactics_deck: TacticsDeck
var tactics_deck_a: TacticsDeck
var tactics_deck_b: TacticsDeck
var cards_played_this_activation: Dictionary = {}

# ----------------------------------------------------------------
# Referencias
# ----------------------------------------------------------------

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

func set_combat_manager(cm: CombatManager) -> void:
	combat_manager = cm

func set_tactics_deck(deck: TacticsDeck) -> void:
	tactics_deck = deck

func set_tactics_decks(deck_a: TacticsDeck, deck_b: TacticsDeck) -> void:
	tactics_deck_a = deck_a
	tactics_deck_b = deck_b

func _on_combat_ended() -> void:
	# Placeholder: se conecta desde CombatResult
	pass

# ----------------------------------------------------------------
# Jugar cartas Command durante activación
# ----------------------------------------------------------------

# Intenta jugar una carta Command durante la activación de una unidad.
# Retorna true si se jugó exitosamente.
func play_command_card(player_id: int, card_id: String, unit_id: String) -> bool:
	if not game_state or not board_manager or not tactics_deck_a:
		return false

	# Verificar que sea el turno de este jugador
	if game_state.active_player_id != player_id:
		return false

	# Verificar que la carta está en la mano
	var deck := get_player_deck(player_id)
	if not deck.has_card_in_hand(card_id):
		return false

	# Verificar que no se haya jugado una carta Command esta activación
	if cards_played_this_activation.has(player_id) and cards_played_this_activation[player_id].has(card_id):
		return false

	# Obtener la carta
	var card := deck.get_card_in_hand(card_id)
	if card == null:
		return false

	# Verificar que es tipo COMMAND
	if card.effect_type != 0:
		return false

	# Verificar restricciones de Signature Tag y Trait
	if not TacticsCard.new().can_include_in_deck(card, _get_squad_units(player_id)):
		return false

	# Pagar coste TL si tiene
	if card.timeline_cost > 0:
		if not _pay_timeline_cost(unit_id, card.timeline_cost):
			return false

	# Jugar la carta
	deck.play_card(card_id)
	cards_played_this_activation[player_id].append(card_id)

	# Aplicar efecto de la carta
	_apply_command_effect(card, unit_id)

	return true

# Verifica si se puede jugar una carta Command esta activación.
func can_play_command_this_activation(player_id: int) -> bool:
	if not cards_played_this_activation.has(player_id):
		return true
	return cards_played_this_activation[player_id].size() == 0

# ----------------------------------------------------------------
# Jugar cartas Response durante combate
# ----------------------------------------------------------------

# Intenta jugar una carta Response en una ventana específica.
# Retorna true si se jugó exitosamente.
func play_response_card(player_id: int, card_id: String, trigger_timing: int, context: Dictionary) -> bool:
	if not game_state or not tactics_deck_a:
		return false

	# Verificar que la carta está en la mano
	var deck := get_player_deck(player_id)
	if not deck.has_card_in_hand(card_id):
		return false

	# Obtener la carta
	var card := deck.get_card_in_hand(card_id)
	if card == null:
		return false

	# Verificar que es tipo RESPONSE
	if card.effect_type != 1:
		return false

	# Verificar que el momento de uso coincide
	if card.trigger_timing != trigger_timing:
		return false

	# Verificar restricciones de Signature Tag y Trait
	if not TacticsCard.new().can_include_in_deck(card, _get_squad_units(player_id)):
		return false

	# Pagar coste TL si tiene
	if card.timeline_cost > 0:
		var unit_id := context["unit_id"] if context.has("unit_id") else ""
		if unit_id != "":
			if not _pay_timeline_cost(unit_id, card.timeline_cost):
				return false

	# Jugar la carta
	deck.play_card(card_id)

	# Aplicar efecto de la carta
	_apply_response_effect(card, context)

	return true

# ----------------------------------------------------------------
# Aplicar efectos de cartas
# ----------------------------------------------------------------

# Aplica el efecto de una carta Command.
func _apply_command_effect(card: TacticsCard, unit_id: String) -> void:
	match card.card_name:
		"Renewed Power":
			_grant_strength_upgrade(unit_id, 1)
		"Ghost Step":
			_grant_additional_move(unit_id, 2)
		"Armor Upgrade":
			_grant_shield_upgrade(unit_id, 1)
		"Thrust Boosters":
			_grant_speed_upgrade(unit_id, 1)
		"Field Engineers":
			_repair_damage(unit_id, 4)
		"Armor Shatter":
			_apply_fracture_to_adjacent(unit_id)
		"Hero's Might":
			_grant_energy_if_rescued_garrisons(unit_id, 2)
		"Crimson Execution":
			_apply_crimson_execution(unit_id)
		_:
			print("TacticsManager: Efecto Command no implementado: %s" % [card.card_name])

# Aplica el efecto de una carta Response.
func _apply_response_effect(card: TacticsCard, context: Dictionary) -> void:
	match card.card_name:
		"Strikethrough":
			_apply_damage_bonus(context, 1)
		"Neutralize":
			_apply_damage_reduction_and_destroy_upgrade(context, 2)
		"Limiter Release":
			_apply_strength_bonus_attack(context, 3)
		"Quick Block":
			_apply_damage_reduction(context, 3)
		"Breaking Blow":
			_apply_strength_bonus_and_destroy_upgrades(context, 2)
		"Iron-Blooded Tenacity":
			_apply_iron_blooded_tenacity(context)
		"Sacrificial Overload":
			_apply_sacrificial_overload(context)
		_:
			print("TacticsManager: Efecto Response no implementado: %s" % [card.card_name])

# ----------------------------------------------------------------
# Efectos específicos de cartas (implementaciones básicas)
# ----------------------------------------------------------------

func _grant_strength_upgrade(unit_id: String, amount: int) -> void:
	if not game_state:
		return
	var u := game_state.get_unit(unit_id)
	if u != {}:
		var current := u["strength_upgrade"] if u.has("strength_upgrade") else 0
		u["strength_upgrade"] = current + amount
		print("TacticsManager: %s gana +%d Strength Upgrade" % [unit_id, amount])

func _grant_additional_move(unit_id: String, hexes: int) -> void:
	if not board_manager:
		return
	print("TacticsManager: %s obtiene +%d hexes de movimiento adicional" % [unit_id, hexes])
	# Esto se maneja en movement.validate_advance con un bonus temporal

func _grant_shield_upgrade(unit_id: String, amount: int) -> void:
	if not game_state:
		return
	var u := game_state.get_unit(unit_id)
	if u != {}:
		var current := u["shield_upgrade"] if u.has("shield_upgrade") else 0
		u["shield_upgrade"] = current + amount
		print("TacticsManager: %s gana +%d Shield Upgrade" % [unit_id, amount])

func _grant_speed_upgrade(unit_id: String, amount: int) -> void:
	if not game_state:
		return
	var u := game_state.get_unit(unit_id)
	if u != {}:
		var current := u["speed_upgrade"] if u.has("speed_upgrade") else 0
		u["speed_upgrade"] = current + amount
		print("TacticsManager: %s gana +%d Speed Upgrade" % [unit_id, amount])

func _repair_damage(unit_id: String, amount: int) -> void:
	if not game_state:
		return
	var u := game_state.get_unit(unit_id)
	if u != {}:
		var new_hp := max(0, u["hp"] + amount)
		u["hp"] = new_hp
		print("TacticsManager: %s repara %d HP (HP=%d/%d)" % [unit_id, amount, new_hp, u["max_hp"]])

func _apply_fracture_to_adjacent(unit_id: String) -> void:
	if not game_state or not board_manager:
		return
	var u := game_state.get_unit(unit_id)
	if u == {}:
		return
	var unit_pos := u["position"]
	var enemy_player := 1 - u["player_id"]
	var enemy_units := game_state.get_deployed_units(enemy_player)
	for enemy in enemy_units:
		var enemy_pos := enemy["position"]
		if enemy_pos != Vector2i(-1, -1) and board_manager.hex_grid.hex_distance(unit_pos, enemy_pos) <= 1:
			# Aplicar estado Fracture al enemigo
			print("TacticsManager: %s aplica Fracture a %s" % [unit_id, enemy["id"]])
			# El estado Fracture se gestiona en StatusEffects (sub-tarea 7.3)

func _grant_energy_if_rescued_garrisons(unit_id: String, amount: int) -> void:
	if not game_state:
		return
	var u := game_state.get_unit(unit_id)
	if u == {}:
		return
	var garrisons_rescued := u["garrisons_rescued"] if u.has("garrisons_rescued") else 0
	if garrisons_rescued >= 3:
		var current_energy := u["energy"] if u.has("energy") else 0
		u["energy"] = current_energy + amount
		print("TacticsManager: %s gana %d Energy (Hero's Might)" % [unit_id, amount])

func _apply_crimson_execution(unit_id: String) -> void:
	if not game_state:
		return
	var u := game_state.get_unit(unit_id)
	if u == {}:
		return
	if u["signature_tag"] != "Fast Encounter":
		print("TacticsManager: Crimson Execution solo puede ser usada por Char's Zaku II")
		return
	# Otorgar Dash adicional y ataque adicional a Timeline 0
	print("TacticsManager: %s obtiene Dash adicional y ataque adicional a Timeline 0" % [unit_id])
	u["additional_dash"] = true
	u["additional_attack"] = true

# --- Efectos de cartas Response ---

func _apply_damage_bonus(context: Dictionary, amount: int) -> void:
	print("TacticsManager: Strikethrough: +%d daño a este ataque" % [amount])
	context["damage_bonus"] = (context["damage_bonus"] if context.has("damage_bonus") else 0) + amount

func _apply_damage_reduction_and_destroy_upgrade(context: Dictionary, amount: int) -> void:
	print("TacticsManager: Neutralize: -%d daño y destruir 1 Upgrade del atacante" % [amount])
	context["damage_reduction"] = (context["damage_reduction"] if context.has("damage_reduction") else 0) + amount
	context["destroy_upgrade_attacker"] = true

func _apply_strength_bonus_attack(context: Dictionary, amount: int) -> void:
	print("TacticsManager: Limiter Release: +%d Strength a este ataque" % [amount])
	context["strength_bonus"] = (context["strength_bonus"] if context.has("strength_bonus") else 0) + amount

func _apply_damage_reduction(context: Dictionary, amount: int) -> void:
	print("TacticsManager: Quick Block: -%d daño a este ataque" % [amount])
	context["damage_reduction"] = (context["damage_reduction"] if context.has("damage_reduction") else 0) + amount

func _apply_strength_bonus_and_destroy_upgrades(context: Dictionary, amount: int) -> void:
	print("TacticsManager: Breaking Blow: +%d Strength y destruir 1 Upgrade de cada objetivo" % [amount])
	context["strength_bonus"] = (context["strength_bonus"] if context.has("strength_bonus") else 0) + amount
	context["destroy_upgrades_targets"] = true

func _apply_iron_blooded_tenacity(context: Dictionary) -> void:
	print("TacticsManager: Iron-Blooded Tenacity: evitar derrota, dejar en 1 HP")
	context["prevent_defeat"] = true
	context["hp_after_defeat"] = 1

func _apply_sacrificial_overload(context: Dictionary) -> void:
	print("TacticsManager: Sacrificial Overload: daño a Wing Gundam Zero y a cada objetivo")
	context["sacrificial_overload"] = true

# ----------------------------------------------------------------
# Helpers internos
# ----------------------------------------------------------------

# Paga el coste TL de una carta.
func _pay_timeline_cost(unit_id: String, cost: int) -> bool:
	if not game_state:
		return false
	var current_tl := game_state.get_unit_tl(unit_id)
	var new_tl := (current_tl + cost) % GameState.TIMELINE_SPACES
	game_state.advance_unit_tl(unit_id, cost)
	return true

# Obtiene el mazo de tácticas de un jugador.
func get_player_deck(player_id: int) -> TacticsDeck:
	if player_id == GameState.PLAYER_A:
		return tactics_deck_a
	elif player_id == GameState.PLAYER_B:
		return tactics_deck_b
	return tactics_deck_a  # Fallback a mazo A

# Obtiene las unidades de la escuadra de un jugador (para validar Signature Tag y Trait).
func _get_squad_units(player_id: int) -> Array[Dictionary]:
	if not game_state:
		return []
	var p := game_state.get_player(player_id)
	if p == {}:
		return []
	return p["units"] if p.has("units") else []