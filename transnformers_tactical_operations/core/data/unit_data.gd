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

func _init(p_data: Dictionary = {}) -> void:
	unit_id = p_data.get("unit_id", "")
	unit_name = p_data.get("unit_name", "")
	faction = p_data.get("faction", "")
	max_hp = int(p_data.get("max_hp", 5))
	vp = int(p_data.get("vp", 2))
	tl_initial = int(p_data.get("tl_initial", 3))
	movement = int(p_data.get("movement", 3))
	shield = int(p_data.get("shield", 0))
	energy = int(p_data.get("energy", 0))
	abilities = p_data.get("abilities", [])
	signature_tag = p_data.get("signature_tag", "")
	traits = p_data.get("traits", [])
	weapons = p_data.get("weapons", [])

# ----------------------------------------------------------------
# Placeholders: 3 personajes por facción
# ----------------------------------------------------------------

# Devuelve un Array con todos los placeholders de unidades (6 total: 3 por facción).
# Los valores son iniciales y se ajustarán tras pruebas de fairness.
func get_all_placeholders() -> Array[UnitData]:
	var result := []

	# ---------------- FACCIÓN A (morado / Jugador) ----------------
	# Explorador: movilidad alta, menos HP, armas de bajo coste TL
	result.append(UnitData.new({
		"unit_id": "unit_a_scout_01",
		"unit_name": "Explorador A-1",
		"faction": "Faccion A",
		"max_hp": 4,
		"vp": 2,
		"tl_initial": 2,
		"movement": 4,
		"shield": 0,
		"ability_id": "ability_scout_speed",
		"weapons": [
			WeaponData.new("Blaster Ligero", "ranged", 1, 3, 2, "", ""),
			WeaponData.new("Golpe de Energia", "melee", 2, 1, 3, "", "")
		]
	}))

	# Pesado: más HP y escudo, armas de mayor coste TL, menor movimiento
	result.append(UnitData.new({
		"unit_id": "unit_a_heavy_01",
		"unit_name": "Pesado A-1",
		"faction": "Faccion A",
		"max_hp": 8,
		"vp": 3,
		"tl_initial": 4,
		"movement": 2,
		"shield": 2,
		"ability_id": "ability_heavy_armor",
		"weapons": [
			WeaponData.new("Cañón de Plasma", "ranged", 3, 4, 4, "", ""),
			WeaponData.new("Martillo Pesado", "melee", 2, 1, 4, "", "")
		]
	}))

	# Especialista: equilibrio, habilidades de apoyo/control
	result.append(UnitData.new({
		"unit_id": "unit_a_specialist_01",
		"unit_name": "Especialista A-1",
		"faction": "Faccion A",
		"max_hp": 5,
		"vp": 2,
		"tl_initial": 3,
		"movement": 3,
		"shield": 1,
		"ability_id": "ability_specialist_support",
		"weapons": [
			WeaponData.new("Rifle de Precisión", "ranged", 2, 5, 3, "", ""),
			WeaponData.new("Daga Energética", "melee", 1, 1, 2, "", "")
		]
	}))

	# ---------------- FACCIÓN B (rojo / IA en single player) ----------------
	# Explorador 1
	result.append(UnitData.new({
		"unit_id": "unit_b_scout_01",
		"unit_name": "Explorador B-1",
		"faction": "Faccion B",
		"max_hp": 4,
		"vp": 2,
		"tl_initial": 2,
		"movement": 4,
		"shield": 0,
		"ability_id": "ability_scout_speed",
		"weapons": [
			WeaponData.new("Blaster Ligero", "ranged", 1, 3, 2, "", ""),
			WeaponData.new("Golpe de Energia", "melee", 2, 1, 3, "", "")
		]
	}))
	# Explorador 2
	result.append(UnitData.new({
		"unit_id": "unit_b_scout_02",
		"unit_name": "Explorador B-2",
		"faction": "Faccion B",
		"max_hp": 4,
		"vp": 2,
		"tl_initial": 3,
		"movement": 4,
		"shield": 0,
		"ability_id": "ability_scout_speed",
		"weapons": [
			WeaponData.new("Blaster Ligero", "ranged", 1, 3, 2, "", ""),
			WeaponData.new("Golpe de Energia", "melee", 2, 1, 3, "", "")
		]
	}))
	# Explorador 3
	result.append(UnitData.new({
		"unit_id": "unit_b_scout_03",
		"unit_name": "Explorador B-3",
		"faction": "Faccion B",
		"max_hp": 4,
		"vp": 2,
		"tl_initial": 4,
		"movement": 4,
		"shield": 0,
		"ability_id": "ability_scout_speed",
		"weapons": [
			WeaponData.new("Blaster Ligero", "ranged", 1, 3, 2, "", ""),
			WeaponData.new("Golpe de Energia", "melee", 2, 1, 3, "", "")
		]
	}))

	# Pesado 1
	result.append(UnitData.new({
		"unit_id": "unit_b_heavy_01",
		"unit_name": "Pesado B-1",
		"faction": "Faccion B",
		"max_hp": 8,
		"vp": 3,
		"tl_initial": 4,
		"movement": 2,
		"shield": 2,
		"ability_id": "ability_heavy_armor",
		"weapons": [
			WeaponData.new("Cañón de Plasma", "ranged", 3, 4, 4, "", ""),
			WeaponData.new("Martillo Pesado", "melee", 2, 1, 4, "", "")
		]
	}))
	# Pesado 2
	result.append(UnitData.new({
		"unit_id": "unit_b_heavy_02",
		"unit_name": "Pesado B-2",
		"faction": "Faccion B",
		"max_hp": 8,
		"vp": 3,
		"tl_initial": 5,
		"movement": 2,
		"shield": 2,
		"ability_id": "ability_heavy_armor",
		"weapons": [
			WeaponData.new("Cañón de Plasma", "ranged", 3, 4, 4, "", ""),
			WeaponData.new("Martillo Pesado", "melee", 2, 1, 4, "", "")
		]
	}))
	# Pesado 3
	result.append(UnitData.new({
		"unit_id": "unit_b_heavy_03",
		"unit_name": "Pesado B-3",
		"faction": "Faccion B",
		"max_hp": 8,
		"vp": 3,
		"tl_initial": 6,
		"movement": 2,
		"shield": 2,
		"ability_id": "ability_heavy_armor",
		"weapons": [
			WeaponData.new("Cañón de Plasma", "ranged", 3, 4, 4, "", ""),
			WeaponData.new("Martillo Pesado", "melee", 2, 1, 4, "", "")
		]
	}))

	# Especialista 1
	result.append(UnitData.new({
		"unit_id": "unit_b_specialist_01",
		"unit_name": "Especialista B-1",
		"faction": "Faccion B",
		"max_hp": 5,
		"vp": 2,
		"tl_initial": 3,
		"movement": 3,
		"shield": 1,
		"ability_id": "ability_specialist_support",
		"weapons": [
			WeaponData.new("Rifle de Precisión", "ranged", 2, 5, 3, "", ""),
			WeaponData.new("Daga Energética", "melee", 1, 1, 2, "", "")
		]
	}))

	# ---------------- FACCIÓN A (morado / Jugador) - unidades adicionales ----------------
	# Explorador 2
	result.append(UnitData.new({
		"unit_id": "unit_a_scout_02",
		"unit_name": "Explorador A-2",
		"faction": "Faccion A",
		"max_hp": 4,
		"vp": 2,
		"tl_initial": 3,
		"movement": 4,
		"shield": 0,
		"ability_id": "ability_scout_speed",
		"weapons": [
			WeaponData.new("Blaster Ligero", "ranged", 1, 3, 2, "", ""),
			WeaponData.new("Golpe de Energia", "melee", 2, 1, 3, "", "")
		]
	}))
	# Explorador 3
	result.append(UnitData.new({
		"unit_id": "unit_a_scout_03",
		"unit_name": "Explorador A-3",
		"faction": "Faccion A",
		"max_hp": 4,
		"vp": 2,
		"tl_initial": 4,
		"movement": 4,
		"shield": 0,
		"ability_id": "ability_scout_speed",
		"weapons": [
			WeaponData.new("Blaster Ligero", "ranged", 1, 3, 2, "", ""),
			WeaponData.new("Golpe de Energia", "melee", 2, 1, 3, "", "")
		]
	}))

	# Pesado 2
	result.append(UnitData.new({
		"unit_id": "unit_a_heavy_02",
		"unit_name": "Pesado A-2",
		"faction": "Faccion A",
		"max_hp": 8,
		"vp": 3,
		"tl_initial": 5,
		"movement": 2,
		"shield": 2,
		"ability_id": "ability_heavy_armor",
		"weapons": [
			WeaponData.new("Cañón de Plasma", "ranged", 3, 4, 4, "", ""),
			WeaponData.new("Martillo Pesado", "melee", 2, 1, 4, "", "")
		]
	}))
	# Pesado 3
	result.append(UnitData.new({
		"unit_id": "unit_a_heavy_03",
		"unit_name": "Pesado A-3",
		"faction": "Faccion A",
		"max_hp": 8,
		"vp": 3,
		"tl_initial": 6,
		"movement": 2,
		"shield": 2,
		"ability_id": "ability_heavy_armor",
		"weapons": [
			WeaponData.new("Cañón de Plasma", "ranged", 3, 4, 4, "", ""),
			WeaponData.new("Martillo Pesado", "melee", 2, 1, 4, "", "")
		]
	}))

	return result

# Busca una unidad por su ID en los placeholders.
func get_placeholder_by_id(unit_id: String) -> UnitData:
	for u in get_all_placeholders():
		if u.unit_id == unit_id:
			return u
	return null