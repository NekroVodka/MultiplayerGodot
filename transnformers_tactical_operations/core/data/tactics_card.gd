# TacticsCard.gd
# Recurso de datos de cartas tácticas para Transformers Tactical Skirmish.
#
# Basado en TACTICS CARD.txt y TACTICS_CARDS_IA.md de IdeaBase/RefTacticsCards/
# Contiene los 15 cartas oficiales con sus efectos, tipo, momento de uso y restricciones.
#
# Estado: v0.1 — placeholder, sujeto a pruebas de fairness.

class_name TacticsCard
extends Resource

# Tipos de carta táctica
enum EffectType { ATTACK, COMMAND, RESPONSE }

# Momentos de uso (trigger timing)
enum TriggerTiming {
    NONE,                # Sin momento específico (Command general)
    BEFORE_ATTACK_ROLL,  # [Before Attack Roll]
    AFTER_ATTACK_ROLL,   # [After Attack Roll]
    AFTER_COMBAT_DAMAGE, # [After Combat Damage]
}

# ----------------------------------------------------------------
# Campos de la carta táctica
# ----------------------------------------------------------------

@export var card_id: String = ""              # ID único de la carta
@export var card_name: String = ""            # Nombre de la carta
@export var effect_type: EffectType = EffectType.COMMAND
@export var trigger_timing: TriggerTiming = TriggerTiming.NONE
@export var signature_tag: String = ""        # Unidad requerida (opcional)
@export var trait_requirement: String = ""    # Rasgo requerido (opcional)
@export var timeline_cost: int = 0            # Coste TL (opcional, 0 = sin coste)
@export var effect_definition: String = ""    # Descripción del efecto (texto original)

# ----------------------------------------------------------------
# Constructor
# ----------------------------------------------------------------

func _init(
	p_card_id: String = "",
	p_card_name: String = "",
	p_effect_type: EffectType = EffectType.COMMAND,
	p_trigger_timing: TriggerTiming = TriggerTiming.NONE,
	p_signature_tag: String = "",
	p_trait_requirement: String = "",
	p_timeline_cost: int = 0,
	p_effect_definition: String = ""
) -> void:
	card_id = p_card_id
	card_name = p_card_name
	effect_type = p_effect_type
	trigger_timing = p_trigger_timing
	signature_tag = p_signature_tag
	trait_requirement = p_trait_requirement
	timeline_cost = p_timeline_cost
	effect_definition = p_effect_definition

# ----------------------------------------------------------------
# Placeholders: 15 cartas tácticas oficiales
# ----------------------------------------------------------------

# Devuelve un Array con todas las cartas tácticas disponibles (15 total).
# Los valores se extraen de TACTICS CARD.txt en IdeaBase/RefTacticsCards/.
func get_all_tactics_cards() -> Array[TacticsCard]:
	var result := []

	# --- Cartas de tipo Response ---
	result.append(TacticsCard.new(
		p_card_id = "strikethrough",
		p_card_name = "Strikethrough",
		p_effect_type = EffectType.RESPONSE,
		p_trigger_timing = TriggerTiming.AFTER_ATTACK_ROLL,
		p_effect_definition = "[After Attack Roll] This attack deals [Damage +1]."
	))

	result.append(TacticsCard.new(
		p_card_id = "neutralize",
		p_card_name = "Neutralize",
		p_effect_type = EffectType.RESPONSE,
		p_trigger_timing = TriggerTiming.BEFORE_ATTACK_ROLL,
		p_effect_definition = "[Before Attack Roll] A defender is dealt [Damage -2] this attack and destroys 1 Upgrade on the attacker."
	))

	result.append(TacticsCard.new(
		p_card_id = "limiter_release",
		p_card_name = "Limiter Release",
		p_effect_type = EffectType.RESPONSE,
		p_trigger_timing = TriggerTiming.BEFORE_ATTACK_ROLL,
		p_effect_definition = "[Before Attack Roll] The attacker gains [Strength +3] this attack."
	))

	result.append(TacticsCard.new(
		p_card_id = "quick_block",
		p_card_name = "Quick Block",
		p_effect_type = EffectType.RESPONSE,
		p_trigger_timing = TriggerTiming.AFTER_ATTACK_ROLL,
		p_effect_definition = "[After Attack Roll] A defender is dealt [Damage -3] this attack."
	))

	result.append(TacticsCard.new(
		p_card_id = "breaking_blow",
		p_card_name = "Breaking Blow",
		p_effect_type = EffectType.RESPONSE,
		p_trigger_timing = TriggerTiming.BEFORE_ATTACK_ROLL,
		p_effect_definition = "[Before Attack Roll] The attacker gains [Strength +2] this attack. Destroy 1 Upgrade on each of the targets."
	))

	result.append(TacticsCard.new(
		p_card_id = "iron_blooded_tenacity",
		p_card_name = "Iron-Blooded Tenacity",
		p_effect_type = EffectType.RESPONSE,
		p_signature_tag = "Final Stand",
		p_trigger_timing = TriggerTiming.AFTER_COMBAT_DAMAGE,
		p_effect_definition = "When Gundam Barbatos Lupus Rex would be defeated: Set its HP to 1 instead. It Moves 2 and makes a Rex Claws attack at [Timeline 0]."
	))

	result.append(TacticsCard.new(
		p_card_id = "sacrificial_overload",
		p_card_name = "Sacrificial Overload",
		p_effect_type = EffectType.RESPONSE,
		p_signature_tag = "Wing of Destruction",
		p_trigger_timing = TriggerTiming.AFTER_COMBAT_DAMAGE,
		p_effect_definition = "[After Combat Damage] If Wing Gundam Zero attacked, deal [Damage 2] to Wing Gundam Zero and to each target."
	))

	# --- Cartas de tipo Command ---
	result.append(TacticsCard.new(
		p_card_id = "renewed_power",
		p_card_name = "Renewed Power",
		p_effect_type = EffectType.COMMAND,
		p_effect_definition = "Your active unit gains 1 [Strength] Upgrade."
	))

	result.append(TacticsCard.new(
		p_card_id = "ghost_step",
		p_card_name = "Ghost Step",
		p_effect_type = EffectType.COMMAND,
		p_effect_definition = "Your active unit Moves 2."
	))

	result.append(TacticsCard.new(
		p_card_id = "armor_upgrade",
		p_card_name = "Armor Upgrade",
		p_effect_type = EffectType.COMMAND,
		p_effect_definition = "Your active unit gains 1 [Shield] Upgrade."
	))

	result.append(TacticsCard.new(
		p_card_id = "crimson_execution",
		p_card_name = "Crimson Execution",
		p_effect_type = EffectType.COMMAND,
		p_signature_tag = "Fast Encounter",
		p_effect_definition = "Char's Zaku II makes an additional Dash at [Timeline 0]. Then, it makes an additional Heat Hawk attack at [Timeline 0]."
	))

	result.append(TacticsCard.new(
		p_card_id = "thrust_boosters",
		p_card_name = "Thrust Boosters",
		p_effect_type = EffectType.COMMAND,
		p_effect_definition = "Your active unit gains 1 [Speed] Upgrade."
	))

	result.append(TacticsCard.new(
		p_card_id = "hero_s_might",
		p_card_name = "Hero's Might",
		p_effect_type = EffectType.COMMAND,
		p_effect_definition = "If you've Rescued 3 or more Garrisons, your active unit gains [Energy 2]."
	))

	result.append(TacticsCard.new(
		p_card_id = "field_engineers",
		p_card_name = "Field Engineers",
		p_effect_type = EffectType.COMMAND,
		p_effect_definition = "Your active unit Repairs [Damage 4]."
	))

	result.append(TacticsCard.new(
		p_card_id = "armor_shatter",
		p_card_name = "Armor Shatter",
		p_effect_type = EffectType.COMMAND,
		p_effect_definition = "Your active unit [Fractures] an adjacent enemy unit."
	))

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
