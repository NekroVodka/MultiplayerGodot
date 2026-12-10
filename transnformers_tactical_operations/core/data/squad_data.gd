# SquadData.gd
# Sistema de grupos de 3 unidades cerradas (escuadras) para Transformers Tactical Skirmish.
#
# El juego se juega por grupos de 3 cerrados. Cada jugador elige un grupo predefinido,
# no unidades sueltas. Ejemplos:
#   - Grupo Seekers: Starscream, Thundercracker, Skywarp
#   - Grupo Autobot clásico: Optimus Prime, Bumblebee, Ratchet
#
# Los valores son placeholders definidos ahora para pruebas iniciales.
# Se ajustarán después con pruebas de fairness (máquina vs máquina).
#
# Estado: v0.1 — placeholder.

class_name SquadData
extends Resource

# ----------------------------------------------------------------
# Estructura de un grupo de 3 unidades
# ----------------------------------------------------------------

@export var squad_id: String = ""
@export var squad_name: String = ""
@export var faction: String = ""  # "Faccion A" o "Faccion B" (placeholders)
@export var unit_ids: Array[String] = []  # exactamente 3 IDs de UnitData

# ----------------------------------------------------------------
# Constructor
# ----------------------------------------------------------------

func _init(
	p_squad_id: String = "",
	p_squad_name: String = "",
	p_faction: String = "",
	p_unit_ids: Array[String] = []
) -> void:
	squad_id = p_squad_id
	squad_name = p_squad_name
	faction = p_faction
	unit_ids = p_unit_ids

# ----------------------------------------------------------------
# Grupos predefinidos (placeholders)
# ----------------------------------------------------------------

# Devuelve todos los grupos de 3 disponibles (placeholders).
# Cada grupo tiene exactamente 3 unidades.
func get_all_squads() -> Array[SquadData]:
	var result := []

	# ---------------- FACCIÓN A (Morado / Jugador) ----------------

	# Grupo 1: Exploradores (movilidad alta)
	result.append(SquadData.new(
		p_squad_id = "squad_a_scouts",
		p_squad_name = "Escuadrón Explorador A",
		p_faction = "Faccion A",
		p_unit_ids = [
			"unit_a_scout_01",
			"unit_a_scout_02",
			"unit_a_scout_03"
		]
	))

	# Grupo 2: Pesados (resistencia y potencia)
	result.append(SquadData.new(
		p_squad_id = "squad_a_heavies",
		p_squad_name = "Escuadrón Pesado A",
		p_faction = "Faccion A",
		p_unit_ids = [
			"unit_a_heavy_01",
			"unit_a_heavy_02",
			"unit_a_heavy_03"
		]
	))

	# Grupo 3: Equilibrado (mezcla de roles)
	result.append(SquadData.new(
		p_squad_id = "squad_a_balanced",
		p_squad_name = "Escuadrón Equilibrado A",
		p_faction = "Faccion A",
		p_unit_ids = [
			"unit_a_scout_01",
			"unit_a_heavy_01",
			"unit_a_specialist_01"
		]
	))

	# ---------------- FACCIÓN B (Rojo / IA en single player) ----------------

	# Grupo 1: Exploradores
	result.append(SquadData.new(
		p_squad_id = "squad_b_scouts",
		p_squad_name = "Escuadrón Explorador B",
		p_faction = "Faccion B",
		p_unit_ids = [
			"unit_b_scout_01",
			"unit_b_scout_02",
			"unit_b_scout_03"
		]
	))

	# Grupo 2: Pesados
	result.append(SquadData.new(
		p_squad_id = "squad_b_heavies",
		p_squad_name = "Escuadrón Pesado B",
		p_faction = "Faccion B",
		p_unit_ids = [
			"unit_b_heavy_01",
			"unit_b_heavy_02",
			"unit_b_heavy_03"
		]
	))

	# Grupo 3: Equilibrado
	result.append(SquadData.new(
		p_squad_id = "squad_b_balanced",
		p_squad_name = "Escuadrón Equilibrado B",
		p_faction = "Faccion B",
		p_unit_ids = [
			"unit_b_scout_01",
			"unit_b_heavy_01",
			"unit_b_specialist_01"
		]
	))

	return result

# Busca un grupo por su ID.
func get_squad_by_id(squad_id: String) -> SquadData:
	for s in get_all_squads():
		if s.squad_id == squad_id:
			return s
	return null

# Valida que un grupo tenga exactamente 3 unidades.
func is_valid_squad(squad: SquadData) -> bool:
	return squad != null and squad.unit_ids.size() == 3
