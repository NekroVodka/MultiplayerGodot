# UnitData.gd
# Recurso de datos de unidades para Transformers Tactical Skirmish.
#
# Contiene 6 personajes por facción (12 total: 2 facciones).
# Permite formar grupos de 3 cerrados (escuadras) por facción.
# Los valores son placeholders definidos ahora para pruebas iniciales.
# Se ajustarán después con pruebas de fairness (máquina vs máquina).
#
# Estado: v0.1 — placeholder.

class_name UnitData
extends Resource

# ----------------------------------------------------------------
# Campos de la ficha de unidad
# ----------------------------------------------------------------

@export var unit_id: String = ""
@export var unit_name: String = ""
@export var faction: String = ""  # ej. "Autobot", "Decepticon" (placeholders, reglas no dependen de facción)
@export var max_hp: int = 5
@export var vp: int = 2  # puntos que obtiene el rival al derrotar esta unidad
@export var tl_initial: int = 3  # posición inicial en Timeline (0-9)
@export var movement: int = 3  # hexes de Advance base
@export var shield: int = 0  # shields base (0 = sin escudo)
@export var energy: int = 0
@export var ability_id: String = ""  # ID de la habilidad única de la unidad
@export var signature_tag: String = ""  # Título distintivo para cartas Signature (ej. "Fast Encounter")
@export var traits: Array[String] = []  # Rasgos de la unidad (ej. ["Legendary Hero", "Earth Federation"])

# Armas equipadas (Array de WeaponData)
@export var weapons: Array[WeaponData] = []

# ----------------------------------------------------------------
# Constructor
# ----------------------------------------------------------------

func _init(
	p_unit_id: String = "",
	p_unit_name: String = "",
	p_faction: String = "",
	p_max_hp: int = 5,
	p_vp: int = 2,
	p_tl_initial: int = 3,
	p_movement: int = 3,
	p_shield: int = 0,
	p_energy: int = 0,
	p_ability_id: String = "",
	p_signature_tag: String = "",
	p_traits: Array[String] = [],
	p_weapons: Array[WeaponData] = []
) -> void:
	unit_id = p_unit_id
	unit_name = p_unit_name
	faction = p_faction
	max_hp = p_max_hp
	vp = p_vp
	tl_initial = p_tl_initial
	movement = p_movement
	shield = p_shield
	energy = p_energy
	ability_id = p_ability_id
	signature_tag = p_signature_tag
	traits = p_traits
	weapons = p_weapons

# ----------------------------------------------------------------
# Placeholders: 3 personajes por facción
# ----------------------------------------------------------------

# Devuelve un Array con todos los placeholders de unidades (6 total: 3 por facción).
# Los valores son iniciales y se ajustarán tras pruebas de fairness.
func get_all_placeholders() -> Array[UnitData]:
	var result := []

	# ---------------- FACCIÓN A (morado / Jugador) ----------------
	# Explorador: movilidad alta, menos HP, armas de bajo coste TL
	result.append(UnitData.new(
		p_unit_id = "unit_a_scout_01",
		p_unit_name = "Explorador A-1",
		p_faction = "Faccion A",
		p_max_hp = 4,
		p_vp = 2,
		p_tl_initial = 2,
		p_movement = 4,
		p_shield = 0,
		p_ability_id = "ability_scout_speed",
		p_weapons = [
			WeaponData.new("Blaster Ligero", "ranged", 1, 3, 2, "", ""),
			WeaponData.new("Golpe de Energia", "melee", 2, 1, 3, "", "")
		]
	))

	# Pesado: más HP y escudo, armas de mayor coste TL, menor movimiento
	result.append(UnitData.new(
		p_unit_id = "unit_a_heavy_01",
		p_unit_name = "Pesado A-1",
		p_faction = "Faccion A",
		p_max_hp = 8,
		p_vp = 3,
		p_tl_initial = 4,
		p_movement = 2,
		p_shield = 2,
		p_ability_id = "ability_heavy_armor",
		p_weapons = [
			WeaponData.new("Cañón de Plasma", "ranged", 3, 4, 4, "", ""),
			WeaponData.new("Martillo Pesado", "melee", 2, 1, 4, "", "")
		]
	))

	# Especialista: equilibrio, habilidades de apoyo/control
	result.append(UnitData.new(
		p_unit_id = "unit_a_specialist_01",
		p_unit_name = "Especialista A-1",
		p_faction = "Faccion A",
		p_max_hp = 5,
		p_vp = 2,
		p_tl_initial = 3,
		p_movement = 3,
		p_shield = 1,
		p_ability_id = "ability_specialist_support",
		p_weapons = [
			WeaponData.new("Rifle de Precisión", "ranged", 2, 5, 3, "", ""),
			WeaponData.new("Daga Energética", "melee", 1, 1, 2, "", "")
		]
	))

	# ---------------- FACCIÓN B (rojo / IA en single player) ----------------
	# Explorador 1
	result.append(UnitData.new(
		p_unit_id = "unit_b_scout_01",
		p_unit_name = "Explorador B-1",
		p_faction = "Faccion B",
		p_max_hp = 4,
		p_vp = 2,
		p_tl_initial = 2,
		p_movement = 4,
		p_shield = 0,
		p_ability_id = "ability_scout_speed",
		p_weapons = [
			WeaponData.new("Blaster Ligero", "ranged", 1, 3, 2, "", ""),
			WeaponData.new("Golpe de Energia", "melee", 2, 1, 3, "", "")
		]
	))
	# Explorador 2
	result.append(UnitData.new(
		p_unit_id = "unit_b_scout_02",
		p_unit_name = "Explorador B-2",
		p_faction = "Faccion B",
		p_max_hp = 4,
		p_vp = 2,
		p_tl_initial = 3,
		p_movement = 4,
		p_shield = 0,
		p_ability_id = "ability_scout_speed",
		p_weapons = [
			WeaponData.new("Blaster Ligero", "ranged", 1, 3, 2, "", ""),
			WeaponData.new("Golpe de Energia", "melee", 2, 1, 3, "", "")
		]
	))
	# Explorador 3
	result.append(UnitData.new(
		p_unit_id = "unit_b_scout_03",
		p_unit_name = "Explorador B-3",
		p_faction = "Faccion B",
		p_max_hp = 4,
		p_vp = 2,
		p_tl_initial = 4,
		p_movement = 4,
		p_shield = 0,
		p_ability_id = "ability_scout_speed",
		p_weapons = [
			WeaponData.new("Blaster Ligero", "ranged", 1, 3, 2, "", ""),
			WeaponData.new("Golpe de Energia", "melee", 2, 1, 3, "", "")
		]
	))

	# Pesado 1
	result.append(UnitData.new(
		p_unit_id = "unit_b_heavy_01",
		p_unit_name = "Pesado B-1",
		p_faction = "Faccion B",
		p_max_hp = 8,
		p_vp = 3,
		p_tl_initial = 4,
		p_movement = 2,
		p_shield = 2,
		p_ability_id = "ability_heavy_armor",
		p_weapons = [
			WeaponData.new("Cañón de Plasma", "ranged", 3, 4, 4, "", ""),
			WeaponData.new("Martillo Pesado", "melee", 2, 1, 4, "", "")
		]
	))
	# Pesado 2
	result.append(UnitData.new(
		p_unit_id = "unit_b_heavy_02",
		p_unit_name = "Pesado B-2",
		p_faction = "Faccion B",
		p_max_hp = 8,
		p_vp = 3,
		p_tl_initial = 5,
		p_movement = 2,
		p_shield = 2,
		p_ability_id = "ability_heavy_armor",
		p_weapons = [
			WeaponData.new("Cañón de Plasma", "ranged", 3, 4, 4, "", ""),
			WeaponData.new("Martillo Pesado", "melee", 2, 1, 4, "", "")
		]
	))
	# Pesado 3
	result.append(UnitData.new(
		p_unit_id = "unit_b_heavy_03",
		p_unit_name = "Pesado B-3",
		p_faction = "Faccion B",
		p_max_hp = 8,
		p_vp = 3,
		p_tl_initial = 6,
		p_movement = 2,
		p_shield = 2,
		p_ability_id = "ability_heavy_armor",
		p_weapons = [
			WeaponData.new("Cañón de Plasma", "ranged", 3, 4, 4, "", ""),
			WeaponData.new("Martillo Pesado", "melee", 2, 1, 4, "", "")
		]
	))

	# Especialista 1
	result.append(UnitData.new(
		p_unit_id = "unit_b_specialist_01",
		p_unit_name = "Especialista B-1",
		p_faction = "Faccion B",
		p_max_hp = 5,
		p_vp = 2,
		p_tl_initial = 3,
		p_movement = 3,
		p_shield = 1,
		p_ability_id = "ability_specialist_support",
		p_weapons = [
			WeaponData.new("Rifle de Precisión", "ranged", 2, 5, 3, "", ""),
			WeaponData.new("Daga Energética", "melee", 1, 1, 2, "", "")
		]
	))

	# ---------------- FACCIÓN A (morado / Jugador) - unidades adicionales ----------------
	# Explorador 2
	result.append(UnitData.new(
		p_unit_id = "unit_a_scout_02",
		p_unit_name = "Explorador A-2",
		p_faction = "Faccion A",
		p_max_hp = 4,
		p_vp = 2,
		p_tl_initial = 3,
		p_movement = 4,
		p_shield = 0,
		p_ability_id = "ability_scout_speed",
		p_weapons = [
			WeaponData.new("Blaster Ligero", "ranged", 1, 3, 2, "", ""),
			WeaponData.new("Golpe de Energia", "melee", 2, 1, 3, "", "")
		]
	))
	# Explorador 3
	result.append(UnitData.new(
		p_unit_id = "unit_a_scout_03",
		p_unit_name = "Explorador A-3",
		p_faction = "Faccion A",
		p_max_hp = 4,
		p_vp = 2,
		p_tl_initial = 4,
		p_movement = 4,
		p_shield = 0,
		p_ability_id = "ability_scout_speed",
		p_weapons = [
			WeaponData.new("Blaster Ligero", "ranged", 1, 3, 2, "", ""),
			WeaponData.new("Golpe de Energia", "melee", 2, 1, 3, "", "")
		]
	))

	# Pesado 2
	result.append(UnitData.new(
		p_unit_id = "unit_a_heavy_02",
		p_unit_name = "Pesado A-2",
		p_faction = "Faccion A",
		p_max_hp = 8,
		p_vp = 3,
		p_tl_initial = 5,
		p_movement = 2,
		p_shield = 2,
		p_ability_id = "ability_heavy_armor",
		p_weapons = [
			WeaponData.new("Cañón de Plasma", "ranged", 3, 4, 4, "", ""),
			WeaponData.new("Martillo Pesado", "melee", 2, 1, 4, "", "")
		]
	))
	# Pesado 3
	result.append(UnitData.new(
		p_unit_id = "unit_a_heavy_03",
		p_unit_name = "Pesado A-3",
		p_faction = "Faccion A",
		p_max_hp = 8,
		p_vp = 3,
		p_tl_initial = 6,
		p_movement = 2,
		p_shield = 2,
		p_ability_id = "ability_heavy_armor",
		p_weapons = [
			WeaponData.new("Cañón de Plasma", "ranged", 3, 4, 4, "", ""),
			WeaponData.new("Martillo Pesado", "melee", 2, 1, 4, "", "")
		]
	))

	return result

# Busca una unidad por su ID en los placeholders.
func get_placeholder_by_id(unit_id: String) -> UnitData:
	for u in get_all_placeholders():
		if u.unit_id == unit_id:
			return u
	return null
