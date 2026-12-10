# AbilityData.gd
# Recurso de datos de habilidades de unidad para Transformers Tactical Skirmish.
#
# Tipos de habilidad (según reglamento Gundam Assemble):
#   - Command: se usan durante la activación de una unidad, una vez por activación
#   - Response: se activan ante un desencadenante específico
#   - Setup: se resuelven durante la preparación, antes de comenzar la partida
#   - Ongoing: activas desde el comienzo de la partida
#   - Energy: requieren gastar Energy de la unidad
#
# Estado: v0.1 — placeholder, sujeto a pruebas de fairness.

class_name AbilityData
extends Resource

# ----------------------------------------------------------------
# Campos de la habilidad
# ----------------------------------------------------------------

@export var ability_id: String = ""              # ID único de la habilidad
@export var ability_name: String = ""            # Nombre de la habilidad
@export var ability_type: int = 0                # 0=Command, 1=Response, 2=Setup, 3=Ongoing, 4=Energy
@export var response_trigger: int = 0            # Momento de activación para Response
@export var description: String = ""             # Descripción del efecto
@export var tl_cost: int = 0                     # Coste TL (opcional)
@export var energy_cost: int = 0                 # Coste de Energy (opcional)

# ----------------------------------------------------------------
# Constructor
# ----------------------------------------------------------------

func _init(
	p_ability_id: String = "",
	p_ability_name: String = "",
	p_ability_type: int = 0,
	p_response_trigger: int = 0,
	p_description: String = "",
	p_tl_cost: int = 0,
	p_energy_cost: int = 0
) -> void:
	ability_id = p_ability_id
	ability_name = p_ability_name
	ability_type = p_ability_type
	response_trigger = p_response_trigger
	description = p_description
	tl_cost = p_tl_cost
	energy_cost = p_energy_cost

# ----------------------------------------------------------------
# Placeholders: habilidades de ejemplo
# ----------------------------------------------------------------

# Devuelve un Array con todas las habilidades disponibles.
# Los valores son placeholders definidos para pruebas iniciales.
func get_all_abilities() -> Array[AbilityData]:
	var result := []

	result.append(AbilityData.new({
		"ability_id": "ability_scout_speed",
		"ability_name": "Velocidad de Explorador",
		"ability_type": 0,
		"description": "Avance adicional de 1 hex."
	}))

	result.append(AbilityData.new({
		"ability_id": "ability_heavy_armor",
		"ability_type": 0,
		"description": "Gana 1 Shield Upgrade."
	}))

	result.append(AbilityData.new({
		"ability_id": "ability_specialist_support",
		"ability_type": 0,
		"description": "Repara 2 HP a una unidad aliada adyacente."
	}))

	result.append(AbilityData.new({
		"ability_id": "ability_fire_support",
		"ability_type": 1,
		"response_trigger": 1,  # AFTER_ATTACK_ROLL
		"description": "El aliado adyacente gana +1 Strength en su ataque."
	}))

	result.append(AbilityData.new({
		"ability_id": "ability_iron_will",
		"ability_type": 1,
		"response_trigger": 2,  # AFTER_COMBAT_DAMAGE
		"description": "Si la unidad sería derrotada, queda en 1 HP en su lugar."
	}))

	return result

# ----------------------------------------------------------------
# Consultas
# ----------------------------------------------------------------

# Busca una habilidad por su ID.
func get_ability_by_id(ability_id: String) -> AbilityData:
	for a in get_all_abilities():
		if a.ability_id == ability_id:
			return a
	return null