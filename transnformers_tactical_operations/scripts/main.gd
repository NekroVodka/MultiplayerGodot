extends Node

@export var board_scene: PackedScene
@export var timeline_track_scene: PackedScene
@export var combat_result_scene: PackedScene
@export var victory_screen_scene: PackedScene
@export var main_menu_scene: PackedScene
@export var hud_scene: PackedScene

var board_manager: BoardManager
var timeline_track: TimelineTrack
var game_state: GameState
var combat_manager: CombatManager
var tactics_manager: TacticsManager
var tactics_deck_a: TacticsDeck
var tactics_deck_b: TacticsDeck
var garrison_system: GarrisonSystem
var status_effects: StatusEffects
var ability_system: AbilitySystem
var victory_screen: VictoryScreen
var combat_result: CombatResult
var main_menu: MainMenu
var hud: HUD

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

	# Generador aleatorio determinista para pruebas de fairness
	var rng := RandomNumberGenerator.new()
	rng.randomize()
	combat_manager.rng = rng

	# Instanciar TacticsManager
	tactics_manager = TacticsManager.new()
	add_child(tactics_manager)
	tactics_manager.set_board_manager(board_manager)
	tactics_manager.set_game_state(game_state)
	tactics_manager.set_combat_manager(combat_manager)

	# Instanciar GarrisonSystem
	garrison_system = GarrisonSystem.new()
	add_child(garrison_system)
	board_manager.garrison_system = garrison_system
	combat_manager.garrison_system = garrison_system

	# Instanciar StatusEffects
	status_effects = StatusEffects.new()
	add_child(status_effects)
	board_manager.status_effects = status_effects
	combat_manager.status_effects = status_effects

	# Instanciar AbilitySystem
	ability_system = AbilitySystem.new()
	add_child(ability_system)
	board_manager.ability_system = ability_system
	combat_manager.ability_system = ability_system

	# Conectar board_manager con tactics_manager para cartas Command
	board_manager.tactics_manager = tactics_manager

	# Instanciar CombatResult
	combat_result = combat_result_scene.instantiate()
	add_child(combat_result)
	combat_result.combat_ended.connect(_on_combat_ended)
	combat_result.hide()

	# Instanciar VictoryScreen
	victory_screen = victory_screen_scene.instantiate()
	add_child(victory_screen)
	victory_screen.restart_requested.connect(_on_restart_requested)
	victory_screen.hide()

	# Instanciar MainMenu
	main_menu = main_menu_scene.instantiate()
	add_child(main_menu)
	# Conectar señales del menú
	main_menu.new_game_requested.connect(_start_new_game)
	main_menu.quit_requested.connect(get_tree().quit)

	# Instanciar HUD (inicialmente oculto)
	hud = hud_scene.instantiate()
	add_child(hud)
	hud.hide()
	hud.set_game_state(game_state)
	hud.set_board_manager(board_manager)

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
				"abilities": u.abilities,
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
				"abilities": u.abilities,
				"defeated_this_activation": false
			}
			units_b.append(u_dict)

	# Crear objetivos de misión (2 objetivos)
	# VP por objetivo configurado por escenario (ej. Sleeping Leviathan: 5 y 8 VP)
	var mission_objectives := [
		{"id": "objective_1", "position": Vector2i(0, 0), "vp_value": 5},
		{"id": "objective_2", "position": Vector2i(2, 2), "vp_value": 8}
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
	print("Menú principal visible. Seleccione facción y haga clic en NUEVA PARTIDA.")

func _init_tactics_decks() -> void:
	# Crear mazos separados para cada jugador (9 cartas cada uno)
	tactics_deck_a = TacticsDeck.new()
	tactics_deck_b = TacticsDeck.new()

	# Construir mazo del Jugador A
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

	# Construir mazo del Jugador B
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

	if not tactics_deck_a.build_deck(deck_a_card_ids, []):
		print("main.gd: Error al construir el mazo de cartas tácticas del Jugador A")
		return

	if not tactics_deck_b.build_deck(deck_b_card_ids, []):
		print("main.gd: Error al construir el mazo de cartas tácticas del Jugador B")
		return

	# Conectar ambos mazos al TacticsManager
	tactics_manager.set_tactics_decks(tactics_deck_a, tactics_deck_b)

	# Robar 3 cartas iniciales para cada jugador (regla oficial)
	tactics_deck_a.draw_initial_hand()
	tactics_deck_b.draw_initial_hand()
	print("main.gd: Mazos de cartas tácticas inicializados. Mano A: %d cartas, Mano B: %d cartas" % [tactics_deck_a.get_hand_size(), tactics_deck_b.get_hand_size()])

func _start_new_game() -> void:
	# Ocultar menú, mostrar HUD y tablero
	main_menu.hide()
	hud.show()
	board.show()
	
	# Actualizar HUD
	hud.update_ui()
	
	print("Partida iniciada. Facción: %s" % main_menu.current_faction)

func _on_unit_ready_to_activate(player_id: int, unit_id: String) -> void:
	if not board_manager or not game_state:
		return

	# No activar si no hay unit_id válido
	if unit_id == "":
		return

	# Verificar que sea el turno de este jugador
	if game_state.active_player_id != player_id:
		return

	# Activar la unidad (desplegar desde reserva si es necesario)
	board_manager.on_unit_activated(unit_id)
	hud.update_ui()

func _on_combat_ended() -> void:
	hud.update_ui()

func _on_restart_requested() -> void:
	get_tree().reload_current_scene()