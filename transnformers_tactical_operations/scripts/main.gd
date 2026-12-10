extends Node

@export var board_scene: PackedScene
@export var timeline_track_scene: PackedScene
@export var combat_result_scene: PackedScene
@export var tactics_card_scene: PackedScene  # Escena de carta táctica para UI futura

var board_manager: BoardManager
var timeline_track: TimelineTrack
var game_state: GameState
var combat_manager: CombatManager
var tactics_manager: TacticsManager
var tactics_deck: TacticsDeck
var garrison_system: GarrisonSystem

func _ready() -> void:
	# Crear instancia de GameState (RefCounted, NO se agrega como hijo del árbol)
	game_state = GameState.new()

	# Instanciar Board (el nodo raíz de board.tscn tiene el script BoardManager)
	var board := board_scene.instantiate()
	board_manager = board
	add_child(board)

	# Conectar game_state al board_manager
	board_manager.game_state = game_state

	# Instanciar TimelineTrack
	timeline_track = timeline_track_scene.instantiate()
	add_child(timeline_track)

	# Conectar timeline_track al board_manager
	board_manager.timeline_track = timeline_track
	board_manager.timeline_track_scene = timeline_track_scene

	# Conectar señal de activación del TimelineTrack
	timeline_track.unit_ready_to_activate.connect(_on_unit_ready_to_activate)

	# Instanciar CombatManager
	combat_manager = CombatManager.new()
	add_child(combat_manager)
	combat_manager.combat_result_scene = combat_result_scene
	combat_manager.set_board_manager(board_manager)
	combat_manager.set_game_state(game_state)

	# Conectar board_manager con combat_manager para permitir ataques
	board_manager.combat_manager = combat_manager

	# Instanciar TacticsManager
	tactics_manager = TacticsManager.new()
	add_child(tactics_manager)
	tactics_manager.set_board_manager(board_manager)
	tactics_manager.set_game_state(game_state)
	tactics_manager.set_combat_manager(combat_manager)

	# Conectar board_manager con tactics_manager para cartas Command
	board_manager.tactics_manager = tactics_manager
	board_manager.tactics_deck = tactics_deck  # Se inicializará abajo

	# Instanciar GarrisonSystem
	garrison_system = GarrisonSystem.new()
	add_child(garrison_system)
	board_manager.garrison_system = garrison_system
	combat_manager.garrison_system = garrison_system

	# Inicializar mazos de cartas tácticas para ambos jugadores
	_init_tactics_decks()

	# Inicializar reserva con unidades de prueba (6 unidades: 3 por jugador)
	var player_a_unit_ids := [
		"unit_a_scout_01",
		"unit_a_scout_02",
		"unit_a_scout_03"
	]
	var player_b_unit_ids := [
		"unit_b_scout_01",
		"unit_b_scout_02",
		"unit_b_scout_03"
	]

	# Configurar reserva en BoardManager
	board_manager.initialize_reserve(player_a_unit_ids, player_b_unit_ids)

	# Crear unidades en GameState (usando placeholders de UnitData)
	var unit_data := UnitData.new()
	var all_units := unit_data.get_all_placeholders()

	var units_a := []
	var units_b := []

	for uid in player_a_unit_ids:
		var u := unit_data.get_placeholder_by_id(uid)
		if u:
			var u_dict := {
				"id": u.unit_id,
				"name": u.unit_name,
				"player_id": GameState.PLAYER_A,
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
			}
			units_a.append(u_dict)

	for uid in player_b_unit_ids:
		var u := unit_data.get_placeholder_by_id(uid)
		if u:
			var u_dict := {
				"id": u.unit_id,
				"name": u.unit_name,
				"player_id": GameState.PLAYER_B,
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
			}
			units_b.append(u_dict)

	# Crear objetivos de misión (2 objetivos)
	var mission_objectives := [
		{"id": "objective_1", "position": Vector2i(0, 0), "vp_value": 2},
		{"id": "objective_2", "position": Vector2i(2, 2), "vp_value": 2}
	]

	# Inicializar GameState
	game_state.setup_game(units_a, units_b, mission_objectives)

	# Inicializar Garrisons (7 por jugador para Sleeping Leviathan, prototipo con 2 por jugador)
	var garrison_data := [
		# Garrisons del Jugador A (aliados, se pueden rescatar)
		{"id": "garrison_a_1", "position": Vector2i(-2, 1), "owner_player_id": GameState.PLAYER_A, "hp": 1},
		{"id": "garrison_a_2", "position": Vector2i(-3, -1), "owner_player_id": GameState.PLAYER_A, "hp": 1},
		# Garrisons del Jugador B (enemigos, se pueden derrotar)
		{"id": "garrison_b_1", "position": Vector2i(2, 1), "owner_player_id": GameState.PLAYER_B, "hp": 1},
		{"id": "garrison_b_2", "position": Vector2i(3, -1), "owner_player_id": GameState.PLAYER_B, "hp": 1},
	]
	garrison_system.setup_garrisons(garrison_data)

	# Inicializar TimelineTrack con los tokens de GameState
	board_manager.initialize_timeline_from_game_state(game_state)

	print("Juego inicializado. Timeline listo. Esperando activación de unidades.")

func _on_unit_ready_to_activate(player_id: int, unit_id: String) -> void:
	if not board_manager or not game_state:
		return

	# No activar si no hay unit_id válido
	if unit_id == "":
		return

	# Verificar que sea el turno de este jugador
	if game_state.active_player_id != player_id:
		print("No es el turno del jugador %d" % player_id)
		return

	# Activar la unidad (desplegar desde reserva si es necesario)
	board_manager.on_unit_activated(unit_id)

# Inicializar mazos de cartas tácticas para ambos jugadores
func _init_tactics_decks() -> void:
	# Crear un mazo de cartas tácticas para cada jugador
	# Por ahora, ambos jugadores usan el mismo mazo base de datos
	# En una implementación completa, cada jugador tendría su propio mazo personalizado

	# Mazo del Jugador A (9 cartas)
	var deck_a_card_ids := [
		"renewed_power",
		"ghost_step",
		"armor_upgrade",
		"crimson_execution",
		"thrust_boosters",
		"strikethrough",
		"neutralize",
		"quick_block",
		"breaking_blow"
	]

	# Mazo del Jugador B (9 cartas)
	var deck_b_card_ids := [
		"renewed_power",
		"ghost_step",
		"armor_upgrade",
		"limiter_release",
		"armor_shatter",
		"iron_blooded_tenacity",
		"sacrificial_overload",
		"hero_s_might",
		"field_engineers"
	]

	# Para simplificar, usamos un único mazo compartido de datos
	# Cada jugador roba de este mazo común
	tactics_deck = TacticsDeck.new()

	# Construir el mazo con las cartas del Jugador A (se usará para ambos por ahora)
	if not tactics_deck.build_deck(deck_a_card_ids, []):
		print("main.gd: Error al construir el mazo de cartas tácticas")
		return

	# Conectar el mazo al TacticsManager
	tactics_manager.set_tactics_deck(tactics_deck)

	# Robar 3 cartas iniciales (regla oficial)
	tactics_deck.draw_initial_hand()
	print("main.gd: Mazos de cartas tácticas inicializados. Mano inicial: %d cartas" % [tactics_deck.get_hand_size()])
