class_name ScenarioData
extends Resource

## Scenario configuration.
##
## The first digital scenario is a two-player, three-unit, two-phase skirmish
## with two neutral objectives. Values are provisional and can be tuned without
## touching the rules layer.

@export var id: String = ""
@export var display_name: String = ""
@export var description: String = ""
@export var player_count: int = 2
@export var units_per_player: int = 3
@export var phases: int = 2
@export var rounds_per_phase: int = 10
@export var require_single_faction: bool = false
@export var objectives: Array[Dictionary] = []


func get_objective(objective_id: String) -> Dictionary:
	for objective in objectives:
		if str(objective.get("id", "")) == objective_id:
			return objective
	return {}
