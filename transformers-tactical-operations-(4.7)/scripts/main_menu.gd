class_name MainMenu
extends Control

@export var board_scene: PackedScene

var current_faction: String = "AUTOBOTS" # "AUTOBOTS" o "DECEPTICONS"

signal new_game_requested
signal quit_requested

# Colores facción
var color_autobot := Color(0.1, 0.3, 0.8, 1.0)   # Azul Autobots
var color_decepticon := Color(0.8, 0.1, 0.1, 1.0) # Rojo Decepticons
var color_bg := Color(0.1, 0.1, 0.15, 1.0)       # Fondo oscuro

# Referencias a nodos UI
@onready var btn_new: Button = get_node("VBoxContainer/ButtonContainer/BtnNewGame")
@onready var btn_load: Button = get_node("VBoxContainer/ButtonContainer/BtnLoadGame")
@onready var btn_options: Button = get_node("VBoxContainer/ButtonContainer/BtnOptions")
@onready var btn_quit: Button = get_node("VBoxContainer/ButtonContainer/BtnQuit")
@onready var btn_fac_a: Button = get_node("VBoxContainer/FactionContainer/FactionButton")
@onready var btn_fac_b: Button = get_node("VBoxContainer/FactionContainer/FactionButtonB")
@onready var bg: ColorRect = get_node("Background")
@onready var title: Label = get_node("VBoxContainer/TitleContainer/TitleLabel")
@onready var subtitle: Label = get_node("VBoxContainer/TitleContainer/SubtitleLabel")

func _ready() -> void:
	# Conectar botones
	btn_new.pressed.connect(_on_new_game)
	btn_load.pressed.connect(_on_load_game)
	btn_options.pressed.connect(_on_options)
	btn_quit.pressed.connect(_on_quit)
	btn_fac_a.pressed.connect(_on_faction_a)
	btn_fac_b.pressed.connect(_on_faction_b)
	
	# Aplicar estilo inicial
	_update_visuals()

func _update_visuals() -> void:
	if current_faction == "AUTOBOTS":
		bg.color = Color(0.05, 0.1, 0.2, 1.0) # Azul oscuro
		title.modulate = Color(0.2, 0.5, 1, 1)
		subtitle.modulate = Color(0.6, 0.8, 1, 1)
		btn_fac_a.modulate = Color(0.2, 0.5, 1, 1)
		btn_fac_b.modulate = Color(1, 1, 1, 1)
	else:
		bg.color = Color(0.2, 0.05, 0.1, 1.0) # Rojo oscuro
		title.modulate = Color(1, 0.2, 0.2, 1)
		subtitle.modulate = Color(1, 0.6, 0.6, 1)
		btn_fac_a.modulate = Color(1, 1, 1, 1)
		btn_fac_b.modulate = Color(1, 0.2, 0.2, 1)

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
	_update_visuals()

func _on_faction_b() -> void:
	current_faction = "DECEPTICONS"
	_update_visuals()
