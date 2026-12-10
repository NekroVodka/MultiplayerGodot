class_name HUD
extends Control

@export var main_menu_scene: PackedScene

var game_state: GameState
var board_manager: BoardManager

# Referencias a nodos UI
var label_a: Label
var label_b: Container
var label_vp_a: Label
var label_vp_b: Label
var label_status_a: Label
var label_status_b: Label
var label_timeline: Label
var label_active_unit: Label
var btn_end_turn: Button
var btn_menu: Button

func _ready() -> void:
	label_a = get_node("MarginContainer/HBoxContainer/PlayerAContainer/LabelA")
	label_vp_a = get_node("MarginContainer/HBoxContainer/PlayerAContainer/VPA")
	label_status_a = get_node("MarginContainer/HBoxContainer/PlayerAContainer/StatusA")
	label_b = get_node("MarginContainer/HBoxContainer/PlayerBContainer/LabelB")
	label_vp_b = get_node("MarginContainer/HBoxContainer/PlayerBContainer/VPB")
	label_status_b = get_node("MarginContainer/HBoxContainer/PlayerBContainer/StatusB")
	label_timeline = get_node("MarginContainer/HBoxContainer/CenterPanel/TimelineLabel")
	label_active_unit = get_node("MarginContainer/HBoxContainer/CenterPanel/ActiveUnitLabel")
	btn_end_turn = get_node("MarginContainer/BottomPanel/BtnEndTurn")
	btn_menu = get_node("MarginContainer/BottomPanel/BtnMenu")
	
	btn_menu.pressed.connect(_on_menu)
	btn_end_turn.pressed.connect(_on_end_turn)
	
	# Ocultar HUD inicialmente
	hide()

func set_game_state(gs: GameState) -> void:
	game_state = gs

func set_board_manager(bm: BoardManager) -> void:
	board_manager = bm

func show_hud() -> void:
	show()
	update_ui()

func hide_hud() -> void:
	hide()

func update_ui() -> void:
	if not game_state:
		return
	
	# Actualizar VP
	var p_a := game_state.get_player(GameState.PLAYER_A)
	var p_b := game_state.get_player(GameState.PLAYER_B)
	
	if p_a != {}:
		label_vp_a.text = "VP: %d" % [p_a["vp_total"] if p_a.has("vp_total") else 0]
	if p_b != {}:
		label_vp_b.text = "VP: %d" % [p_b["vp_total"] if p_b.has("vp_total") else 0]
	
	# Actualizar Timeline
	label_timeline.text = "ESPACIO: %d | FASE: %d" % [game_state.current_timeline_space, game_state.current_phase]
	
	# Determinar unidad activa
	var active_id := game_state.get_next_activatable_unit()
	if active_id != "":
		var u := game_state.get_unit(active_id)
		if u != {}:
			label_active_unit.text = "UNIDAD: %s (TL: %d)" % [u["name"], u["tl_current"] if u.has("tl_current") else 0]
		label_status_a.text = "TURNO" if p_a["id"] == game_state.active_player_id else "ESPERANDO"
		label_status_b.text = "TURNO" if p_b["id"] == game_state.active_player_id else "ESPERANDO"
	else:
		label_active_unit.text = "UNIDAD: --"
		label_status_a.text = "ESPERANDO"
		label_status_b.text = "ESPERANDO"
	
	# Habilitar/deshabilitar botÃ³n de fin de turno
	btn_end_turn.disabled = (active_id == "")

func _on_menu() -> void:
	var menu := main_menu_scene.instantiate()
	get_tree().get_root().add_child(menu)
	get_tree().set_current_scene(menu)

func _on_end_turn() -> void:
	if board_manager:
		var active_id := game_state.get_next_activatable_unit()
		if active_id != "":
			# Marcar como usada y avanzar Timeline
			var tl_cost := 1  # MÃ­nimo 1 espacio para avanzar
			board_manager.advance_timeline_for_unit(active_id, tl_cost)
			update_ui()
