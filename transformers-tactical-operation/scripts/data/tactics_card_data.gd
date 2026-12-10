class_name TacticsCardData
extends Resource

## Tactics card data.
##
## The three card categories match the rulebook: Attack, Command and Response.
## A Response card must declare its trigger window. Decks contain exactly nine
## unique cards and must satisfy Signature Tag / Trait requirements.

enum Kind { ATTACK, COMMAND, RESPONSE }
enum Trigger {
	NONE,
	BEFORE_ATTACK_ROLL,
	AFTER_ATTACK_ROLL,
	AFTER_COMBAT_DAMAGE,
	ON_DEFEAT,
	ON_DEPLOY,
	ON_ACTIVATION_START,
	ON_ACTIVATION_END,
}

@export var id: String = ""
@export var display_name: String = ""
@export var kind: Kind = Kind.COMMAND
@export var trigger: Trigger = Trigger.NONE
@export var timeline_cost: int = 0
@export var effect_range: int = 0
@export var requires_line_of_sight: bool = false
@export var signature_tag: String = ""
@export var trait_requirement: String = ""
@export var description: String = ""
@export var effects: Array[Dictionary] = []


func is_response() -> bool:
	return kind == Kind.RESPONSE


func needs_trigger() -> bool:
	return is_response()
