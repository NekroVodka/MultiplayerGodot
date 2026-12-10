class_name CombatResult
extends Control

signal combat_ended

@export var dice_scene: PackedScene

var dice_container: HBoxContainer
var hits_label: Label
var damage_label: Label
var critical_effect_label: Label
var reason_label: Label
var close_button: Button

func _ready() -> void:
	dice_container = get_node("VBoxContainer/DiceContainer")
	hits_label = get_node("VBoxContainer/HitsLabel")
	damage_label = get_node("VBoxContainer/DamageLabel")
	critical_effect_label = get_node("VBoxContainer/CriticalEffectLabel")
	reason_label = get_node("VBoxContainer/ReasonLabel")
	close_button = get_node("VBoxContainer/HBoxContainer2/CloseButton")
	close_button.pressed.connect(_on_close_pressed)
	hide()

func show_result(result: Dictionary) -> void:
	# Limpiar dados anteriores
	for child in dice_container.get_children():
		if child.name.begins_with("Die_"):
			child.queue_free()

	# Mostrar dados
	var dice_results: Array = result["dice_results"] if result.has("dice_results") else []
	for roll in dice_results:
		var die := _create_die(roll)
		dice_container.add_child(die)

	# Mostrar estadísticas
	var hits: int = result["hits"] if result.has("hits") else 0
	var criticals: int = result["criticals"] if result.has("criticals") else 0
	var damage: int = result["damage_dealt"] if result.has("damage_dealt") else 0

	hits_label.text = "Impactos: %d | Críticos: %d" % [hits, criticals]
	damage_label.text = "Daño: %d" % damage

	# Efecto crítico
	var critical_effect: String = result["critical_effect"] if result.has("critical_effect") else ""
	if critical_effect != "":
		critical_effect_label.text = "Crítico: %s" % [critical_effect]
	else:
		critical_effect_label.text = ""

	# Razón
	var reason: String = result["reason"] if result.has("reason") else ""
	reason_label.text = reason

	show()

func _create_die(roll: int) -> Control:
	var container := Control.new()
	container.custom_minimum_size = Vector2(50, 50)

	var label := Label.new()
	label.name = "DieValue"
	label.text = str(roll)
	label.align = 2
	label.valign = 1
	label.custom_minimum_size = Vector2(50, 50)
	label.modulate = _get_die_color(roll)
	container.add_child(label)

	return container

func _get_die_color(roll: int) -> Color:
	if roll == 1:
		return Color(1, 0.3, 0.3, 1)  # Rojo = fallo
	elif roll >= 9:
		return Color(0.3, 1, 0.3, 1)  # Verde = crítico
	elif roll >= 4:
		return Color(1, 1, 0.3, 1)    # Amarillo = impacto
	else:
		return Color(0.8, 0.8, 0.8, 1) # Gris = fallo normal

func _on_close_pressed() -> void:
	hide()
	combat_ended.emit()

func set_dice_scene(scene: PackedScene) -> void:
	dice_scene = scene