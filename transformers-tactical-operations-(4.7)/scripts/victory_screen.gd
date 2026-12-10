class_name VictoryScreen
extends Control

signal restart_requested

var restart_button: Button
var title_label: Label
var winner_label: Label
var score_a_label: Label
var score_b_label: Label

func _ready() -> void:
	restart_button = get_node("VBoxContainer/HBoxContainer2/RestartButton")
	title_label = get_node("VBoxContainer/TitleLabel")
	winner_label = get_node("VBoxContainer/WinnerLabel")
	score_a_label = get_node("VBoxContainer/ScoreContainer/ScoreA")
	score_b_label = get_node("VBoxContainer/ScoreContainer/ScoreB")
	restart_button.pressed.connect(_on_restart_pressed)
	hide()

func show_victory(winner_id: int, vp_a: int, vp_b: int) -> void:
	var winner_name := "Jugador A (Morado)" if winner_id == GameState.PLAYER_A else "Jugador B (Rojo)"
	title_label.text = "¡VICTORIA!"
	winner_label.text = "%s gana la partida" % [winner_name]
	score_a_label.text = "Jugador A: %d VP" % [vp_a]
	score_b_label.text = "Jugador B: %d VP" % [vp_b]
	show()

func hide_victory() -> void:
	hide()

func _on_restart_pressed() -> void:
	hide()
	restart_requested.emit()