# AbilitySystem.gd
# Sistema de habilidades únicas para Transformers Tactical Skirmish.
#
# Tipos de habilidad:
#   - Command: se usa durante la activación de una unidad, una vez por activación
#   - Response: se activa ante un desencadenante específico
#   - Setup: se resuelve durante la preparación, antes de comenzar la partida
#   - Ongoing: activa desde el comienzo de la partida
#   - Energy: requiere gastar Energy de la unidad
#
# Estado: v0.1 — placeholder, sujeto a pruebas de fairness.

class_name AbilitySystem
extends RefCounted

# ----------------------------------------------------------------
# Habilidades activadas esta activación (por unidad)
# ----------------------------------------------------------------

var used_command_abilities: Array[String] = []  # IDs de habilidades Command ya usadas

# ----------------------------------------------------------------
# Inicialización
# ----------------------------------------------------------------

func _init() -> void:
	reset()

func reset() -> void:
	used_command_abilities = []

# ----------------------------------------------------------------
# Consultas
# ----------------------------------------------------------------

# Verifica si una habilidad Command puede usarse (no usada aún esta activación).
func can_use_command(unit_id: String, ability_id: String) -> bool:
	return !used_command_abilities.has(ability_id)

# Marca una habilidad Command como usada.
func mark_command_used(ability_id: String) -> void:
	if not used_command_abilities.has(ability_id):
		used_command_abilities.append(ability_id)

# Limpia habilidades Command usadas al final de cada activación.
func clear_command_uses() -> void:
	used_command_abilities = []

# ----------------------------------------------------------------
# Ejecución de habilidades Command
# ----------------------------------------------------------------

# Ejecuta una habilidad Command de una unidad.
# Retorna true si se ejecutó exitosamente.
func execute_command_ability(unit_id: String, ability_id: String, game_state: GameState) -> bool:
	if not game_state:
		return false

	if not can_use_command(unit_id, ability_id):
		return false

	var ability := _get_ability(ability_id)
	if ability == null:
		return false

	if ability.ability_type != AbilityData.AbilityType.COMMAND:
		return false

	# Verificar coste de Energy si tiene
	if ability.energy_cost > 0:
		var u := game_state.get_unit(unit_id)
		if u == {}:
			return false
		var current_energy := u["energy"] if u.has("energy") else 0
		if current_energy < ability.energy_cost:
			return false
		u["energy"] = current_energy - ability.energy_cost

	# Marcar como usada
	mark_command_used(ability_id)

	# Aplicar efecto específico
	_apply_command_effect(ability, unit_id, game_state)

	return true

# ----------------------------------------------------------------
# Ejecución de habilidades Response
# ----------------------------------------------------------------

# Ejecuta una habilidad Response si su trigger coincide.
# Retorna true si se ejecutó.
func execute_response_ability(unit_id: String, ability_id: String, trigger: int, game_state: GameState, context: Dictionary) -> bool:
	if not game_state:
		return false

	var ability := _get_ability(ability_id)
	if ability == null:
		return false

	if ability.ability_type != AbilityData.AbilityType.RESPONSE:
		return false

	if ability.response_trigger != trigger:
		return false

	# Aplicar efecto
	_apply_response_effect(ability, unit_id, game_state, context)

	return true

# ----------------------------------------------------------------
# Ejecución de habilidades Setup
# ----------------------------------------------------------------

# Ejecuta habilidades Setup de todas las unidades al inicio de la partida.
func execute_setup_abilities(game_state: GameState) -> void:
	if not game_state:
		return

	for p in game_state.players:
		for u in p["units"]:
			var unit_id := u["id"]
			var abilities := u["abilities"] if u.has("abilities") else []
			for ability_id in abilities:
				var ability := _get_ability(ability_id)
				if ability != null and ability.ability_type == AbilityData.AbilityType.SETUP:
					_apply_setup_effect(ability, unit_id, game_state)

# ----------------------------------------------------------------
# Efectos específicos de habilidades (implementaciones básicas)
# ----------------------------------------------------------------

func _apply_command_effect(ability: AbilityData, unit_id: String, game_state: GameState) -> void:
	match ability.ability_name:
		"Velocidad de Explorador":
			_grant_speed_bonus(unit_id, 1)
		"Gana 1 Shield Upgrade":
			_grant_shield_upgrade(unit_id, 1)
		"Repara 2 HP a una unidad aliada adyacente":
			_repair_adjacent_ally(unit_id, game_state, 2)
		_:
			print("AbilitySystem: Efecto Command no implementado: %s" % [ability.ability_name])

func _apply_response_effect(ability: AbilityData, unit_id: String, game_state: GameState, context: Dictionary) -> void:
	match ability.ability_name:
		"El aliado adyacente gana +1 Strength en su ataque.":
			_grant_strength_bonus_to_adjacent_allies(unit_id, game_state, 1)
		"Si la unidad sería derrotada, queda en 1 HP en su lugar.":
			context["prevent_defeat"] = true
			context["hp_after_defeat"] = 1
		_:
			print("AbilitySystem: Efecto Response no implementado: %s" % [ability.ability_name])

func _apply_setup_effect(ability: AbilityData, unit_id: String, game_state: GameState) -> void:
	print("AbilitySystem: Setup ability %s activada para %s" % [ability.ability_name, unit_id])

# ----------------------------------------------------------------
# Efectos específicos
# ----------------------------------------------------------------

func _grant_speed_bonus(unit_id: String, amount: Int) -> void:
	if not game_state:
		return
	var u := game_state.get_unit(unit_id)
	if u != {}:
		var current := u["speed_upgrade"] if u.has("speed_upgrade") else 0
		u["speed_upgrade"] = current + amount
		print("AbilitySystem: %s gana +%d Speed" % [unit_id, amount])

func _grant_shield_upgrade(unit_id: String, amount: Int) -> void:
	if not game_state:
		return
	var u := game_state.get_unit(unit_id)
	if u != {}:
		var current := u["shield_upgrade"] if u.has("shield_upgrade") else 0
		u["shield_upgrade"] = current + amount
		print("AbilitySystem: %s gana +%d Shield" % [unit_id, amount])

func _grant_strength_bonus_to_adjacent_allies(unit_id: String, game_state: GameState, amount: Int) -> void:
	if not game_state:
		return
	var u := game_state.get_unit(unit_id)
	if u == {}:
		return
	var unit_pos := u["position"]
	var unit_player := u["player_id"]
	var all_units := game_state.players
	for p in game_state.players:
		if p["id"] == unit_player:
			for ally in p["units"]:
				if ally["id"] == unit_id:
					continue
				var ally_pos := ally["position"]
				if ally_pos != Vector2i(-1, -1) and game_state.hex_grid.hex_distance(unit_pos, ally_pos) <= 1:
					var current := ally["strength_upgrade"] if ally.has("strength_upgrade") else 0
					ally["strength_upgrade"] = current + amount
					print("AbilitySystem: %s gana +%d Strength (aliado adyacente)" % [ally["id"], amount])

func _repair_adjacent_ally(unit_id: String, game_state: GameState, amount: Int) -> void:
	if not game_state:
		return
	var u := game_state.get_unit(unit_id)
	if u == {}:
		return
	var unit_pos := u["position"]
	var unit_player := u["player_id"]
	for p in game_state.players:
		if p["id"] == unit_player:
			for ally in p["units"]:
				if ally["id"] == unit_id:
					continue
				var ally_pos := ally["position"]
				if ally_pos != Vector2i(-1, -1) and game_state.hex_grid.hex_distance(unit_pos, ally_pos) <= 1:
					var new_hp := min(ally["max_hp"], ally["hp"] + amount)
					ally["hp"] = new_hp
					print("AbilitySystem: %s repara %d HP a %s" % [unit_id, amount, ally["id"]])

# ----------------------------------------------------------------
# Helpers internos
# ----------------------------------------------------------------

func _get_ability(ability_id: String) -> AbilityData:
	return AbilityData.new().get_ability_by_id(ability_id)
