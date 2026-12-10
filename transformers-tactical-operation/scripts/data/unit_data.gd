class_name UnitData
extends Resource

## Unit data (one Transformer).
##
## All values are provisional for the first prototype and will be tuned with
## machine-vs-machine fairness simulations. Rules do not depend on faction:
## faction is used for data filters, scenarios and presentation only.

@export var id: String = ""
@export var display_name: String = ""
@export var faction: String = ""
@export var traits: Array[String] = []
@export var signature_tag: String = ""
@export var max_hp: int = 1
@export var victory_points: int = 0
@export var timeline_start: int = 1
@export var advance_distance: int = 3
@export var shields: int = 0
@export var starting_energy: int = 0
@export var mass_produced: bool = false
@export var weapon_ids: Array[String] = []
@export var ability_ids: Array[String] = []


func has_trait(trait_name: String) -> bool:
	return traits.has(trait_name)
