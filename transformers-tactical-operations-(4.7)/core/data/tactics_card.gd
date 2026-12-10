# TacticsCard.gd
# Recurso de datos de cartas tácticas para Transformers Tactical Skirmish.
#
# Basado en TACTICS CARD.txt y TACTICS_CARDS_IA.md de IdeaBase/RefTacticsCards/
# Contiene los 15 cartas oficiales con sus efectos, tipo, momento de uso y restricciones.
#
# Estado: v0.1 — placeholder, sujeto a pruebas de fairness.

class_name TacticsCard
extends Resource

# ----------------------------------------------------------------
# Campos de la carta táctica
# ----------------------------------------------------------------

@export var card_id: String = ""              # ID único de la carta
@export var card_name: String = ""            # Nombre de la carta
@export var effect_type: int = 0              # 0=Command, 1=Response, 2=Attack
@export var trigger_timing: int = 0           # Momento de uso (solo para Response)
@export var signature_tag: String = ""        # Unidad requerida (opcional)
@export var trait_requirement: String = ""    # Rasgo requerido (opcional)
@export var tl_cost: int = 0                  # Coste TL (opcional, 0 = sin coste)
@export var effect_definition: String = ""    # Descripción del efecto (texto original)

# ----------------------------------------------------------------
# Constructor
# ----------------------------------------------------------------

func _init(
	p_card_id: String = "",
	p_card_name: String = "",
	p_effect_type: int = 0,
	p_trigger_timing: int = 0,
	p_signature_tag: String = "",
	p_trait_requirement: String = "",
	p_tl_cost: int = 0,
	p_effect_definition: String = ""
) -> void:
	card_id = p_card_id
	card_name = p_card_name
	effect_type = p_effect_type
	trigger_timing = p_trigger_timing
	signature_tag = p_signature_tag
	trait_requirement = p_trait_requirement
	tl_cost = p_tl_cost
	effect_definition = p_effect_definition

# ----------------------------------------------------------------
# Placeholders: 15 cartas tácticas oficiales
# ----------------------------------------------------------------

# Devuelve un Array con todas las cartas tácticas disponibles (15 total).
# Los valores se extraen de TACTICS CARD.txt en IdeaBase/RefTacticsCards/.
func get_all_tactics_cards() -> Array[TacticsCard]:
	var result := []

	# --- Cartas de tipo Response ---
	result.append(TacticsCard.new({
		"card_id": "strikethrough",
		"card_name": "Strikethrough",
		"effect_type": 2,
		"trigger_timing": 1,  # AFTER_ATTACK_ROLL
		"effect_definition": "[After Attack Roll] This attack deals [Damage +1]."
	}))

	result.append(TacticsCard.new({
		"card_id": "neutralize",
		"card_name": "Neutralize",
		"effect_type": 1,
		"trigger_timing": 0,  # BEFORE_ATTACK_ROLL
		"effect_definition": "[Before Attack Roll] A defender is dealt [Damage -2] this attack and destroys 1 Upgrade on the attacker."
	}))

	result.append(TacticsCard.new({
		"card_id": "limiter_release",
		"card_name": "Limiter Release",
		"effect_type": 1,
		"trigger_timing": 0,  # BEFORE_ATTACK_ROLL
		"effect_definition": "[Before Attack Roll] The attacker gains [Strength +3] this attack."
	}))

	result.append(TacticsCard.new({
		"card_id": "quick_block",
		"card_name": "Quick Block",
		"effect_type": 1,
		"trigger_timing": 1,  # AFTER_ATTACK_ROLL
		"effect_definition": "[After Attack Roll] A defender is dealt [Damage -3] this attack."
	}))

	result.append(TacticsCard.new({
		"card_id": "breaking_blow",
		"card_name": "Breaking Blow",
		"effect_type": 1,
		"trigger_timing": 0,  # BEFORE_ATTACK_ROLL
		"effect_definition": "[Before Attack Roll] The attacker gains [Strength +2] this attack. Destroy 1 Upgrade on each of the targets."
	}))

	result.append(TacticsCard.new({
		"card_id": "iron_blooded_tenacity",
		"card_name": "Iron-Blooded Tenacity",
		"effect_type": 1,
		"signature_tag": "Final Stand",
		"trigger_timing": 2,  # AFTER_COMBAT_DAMAGE
		"effect_definition": "When Gundam Barbatos Lupus Rex would be defeated: Set its HP to 1 instead. It Moves 2 and makes a Rex Claws attack at [Timeline 0]."
	}))

	result.append(TacticsCard.new({
		"card_id": "sacrificial_overload",
		"card_name": "Sacrificial Overload",
		"effect_type": 1,
		"signature_tag": "Wing of Destruction",
		"trigger_timing": 2,  # AFTER_COMBAT_DAMAGE
		"effect_definition": "[After Combat Damage] If Wing Gundam Zero attacked, deal [Damage 2] to Wing Gundam Zero and to each target."
	}))

	# --- Cartas de tipo Command ---
	result.append(TacticsCard.new({
		"card_id": "renewed_power",
		"card_name": "Renewed Power",
		"effect_type": 0,
		"effect_definition": "Your active unit gains 1 [Strength] Upgrade."
	}))

	result.append(TacticsCard.new({
		"card_id": "ghost_step",
		"card_name": "Ghost Step",
		"effect_type": 0,
		"effect_definition": "Your active unit Moves 2."
	}))

	result.append(TacticsCard.new({
		"card_id": "armor_upgrade",
		"card_name": "Armor Upgrade",
		"effect_type": 0,
		"effect_definition": "Your active unit gains 1 [Shield] Upgrade."
	}))

	result.append(TacticsCard.new({
		"card_id": "crimson_execution",
		"card_name": "Crimson Execution",
		"effect_type": 0,
		"signature_tag": "Fast Encounter",
		"effect_definition": "Char's Zaku II makes an additional Dash at [Timeline 0]. Then, it makes an additional Heat Hawk attack at [Timeline 0]."
	}))

	result.append(TacticsCard.new({
		"card_id": "thrust_boosters",
		"card_name": "Thrust Boosters",
		"effect_type": 0,
		"effect_definition": "Your active unit gains 1 [Speed] Upgrade."
	}))

	result.append(TacticsCard.new({
		"card_id": "hero_s_might",
		"card_name": "Hero's Might",
		"effect_type": 0,
		"effect_definition": "If you've Rescued 3 or more Garrisons, your active unit gains [Energy 2]."
	}))

	result.append(TacticsCard.new({
		"card_id": "field_engineers",
		"card_name": "Field Engineers",
		"effect_type": 0,
		"effect_definition": "Your active unit Repairs [Damage 4]."
	}))

	result.append(TacticsCard.new({
		"card_id": "armor_shatter",
		"card_name": "Armor Shatter",
		"effect_type": 0,
		"effect_definition": "Your active unit [Fractures] an adjacent enemy unit."
	}))

	return result

# ----------------------------------------------------------------
# Consultas
# ----------------------------------------------------------------

# Busca una carta táctica por su ID.
func get_tactic_card_by_id(card_id: String) -> TacticsCard:
	for c in get_all_tactics_cards():
		if c.card_id == card_id:
			return c
	return null

# Valida si una carta puede ser incluida en un mazo según restricciones de Signature Tag y Trait.
func can_include_in_deck(card: TacticsCard, squad_units: Array[Dictionary]) -> bool:
	# Verificar Signature Tag: la escuadra debe contener la unidad con ese título
	if card.signature_tag != "":
		var has_unit := false
		for u in squad_units:
			if u.has("signature_tag") and u["signature_tag"] == card.signature_tag:
				has_unit = true
				break
		if not has_unit:
			return false

	# Verificar Trait: la escuadra debe incluir al menos una unidad con ese rasgo
	if card.trait_requirement != "":
		var has_trait := false
		for u in squad_units:
			if u.has("traits") and u["traits"].has(card.trait_requirement):
				has_trait = true
				break
		if not has_trait:
			return false

	return true