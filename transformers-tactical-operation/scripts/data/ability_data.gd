class_name AbilityData
extends Resource

## Unit ability data.
##
## The effect list is a small, explicit vocabulary so the pure-logic phase can
## resolve abilities without parsing prose. Descriptions remain for UI and for
## effects that are not implemented yet.

enum Kind { COMMAND, RESPONSE, ATTACK, ONGOING, SETUP, ENERGY }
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
@export var energy_cost: int = 0
@export var effect_range: int = 0
@export var requires_line_of_sight: bool = true
@export var signature_tag: String = ""
@export var trait_requirement: String = ""
@export var description: String = ""
@export var effects: Array[Dictionary] = []


func is_response() -> bool:
	return kind == Kind.RESPONSE


func needs_trigger() -> bool:
	return is_response()
