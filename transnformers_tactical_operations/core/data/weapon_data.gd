# WeaponData.gd
# Recurso de datos de armas para Transformers Tactical Skirmish.
#
# Los valores son placeholders definidos ahora para pruebas iniciales.
# Se ajustarán después con pruebas de fairness (máquina vs máquina).
#
# Estado: v0.1 — placeholder.

class_name WeaponData
extends Resource

@export var weapon_name: String = "Arma sin nombre"
@export var weapon_type: String = "ranged"  # "ranged" o "melee"
@export var tl_cost: int = 1
@export var range: int = 1  # hexes
@export var strength: int = 1  # dados de ataque (d10)
@export var effect_normal: String = ""  # efecto de impacto normal
@export var effect_critical: String = ""  # efecto de crítico

func _init(
	p_weapon_name: String = "Arma sin nombre",
	p_weapon_type: String = "ranged",
	p_tl_cost: int = 1,
	p_range: int = 1,
	p_strength: int = 1,
	p_effect_normal: String = "",
	p_effect_critical: String = ""
) -> void:
	weapon_name = p_weapon_name
	weapon_type = p_weapon_type
	tl_cost = p_tl_cost
	range = p_range
	strength = p_strength
	effect_normal = p_effect_normal
	effect_critical = p_effect_critical
