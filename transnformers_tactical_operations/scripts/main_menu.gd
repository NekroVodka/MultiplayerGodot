class_name MainMenu
extends Node

@export var board_scene: PackedScene

var current_faction: String = "AUTOBOTS" # "AUTOBOTS" o "DECEPTICONS"

signal new_game_requested
signal quit_requested

# Colores facción
var color_autobot := Color(0.1, 0.3, 0.8, 1.0)   # Azul Autobots
var color_decepticon := Color(0.8, 0.1, 0.1, 1.0) # Rojo Decepticons
var color_bg := Color(0.1, 0.1, 0.15, 1.0)       # Fondo oscuro

func _ready() -> void:
	# Conectar botones
	var btn_new := get_node("ButtonContainer/BtnNewGame")
	var btn_load := get_node("ButtonContainer/BtnLoadGame")
	var btn_options := get_node("ButtonContainer/BtnOptions")
	var btn_quit := get_node("ButtonContainer/BtnQuit")
	var btn_fac_a := get_node("FactionContainer/FactionButton")
	var btn_fac_b := get_node("FactionContainer/FactionButtonB")
	
	btn_new.pressed.connect(_on_new_game)
	btn_load.pressed.connect(_on_load_game)
	btn_options.pressed.connect(_on_options)
	btn_quit.pressed.connect(_on_quit)
	btn_fac_a.pressed.connect(_on_faction_a)
	btn_fac_b.pressed.connect(_on_faction_b)
	
	# Aplicar estilo inicial
	_update_visuals()

func _update_visuals() -> void:
	var bg := get_node("Background")
	var title := get_node("TitleContainer/TitleLabel")
	var subtitle := get_node("TitleContainer/SubtitleLabel")
	var btn_a := get_node("FactionContainer/FactionButton")
	var btn_b := get_node("FactionContainer/FactionButtonB")
	
	if current_faction == "AUTOBOTS":
		bg.color = Color(0.05, 0.1, 0.2, 1.0) # Azul oscuro
		title.modulate = Color(0.2, 0.5, 1, 1)
		subtitle.modulate = Color(0.6, 0.8, 1, 1)
		btn_a.modulate = Color(0.2, 0.5, 1, 1)
		btn_b.modulate = Color(1, 1, 1, 1)
	else:
		bg.color = Color(0.2, 0.05, 0.1, 1.0) # Rojo oscuro
		title.modulate = Color(1, 0.2, 0.2, 1)
		subtitle.modulate = Color(1, 0.6, 0.6, 1)
		btn_a.modulate = Color(1, 1, 1, 1)
		btn_b.modulate = Color(1, 0.2, 0.2, 1)

func _on_new_game() -> void:
	new_game_requested.emit()

func _on_load_game() -> void:
	print("Load game not implemented yet")

func _on_options() -> void:
	print("Options not implemented yet")

func _on_quit() -> void:
	quit_requested.emit()

func _on_faction_a() -> void:
	current_faction = "AUTOBOTS"
	var btn_a := get_node("FactionContainer/FactionButton")
	var btn_b := get_node("FactionContainer/FactionButtonB")
	btn_a.pressed = true
	btn_b.pressed = false
	_update_visuals()

func _on_faction_b() -> void:
	current_faction = "DECEPTICONS"
	var btn_a := get_node("FactionContainer/FactionButton")
	var btn_b := get_node("FactionContainer/FactionButtonB")
	btn_a.pressed = false
	btn_b.pressed = true
	_update_visuals()