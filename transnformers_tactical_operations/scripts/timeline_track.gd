class_name TimelineTrack
extends Control

signal unit_ready_to_activate(player_id: int, unit_id: String)

@export var token_scene: PackedScene
@export var space_width: float = 40.0
@export var space_height: float = 40.0
@export var player_a_color: Color = Color(0.4, 0.4, 1, 1)    # Azul/Morado
@export var player_b_color: Color = Color(1, 0.4, 0.4, 1)    # Rojo
@export var current_space_color: Color = Color(1, 1, 0, 0.3) # Amarillo resaltado

# Referencias a nodos internos
var panel_a: PanelContainer
var panel_b: PanelContainer
var grid_a: GridContainer
var grid_b: GridContainer
var current_space_label_a: Label
var current_space_label_b: Label
var next_turn_button: Button

# Estado del timeline visual
var player_a_tokens: Dictionary = {}  # {space_index: [token_node, ...]}
var player_b_tokens: Dictionary = {}  # {space_index: [token_node, ...]}
var current_space: int = 0
var current_player_id: int = 0  # 0 = A, 1 = B
var game_state: GameState = null

func _ready() -> void:
	panel_a = get_node("HBoxContainer/PanelA/VBoxContainer/PanelContainer")
	panel_b = get_node("HBoxContainer/PanelB/VBoxContainer/PanelContainer")
	grid_a = panel_a.get_node("GridContainer")
	grid_b = panel_b.get_node("GridContainer")
	current_space_label_a = get_node("HBoxContainer/PanelA/VBoxContainer/CurrentSpaceLabel")
	current_space_label_b = get_node("HBoxContainer/PanelB/VBoxContainer/CurrentSpaceLabel")
	next_turn_button = get_node("Button")

	next_turn_button.pressed.connect(_on_next_turn_pressed)

	_build_timeline_grid(grid_a, 10)
	_build_timeline_grid(grid_b, 10)

	_update_current_space_display()

func _build_timeline_grid(grid: GridContainer, num_spaces: int) -> void:
	for i in range(num_spaces):
		var space := Control.new()
		space.custom_minimum_size = Vector2(space_width, space_height)
		space.name = "Space_%d" % i
		grid.add_child(space)

func set_game_state(gs: GameState) -> void:
	game_state = gs

func set_current_player(player_id: int) -> void:
	current_player_id = player_id
	_update_current_space_display()

func set_current_space(space: int) -> void:
	current_space = space
	_update_current_space_display()

func place_token(player_id: int, unit_id: String, space_index: int) -> void:
	var grid := grid_a if player_id == 0 else grid_b
	var tokens_dict := player_a_tokens if player_id == 0 else player_b_tokens
	var color := player_a_color if player_id == 0 else player_b_color

	var space_node := grid.get_child(space_index)
	var token := token_scene.instantiate()
	token.name = "Token_%s" % unit_id
	token.modulate = color

	# Apilar tokens en el mismo espacio
	var existing: Array = tokens_dict[space_index] if tokens_dict.has(space_index) else []
	var y_offset: float = existing.size() * 8.0
	token.position = Vector2(space_width / 2, 2 + y_offset)
	token.size = Vector2(space_width - 4, space_height - 4)

	space_node.add_child(token)

	if not tokens_dict.has(space_index):
		tokens_dict[space_index] = []
	tokens_dict[space_index].append(token)

func move_token(player_id: int, unit_id: String, from_space: int, to_space: int) -> void:
	var tokens_dict := player_a_tokens if player_id == 0 else player_b_tokens
	var grid := grid_a if player_id == 0 else grid_b

	if not tokens_dict.has(from_space):
		return

	var token_list: Array = tokens_dict[from_space]
	var token_index := -1
	for i in range(token_list.size()):
		if token_list[i].name == "Token_%s" % unit_id:
			token_index = i
			break

	if token_index == -1:
		return

	var token: Node = token_list[token_index]
	token_list.remove_at(token_index)

	if token_list.is_empty():
		tokens_dict.erase(from_space)

	if not tokens_dict.has(to_space):
		tokens_dict[to_space] = []

	var space_node := grid.get_child(to_space)
	var existing: Array = tokens_dict[to_space]
	var y_offset: float = existing.size() * 8.0
	token.position = Vector2(space_width / 2, 2 + y_offset)
	token.size = Vector2(space_width - 4, space_height - 4)

	space_node.add_child(token)
	existing.append(token)

func remove_token(player_id: int, unit_id: String, space_index: int) -> void:
	var tokens_dict := player_a_tokens if player_id == 0 else player_b_tokens
	var grid := grid_a if player_id == 0 else grid_b

	if not tokens_dict.has(space_index):
		return

	var token_list: Array = tokens_dict[space_index]
	var token_index := -1
	for i in range(token_list.size()):
		if token_list[i].name == "Token_%s" % unit_id:
			token_index = i
			break

	if token_index == -1:
		return

	var token: Node = token_list[token_index]
	token_list.remove_at(token_index)
	token.queue_free()

	if token_list.is_empty():
		tokens_dict.erase(space_index)

func clear_all_tokens() -> void:
	player_a_tokens = {}
	player_b_tokens = {}
	grid_a.get_children().clear()
	grid_b.get_children().clear()
	_build_timeline_grid(grid_a, 10)
	_build_timeline_grid(grid_b, 10)

func _update_current_space_display() -> void:
	var label_a := current_space_label_a
	var label_b := current_space_label_b
	if label_a:
		label_a.text = "Space %d" % current_space
	if label_b:
		label_b.text = "Space %d" % current_space

	_highlight_space(grid_a, current_space, current_player_id == 0)
	_highlight_space(grid_b, current_space, current_player_id == 1)

func _highlight_space(grid: GridContainer, space_index: int, is_active: bool) -> void:
	var space_node := grid.get_child(space_index)
	if not space_node:
		return

	# Remover highlight previo
	for child in space_node.get_children():
		if child.name == "CurrentSpaceHighlight":
			child.queue_free()

	if is_active:
		var highlight := ColorRect.new()
		highlight.name = "CurrentSpaceHighlight"
		highlight.color = current_space_color
		highlight.size = Vector2(space_width, space_height)
		space_node.add_child(highlight)
		space_node.move_child(highlight, 0)

func get_tokens_at_space(player_id: int, space_index: int) -> Array:
	var tokens_dict := player_a_tokens if player_id == 0 else player_b_tokens
	return tokens_dict[space_index] if tokens_dict.has(space_index) else []

func get_unit_ids_at_space(player_id: int, space_index: int) -> Array[String]:
	var result := []
	var tokens := get_tokens_at_space(player_id, space_index)
	for token in tokens:
		var name: String = token.name
		if name.begins_with("Token_"):
			result.append(name.substr(6))  # Remover "Token_" prefijo
	return result

func _on_next_turn_pressed() -> void:
	if not game_state:
		return

	var next_unit := game_state.get_next_activatable_unit()
	if next_unit != "":
		unit_ready_to_activate.emit(current_player_id, next_unit)
	else:
		# No hay unidades en el espacio actual, avanzar espacio automáticamente
		if game_state.advance_space_if_no_units():
			set_current_space(game_state.current_timeline_space)
			# Volver a intentar obtener unidad activable
			var next_unit_2 := game_state.get_next_activatable_unit()
			if next_unit_2 != "":
				unit_ready_to_activate.emit(current_player_id, next_unit_2)
			else:
				# Seguir avanzando hasta encontrar una unidad activable o completar la phase
				for i in range(GameState.TIMELINE_SPACES):
					set_current_space((current_space + 1) % GameState.TIMELINE_SPACES)
					var next_unit_3 := game_state.get_next_activatable_unit()
					if next_unit_3 != "":
						unit_ready_to_activate.emit(current_player_id, next_unit_3)
						break